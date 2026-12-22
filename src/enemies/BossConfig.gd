class_name BossConfig
extends RefCounted
## data/bosses.json (Milestone 3c): the boss fight as data. Per boss id (a key of data/enemies.json "enemies" whose
## rank is "boss"): name, HP, the resistance it has to every element, how much knockback it takes, the phase list with
## HP thresholds, the attack table and the transition and death-beat numbers. Pure loader and validator: `validate`
## takes plain data so tests feed it anything. A missing or invalid file is a push_error and no boss exists.
##
## Attack kinds (all built from the shared shapes, telegraphed for at least rules.min_telegraph):
##   cone    range, half_angle_degrees                          a wedge in front of the boss
##   aoe     radius, place ("self" | "target")                  a ground disc, on the boss or on where the player stood
##           [MB1] optional count (1..MAX_AOE_COUNT, default 1) and scatter (metres): `count` discs, one on the target and the
##           rest within `scatter` of it, all telegraphed at once; a player is hit at most once per cast (needs place "target")
##   volley  count, spread_degrees, speed, shot_range, hit_radius   a fan of projectile lanes
##   charge  distance, speed, hit_radius                        a run along a locked lane, boss not solid meanwhile
##   blink   behind                                             [MB1] no damage: a landing marker `behind` metres behind the player is locked when
##           the wind-up starts and shown for all of it, then the boss teleports there (clamped to the arena, never on the player)
## [MB1] Any attack may also carry `chain` (an attack id of the same boss): when it finishes recovering, the named attack starts its own
## full wind-up at once (re-aimed at the player, no attack gap). A chained attack has no phase weight; a chain is 2 attacks long at most.
## Every attack also has: label, windup, recover, damage, damage_type, knockback, min_range, max_range (the distance to
## the player it may be picked at), shake, shake_duration, hit_stop.

const PATH := "res://data/bosses.json"
## STAT1b: a boss attack with no "damage_type" deals this.
const DEFAULT_DAMAGE_TYPE := "physical"
const KINDS: Array[String] = ["cone", "aoe", "volley", "charge", "blink"]
const COMMON_ATTACK_KEYS: Array[String] = ["kind", "label", "windup", "recover", "damage", "damage_type", "knockback", "min_range", "max_range", "shake", "shake_duration", "hit_stop"]
## Kind-specific keys (all required for their kind).
const KIND_KEYS: Dictionary = {
	"cone": ["range", "half_angle_degrees"],
	"aoe": ["radius", "place"],
	"volley": ["count", "spread_degrees", "speed", "shot_range", "hit_radius"],
	"charge": ["distance", "speed", "hit_radius"],
	"blink": ["behind"],
}
## MB1: the optional attack key that names the attack to start straight after this one, and the longest chain (attacks, the first included).
const CHAIN_KEY := "chain"
const MAX_CHAIN_ATTACKS := 2
const PLACES: Array[String] = ["self", "target"]
## MB1: optional aoe fields. `count` discs per cast (default 1 = the old single disc), `scatter` the metres the extra discs may sit from the first.
const AOE_OPTIONAL_KEYS: Array[String] = ["count", "scatter", "scatter_min"]
const MAX_AOE_COUNT := 6
const MAX_AOE_SCATTER := 12.0
const RULE_KEYS: Array[String] = ["min_telegraph", "max_transition", "max_adds_cap", "min_attacks"]
## MB1: `mini_boss` (optional bool, default false) marks an act-end mini-boss: rank elite, tier "mini_boss", its own shorter death beat
## from `death`, and its death ends the room (and the act), never the run (the run is won by node type, not by a boss dying).
const BOSS_KEYS: Array[String] = ["mini_boss", "display_name", "max_health", "resistance", "armor", "knockback_taken", "body_radius", "max_adds_alive", "spawn_grace", "spawn", "transition", "death", "attacks", "phases"]
## Optional: where the boss may appear, relative to the player. Distances are metres on the ground; the on-screen box is
## screen_half_width metres left/right, screen_up metres up the screen and screen_down metres down it, for the boss's GROUND point.
## It is asymmetric because the body is drawn upward from that point (the guardian is 3.8 m tall, about 3.1 m on screen) and the
## boss bar (top) and card bar (bottom) cover part of the view; the camera shows 7 m above and below the player.
const SPAWN_KEYS: Array[String] = ["distance_min", "distance_max", "screen_half_width", "screen_up", "screen_down"]
const TRANSITION_KEYS: Array[String] = ["duration", "shake", "shake_duration", "hit_stop", "ring_size"]
## Optional transition key (D16): seconds the boss reels, vulnerable and interrupted, before the roar. Default DEFAULT_STAGGER.
const TRANSITION_OPTIONAL_KEYS: Array[String] = ["stagger"]
const DEFAULT_STAGGER := 0.8
const DEATH_KEYS: Array[String] = ["beat_seconds", "slow_mo_scale", "shake", "shake_duration"]
const PHASE_KEYS: Array[String] = ["name", "enters_at", "move_speed", "attack_gap", "windup_scale", "attacks", "summon"]

