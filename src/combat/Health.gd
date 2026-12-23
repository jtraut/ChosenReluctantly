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
## STAT1a: a direct hit was evaded (nothing was dealt). Fired by the target's own roll, so feel code can show the word.
signal evaded()
## STAT1b: the energy shield's points changed (a hit took some, or it recharged). Only fires on a body with a shield; the HUD bar (STAT2) listens.
signal energy_shield_changed(current: float, maximum: float)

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
## SC2b2: the `damage_taken_mult` stat (base 1.0; a multiplicative -0.25 modifier = 25% less damage). Applied to the final amount, after armor or resistance. STAT1a: floored at -40% by StatCaps.
const DAMAGE_TAKEN_STAT := "damage_taken_mult"
## STAT1a: the stats of the crit and evade rolls (data/stats.json holds their base and caps; StatCaps applies them).
const CRIT_CHANCE_STAT := "crit_chance"
const CRIT_MULT_STAT := "crit_mult"
const EVADE_STAT := "evade_chance"
const ENERGY_SHIELD_STAT := "energy_shield"
const ENERGY_SHIELD_DELAY_STAT := "energy_shield_delay"
const ENERGY_SHIELD_REGEN_STAT := "energy_shield_regen"
const RESIST_STAT_PREFIX := "resist."
var stat_modifiers: StatModifiers = null
## STAT1b: true for the player's own body (Player sets it). The player's armour cap is data/armor.json `player_armor_reduction_cap` (75%) and
## its resistances come from the `resist.<element>` stats through StatCaps; every other body keeps the 50% cap and its own `resistances` table.
var is_player_body: bool = false
var _shield := EnergyShield.new()
## Whether the last take_damage call was evaded (reset at the top of every call). Callers that compute "did it hit" read it right after
## receive_damage, so an evaded hit counts as a miss for shake, hit-stop and attack_landed.
var last_evaded: bool = false
## ES points the last damage event took (valid in `damaged` handlers like last_kind). The event's amount is the total, HP and ES together.
var last_es_absorbed: float = 0.0
## STAT1a: the target's own evade roll (the Player sets it; its own stream, salted apart from every other, never drawn at 0%). Null = cannot evade.
var evade_rng: RandomNumberGenerator = null
## STAT1a: whether the last damage event was a crit (valid in `damaged` handlers like last_kind).
var last_crit: bool = false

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
func take_damage(amount: float, damage_type: String = "physical", knockback: Vector3 = Vector3.ZERO, source: Node = null, kind: StringName = KIND_HIT, origin: String = "", melee: bool = false, takes_mark: bool = true) -> void:
	last_evaded = false
	if _is_dead or damage_immune or amount <= 0.0:
		return
	# The order a hit goes through (docs/STATS.md section 4): 1 evade (direct hits only) -> 2 armour, or the matching resistance for an
	# elemental hit -> 3 damage_taken_mult -> 4 energy shield -> 5 HP. Crit and damage bonuses come before step 2, on the attacker's side.
	if _roll_evade(kind, origin):
		last_evaded = true
		evaded.emit()
		return
	amount = _card_bonus_vs_statuses(amount, source, origin)
	amount = _source_damage_mult(amount, source)
	if takes_mark:
		amount = _marked_bonus(amount, kind, origin)
	var crit: bool = false
	var crit_roll: Dictionary = _roll_crit(amount, source, kind, origin)
	if not crit_roll.is_empty():
		amount = float(crit_roll["amount"])
		crit = bool(crit_roll["crit"])
	var channel: StringName = CHANNEL_NONE
	var final_amount: float = amount
	if ArmorConfig.is_non_elemental(damage_type):
		var reduction: float = CombatMath.armor_reduction(get_armor() - _attacker_penetration(source), ArmorConfig.k(), armor_cap())
		final_amount = amount * (1.0 - reduction)
		if reduction > 0.0:
			channel = CHANNEL_ARMOR
	else:
		final_amount = CombatMath.apply_resistance(amount, damage_type, get_resistance(damage_type), 1.0)
		if final_amount < amount:
			channel = CHANNEL_RESISTANCE
	if stat_modifiers != null and stat_modifiers.has_modifier(DAMAGE_TAKEN_STAT):
		final_amount *= StatCaps.final(DAMAGE_TAKEN_STAT, stat_modifiers, 1.0)
	if final_amount <= 0.0:
		return
	var es_absorbed: float = _absorb_with_shield(final_amount)
	var hp_amount: float = final_amount - es_absorbed
	var lowest: float = minf(hp_floor, current_health)
	var removed: float = minf(hp_amount, current_health - lowest)
	current_health = maxf(current_health - hp_amount, lowest)
	if removed <= 0.0 and es_absorbed <= 0.0:
		return  # held at the floor: nothing was taken
	last_es_absorbed = es_absorbed
	last_kind = kind
	last_crit = crit
	last_channel = channel
	last_raw_amount = amount
	last_source_id = source.get_instance_id() if source != null and is_instance_valid(source) else 0
	last_origin = origin
	last_melee = melee
	last_reduction = 1.0 - final_amount / amount
	damaged.emit(final_amount, damage_type, knockback)
	if removed <= 0.0:
		return  # the shield took all of it: knockback, flash and the damaged relay fired, no HP moved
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


