class_name MetaConfig
extends RefCounted
## data/meta.json (META1, META1b): the meta-progression numbers. `shares_per_boss`: the company shares a boss kill pays, by boss tier key.
## `shares_per_elite`: the severance one elite kill pays (a whole number from 0).
## The tier keys are the BOSS_KEYS below: `mini_boss_act1`, `mini_boss_act2` and `final_boss` (see MetaShares.boss_key). Pure loader and validator:
## `validate` takes plain data so tests feed it anything. A missing or invalid file is a loud error and pays nothing (never a crash).

const PATH := "res://data/meta.json"
const BOSS_KEYS: Array[String] = ["mini_boss_act1", "mini_boss_act2", "final_boss"]
const KNOWN_KEYS: Array[String] = ["shares_per_boss", "shares_per_elite"]

static var _cache: Dictionary = {}
static var _loaded: bool = false
static var _load_problems: Array[String] = []


## Human-readable problems; empty means valid.
static func validate(config: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for key: Variant in config.keys():
		if not KNOWN_KEYS.has(String(key)):
			errors.append("unknown key '%s'" % str(key))
	if not UserJson.is_whole(config.get("shares_per_elite")) or int(config["shares_per_elite"]) < 0:
		errors.append("shares_per_elite must be a whole number from 0")
	var shares: Variant = config.get("shares_per_boss")
	if typeof(shares) != TYPE_DICTIONARY:
		errors.append("shares_per_boss must be an object")
		return errors
	var table: Dictionary = shares
	for key: Variant in table.keys():
		if not BOSS_KEYS.has(String(key)):
			errors.append("shares_per_boss has an unknown boss '%s'" % str(key))
	for boss_key: String in BOSS_KEYS:
		if not UserJson.is_whole(table.get(boss_key)) or int(table[boss_key]) < 0:
			errors.append("shares_per_boss.%s must be a whole number from 0" % boss_key)
	return errors


## The validated shipped config, or {} when missing or invalid.
static func get_config() -> Dictionary:
	if _loaded:
		return _cache
	_loaded = true
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		_load_problems = ["could not open " + PATH]
		push_error("MetaConfig: " + _load_problems[0])
		return _cache
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		_load_problems = [PATH + " is not a JSON object"]
		push_error("MetaConfig: " + _load_problems[0])
		return _cache
	var problems: Array[String] = validate(parsed)
	if not problems.is_empty():
		_load_problems = problems
		push_error("MetaConfig: invalid %s: %s" % [PATH, "; ".join(problems)])
		return _cache
	_cache = (parsed as Dictionary).duplicate(true)
	return _cache


static func is_valid() -> bool:
	return not get_config().is_empty()


static func load_problems() -> Array[String]:
	get_config()
	return _load_problems


## Shares a kill of `boss_key` pays (0 for an unknown key or an invalid file; the file's problems were already printed).
static func shares_for(boss_key: String) -> int:
	var table: Variant = get_config().get("shares_per_boss", {})
	return int((table as Dictionary).get(boss_key, 0)) if typeof(table) == TYPE_DICTIONARY else 0


## META1b: the severance one elite kill pays (0 for an invalid file).
static func shares_per_elite() -> int:
	return int(get_config().get("shares_per_elite", 0))


## Tests: drop the cache so the next read loads the file again.
static func reset() -> void:
	_cache = {}
	_loaded = false
	_load_problems = []