static var _cache: Dictionary = {}
static var _loaded: bool = false
static var _problems: Array[String] = []


## Human-readable problems; empty means valid. `known_enemies` (enemy ids) skips the id checks when empty.
static func validate(config: Dictionary, known_enemies: Array[String]) -> Array[String]:
	var errors: Array[String] = []
	var rules: Dictionary = {}
	if typeof(config.get("rules")) != TYPE_DICTIONARY:
		errors.append("'rules' must be an object")
	else:
		rules = config["rules"]
		for key: Variant in rules.keys():
			if not RULE_KEYS.has(String(key)):
				errors.append("rules: unknown key '%s'" % str(key))
		_num(rules, "min_telegraph", 0.6, 10.0, "rules", errors)
		_num(rules, "max_transition", 0.1, 3.0, "rules", errors)
		_whole(rules, "max_adds_cap", 0, 10, "rules", errors)
		_whole(rules, "min_attacks", 3, 20, "rules", errors)
	if typeof(config.get("bosses")) != TYPE_DICTIONARY or (config["bosses"] as Dictionary).is_empty():
		errors.append("'bosses' must be a non-empty object (boss id -> definition)")
		return errors
	if not errors.is_empty():
		return errors  # the per-boss checks lean on the rules
	for boss_id: Variant in (config["bosses"] as Dictionary).keys():
		var id: String = String(boss_id)
		if not known_enemies.is_empty() and not known_enemies.has(id):
			errors.append("bosses.%s: not an enemy id in data/enemies.json" % id)
		var def: Variant = (config["bosses"] as Dictionary)[boss_id]
		if typeof(def) != TYPE_DICTIONARY:
			errors.append("bosses.%s must be an object" % id)
			continue
		errors.append_array(_validate_boss(id, def, rules, known_enemies))
	return errors