## STAT1a: the evade roll. Direct hits only (kind "hit" or "echo", not a status tick or a standing hazard, which arrive as "dot"). Draws nothing
## when the final chance is 0, so a run with no evade leaves every stream where it was. True = the hit is evaded.
## STAT1b: the energy shield's maximum, from the `energy_shield` stat (0 without it, so a body with no shield never touches its state).
func energy_shield_max() -> float:
	if stat_modifiers == null or not stat_modifiers.has_modifier(ENERGY_SHIELD_STAT):
		return 0.0
	return StatCaps.final(ENERGY_SHIELD_STAT, stat_modifiers, 0.0)


## The shield's points now (0 without one). A new shield reads full.
func energy_shield_current() -> float:
	return _shield.current(energy_shield_max())


## Back to full, no delay (a new room; the Player is rebuilt per room, so this is for callers that keep one).
func refill_energy_shield() -> void:
	var maximum: float = energy_shield_max()
	_shield.refill(maximum)
	if maximum > 0.0:
		energy_shield_changed.emit(_shield.current(maximum), maximum)


## Advances the recharge. The Player calls it every physics tick; it returns at once without a shield (no timer, no signal).
func tick_energy_shield(delta: float) -> void:
	var maximum: float = energy_shield_max()
	if maximum <= 0.0:
		return
	var regen: float = StatCaps.final(ENERGY_SHIELD_REGEN_STAT, stat_modifiers, float(StatCaps.entry(ENERGY_SHIELD_REGEN_STAT)["base"]))
	if _shield.tick(delta, maximum, regen):
		energy_shield_changed.emit(_shield.current(maximum), maximum)


func _absorb_with_shield(amount: float) -> float:
	var maximum: float = energy_shield_max()
	if maximum <= 0.0:
		return 0.0
	var delay: float = StatCaps.final(ENERGY_SHIELD_DELAY_STAT, stat_modifiers, float(StatCaps.entry(ENERGY_SHIELD_DELAY_STAT)["base"]))
	var taken: float = _shield.absorb(amount, maximum, delay)
	energy_shield_changed.emit(_shield.current(maximum), maximum)
	return taken


## The armour reduction cap for this body: the player's (75%) or everyone else's (50%), both data (data/armor.json).
func armor_cap() -> float:
	return ArmorConfig.reduction_cap_for(is_player_body)


func _roll_evade(kind: StringName, origin: String) -> bool:
	if evade_rng == null or stat_modifiers == null or kind == KIND_DOT or origin.begins_with("status:"):
		return false
	if not stat_modifiers.has_modifier(EVADE_STAT):
		return false
	var chance: float = StatCaps.final(EVADE_STAT, stat_modifiers, 0.0)
	return chance > 0.0 and evade_rng.randf() < chance


