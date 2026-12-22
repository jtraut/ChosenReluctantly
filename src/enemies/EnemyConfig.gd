class_name EnemyConfig
extends RefCounted
## data/enemies.json: attack shape numbers shared by every enemy type, plus each enemy
## type's rank, scene and combat stats (speeds, ranges, damage, wind-up, cooldown).
## A missing or invalid file is a push_error and falls back to DEFAULTS.

const PATH := "res://data/enemies.json"
## Enemy ranks: normal enemies take full status effects, elites reduced, bosses
## are immune to some (a stun's rank_multipliers in data/statuses.json decide).
const RANKS: Array[String] = ["normal", "elite", "boss"]
const DEFAULT_RANK := "normal"
## STAT1b: an enemy attack with no "attack_damage_type" deals this (every shipped attack is physical).
const DEFAULT_DAMAGE_TYPE := "physical"
const DEFAULTS: Dictionary = {
	"projectile_hit_radius": 0.3,
	"melee_half_angle_degrees": 60.0,
	"pressure": {"speed_scale": 1.0, "attack_rate_scale": 1.0, "telegraph_scale": 1.0},
	"separation": {"radius": 1.8, "strength": 0.8, "readable_spacing": 1.2, "near_player_radius": 4.0},
}

static var _cache: Dictionary = {}
static var _loaded: bool = false
## enemy id -> rank, from data/enemies.json "enemies".
static var _ranks: Dictionary = {}
## enemy id -> scene path, from data/enemies.json "enemies" (the wave table spawns by id).
static var _scenes: Dictionary = {}
## enemy id -> combat stats dictionary (see STAT_KEYS), from data/enemies.json "enemies".
static var _stats: Dictionary = {}

## Per-type combat stats every enemy entry must carry: key -> [low, high] for numbers. Speeds, ranges,
## damage and times; a wind-up of 0 is allowed (instant attack), the rest must be above 0.
const STAT_NUMBERS: Dictionary = {
	"move_speed": [0.0, 30.0],
	"attack_range": [0.0, 30.0],
	"preferred_range": [0.0, 60.0],
	"attack_damage": [0.0, 1000.0],
	"attack_cooldown": [0.0, 60.0],
	"telegraph_duration": [0.0, 10.0],
	"projectile_speed": [0.0, 100.0],
	"projectile_max_range": [0.0, 200.0],
}
## Optional per-enemy stats (absent means the default): key -> [low, high, default]. `armor` is flat armor points
## against non-elemental damage (GDD section 7, Armor); normal enemies default to 0.
const OPTIONAL_STAT_NUMBERS: Dictionary = {
	"armor": [0.0, 1000.0, 0.0],
}


