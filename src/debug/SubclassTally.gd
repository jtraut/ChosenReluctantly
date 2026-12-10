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
