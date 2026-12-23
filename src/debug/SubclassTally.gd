class_name SubclassTally
extends RefCounted
## SC1b qa / SC2a: the wave sim's subclass pick tally (picks per subclass id, and skips), for the "dominates or is never picked" check. Pure; no scene.

const SKIP_KEY := "(skip)"


## Counts one resolved pick option id ("subclass:<id>" or the skip id) into `tally`; anything else is ignored.
static func record(tally: Dictionary, option_id: String) -> void:
	var key: String = ""
	if option_id.begins_with(SubclassPick.OPTION_PREFIX):
		key = option_id.substr(SubclassPick.OPTION_PREFIX.length())
	elif option_id == SubclassPick.SKIP_ID:
		key = SKIP_KEY
	if key == "":
		return
	tally[key] = int(tally.get(key, 0)) + 1


## "arcanist 3, (skip) 1" in id order, or "none" when nothing was picked or skipped.
static func line(tally: Dictionary) -> String:
	if tally.is_empty():
		return "none"
	var keys: Array = tally.keys()
	keys.sort()
	var parts: Array[String] = []
	for key: Variant in keys:
		parts.append("%s %d" % [str(key), int(tally[key])])
	return ", ".join(parts)


## SC3d: why `--sim-subclass=<id>` can't be forced for `character_id` ("" = fine): an unknown id, or a subclass of another class or element.
static func forced_problem(subclass_id: String, character_id: String) -> String:
	if not SubclassDatabase.has_subclass(subclass_id):
		return "-Subclass: unknown subclass '%s' (known: %s)" % [subclass_id, ", ".join(SubclassDatabase.ids())]
	var parent: String = String(SubclassDatabase.get_subclass(subclass_id).get("parent", ""))
	if parent != CharacterDatabase.class_pool(character_id) and parent != CharacterDatabase.element_pool(character_id):
		return "-Subclass: '%s' belongs to '%s', not to the %s" % [subclass_id, parent, character_id]
	return ""


## SC3d: the pick option to take: the forced subclass when it is on offer, else `drawn` (the random pick, already drawn).
static func forced_choice(picks: Array[Dictionary], forced: String, drawn: String) -> String:
	var wanted: String = SubclassPick.OPTION_PREFIX + forced
	for option: Dictionary in picks:
		if forced != "" and String(option["id"]) == wanted:
			return wanted
	return drawn
