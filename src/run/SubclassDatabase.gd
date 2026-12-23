class_name SubclassDatabase
extends RefCounted
## SC1a: the subclass loader. Reads every *.json in data/subclasses (one subclass per file, the id equals the file name; BUILD_DEPTH 15.1), validates each and push_error()s and skips
## anything invalid, like TreeDatabase does for trees. A missing or empty data/subclasses is fine and means "no subclasses", so nothing here runs in a run
## that holds none. A subclass file: {id, display_name, side: "class"|"element", parent, concept, passive: {rule_text, modifiers, triggers}, pool}. `parent` is a pool id of the
## side's kind (class or element) and `pool` a pool of "kind": "subclass" whose own `parent` is that same pool.
## Tests load a fixture directory with `load_all(dir, pools)` (pools = {pool_id: definition}; {} = the shipped pools.json) and call `reset()` afterwards.

const DEFAULT_DIR := "res://data/subclasses"
const SIDES: Array[String] = ["class", "element"]
const KEYS: Array[String] = ["id", "display_name", "side", "parent", "concept", "passive", "pool", "relic_weights", "bot_stance", "steal"]
## SC3c: `steal` (optional) is {"pools": [pool ids], "slots": n}: the last n card slots of a normal card reward draw from those pools instead of the run's own (BUILD_DEPTH 15.8; RewardOffer.steal_into, SubclassStart.steal_of).
const STEAL_KEYS: Array[String] = ["pools", "slots"]
## SC2b1: `relic_weights` (optional) is {relic id: factor}: the held subclass multiplies those relics' offer weight (Battlemage x2 on Hands-On Approach). Ids must be shipped relics; 0 < factor <= MAX_RELIC_WEIGHT.
const MAX_RELIC_WEIGHT := 100.0
## SC2c: `bot_stance` (optional) tells the wave sim's bot how to fight while the subclass is held: "close" (walk in, BotStance) or "kite". Only the sim reads it; no player-facing effect.
const BOT_STANCES: Array[String] = ["close", "kite"]
const PASSIVE_KEYS: Array[String] = ["rule_text", "modifiers", "triggers"]
## The pool kind a subclass pool must have (data/pools.json).
const POOL_KIND := "subclass"

static var _subclasses: Dictionary = {}
static var _loaded_dir: String = ""
static var _problems: Array[String] = []


## Loads `dir_path` (replacing what was loaded) and returns the problems found; each is also push_error'd.
static func load_all(dir_path: String = DEFAULT_DIR, pools: Dictionary = {}) -> Array[String]:
	_subclasses.clear()
	_problems = []
	_loaded_dir = dir_path
	if not DirAccess.dir_exists_absolute(dir_path):
		return _problems
	var dir := DirAccess.open(dir_path)
	if dir == null:
		_report("could not open directory '%s'" % dir_path)
		return _problems
	var files: Array[String] = []
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			files.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	files.sort()
	var table: Dictionary = pools if not pools.is_empty() else shipped_pools()
	for name: String in files:
		_load_file(dir_path.path_join(name), table)
	return _problems


static func reset() -> void:
	_subclasses.clear()
	_problems = []
	_loaded_dir = ""


static func problems() -> Array[String]:
	_ensure_loaded()
	return _problems


static func has_subclass(subclass_id: String) -> bool:
	_ensure_loaded()
	return _subclasses.has(subclass_id)


static func get_subclass(subclass_id: String) -> Dictionary:
	_ensure_loaded()
	return _subclasses.get(subclass_id, {})


static func all_subclasses() -> Dictionary:
	_ensure_loaded()
	return _subclasses.duplicate()


static func ids() -> Array[String]:
	_ensure_loaded()
	var result: Array[String] = []
	for id: Variant in _subclasses.keys():
		result.append(String(id))
	result.sort()
	return result


## The pool of a subclass ("" when unknown).
static func pool_of(subclass_id: String) -> String:
	return String(get_subclass(subclass_id).get("pool", ""))


## The side ("class" or "element") of a subclass ("" when unknown).
static func side_of(subclass_id: String) -> String:
	return String(get_subclass(subclass_id).get("side", ""))