## The crit stat a hit of this origin rolls on: a card's hit rolls `crit_chance`; the light and heavy attacks only their own stat (so a generic
## crit source cannot feed the no-card path); anything else (status ticks, relic damage, enemies) never crits.
static func crit_stat_for(origin: String) -> String:
	if origin.begins_with("card:"):
		return CRIT_CHANCE_STAT
	if origin == "light" or origin == "heavy":
		return CRIT_CHANCE_STAT + "." + origin
	return ""


## STAT1a: the crit roll, once per direct hit, after the damage rules and before armor or resistance. Returns {} when the hit cannot crit
## (no source, no crit stack, or a status tick); the source's own `crit_rng` draws only when the final chance is above 0.
func _roll_crit(amount: float, source: Node, kind: StringName, origin: String) -> Dictionary:
	if kind == KIND_DOT or source == null or not is_instance_valid(source):
		return {}
	var stat: String = crit_stat_for(origin)
	if stat.is_empty():
		return {}
	var mods: Variant = source.get(&"stat_modifiers")
	var rng: Variant = source.get(&"crit_rng")
	if not (mods is StatModifiers) or not (rng is RandomNumberGenerator) or not (mods as StatModifiers).has_modifier(stat):
		return {}
	var chance: float = StatCaps.final(stat, mods as StatModifiers, 0.0)
	if chance <= 0.0 or (rng as RandomNumberGenerator).randf() >= chance:
		return {}
	var multiplier: float = StatCaps.final(CRIT_MULT_STAT, mods as StatModifiers, float(StatCaps.entry(CRIT_MULT_STAT)["base"]))
	return {"amount": amount * multiplier, "crit": true}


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


## SC3a: the holder's damage_taken_up statuses (the mark) raise the player's direct hits: cards, light and heavy attacks and relic hits, by
## origin. Status ticks and zone ticks arrive as "dot" and are not raised. Before the crit roll, so the two multiply. Draws nothing.
## A status detonation is a "hit" with a card or relic origin but is not raised either: it passes `takes_mark` = false to take_damage.
func _marked_bonus(amount: float, kind: StringName, origin: String) -> float:
	if kind == KIND_DOT or not _is_player_hit(origin):
		return amount
	var manager := _status_manager()
	if manager == null:
		return amount
	var bonus: float = manager.damage_taken_bonus()
	return amount * (1.0 + bonus) if bonus > 0.0 else amount


static func _is_player_hit(origin: String) -> bool:
	return origin.begins_with("card:") or origin.begins_with("relic:") or origin == "light" or origin == "heavy"


## The owner's StatusEffectManager (a sibling), or null.
func _status_manager() -> StatusEffectManager:
	return get_parent().get_node_or_null("StatusEffectManager") as StatusEffectManager if get_parent() != null else null


## The ids of the statuses the owner holds right now (read from a sibling StatusEffectManager), for the enemy_killed event.
func _held_status_ids() -> Array[String]:
	var ids: Array[String] = []
	var manager := _status_manager()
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
	return CombatMath.armor_reduction(get_armor(), ArmorConfig.k(), armor_cap())


## The attacker's flat armor penetration, from its `stat_modifiers` stack (anything without one has 0).
static func _attacker_penetration(source: Node) -> float:
	if source == null or not is_instance_valid(source):
		return 0.0
	var mods: Variant = source.get(&"stat_modifiers")
	if mods is StatModifiers:
		return maxf((mods as StatModifiers).apply(ArmorConfig.PENETRATION_STAT, 0.0), 0.0)
	return 0.0


## The resistance an elemental hit of this type meets now. The player reads its `resist.<type>` stat through StatCaps (the one cap reader,
## 75% each); every other body reads its own table, capped by `resistance_cap`.
func get_resistance(element: String) -> float:
	if is_player_body:
		if stat_modifiers == null:
			return 0.0
		return clampf(StatCaps.final(RESIST_STAT_PREFIX + element, stat_modifiers, 0.0), 0.0, 1.0)
	return clampf(resistances.get(element, 0.0), 0.0, resistance_cap)


func is_dead() -> bool:
	return _is_dead