## Returns human-readable problems; empty means valid.
static func validate(config: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	errors.append_array(validate_enemies(config.get("enemies")))
	errors.append_array(validate_separation(config.get("separation")))
	errors.append_array(validate_pressure(config.get("pressure")))
	var shapes: Variant = config.get("attack_shapes")
	if typeof(shapes) != TYPE_DICTIONARY:
		errors.append("'attack_shapes' must be an object")
		return errors
	var dict: Dictionary = shapes
	_check_number(dict, "projectile_hit_radius", 0.0, 5.0, true, errors)
	_check_number(dict, "melee_half_angle_degrees", 0.0, 180.0, true, errors)
	return errors


## Pressure knobs (H1; the future difficulty tiers reuse them): `speed_scale` multiplies every normal and elite
## enemy's move_speed, `attack_rate_scale` divides every one's attack_cooldown (2.0 = attacks twice as often).
## `telegraph_scale` (H3, optional, default 1.0) multiplies every normal and elite enemy's telegraph_duration (0.85 = a 15% shorter
## wind-up). 1.0 is the unscaled base game. None of them touches the boss, whose speeds, gaps and wind-ups live in data/bosses.json
## (its adds are normal enemies and do get all three).
const PRESSURE_RANGE: Array[float] = [0.25, 4.0]

static func validate_pressure(block: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(block) != TYPE_DICTIONARY:
		errors.append("'pressure' must be an object")
		return errors
	var dict: Dictionary = block
	for key: String in ["speed_scale", "attack_rate_scale", "telegraph_scale"]:
		if key == "telegraph_scale" and not dict.has(key):
			continue  # optional: a missing value is 1.0
		var value: Variant = dict.get(key)
		if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
			errors.append("pressure: '%s' must be a number" % key)
		elif is_nan(float(value)) or float(value) < PRESSURE_RANGE[0] or float(value) > PRESSURE_RANGE[1]:
			errors.append("pressure: '%s' must be between %s and %s" % [key, PRESSURE_RANGE[0], PRESSURE_RANGE[1]])
	for key: String in dict.keys():
		if key != "speed_scale" and key != "attack_rate_scale" and key != "telegraph_scale":
			errors.append("pressure: unknown key '%s'" % key)
	return errors


## Separation steering block: radius (m, pushes start inside it), strength (fraction of the enemy's own
## move speed), readable_spacing and near_player_radius (the spacing metric the wave sim and tests use).
static func validate_separation(block: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(block) != TYPE_DICTIONARY:
		errors.append("'separation' must be an object")
		return errors
	var dict: Dictionary = block
	_check_number(dict, "radius", 0.0, 10.0, true, errors)
	_check_number(dict, "strength", 0.0, 2.0, false, errors)
	_check_number(dict, "readable_spacing", 0.0, 10.0, true, errors)
	_check_number(dict, "near_player_radius", 0.0, 20.0, true, errors)
	for key: String in dict.keys():
		if not ["radius", "strength", "readable_spacing", "near_player_radius"].has(key):
			errors.append("separation: unknown key '%s'" % key)
	return errors


## Per-enemy data: each id maps to an object with a known "rank".
static func validate_enemies(enemies: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(enemies) != TYPE_DICTIONARY:
		errors.append("'enemies' must be an object (enemy id -> {rank})")
		return errors
	for enemy_id: String in (enemies as Dictionary).keys():
		var entry: Variant = (enemies as Dictionary)[enemy_id]
		if typeof(entry) != TYPE_DICTIONARY:
			errors.append("enemies.%s must be an object" % enemy_id)
			continue
		var entry_dict: Dictionary = entry
		if typeof(entry_dict.get("rank")) != TYPE_STRING or not RANKS.has(String(entry_dict["rank"])):
			errors.append("enemies.%s: 'rank' must be one of %s" % [enemy_id, str(RANKS)])
		errors.append_array(validate_stats(enemy_id, entry_dict.get("stats")))
		var scene_path: Variant = entry_dict.get("scene")
		if typeof(scene_path) != TYPE_STRING or not String(scene_path).begins_with("res://") or not ResourceLoader.exists(String(scene_path)):
			errors.append("enemies.%s: 'scene' must be an existing res:// scene path" % enemy_id)
		elif not _scene_root_is_enemy(String(scene_path)):
			errors.append("enemies.%s: scene '%s' must have an Enemy (src/enemies/Enemy.gd) as its root" % [enemy_id, String(scene_path)])
	return errors


## One enemy's "stats" block: every STAT_NUMBERS key a finite number in range, "is_ranged" a bool,
## "attack_damage_type" (optional, STAT1b: absent means physical) a non-empty string, nothing else.
static func validate_stats(enemy_id: String, stats: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(stats) != TYPE_DICTIONARY:
		errors.append("enemies.%s: 'stats' must be an object" % enemy_id)
		return errors
	var dict: Dictionary = stats
	for key: String in STAT_NUMBERS.keys():
		var value: Variant = dict.get(key)
		var range_pair: Array = STAT_NUMBERS[key]
		if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
			errors.append("enemies.%s.stats: '%s' must be a number" % [enemy_id, key])
		elif is_nan(float(value)) or float(value) < float(range_pair[0]) or float(value) > float(range_pair[1]):
			errors.append("enemies.%s.stats: '%s' must be between %s and %s" % [enemy_id, key, range_pair[0], range_pair[1]])
	for key: String in OPTIONAL_STAT_NUMBERS.keys():
		if not dict.has(key):
			continue
		var opt_range: Array = OPTIONAL_STAT_NUMBERS[key]
		var opt_value: Variant = dict[key]
		if typeof(opt_value) != TYPE_INT and typeof(opt_value) != TYPE_FLOAT:
			errors.append("enemies.%s.stats: '%s' must be a number" % [enemy_id, key])
		elif is_nan(float(opt_value)) or float(opt_value) < float(opt_range[0]) or float(opt_value) > float(opt_range[1]):
			errors.append("enemies.%s.stats: '%s' must be between %s and %s" % [enemy_id, key, opt_range[0], opt_range[1]])
	if typeof(dict.get("is_ranged")) != TYPE_BOOL:
		errors.append("enemies.%s.stats: 'is_ranged' must be true or false" % enemy_id)
	if dict.has("attack_damage_type") and (typeof(dict["attack_damage_type"]) != TYPE_STRING or String(dict["attack_damage_type"]) == ""):
		errors.append("enemies.%s.stats: 'attack_damage_type' must be a non-empty string" % enemy_id)
	for key: String in dict.keys():
		if not STAT_NUMBERS.has(key) and not OPTIONAL_STAT_NUMBERS.has(key) and key != "is_ranged" and key != "attack_damage_type":
			errors.append("enemies.%s.stats: unknown key '%s'" % [enemy_id, key])
	return errors


## True if the scene's root node carries a script that is, or extends, the global class Enemy. Reads
## the packed scene state only (no instancing, and no reference to the Enemy class: it would pull in the
## Juice autoload and break `-s` tools, see S5-1).
static func _scene_root_is_enemy(path: String) -> bool:
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return false
	var state: SceneState = packed.get_state()
	if state.get_node_count() == 0:
		return false
	var script: Script = null
	for i in range(state.get_node_property_count(0)):
		if state.get_node_property_name(0, i) == "script":
			script = state.get_node_property_value(0, i) as Script
	while script != null:
		if script.get_global_name() == &"Enemy":
			return true
		script = script.get_base_script()
	return false


static func _check_number(dict: Dictionary, key: String, low: float, high: float, exclusive_low: bool, errors: Array[String]) -> void:
	var value: Variant = dict.get(key)
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		errors.append("'%s' must be a number" % key)
		return
	var number: float = float(value)
	if is_nan(number) or number > high or number < low or (exclusive_low and number == low):
		errors.append("'%s' must be > %s and <= %s" % [key, low, high])


static func get_config() -> Dictionary:
	if _loaded:
		return _cache
	_loaded = true
	_cache = DEFAULTS.duplicate()
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		push_error("EnemyConfig: could not open " + PATH)
		return _cache
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("EnemyConfig: %s is not a JSON object" % PATH)
		return _cache
	var errors := validate(parsed)
	if not errors.is_empty():
		push_error("EnemyConfig: invalid %s: %s" % [PATH, "; ".join(errors)])
		return _cache
	_cache.merge(parsed["attack_shapes"], true)
	_cache["pressure"] = (parsed["pressure"] as Dictionary).duplicate()
	_cache["separation"] = (parsed["separation"] as Dictionary).duplicate()
	for enemy_id: String in (parsed["enemies"] as Dictionary).keys():
		_ranks[enemy_id] = String(parsed["enemies"][enemy_id]["rank"])
		_scenes[enemy_id] = String(parsed["enemies"][enemy_id]["scene"])
		_stats[enemy_id] = (parsed["enemies"][enemy_id]["stats"] as Dictionary).duplicate()
	return _cache


## Rank of an enemy type (data/enemies.json). An unknown id is an error and counts as normal.
static func rank_for(enemy_id: String) -> String:
	get_config()
	if not _ranks.has(enemy_id):
		push_error("EnemyConfig: enemy id '%s' has no entry in data/enemies.json 'enemies'" % enemy_id)
		return DEFAULT_RANK
	return String(_ranks[enemy_id])


## Combat stats of an enemy type (read-only by convention), or {} if the id is unknown (no error: tests
## build enemies with no id; the scene's own script defaults then apply).
static func stats_for(enemy_id: String) -> Dictionary:
	get_config()
	return _stats.get(enemy_id, {})


## Scene path of an enemy type, or "" (with an error) if the id is unknown.
static func scene_path_for(enemy_id: String) -> String:
	get_config()
	if not _scenes.has(enemy_id):
		push_error("EnemyConfig: enemy id '%s' has no scene in data/enemies.json 'enemies'" % enemy_id)
		return ""
	return String(_scenes[enemy_id])


## Every enemy id in data/enemies.json (empty if the file was invalid).
static func enemy_ids() -> Array[String]:
	get_config()
	var ids: Array[String] = []
	for key: Variant in _scenes.keys():
		ids.append(String(key))
	return ids


static func projectile_hit_radius() -> float:
	return float(get_config()["projectile_hit_radius"])


static func melee_half_angle_degrees() -> float:
	return float(get_config()["melee_half_angle_degrees"])


static func separation_radius() -> float:
	return float((get_config()["separation"] as Dictionary)["radius"])


static func separation_strength() -> float:
	return float((get_config()["separation"] as Dictionary)["strength"])


## The spacing (m) below which two nearby chasers read as a pile (metric threshold for the sim and tests).
static func readable_spacing() -> float:
	return float((get_config()["separation"] as Dictionary)["readable_spacing"])


## How close to the player counts as "near the player" for that metric.
static func near_player_radius() -> float:
	return float((get_config()["separation"] as Dictionary)["near_player_radius"])


## Shared enemy move-speed multiplier (data/enemies.json "pressure.speed_scale"; 1.0 = base game).
static func speed_scale() -> float:
	return float((get_config()["pressure"] as Dictionary)["speed_scale"])


## Shared enemy attack-rate multiplier ("pressure.attack_rate_scale"): attack cooldowns are divided by it.
static func attack_rate_scale() -> float:
	return float((get_config()["pressure"] as Dictionary)["attack_rate_scale"])


## Shared enemy telegraph-length multiplier ("pressure.telegraph_scale", optional, default 1.0): every normal and elite
## enemy's telegraph_duration is multiplied by it. Never touches the boss.
static func telegraph_scale() -> float:
	return float((get_config()["pressure"] as Dictionary).get("telegraph_scale", 1.0))
