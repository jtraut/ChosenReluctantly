class_name StatusDatabase
extends RefCounted
## data/statuses.json: status effect definitions (Burn, and later Chill,
## Soaked, ...). Validated once on first use: every problem is push_error'd and
## an invalid entry is treated as missing (get_status returns {}), so a typo
## cannot silently turn into a zero-damage or invisible status.

## damage_over_time: Burn, Bleed. heal_over_time: Regeneration. lifesteal: while active, the
## owner heals a fraction of the damage it deals (see StatusEffectManager.on_damage_dealt).
## counter (BD3b): deals nothing and does nothing by itself; its stack count is read by `scale` and `self_stacks_at_least` (Charge).
## damage_taken_up (SC3a, the mark): the holder takes `bonus` more damage from the player's direct hits (Health); bonuses of different statuses add; never stacks.
const EFFECT_TYPES: Array[String] = ["damage_over_time", "heal_over_time", "lifesteal", "stun", "counter", "damage_taken_up"]
## The effect types whose reapply adds a stack (up to `stacking.max_stacks`).
const STACKABLE_TYPES: Array[String] = ["damage_over_time", "counter"]
## Sanity limit on `stacking.decay_after` (seconds).
const MAX_DECAY_AFTER := 3600.0
## Enemy ranks a stun rule must cover (see EnemyConfig.RANKS, which owns the list).
const RANKS: Array[String] = ["normal", "elite", "boss"]
## Allowed "visual.kind" values (see StatusEffectManager._ensure_flame).
## flame: Burn (a pulsing flame on the head, coloured by the damage type). stars: Stun (orbiting dots at head height).
## drips: Bleed (a hanging drop at the chest, and a falling drop on every damage tick). ring: Regeneration (a pulsing ring at
## the feet, and a rising mote on every heal tick). orbs: Leech (a few dots orbiting at hip height; `height` sets how high).
const VISUAL_KINDS: Array[String] = ["flame", "stars", "drips", "ring", "orbs"]
## Kinds that circle their owner, so they share STARS_RULES.
const ORBITING_KINDS: Array[String] = ["stars", "orbs"]
const MAX_VISUAL_SIZE := 5.0
## Sanity limit on a status's data `stacking.max_stacks`.
const MAX_STACKS := 99
## "stars" visual: how many, how wide they circle, how fast. field -> [min, max, min_inclusive].
const STARS_RULES: Dictionary = {
	"count": [1.0, 8.0, true],
	"orbit_radius": [0.0, 3.0, false],
	"orbit_hz": [0.0, 10.0, false],
}

## SC3e: the optional display block "mark_cue" (read by StatusMarkCue only, never by combat).
const MARK_SHAPES: Array[String] = ["reticle", "note"]
const MARK_SIDES: Array[String] = ["left", "right"]
## SC3g: the optional "priority" (which mark colours the outline) is a whole number up to this.
const MARK_PRIORITY_MAX := 100

## Per effect_type required numbers. field -> [min, max, min_inclusive].
const NUMBER_RULES_BY_TYPE: Dictionary = {
	"damage_over_time": {
		"damage_per_tick": [0.0, 100000.0, true],
		"tick_interval": [0.0, 3600.0, false],
	},
	"heal_over_time": {
		"heal_per_tick": [0.0, 100000.0, false],
		"tick_interval": [0.0, 3600.0, false],
	},
	"lifesteal": {
		"fraction": [0.0, 1.0, false],
		"max_heal_per_hit": [0.0, 100000.0, false],
	},
	"stun": {
		"base_duration": [0.0, 60.0, false],
	},
	"counter": {},
	"damage_taken_up": {
		"bonus": [0.0, 1.0, false],
	},
}
## Diminishing-returns block of a stun: field -> [min, max, min_inclusive].
const DR_RULES: Dictionary = {
	"window": [0.0, 3600.0, false],
	"multiplier": [0.0, 1.0, false],
	"immune_after": [1.0, 100.0, true],
}

static var _table := JsonDataTable.new("res://data/statuses.json")
static var _bad_ids: Dictionary = {}
static var _validated: bool = false


static func get_status(status_id: String) -> Dictionary:
	_ensure_validated()
	if _bad_ids.has(status_id):
		return {}
	return _table.get_entry(status_id)


static func known_ids() -> Array:
	_ensure_validated()
	var ids: Array = []
	for id: Variant in _table.ids():
		if not _bad_ids.has(id):
			ids.append(id)
	return ids


static func has_status(status_id: String) -> bool:
	_ensure_validated()
	return _table.has(status_id) and not _bad_ids.has(status_id)