static func _validate_boss(id: String, def: Dictionary, rules: Dictionary, known_enemies: Array[String]) -> Array[String]:
	var errors: Array[String] = []
	var where: String = "bosses." + id
	for key: Variant in def.keys():
		if not BOSS_KEYS.has(String(key)):
			errors.append("%s: unknown key '%s'" % [where, str(key)])
	if def.has("mini_boss") and typeof(def["mini_boss"]) != TYPE_BOOL:
		errors.append("%s.mini_boss must be true or false" % where)
	if typeof(def.get("display_name")) != TYPE_STRING or String(def["display_name"]).strip_edges().is_empty():
		errors.append("%s.display_name must be a non-empty string" % where)
	_num(def, "max_health", 1.0, 100000.0, where, errors)
	_num(def, "resistance", 0.0, 0.5, where, errors)  # GDD section 7: a resistance caps at 50%
	_num(def, "armor", 0.0, 1000.0, where, errors)  # required; GDD section 7 Armor (final boss 50 = 50% at K 50)
	if _is_num(def.get("armor")) and _is_num(def.get("resistance")):
		errors.append_array(ArmorConfig.parity_errors(where, float(def["armor"]), float(def["resistance"]), ArmorConfig.k(), ArmorConfig.PARITY_TOLERANCE))
	_num(def, "knockback_taken", 0.0, 1.0, where, errors)
	_num(def, "body_radius", 0.1, 5.0, where, errors)
	_whole(def, "max_adds_alive", 0, int(rules.get("max_adds_cap", 6)), where, errors)
	_num(def, "spawn_grace", 0.0, 10.0, where, errors)
	if def.has("spawn"):
		errors.append_array(_validate_block(where + ".spawn", def["spawn"], SPAWN_KEYS, {
			"distance_min": [1.0, 40.0], "distance_max": [1.0, 40.0], "screen_half_width": [2.0, 40.0], "screen_up": [0.0, 40.0], "screen_down": [0.0, 40.0]}))
		if def["spawn"] is Dictionary and _is_num((def["spawn"] as Dictionary).get("distance_min")) and _is_num((def["spawn"] as Dictionary).get("distance_max")) 				and float((def["spawn"] as Dictionary)["distance_max"]) < float((def["spawn"] as Dictionary)["distance_min"]):
			errors.append("%s.spawn.distance_max must be >= distance_min" % where)
	errors.append_array(_validate_block(where + ".transition", def.get("transition"), TRANSITION_KEYS, {
		"duration": [0.1, float(rules.get("max_transition", 1.5))], "shake": [0.0, 5.0], "shake_duration": [0.0, 5.0], "hit_stop": [0.0, 1.0], "ring_size": [0.5, 30.0],
		"stagger": [0.0, 3.0]}, TRANSITION_OPTIONAL_KEYS))
	if def.get("transition") is Dictionary and _is_num((def["transition"] as Dictionary).get("duration")):
		# The whole transition (stagger, then the roar) stays inside max_transition (D16).
		var total: float = stagger_seconds(def) + float((def["transition"] as Dictionary)["duration"])
		if total > float(rules.get("max_transition", 1.5)) + 0.0001:
			errors.append("%s.transition: stagger + duration (%s s) is over rules.max_transition" % [where, str(total)])
	errors.append_array(_validate_block(where + ".death", def.get("death"), DEATH_KEYS, {
		"beat_seconds": [0.2, 5.0], "slow_mo_scale": [0.05, 1.0], "shake": [0.0, 5.0], "shake_duration": [0.0, 5.0]}))
	var attack_ids: Array[String] = []
	if typeof(def.get("attacks")) != TYPE_DICTIONARY:
		errors.append("%s.attacks must be an object (attack id -> definition)" % where)
	else:
		var attacks: Dictionary = def["attacks"]
		# MB1: only attacks a phase can pick count (a chain-only attack cannot start on its own).
		var startable: int = weighted_attack_ids(def).size()
		if startable < int(rules.get("min_attacks", 3)):
			errors.append("%s needs at least %d attacks it can start (it has %d with a phase weight above 0)" % [where, int(rules.get("min_attacks", 3)), startable])
		for attack_id: Variant in attacks.keys():
			attack_ids.append(String(attack_id))
			if typeof(attacks[attack_id]) != TYPE_DICTIONARY:
				errors.append("%s.attacks.%s must be an object" % [where, str(attack_id)])
				continue
			errors.append_array(validate_attack("%s.attacks.%s" % [where, str(attack_id)], attacks[attack_id], float(rules.get("min_telegraph", 0.6))))
	errors.append_array(_validate_phases(where, def, attack_ids, rules, known_enemies))
	errors.append_array(_validate_chains(where, def, float(rules.get("min_telegraph", 0.6))))
	return errors


