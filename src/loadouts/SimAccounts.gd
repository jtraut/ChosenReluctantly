class_name SimAccounts
extends RefCounted
## META6a: the account presets the sims play as (data/sim_accounts.json, ROADMAP META6). Per class, a named preset {shares, passives: {tree id: [node ids]}, benefits: {id: rank}}.
## `shares` is the account's total; the picks must be legal by PassiveAllocation.check against `shares` minus the Benefit ranks held (the same budget rule a player has).
## Pure and read-only: a preset is turned into the same allocation and ranks `--passives=` / `--benefits=` parse, and never touches a profile.

const PATH := "res://data/sim_accounts.json"
const PRESETS: Array[String] = ["early", "mid", "max"]
const PRESET_KEYS: Array[String] = ["shares", "passives", "benefits"]


## Reads `path`. {} (with a push_error) when the file is missing or not an object.
static func read(path: String = PATH) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("SimAccounts: cannot read '%s'" % path)
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SimAccounts: '%s' is not a JSON object" % path)
		return {}
	return parsed


## Problems with `data` (empty = valid): shape, known classes, the three preset names, known trees and benefits, and the legality of each preset against its own share total.
static func problems(data: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var classes: Variant = data.get("classes")
	if typeof(classes) != TYPE_DICTIONARY:
		out.append("sim_accounts needs a 'classes' object")
		return out
	for class_key: Variant in (classes as Dictionary).keys():
		var class_id: String = String(class_key)
		if not CharacterDatabase.has(class_id):
			out.append("sim_accounts: unknown class '%s'" % class_id)
			continue
		var presets: Variant = (classes as Dictionary)[class_key]
		if typeof(presets) != TYPE_DICTIONARY:
			out.append("sim_accounts.%s must be an object of presets" % class_id)
			continue
		for name: String in PRESETS:
			if not (presets as Dictionary).has(name):
				out.append("sim_accounts.%s lacks the '%s' preset" % [class_id, name])
		for name_key: Variant in (presets as Dictionary).keys():
			if not PRESETS.has(String(name_key)):
				out.append("sim_accounts.%s has an unknown preset '%s' (known: %s)" % [class_id, str(name_key), ", ".join(PRESETS)])
			else:
				out.append_array(_preset_problems(class_id, String(name_key), (presets as Dictionary)[name_key]))
	return out


static func _preset_problems(class_id: String, name: String, preset: Variant) -> Array[String]:
	var out: Array[String] = []
	var label: String = "sim_accounts.%s.%s" % [class_id, name]
	if typeof(preset) != TYPE_DICTIONARY:
		out.append(label + " must be an object")
		return out
	var data: Dictionary = preset
	for key: Variant in data.keys():
		if not PRESET_KEYS.has(String(key)):
			out.append("%s has an unknown key '%s'" % [label, str(key)])
	if not UserJson.is_whole(data.get("shares")) or int(data["shares"]) < 1:
		out.append(label + " needs 'shares': a whole number from 1")
		return out
	if typeof(data.get("passives")) != TYPE_DICTIONARY or typeof(data.get("benefits")) != TYPE_DICTIONARY:
		out.append(label + " needs 'passives' {tree: [nodes]} and 'benefits' {id: rank}")
		return out
	var ranks: Dictionary = ranks_of(data)
	out.append_array(Benefits.flag_problems(ranks) if not ranks.is_empty() else [])
	if not out.is_empty():
		return out
	var allocation: Dictionary = allocation_of(data)
	if (allocation.get("trees", {}) as Dictionary).is_empty():
		out.append(label + " has no passives")
		return out
	var budget: int = int(data["shares"]) - Benefits.held(ranks)
	var verdict: Dictionary = PassiveAllocation.check(allocation, budget, {"character_id": class_id, "element": CharacterDatabase.element_pool(class_id)})
	for message: String in verdict["messages"]:
		out.append("%s: %s" % [label, message])
	return out


static func allocation_of(preset: Dictionary) -> Dictionary:
	return PassiveAllocation.make(preset.get("passives", {}) as Dictionary)


static func ranks_of(preset: Dictionary) -> Dictionary:
	var ranks: Dictionary = {}
	for key: Variant in (preset.get("benefits", {}) as Dictionary).keys():
		ranks[String(key)] = int((preset["benefits"] as Dictionary)[key])
	return ranks


## {passives: allocation, benefits: ranks, shares} for a class and preset name; {} when the file is invalid or has no such preset (`problem_out` gets why).
static func resolve(class_id: String, name: String, problem_out: Array[String], path: String = PATH) -> Dictionary:
	var data: Dictionary = read(path)
	if data.is_empty():
		problem_out.append("data/sim_accounts.json could not be read")
		return {}
	problem_out.append_array(problems(data))
	if not problem_out.is_empty():
		return {}
	if not PRESETS.has(name):
		problem_out.append("-Account must be one of %s, got '%s'" % [", ".join(PRESETS), name])
		return {}
	var presets: Dictionary = (data["classes"] as Dictionary).get(class_id, {})
	if not presets.has(name):
		problem_out.append("-Account %s has no preset for class '%s'" % [name, class_id])
		return {}
	var preset: Dictionary = presets[name]
	return {"passives": allocation_of(preset), "benefits": ranks_of(preset), "shares": int(preset["shares"])}