## Returns human-readable problems; empty means valid.
static func validate_entry(entry: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var effect_type: Variant = entry.get("effect_type")
	var type_ok: bool = typeof(effect_type) == TYPE_STRING and EFFECT_TYPES.has(String(effect_type))
	if not type_ok:
		errors.append("'effect_type' must be one of %s" % str(EFFECT_TYPES))
	var required_strings: Array[String] = ["display_name"]
	if not type_ok or String(effect_type) == "damage_over_time":
		required_strings.append("damage_type")
	for key: String in required_strings:
		if typeof(entry.get(key)) != TYPE_STRING or String(entry[key]).strip_edges().is_empty():
			errors.append("'%s' must be a non-empty string" % key)
	var rules: Dictionary = NUMBER_RULES_BY_TYPE[String(effect_type)] if type_ok else NUMBER_RULES_BY_TYPE["damage_over_time"]
	errors.append_array(_check_numbers(entry, rules, ""))
	if entry.has("bonus") and not (type_ok and String(effect_type) == "damage_taken_up"):
		errors.append("'bonus' is only read by damage_taken_up statuses")
	if type_ok and String(effect_type) == "stun":
		errors.append_array(_validate_stun(entry))
	if entry.has("visual"):
		errors.append_array(_validate_visual(entry["visual"]))
	if entry.has("mark_cue"):
		errors.append_array(_validate_mark_cue(entry["mark_cue"]))
	if entry.has("stacking"):
		errors.append_array(_validate_stacking(entry["stacking"], type_ok and STACKABLE_TYPES.has(String(effect_type))))
	return errors


## BD3a: the optional `stacking` block, {max_stacks: whole number 1..MAX_STACKS, hard_cap, decay_after: seconds > 0}. Only
## damage_over_time and counter statuses stack. BD3b: `decay_after` drops all stacks that many seconds after the last gain.
static func _validate_stacking(stacking: Variant, stackable: bool) -> Array[String]:
	var errors: Array[String] = []
	if typeof(stacking) != TYPE_DICTIONARY:
		errors.append("'stacking' must be an object")
		return errors
	if not stackable:
		errors.append("'stacking' is only supported by %s statuses" % str(STACKABLE_TYPES))
	var block: Dictionary = stacking
	for key: Variant in block.keys():
		if not ["max_stacks", "hard_cap", "decay_after"].has(String(key)):
			errors.append("'stacking.%s' is not a known key (max_stacks, hard_cap, decay_after)" % str(key))
	if block.has("decay_after") and not EffectTemplates.number_in(block["decay_after"], 0.0, MAX_DECAY_AFTER, false):
		errors.append("'stacking.decay_after' must be a number above 0 and at most %s" % str(MAX_DECAY_AFTER))
	# MAP3b: `hard_cap` clamps the stat-raised cap and may stand alone (the base cap then stays 1).
	for field: String in ["max_stacks", "hard_cap"]:
		if field == "max_stacks" and not block.has(field) and block.has("hard_cap"):
			continue
		if field == "hard_cap" and not block.has(field):
			continue
		var value: Variant = block.get(field)
		if (typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT) or float(value) != floorf(float(value)) or float(value) < 1.0 or float(value) > float(MAX_STACKS):
			errors.append("'stacking.%s' must be a whole number from 1 to %d" % [field, MAX_STACKS])
	return errors


static func _validate_mark_cue(cue: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(cue) != TYPE_DICTIONARY:
		errors.append("'mark_cue' must be an object")
		return errors
	var block: Dictionary = cue
	# Type first: String() on a number, list or null raises and would abort the whole check.
	if typeof(block.get("shape")) != TYPE_STRING or not MARK_SHAPES.has(String(block["shape"])):
		errors.append("'mark_cue.shape' must be one of %s" % str(MARK_SHAPES))
	if typeof(block.get("side")) != TYPE_STRING or not MARK_SIDES.has(String(block["side"])):
		errors.append("'mark_cue.side' must be one of %s" % str(MARK_SIDES))
	for key: String in ["color", "outline_color"]:
		if typeof(block.get(key)) != TYPE_STRING or not Color.html_is_valid(String(block[key])):
			errors.append("'mark_cue.%s' must be a hex color" % key)
	# SC3g, both optional: "scale" shrinks a weaker mark's icon and outline; "priority" says which mark colours the outline when both are on.
	if block.has("scale") and not EffectTemplates.number_in(block["scale"], 0.0, 1.0, false):
		errors.append("'mark_cue.scale' must be a number above 0 and at most 1")
	if block.has("priority") and (not EffectTemplates.number_in(block["priority"], 0.0, float(MARK_PRIORITY_MAX), true) or float(block["priority"]) != floorf(float(block["priority"]))):
		errors.append("'mark_cue.priority' must be a whole number from 0 to %d" % MARK_PRIORITY_MAX)
	return errors


static func _check_numbers(block: Dictionary, rules: Dictionary, prefix: String) -> Array[String]:
	var errors: Array[String] = []
	for key: String in rules.keys():
		var value: Variant = block.get(key)
		if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
			errors.append("'%s%s' must be a number" % [prefix, key])
			continue
		var rule: Array = rules[key]
		var number: float = float(value)
		if is_nan(number) or is_inf(number):
			errors.append("'%s%s' must be finite" % [prefix, key])
		elif number > float(rule[1]) or number < float(rule[0]) or (number == float(rule[0]) and not bool(rule[2])):
			errors.append("'%s%s' out of range (%s)" % [prefix, key, str(number)])
	return errors


## Stun: diminishing returns (a repeat within `window` seconds multiplies the
## duration by `multiplier`; after `immune_after` stuns in the window, immune) and
## a duration multiplier per enemy rank (0 = immune). Every rank must be listed.
static func _validate_stun(entry: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var dr: Variant = entry.get("diminishing_returns")
	if typeof(dr) != TYPE_DICTIONARY:
		errors.append("'diminishing_returns' must be an object")
	else:
		errors.append_array(_check_numbers(dr, DR_RULES, "diminishing_returns."))
	var ranks: Variant = entry.get("rank_multipliers")
	if typeof(ranks) != TYPE_DICTIONARY:
		errors.append("'rank_multipliers' must be an object")
	else:
		for rank: String in RANKS:
			var value: Variant = (ranks as Dictionary).get(rank)
			if (typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT) or is_nan(float(value)) or float(value) < 0.0 or float(value) > 1.0:
				errors.append("'rank_multipliers.%s' must be a number 0..1 (0 = immune)" % rank)
		for rank: String in (ranks as Dictionary).keys():
			if not RANKS.has(rank):
				errors.append("'rank_multipliers.%s' is not a known rank %s" % [rank, str(RANKS)])
	return errors


static func _validate_visual(visual: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(visual) != TYPE_DICTIONARY:
		errors.append("'visual' must be an object")
		return errors
	var block: Dictionary = visual
	if typeof(block.get("kind")) != TYPE_STRING or not VISUAL_KINDS.has(String(block["kind"])):
		errors.append("'visual.kind' must be one of %s" % str(VISUAL_KINDS))
	var size: Variant = block.get("size")
	if typeof(size) != TYPE_FLOAT and typeof(size) != TYPE_INT:
		errors.append("'visual.size' must be a number")
	elif is_nan(float(size)) or float(size) <= 0.0 or float(size) > MAX_VISUAL_SIZE:
		errors.append("'visual.size' must be > 0 and <= %s" % str(MAX_VISUAL_SIZE))
	# Optional color override (the flame currently takes its color from the element).
	if block.has("color") and not (typeof(block["color"]) == TYPE_STRING and Color.html_is_valid(String(block["color"]))):
		errors.append("'visual.color' must be a hex color like #ff7a1a")
	if typeof(block.get("kind")) == TYPE_STRING and ORBITING_KINDS.has(String(block["kind"])):
		errors.append_array(_check_numbers(block, STARS_RULES, "visual."))
	for optional_key: String in ["height", "offset"]:
		if block.has(optional_key):
			errors.append_array(_check_numbers(block, {optional_key: [0.0, 5.0, true]}, "visual."))
	# Optional body tint while the status is active (desaturates toward tint_color).
	if block.has("tint_color") != block.has("tint_amount"):
		errors.append("'visual.tint_color' and 'visual.tint_amount' go together")
	elif block.has("tint_color"):
		if not (typeof(block["tint_color"]) == TYPE_STRING and Color.html_is_valid(String(block["tint_color"]))):
			errors.append("'visual.tint_color' must be a hex color")
		errors.append_array(_check_numbers(block, {"tint_amount": [0.0, 1.0, true]}, "visual."))
	return errors


## Body tint of a status as {color: Color, amount: float}, or {} when it has none.
static func body_tint(status_id: String) -> Dictionary:
	var visual: Variant = get_status(status_id).get("visual")
	if typeof(visual) != TYPE_DICTIONARY or not (visual as Dictionary).has("tint_color"):
		return {}
	return {"color": Color.html(String(visual["tint_color"])), "amount": float(visual["tint_amount"])}


## Validates a whole statuses table (id -> entry).
static func validate_table(table: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for status_id: String in table.keys():
		if typeof(table[status_id]) != TYPE_DICTIONARY:
			errors.append("%s: entry must be an object" % status_id)
			continue
		for problem: String in validate_entry(table[status_id]):
			errors.append("%s: %s" % [status_id, problem])
	return errors


static func _ensure_validated() -> void:
	if _validated:
		return
	_validated = true
	var table: Dictionary = {}
	for status_id: String in _table.ids():
		table[status_id] = _table.get_raw(status_id)
	for problem: String in validate_table(table):
		push_error("StatusDatabase: " + problem)
	for status_id: String in table.keys():
		if typeof(table[status_id]) != TYPE_DICTIONARY or not validate_entry(table[status_id]).is_empty():
			_bad_ids[status_id] = true