## One attack definition.
static func validate_attack(where: String, attack: Dictionary, min_telegraph: float) -> Array[String]:
	var errors: Array[String] = []
	var kind: String = String(attack.get("kind", "")) if typeof(attack.get("kind")) == TYPE_STRING else ""
	if not KINDS.has(kind):
		errors.append("%s.kind must be one of %s" % [where, str(KINDS)])
		return errors
	var allowed: Array[String] = COMMON_ATTACK_KEYS.duplicate()
	for kind_key: Variant in (KIND_KEYS[kind] as Array):
		allowed.append(String(kind_key))
	if kind == "aoe":
		allowed.append_array(AOE_OPTIONAL_KEYS)
	allowed.append(CHAIN_KEY)
	for key: Variant in attack.keys():
		if not allowed.has(String(key)):
			errors.append("%s: unknown key '%s' for a %s attack" % [where, str(key), kind])
	if typeof(attack.get("label")) != TYPE_STRING or String(attack["label"]).strip_edges().is_empty():
		errors.append("%s.label must be a non-empty string" % where)
	if attack.has("damage_type") and (typeof(attack["damage_type"]) != TYPE_STRING or String(attack["damage_type"]).is_empty()):
		errors.append("%s.damage_type must be a non-empty string (or absent: physical)" % where)
	_num(attack, "windup", min_telegraph, 10.0, where, errors)
	_num(attack, "recover", 0.0, 10.0, where, errors)
	_num(attack, "damage", 0.0, 1000.0, where, errors)
	_num(attack, "knockback", 0.0, 50.0, where, errors)
	_num(attack, "min_range", 0.0, 60.0, where, errors)
	_num(attack, "max_range", 0.1, 60.0, where, errors)
	_num(attack, "shake", 0.0, 5.0, where, errors)
	_num(attack, "shake_duration", 0.0, 5.0, where, errors)
	_num(attack, "hit_stop", 0.0, 1.0, where, errors)
	if _is_num(attack.get("min_range")) and _is_num(attack.get("max_range")) and float(attack["min_range"]) >= float(attack["max_range"]):
		errors.append("%s.min_range must be below max_range" % where)
	match kind:
		"cone":
			_num(attack, "range", 0.1, 30.0, where, errors)
			_num(attack, "half_angle_degrees", 1.0, 180.0, where, errors)
		"aoe":
			_num(attack, "radius", 0.1, 30.0, where, errors)
			if typeof(attack.get("place")) != TYPE_STRING or not PLACES.has(String(attack["place"])):
				errors.append("%s.place must be one of %s" % [where, str(PLACES)])
			if attack.has("count"):
				_whole(attack, "count", 1, MAX_AOE_COUNT, where, errors)
			if attack.has("scatter"):
				_num(attack, "scatter", 0.0, MAX_AOE_SCATTER, where, errors)
			if attack.has("scatter_min"):
				_num(attack, "scatter_min", 0.0, MAX_AOE_SCATTER, where, errors)
				if _is_num(attack.get("scatter")) and _is_num(attack["scatter_min"]) and float(attack["scatter_min"]) > float(attack["scatter"]):
					errors.append("%s.scatter_min must not exceed scatter" % where)
			if aoe_count(attack) > 1:
				if String(attack.get("place", "")) != "target":
					errors.append("%s: count above 1 needs place \"target\" (the first disc lands on the player)" % where)
				if not _is_num(attack.get("scatter")) or float(attack["scatter"]) <= 0.0:
					errors.append("%s: count above 1 needs a scatter above 0" % where)
		"volley":
			_whole(attack, "count", 1, 15, where, errors)
			_num(attack, "spread_degrees", 0.0, 180.0, where, errors)
			_num(attack, "speed", 0.5, 60.0, where, errors)
			_num(attack, "shot_range", 1.0, 100.0, where, errors)
			_num(attack, "hit_radius", 0.05, 3.0, where, errors)
		"charge":
			_num(attack, "distance", 1.0, 40.0, where, errors)
			_num(attack, "speed", 1.0, 60.0, where, errors)
			_num(attack, "hit_radius", 0.1, 4.0, where, errors)
		"blink":
			_num(attack, "behind", 0.5, 6.0, where, errors)
			# A blink is only the move: it never hurts, so a data typo cannot make a harmless-looking marker deal damage.
			if _is_num(attack.get("damage")) and float(attack["damage"]) != 0.0:
				errors.append("%s.damage must be 0 for a blink (it deals no damage)" % where)
			if _is_num(attack.get("knockback")) and float(attack["knockback"]) != 0.0:
				errors.append("%s.knockback must be 0 for a blink" % where)
	if attack.has(CHAIN_KEY) and (typeof(attack[CHAIN_KEY]) != TYPE_STRING or String(attack[CHAIN_KEY]).is_empty()):
		errors.append("%s.chain must be an attack id" % where)
	return errors


