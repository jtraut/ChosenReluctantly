extends Node
class_name Health
## Generic health/damage component. Attach to any Node3D that can take damage.
## Two mitigation channels (GDD section 7): elemental damage goes through the per-element resistance table;
## non-elemental damage (the data-defined set in data/armor.json: physical, neutral) goes through armor. Neither
## channel touches the other's damage. This is the single choke point for both.

signal damaged(amount: float, damage_type: String, knockback: Vector3)
signal healed(amount: float)
signal health_changed(current: float, maximum: float)
signal died()

## How a damage event is delivered, so feel code can treat them differently:
## "hit" is a direct hit (full hit-stop and shake), "echo" is hit 2..N of a multi-hit
## (number and flash only), "dot" is a status tick (number only).
const KIND_HIT := &"hit"
const KIND_ECHO := &"echo"
const KIND_DOT := &"dot"

## Which channel reduced the last damage event (valid in `damaged` handlers, like last_kind): "armor", "resistance",
## or "none" (nothing was removed). ux styles damage numbers from it.
const CHANNEL_NONE := &"none"
const CHANNEL_ARMOR := &"armor"
const CHANNEL_RESISTANCE := &"resistance"

@export var max_health: float = 20.0
## element name ("fire", "water", ...) -> resistance fraction [0, resistance_cap]
@export var resistances: Dictionary = {}
@export var resistance_cap: float = 0.5
## Base armor points (default 0). The effective value reads the `armor` stat through `stat_modifiers` when one is set
## (the player's own stack), so gear and passives can raise it later.
@export var base_armor: float = 0.0
## SC2b2: the `damage_taken_mult` stat (base 1.0; a multiplicative -0.25 modifier = 25% less damage). Applied to the final amount, after armor or resistance. No cap yet (STAT1).
const DAMAGE_TAKEN_STAT := "damage_taken_mult"
var stat_modifiers: StatModifiers = null

## HP the damage cannot take it below (default 0 = none). The boss raises it to the next phase threshold, so one big
## hit stops there and the transition runs instead of skipping the phase (or killing it before its last one).
var hp_floor: float = 0.0
var current_health: float = 0.0
## While true, take_damage does nothing. The run system sets it when a room is cleared, so an arrow still in
## the air or a status tick cannot kill a player who already won the room.
var damage_immune: bool = false
var _is_dead: bool = false
## Kind of the damage event being delivered right now. Valid inside `damaged` handlers
## (the signal signature stays fixed; handlers read this instead).
var last_kind: StringName = KIND_HIT
var last_channel: StringName = CHANNEL_NONE
## Fraction of the raw hit the last event removed (0 to the cap), and the raw amount before mitigation.
var last_reduction: float = 0.0
var last_raw_amount: float = 0.0
## Instance id of whoever dealt the last damage event (0 = unknown or none). Read-only telemetry for tools (the wave sim's boss log); no gameplay reads it.
var last_source_id: int = 0
## Where the last damage event came from ("light", "card:<id>", "status:burn", "enemy", ...); "" when the caller gave none.
## Valid in `damaged` handlers like last_kind. It travels on the CombatEvents hit_landed and player_damaged events.
var last_origin: String = ""
## BD3b-C2: whether the last damage event was a melee hit (the caller said so: a cone, a boss charge). Valid in `damaged` handlers like last_kind.
## False for projectiles, zones, status ticks and everything the caller did not mark.
var last_melee: bool = false


func _ready() -> void:
	current_health = max_health


## `source` is whoever dealt it (may be null or freed). If it has a `damage_dealt`
## signal it is emitted once per event with the HP actually removed (overkill is not
## counted), so lifesteal and similar listeners cover every damage source.
func take_damage(amount: float, damage_type: String = "physical", knockback: Vector3 = Vector3.ZERO, source: Node = null, kind: StringName = KIND_HIT, origin: String = "", melee: bool = false) -> void:
	if _is_dead or damage_immune or amount <= 0.0:
		return
	amount = _card_bonus_vs_statuses(amount, source, origin)
	amount = _source_damage_mult(amount, source)
	var channel: StringName = CHANNEL_NONE
	var final_amount: float = amount
	if ArmorConfig.is_non_elemental(damage_type):
		var reduction: float = CombatMath.armor_reduction(get_armor() - _attacker_penetration(source), ArmorConfig.k(), ArmorConfig.reduction_cap())
		final_amount = amount * (1.0 - reduction)
		if reduction > 0.0:
			channel = CHANNEL_ARMOR
	else:
		var resistance_fraction: float = resistances.get(damage_type, 0.0)
		final_amount = CombatMath.apply_resistance(amount, damage_type, resistance_fraction, resistance_cap)
		if final_amount < amount:
			channel = CHANNEL_RESISTANCE
	if stat_modifiers != null and stat_modifiers.has_modifier(DAMAGE_TAKEN_STAT):
		final_amount *= maxf(stat_modifiers.apply(DAMAGE_TAKEN_STAT, 1.0), 0.0)
	if final_amount <= 0.0:
		return
	var lowest: float = minf(hp_floor, current_health)
	var removed: float = minf(final_amount, current_health - lowest)
	current_health = maxf(current_health - final_amount, lowest)
	if removed <= 0.0:
		return  # held at the floor: nothing was taken
	last_kind = kind
	last_channel = channel
	last_raw_amount = amount
	last_source_id = source.get_instance_id() if source != null and is_instance_valid(source) else 0
	last_origin = origin
	last_melee = melee
	last_reduction = 1.0 - final_amount / amount
	damaged.emit(final_amount, damage_type, knockback)
	health_changed.emit(current_health, max_health)
	if source != null and is_instance_valid(source) and source.has_signal(&"damage_dealt"):
		source.emit_signal(&"damage_dealt", get_parent(), removed, damage_type, kind)
	# The relay hears about the hit before the death is final. A relic reacting to it that damages this target again takes
	# nothing (the HP is already at or below zero, so `removed` is 0 above), so the target cannot die twice.
	var relay := CombatLink.events()
	if relay != null:
		relay.notify_hit(get_parent(), removed, damage_type, kind, origin)
	if current_health <= 0.0 and not _is_dead:
		if relay != null and CombatEventsRelay.team_of(get_parent()) == "enemy":
			relay.notify_enemy_killed(get_parent(), origin, _held_status_ids())
		_is_dead = true
		died.emit()