## The offer-weight factors of the held subclasses ({side: id} as RunState.subclasses): relic id -> product of the factors every held subclass names. {} when none do.
static func relic_weight_mults(held: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for held_id: Variant in held.values():
		var block: Variant = get_subclass(String(held_id)).get("relic_weights", {})
		if typeof(block) != TYPE_DICTIONARY:
			continue
		for relic_id: Variant in (block as Dictionary).keys():
			result[String(relic_id)] = float(result.get(String(relic_id), 1.0)) * float((block as Dictionary)[relic_id])
	return result


## SC2c: true when a held subclass's data asks the bot for the close stance ({side: id} as RunState.subclasses). The sim's `_subclass_asks_close()` hook.
static func asks_close(held: Dictionary) -> bool:
	for held_id: Variant in held.values():
		if String(get_subclass(String(held_id)).get("bot_stance", "")) == "close":
			return true
	return false


static func shipped_pools() -> Dictionary:
	var table: Dictionary = {}
	for pool_id: Variant in PoolDatabase.known_ids():
		table[String(pool_id)] = PoolDatabase.get_definition(String(pool_id))
	return table


## The relic-format dictionary a subclass passive runs as (for a RelicManager catalog and RelicSchema). Its id is "subclass_<id>".
static func passive_relic(subclass: Dictionary) -> Dictionary:
	var passive: Dictionary = subclass.get("passive", {})
	return {
		"id": relic_id(String(subclass.get("id", ""))), "name": String(subclass.get("display_name", "")), "pool": "neutral", "rarity": "tier1", "sources": ["starter"], "keywords": [],
		"modifiers": passive.get("modifiers", []), "triggers": passive.get("triggers", []), "rule_text": String(passive.get("rule_text", "")), "flavor_text": "",
	}


static func relic_id(subclass_id: String) -> String:
	return "subclass_" + subclass_id


## Problems with one subclass dictionary (empty = valid). `expected_id` is the file stem ("" = not checked); `pools` is {pool_id: definition}.
static func validate(data: Variant, expected_id: String, pools: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if typeof(data) != TYPE_DICTIONARY:
		errors.append("a subclass must be a JSON object")
		return errors
	var sub: Dictionary = data
	for key: Variant in sub.keys():
		if not KEYS.has(String(key)):
			errors.append("unknown key '%s'" % str(key))
	for key: String in ["id", "display_name", "concept", "parent", "pool"]:
		if typeof(sub.get(key)) != TYPE_STRING or String(sub[key]).strip_edges().is_empty():
			errors.append("'%s' must be a non-empty string" % key)
	if typeof(sub.get("id")) == TYPE_STRING and not expected_id.is_empty() and String(sub["id"]) != expected_id:
		errors.append("id '%s' must equal the file name '%s'" % [String(sub["id"]), expected_id])
	var side: String = String(sub.get("side", "")) if typeof(sub.get("side")) == TYPE_STRING else ""
	if not SIDES.has(side):
		errors.append("'side' must be one of %s" % [SIDES])
	elif typeof(sub.get("parent")) == TYPE_STRING and not String(sub["parent"]).is_empty():
		var parent_def: Variant = pools.get(String(sub["parent"]))
		if typeof(parent_def) != TYPE_DICTIONARY or String((parent_def as Dictionary).get("kind", "")) != side:
			errors.append("parent '%s' must be a pool of kind '%s'" % [String(sub["parent"]), side])
	if typeof(sub.get("pool")) == TYPE_STRING and not String(sub["pool"]).is_empty():
		var pool_def: Variant = pools.get(String(sub["pool"]))
		if typeof(pool_def) != TYPE_DICTIONARY:
			errors.append("pool '%s' is not in pools.json" % String(sub["pool"]))
		elif String((pool_def as Dictionary).get("kind", "")) != POOL_KIND:
			errors.append("pool '%s' must have \"kind\": \"%s\"" % [String(sub["pool"]), POOL_KIND])
		elif String((pool_def as Dictionary).get("parent", "")) != String(sub.get("parent", "")):
			errors.append("pool '%s' has parent '%s', not this subclass's parent '%s'" % [String(sub["pool"]), String((pool_def as Dictionary).get("parent", "")), String(sub.get("parent", ""))])
	errors.append_array(_validate_passive(sub.get("passive")))
	if sub.has("bot_stance") and (typeof(sub["bot_stance"]) != TYPE_STRING or not BOT_STANCES.has(String(sub["bot_stance"]))):
		errors.append("'bot_stance' must be one of %s" % [BOT_STANCES])
	if sub.has("relic_weights"):
		errors.append_array(_validate_relic_weights(sub["relic_weights"]))
	if sub.has("steal"):
		errors.append_array(_validate_steal(sub["steal"], String(sub.get("parent", "")), pools))
	return errors


## Problems with a `steal` block's shape alone (also what a saved passive snapshot is checked with: a pool the data has since dropped just yields no card).
static func steal_shape_problems(block: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(block) != TYPE_DICTIONARY:
		errors.append("'steal' must be an object {pools, slots}")
		return errors
	var steal: Dictionary = block
	for key: Variant in steal.keys():
		if not STEAL_KEYS.has(String(key)):
			errors.append("steal: unknown key '%s'" % str(key))
	var names: Variant = steal.get("pools")
	if typeof(names) != TYPE_ARRAY or (names as Array).is_empty() or not (names as Array).all(func(n: Variant) -> bool: return typeof(n) == TYPE_STRING):
		errors.append("steal.pools must be a non-empty array of pool ids")
	var slots: Variant = steal.get("slots")
	if (typeof(slots) != TYPE_INT and typeof(slots) != TYPE_FLOAT) or float(slots) < 1.0 or float(slots) != floorf(float(slots)):
		errors.append("steal.slots must be a whole number from 1")
	return errors


static func _validate_steal(block: Variant, parent: String, pools: Dictionary) -> Array[String]:
	var errors: Array[String] = steal_shape_problems(block)
	if not errors.is_empty():
		return errors
	var offer_size: int = int(RunConfig.rewards().get("offer_size", 3))
	if int((block as Dictionary)["slots"]) > offer_size:
		errors.append("steal.slots must be at most the offer size (%d)" % offer_size)
	for pool_id: Variant in ((block as Dictionary)["pools"] as Array):
		var def: Variant = pools.get(String(pool_id))
		if typeof(def) != TYPE_DICTIONARY:
			errors.append("steal: pool '%s' is not in pools.json" % String(pool_id))
		elif String((def as Dictionary).get("kind", "")) == POOL_KIND:
			errors.append("steal: '%s' is a subclass pool, which can't be stolen from" % String(pool_id))
		elif String(pool_id) == parent:
			errors.append("steal: '%s' is this subclass's own parent pool" % String(pool_id))
	return errors


static func _validate_relic_weights(block: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(block) != TYPE_DICTIONARY or (block as Dictionary).is_empty():
		errors.append("'relic_weights' must be a non-empty object {relic id: factor}")
		return errors
	for relic_id: Variant in (block as Dictionary).keys():
		var factor: Variant = (block as Dictionary)[relic_id]
		if not RelicDatabase.has_relic(String(relic_id)):
			errors.append("relic_weights: unknown relic '%s'" % str(relic_id))
		if (typeof(factor) != TYPE_FLOAT and typeof(factor) != TYPE_INT) or is_nan(float(factor)) or float(factor) <= 0.0 or float(factor) > MAX_RELIC_WEIGHT:
			errors.append("relic_weights.%s: factor must be a number above 0 and at most %s" % [str(relic_id), str(MAX_RELIC_WEIGHT)])
	return errors


static func _validate_passive(passive: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(passive) != TYPE_DICTIONARY:
		errors.append("'passive' must be an object {rule_text, modifiers, triggers}")
		return errors
	var block: Dictionary = passive
	for key: Variant in block.keys():
		if not PASSIVE_KEYS.has(String(key)):
			errors.append("passive: unknown key '%s'" % str(key))
	for key: String in PASSIVE_KEYS:
		if not block.has(key):
			errors.append("passive: missing '%s'" % key)
	if not errors.is_empty():
		return errors
	if typeof(block["modifiers"]) != TYPE_ARRAY or typeof(block["triggers"]) != TYPE_ARRAY:
		errors.append("passive: 'modifiers' and 'triggers' must be arrays")
		return errors
	if (block["modifiers"] as Array).is_empty() and (block["triggers"] as Array).is_empty():
		errors.append("passive: needs at least one modifier or trigger")
	for entry: Variant in (block["modifiers"] as Array):
		if typeof(entry) == TYPE_DICTIONARY and String((entry as Dictionary).get("stat", "")) == RunMaxHp.STAT:
			errors.append("passive: a max_hp modifier is not supported on a subclass yet")
	for problem: String in RelicSchema.validate(passive_relic({"id": "x", "display_name": "x", "passive": block}), ""):
		errors.append("passive: " + problem)
	return errors


static func _ensure_loaded() -> void:
	if _loaded_dir.is_empty():
		load_all()


static func _load_file(file_path: String, pools: Dictionary) -> void:
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		_report("could not open '%s'" % file_path)
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		_report("'%s' is not valid JSON (line %d: %s)" % [file_path, json.get_error_line(), json.get_error_message()])
		return
	var errors: Array[String] = validate(json.data, file_path.get_file().get_basename(), pools)
	if not errors.is_empty():
		_report("'%s' is invalid: %s" % [file_path, "; ".join(errors)])
		return
	_subclasses[String((json.data as Dictionary)["id"])] = json.data


static func _report(problem: String) -> void:
	_problems.append(problem)
	push_error("SubclassDatabase: " + problem)