## MB1: the `chain` fields of one boss. The target exists; no cycle; at most MAX_CHAIN_ATTACKS attacks in a chain; a chained attack has no
## phase weight; and in every phase that can start the chain, each link still telegraphs at least min_telegraph after windup_scale.
static func _validate_chains(where: String, def: Dictionary, min_telegraph: float) -> Array[String]:
	var errors: Array[String] = []
	if typeof(def.get("attacks")) != TYPE_DICTIONARY:
		return errors
	var attacks: Dictionary = def["attacks"]
	var targets: Array[String] = []
	for attack_id: Variant in attacks.keys():
		var attack: Variant = attacks[attack_id]
		if typeof(attack) != TYPE_DICTIONARY or typeof((attack as Dictionary).get(CHAIN_KEY)) != TYPE_STRING:
			continue
		var at: String = "%s.attacks.%s.chain" % [where, str(attack_id)]
		var next: String = String((attack as Dictionary)[CHAIN_KEY])
		if next.is_empty():
			continue
		if not attacks.has(next):
			errors.append("%s: unknown attack id '%s'" % [at, next])
			continue
		targets.append(next)
		# Walk the chain: a repeat is a cycle; too many attacks is too deep.
		var seen: Array[String] = [String(attack_id)]
		var cursor: String = next
		var cycle: bool = false
		while true:
			if seen.has(cursor):
				cycle = true
				break
			seen.append(cursor)
			var after: String = chain_of(attacks[cursor]) if typeof(attacks.get(cursor)) == TYPE_DICTIONARY else ""
			if after.is_empty() or not attacks.has(after):
				break
			cursor = after
		if cycle:
			errors.append("%s: the chain loops back to '%s' (no cycles)" % [at, cursor])
		elif seen.size() > MAX_CHAIN_ATTACKS:
			errors.append("%s: the chain from '%s' is %d attacks long (at most %d)" % [at, str(attack_id), seen.size(), MAX_CHAIN_ATTACKS])
	var phases: Variant = def.get("phases")
	if typeof(phases) != TYPE_ARRAY:
		return errors
	for index in range((phases as Array).size()):
		var phase: Variant = (phases as Array)[index]
		if typeof(phase) != TYPE_DICTIONARY or typeof((phase as Dictionary).get("attacks")) != TYPE_ARRAY:
			continue
		var windup_scale: float = float((phase as Dictionary)["windup_scale"]) if _is_num((phase as Dictionary).get("windup_scale")) else 1.0
		for entry: Variant in ((phase as Dictionary)["attacks"] as Array):
			if typeof(entry) != TYPE_DICTIONARY or typeof((entry as Dictionary).get("id")) != TYPE_STRING:
				continue
			var id: String = String((entry as Dictionary)["id"])
			var weight: float = float((entry as Dictionary)["weight"]) if _is_num((entry as Dictionary).get("weight")) else 0.0
			if weight <= 0.0 or not attacks.has(id):
				continue
			if targets.has(id):
				errors.append("%s.phases[%d].attacks: '%s' is chained from another attack, so it has no phase weight" % [where, index, id])
			# Each link that can follow this attack telegraphs in this phase, so it needs the same floor.
			var cursor_id: String = id
			var guard: int = 0
			while guard < 8 and typeof(attacks.get(cursor_id)) == TYPE_DICTIONARY and chain_of(attacks[cursor_id]) != "":
				cursor_id = chain_of(attacks[cursor_id])
				guard += 1
				if typeof(attacks.get(cursor_id)) != TYPE_DICTIONARY or not _is_num((attacks[cursor_id] as Dictionary).get("windup")):
					break
				var effective: float = float((attacks[cursor_id] as Dictionary)["windup"]) * windup_scale
				if effective < min_telegraph - 0.0001:
					errors.append("%s.phases[%d]: chained attack '%s' (after '%s') telegraphs %.2f s in this phase, under the %.2f s minimum" % [where, index, cursor_id, id, effective, min_telegraph])
	return errors