## BD2-B: a card's damage (origin "card:<id>": hits, zone ticks) is multiplied by the source's
## `card_damage_mult_vs_status.<status_id>` stat for each status this target holds (a modifier of +0.25 = +25%). Nothing happens
## without the stat, so a run without relics takes the early exit. Light and heavy attacks, status ticks and relic damage are not cards.
func _card_bonus_vs_statuses(amount: float, source: Node, origin: String) -> float:
	if not origin.begins_with("card:") or source == null or not is_instance_valid(source):
		return amount
	var mods: Variant = source.get(&"stat_modifiers")
	if not (mods is StatModifiers):
		return amount
	for status_id: String in _held_status_ids():
		var stat: String = EffectTemplates.CARD_DAMAGE_VS_STATUS_PREFIX + status_id
		if (mods as StatModifiers).has_modifier(stat):
			amount = (mods as StatModifiers).apply(stat, amount)
	return amount


## MAP2-B: every hit the source deals is multiplied by its `damage_mult` stat (a relic modifier of +0.05 = +5%). Nothing happens without
## the stat, so a run without such a relic takes the early exit.
func _source_damage_mult(amount: float, source: Node) -> float:
	if source == null or not is_instance_valid(source):
		return amount
	var mods: Variant = source.get(&"stat_modifiers")
	if mods is StatModifiers and (mods as StatModifiers).has_modifier(EffectTemplates.DAMAGE_MULT_STAT):
		return (mods as StatModifiers).apply(EffectTemplates.DAMAGE_MULT_STAT, amount)
	return amount


## The ids of the statuses the owner holds right now (read from a sibling StatusEffectManager), for the enemy_killed event.
func _held_status_ids() -> Array[String]:
	var ids: Array[String] = []
	var manager := get_parent().get_node_or_null("StatusEffectManager") as StatusEffectManager if get_parent() != null else null
	if manager != null:
		for status_id: Variant in manager.active_status_ids():
			ids.append(String(status_id))
	return ids


func heal(amount: float) -> void:
	if _is_dead or amount <= 0.0:
		return
	current_health = minf(current_health + amount, max_health)
	healed.emit(amount)
	health_changed.emit(current_health, max_health)


func get_current_health() -> float:
	return current_health


func get_max_health() -> float:
	return max_health


## Change max HP at runtime (buffs, passives). Clamps current HP and emits
## health_changed so bars update.
func set_max_health(new_max: float) -> void:
	max_health = maxf(new_max, 1.0)
	current_health = minf(current_health, max_health)
	health_changed.emit(current_health, max_health)


## Effective armor now: base through the `armor` stat modifiers, never below 0.
func get_armor() -> float:
	var value: float = base_armor
	if stat_modifiers != null:
		value = stat_modifiers.apply(ArmorConfig.ARMOR_STAT, base_armor)
	return maxf(value, 0.0)


## Fraction of non-elemental damage armor removes right now (against an attacker with no penetration).
func get_armor_reduction() -> float:
	return CombatMath.armor_reduction(get_armor(), ArmorConfig.k(), ArmorConfig.reduction_cap())


## The attacker's flat armor penetration, from its `stat_modifiers` stack (anything without one has 0).
static func _attacker_penetration(source: Node) -> float:
	if source == null or not is_instance_valid(source):
		return 0.0
	var mods: Variant = source.get(&"stat_modifiers")
	if mods is StatModifiers:
		return maxf((mods as StatModifiers).apply(ArmorConfig.PENETRATION_STAT, 0.0), 0.0)
	return 0.0


func get_resistance(element: String) -> float:
	return clampf(resistances.get(element, 0.0), 0.0, resistance_cap)


func is_dead() -> bool:
	return _is_dead
