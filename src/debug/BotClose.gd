class_name BotClose
extends RefCounted
## SC2e3: how the close-stance bot plays a ward-and-crowd build on purpose, as pure functions (testable without a scene).
## Everything reads card data: the ward is a held buff card whose effect carries `triggers`, a crowd card is a card with an `enemies_within` condition, and the
## dash-in is a Movement card with a dash effect that moves toward the aim. No card or subclass id appears here. The sim runs all of it behind `_tight_close()` only.

## Cast the ward when the nearest enemy is within this many metres ...
const WARD_CAST_RANGE := 4.0
## ... or when at least WARD_PACK_COUNT enemies are within WARD_PACK_RADIUS (the bot is closing on a pack).
const WARD_PACK_COUNT := 3
const WARD_PACK_RADIUS := 8.0
## A dash-in needs at least this many seconds of ward left (the press and the dash take a moment).
const DASH_MIN_WARD_LEFT := 1.0
## A crowd card whose condition is not live fires anyway after waiting this long (sim seconds) with an enemy within CROWD_ENGAGE_RANGE.
const CROWD_WAIT_MAX_S := 1.5
const CROWD_ENGAGE_RANGE := 4.0
## Used when the ward's dash_ended trigger names no radius (the nova's reach, metres).
const DEFAULT_NOVA_RADIUS := 2.5
## Seconds a slot is left alone after the bot presses it (before the human filter's own lag).
const PRESS_GAP := 0.1


## True for a buff card whose effect carries `triggers` (the ward).
static func is_ward(card: Dictionary) -> bool:
	for effect: Variant in _effects(card):
		var e: Dictionary = effect
		if String(e.get("template", "")) == "buff" and (e.get("params", {}) as Dictionary).has("triggers"):
			return true
	return false


## True for a non-buff card with an effect gated by an `enemies_within` condition (a crowd bonus).
static func is_crowd_card(card: Dictionary) -> bool:
	if is_ward(card):
		return false
	for effect: Variant in _effects(card):
		var cond: Variant = (effect as Dictionary).get("condition")
		if typeof(cond) == TYPE_DICTIONARY and String((cond as Dictionary).get("type", "")) == "enemies_within":
			return true
	return false


## The dash params of a Movement card that moves toward the aim ({} for a card with no dash, or one that dashes away from the aim).
static func dash_in_params(card: Dictionary) -> Dictionary:
	if String(card.get("slot_type", "")) != "movement":
		return {}
	for effect: Variant in _effects(card):
		var e: Dictionary = effect
		if String(e.get("template", "")) == "dash":
			var params: Dictionary = e.get("params", {})
			if String(params.get("direction_mode", "toward_aim")) != "away_from_aim":
				return params
	return {}


## True when an `enemies_within` condition on the card is met around `caster` right now, by the game's own check (EnemyProximity). SlotSynergy.condition_live also reads this
## condition type since SC2f (the slot glow), but the bot asks the real check itself so it does not depend on the HUD path.
static func crowd_live(card: Dictionary, caster: Node3D) -> bool:
	for effect: Variant in _effects(card):
		var cond: Variant = (effect as Dictionary).get("condition")
		if typeof(cond) == TYPE_DICTIONARY and String((cond as Dictionary).get("type", "")) == "enemies_within" and EnemyProximity.condition_met(cond as Dictionary, caster):
			return true
	return false


## The radius of the ward's dash_ended nova condition (DEFAULT_NOVA_RADIUS when the card has none).
static func nova_radius(card: Dictionary) -> float:
	for effect: Variant in _effects(card):
		var triggers: Variant = ((effect as Dictionary).get("params", {}) as Dictionary).get("triggers", [])
		if typeof(triggers) != TYPE_ARRAY:
			continue
		for trigger: Variant in (triggers as Array):
			var t: Dictionary = trigger
			if String(t.get("event", "")) == "dash_ended" and typeof(t.get("condition")) == TYPE_DICTIONARY:
				return float((t["condition"] as Dictionary).get("radius", DEFAULT_NOVA_RADIUS))
	return DEFAULT_NOVA_RADIUS


## The slot type whose mini-deck owns a ward card ("" when none). `slots` is {slot type: CardSlot}.
static func ward_slot_type(slots: Dictionary) -> String:
	for slot_type: Variant in slots.keys():
		var slot: CardSlot = slots[slot_type]
		if slot == null:
			continue
		for card_id: String in slot.owned_card_ids:
			if is_ward(CardDatabase.get_card(card_id)):
				return String(slot_type)
	return ""


## The ward card id owned in `slots` ("" when none).
static func ward_card_id(slots: Dictionary) -> String:
	for slot_type: Variant in slots.keys():
		var slot: CardSlot = slots[slot_type]
		if slot == null:
			continue
		for card_id: String in slot.owned_card_ids:
			if is_ward(CardDatabase.get_card(card_id)):
				return card_id
	return ""


## Cast the ward now? Nearest enemy within WARD_CAST_RANGE, or `pack_count` (enemies within WARD_PACK_RADIUS) at least WARD_PACK_COUNT. Never when nothing is near.
static func should_cast_ward(nearest_distance: float, pack_count: int) -> bool:
	return nearest_distance <= WARD_CAST_RANGE or pack_count >= WARD_PACK_COUNT


## Fire a crowd card now? Live: yes. Not live: only after waiting CROWD_WAIT_MAX_S.
static func crowd_should_fire(live: bool, waited: float) -> bool:
	return live or waited >= CROWD_WAIT_MAX_S


## Where a dash of `distance` from `from` should aim to land with the most enemies within `radius` (and at least one). Only enemies within `distance + radius` are candidates.
## Returns {"ok": bool, "aim": Vector3, "count": int}; the aim is that enemy's position, the landing is `from` + direction * `distance`.
static func dash_in_target(from: Vector3, enemy_positions: Array[Vector3], distance: float, radius: float) -> Dictionary:
	var best: Dictionary = {"ok": false, "aim": Vector3.ZERO, "count": 0}
	var best_d: float = INF
	for candidate: Vector3 in enemy_positions:
		var flat: Vector3 = candidate - from
		flat.y = 0.0
		var d: float = flat.length()
		if d < 0.01 or d > distance + radius:
			continue
		var landing: Vector3 = from + flat.normalized() * distance
		var count: int = 0
		for other: Vector3 in enemy_positions:
			var off: Vector3 = other - landing
			off.y = 0.0
			if off.length() <= radius:
				count += 1
		if count < 1:
			continue
		if count > int(best["count"]) or (count == int(best["count"]) and d < best_d):
			best = {"ok": true, "aim": candidate, "count": count}
			best_d = d
	return best


static func _effects(card: Dictionary) -> Array:
	var effects: Variant = card.get("effects", [])
	return (effects as Array) if typeof(effects) == TYPE_ARRAY else []