## MB1: the ids of the attacks some phase can pick (a weight above 0). Tolerates malformed data (returns what it can read).
static func weighted_attack_ids(def: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if typeof(def.get("phases")) != TYPE_ARRAY:
		return out
	for phase: Variant in (def["phases"] as Array):
		if typeof(phase) != TYPE_DICTIONARY or typeof((phase as Dictionary).get("attacks")) != TYPE_ARRAY:
			continue
		for entry: Variant in ((phase as Dictionary)["attacks"] as Array):
			if typeof(entry) == TYPE_DICTIONARY and typeof((entry as Dictionary).get("id")) == TYPE_STRING and _is_num((entry as Dictionary).get("weight")) \
					and float((entry as Dictionary)["weight"]) > 0.0 and not out.has(String((entry as Dictionary)["id"])):
				out.append(String((entry as Dictionary)["id"]))
	return out


## MB1: the attack id that follows `attack` ("" when it has no chain).
static func chain_of(attack: Dictionary) -> String:
	return String(attack[CHAIN_KEY]) if typeof(attack.get(CHAIN_KEY)) == TYPE_STRING else ""


static func _validate_phases(where: String, def: Dictionary, attack_ids: Array[String], rules: Dictionary, known_enemies: Array[String]) -> Array[String]:
	var errors: Array[String] = []
	var phases: Variant = def.get("phases")
	if typeof(phases) != TYPE_ARRAY or (phases as Array).size() < 2:
		errors.append("%s.phases must be an array of at least 2 phases" % where)
		return errors
	var previous: float = 2.0
	var min_telegraph: float = float(rules.get("min_telegraph", 0.6))
	var attacks: Dictionary = def.get("attacks", {}) if typeof(def.get("attacks")) == TYPE_DICTIONARY else {}
	var adds_cap: int = int(def.get("max_adds_alive", 0)) if _is_num(def.get("max_adds_alive")) else 0
	for index in range((phases as Array).size()):
		var phase_where: String = "%s.phases[%d]" % [where, index]
		var phase: Variant = (phases as Array)[index]
		if typeof(phase) != TYPE_DICTIONARY:
			errors.append("%s must be an object" % phase_where)
			continue
		var p: Dictionary = phase
		for key: Variant in p.keys():
			if not PHASE_KEYS.has(String(key)):
				errors.append("%s: unknown key '%s'" % [phase_where, str(key)])
		if typeof(p.get("name")) != TYPE_STRING or String(p["name"]).strip_edges().is_empty():
			errors.append("%s.name must be a non-empty string" % phase_where)
		_num(p, "enters_at", 0.0, 1.0, phase_where, errors)
		if _is_num(p.get("enters_at")):
			var enters: float = float(p["enters_at"])
			if index == 0 and not is_equal_approx(enters, 1.0):
				errors.append("%s.enters_at must be 1.0 for the first phase" % phase_where)
			if enters <= 0.0 or enters >= previous:
				errors.append("%s.enters_at must be above 0 and below the previous phase's (%s)" % [phase_where, str(previous)])
			if enters < previous:
				previous = enters
		_num(p, "move_speed", 0.0, 30.0, phase_where, errors)
		_num(p, "attack_gap", 0.0, 30.0, phase_where, errors)
		_num(p, "windup_scale", 0.1, 3.0, phase_where, errors)
		var attack_list: Variant = p.get("attacks")
		if typeof(attack_list) != TYPE_ARRAY or (attack_list as Array).is_empty():
			errors.append("%s.attacks must be a non-empty array of {id, weight}" % phase_where)
		else:
			for entry: Variant in (attack_list as Array):
				if typeof(entry) != TYPE_DICTIONARY or typeof((entry as Dictionary).get("id")) != TYPE_STRING:
					errors.append("%s.attacks entries must be {id, weight}" % phase_where)
					continue
				var e: Dictionary = entry
				for key: Variant in e.keys():
					if String(key) != "id" and String(key) != "weight":
						errors.append("%s.attacks: unknown key '%s'" % [phase_where, str(key)])
				if not attack_ids.has(String(e["id"])):
					errors.append("%s.attacks: unknown attack id '%s'" % [phase_where, String(e["id"])])
					continue
				_num(e, "weight", 0.0, 1000.0, phase_where + ".attacks." + String(e["id"]), errors)
				if typeof(attacks[String(e["id"])]) != TYPE_DICTIONARY:
					continue  # already reported above as "must be an object"
				if _is_num(p.get("windup_scale")) and _is_num((attacks[String(e["id"])] as Dictionary).get("windup")):
					var effective: float = float((attacks[String(e["id"])] as Dictionary)["windup"]) * float(p["windup_scale"])
					if effective < min_telegraph - 0.0001:
						errors.append("%s: attack '%s' telegraphs %.2f s in this phase, under the %.2f s minimum" % [phase_where, String(e["id"]), effective, min_telegraph])
			if _total_weight(attack_list as Array) <= 0.0:
				errors.append("%s.attacks: the weights add up to 0" % phase_where)
		if p.has("summon"):
			var summon: Variant = p["summon"]
			if typeof(summon) != TYPE_DICTIONARY:
				errors.append("%s.summon must be {enemy, count}" % phase_where)
			else:
				var s: Dictionary = summon
				for key: Variant in s.keys():
					if String(key) != "enemy" and String(key) != "count":
						errors.append("%s.summon: unknown key '%s'" % [phase_where, str(key)])
				if typeof(s.get("enemy")) != TYPE_STRING or (not known_enemies.is_empty() and not known_enemies.has(String(s["enemy"]))):
					errors.append("%s.summon.enemy must be a known enemy id" % phase_where)
				_whole(s, "count", 1, 10, phase_where + ".summon", errors)
				if _is_num(s.get("count")) and int(s["count"]) > adds_cap:
					errors.append("%s.summon.count %d is above max_adds_alive %d" % [phase_where, int(s["count"]), adds_cap])
	return errors


static func _total_weight(list: Array) -> float:
	var total: float = 0.0
	for entry: Variant in list:
		if typeof(entry) == TYPE_DICTIONARY and _is_num((entry as Dictionary).get("weight")):
			total += float((entry as Dictionary)["weight"])
	return total


static func _validate_block(where: String, block: Variant, keys: Array[String], ranges: Dictionary, optional_keys: Array[String] = []) -> Array[String]:
	var errors: Array[String] = []
	if typeof(block) != TYPE_DICTIONARY:
		errors.append("%s must be an object" % where)
		return errors
	for key: Variant in (block as Dictionary).keys():
		if not keys.has(String(key)) and not optional_keys.has(String(key)):
			errors.append("%s: unknown key '%s'" % [where, str(key)])
	for key: String in keys:
		var pair: Array = ranges[key]
		_num(block, key, float(pair[0]), float(pair[1]), where, errors)
	for key: String in optional_keys:
		if (block as Dictionary).has(key):
			var pair: Array = ranges[key]
			_num(block, key, float(pair[0]), float(pair[1]), where, errors)
	return errors


## The boss's stagger seconds (transition.stagger, else DEFAULT_STAGGER). Tolerates a malformed block (returns the default).
static func stagger_seconds(def: Dictionary) -> float:
	var block: Variant = def.get("transition")
	if block is Dictionary and _is_num((block as Dictionary).get("stagger")):
		return float((block as Dictionary)["stagger"])
	return DEFAULT_STAGGER


## MB1: how many discs an aoe attack drops per cast (1 when `count` is absent or malformed).
static func aoe_count(attack: Dictionary) -> int:
	return maxi(int(attack["count"]), 1) if _is_num(attack.get("count")) else 1


## MB1: the metres the extra discs may sit from the first (0 when absent).
static func aoe_scatter(attack: Dictionary) -> float:
	return maxf(float(attack["scatter"]), 0.0) if _is_num(attack.get("scatter")) else 0.0


## MAP3b: the nearest an extra disc may land to the first (metres); a third of `scatter` when absent (the MB1 rule).
static func aoe_scatter_min(attack: Dictionary) -> float:
	return maxf(float(attack["scatter_min"]), 0.0) if _is_num(attack.get("scatter_min")) else aoe_scatter(attack) * 0.35


## MB1: true when the boss entry is an act-end mini-boss (`mini_boss` true).
static func is_mini_boss(enemy_id: String) -> bool:
	return bool(boss(enemy_id).get("mini_boss", false))


static func _is_num(value: Variant) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and is_finite(float(value))


static func _num(dict: Dictionary, key: String, low: float, high: float, where: String, errors: Array[String]) -> void:
	var value: Variant = dict.get(key)
	if not _is_num(value):
		errors.append("%s.%s must be a number" % [where, key])
	elif float(value) < low or float(value) > high:
		errors.append("%s.%s must be between %s and %s" % [where, key, str(low), str(high)])


static func _whole(dict: Dictionary, key: String, low: int, high: int, where: String, errors: Array[String]) -> void:
	var value: Variant = dict.get(key)
	if not _is_num(value) or float(value) != floorf(float(value)):
		errors.append("%s.%s must be a whole number" % [where, key])
	elif int(value) < low or int(value) > high:
		errors.append("%s.%s must be between %d and %d" % [where, key, low, high])


# ---- Loading ----

static func get_config() -> Dictionary:
	if _loaded:
		return _cache
	_loaded = true
	_cache = {}
	_problems = []
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		_problems.append("could not open " + PATH)
		push_error("BossConfig: could not open " + PATH)
		return _cache
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		_problems.append("%s is not a JSON object" % PATH)
		push_error("BossConfig: %s is not a JSON object" % PATH)
		return _cache
	_problems = validate(parsed, EnemyConfig.enemy_ids())
	if not _problems.is_empty():
		push_error("BossConfig: invalid %s: %s" % [PATH, "; ".join(_problems)])
		return _cache
	_cache = parsed
	return _cache


static func load_problems() -> Array[String]:
	get_config()
	return _problems


static func reset_cache() -> void:
	_cache = {}
	_loaded = false
	_problems = []


## True when `enemy_id` has a boss definition (the enemy is a boss).
static func has_boss(enemy_id: String) -> bool:
	return get_config().has("bosses") and ((get_config()["bosses"] as Dictionary).has(enemy_id))


## The (read-only by convention) definition of a boss, or {} if there is none.
static func boss(enemy_id: String) -> Dictionary:
	if not has_boss(enemy_id):
		return {}
	return (get_config()["bosses"] as Dictionary)[enemy_id]


static func rules() -> Dictionary:
	return get_config().get("rules", {})


static func boss_ids() -> Array[String]:
	var ids: Array[String] = []
	if get_config().has("bosses"):
		for key: Variant in (get_config()["bosses"] as Dictionary).keys():
			ids.append(String(key))
	return ids
