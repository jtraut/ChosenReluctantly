class_name RelicArgs
extends RefCounted
## Parsing and checking of the relic launch arguments (`--relics`, `--relic-offer`), shared by the game and the sims.


## "a+b,c" -> ["a", "b", "c"] ("+" too, because capture_screenshot.ps1 splits its -Extra values on commas).
static func parse_ids(text: String) -> Array[String]:
	var ids: Array[String] = []
	for part: String in text.replace("+", ",").split(",", false):
		ids.append(part.strip_edges())
	return ids


## Problems with a list of relic ids (empty = fine): at least one, all known, none twice, and at most `max_count` when that is above 0.
static func id_problems(flag: String, ids: Array[String], max_count: int) -> Array[String]:
	var problems: Array[String] = []
	if ids.is_empty():
		problems.append("%s needs relic ids, as %s=<relic>+<relic> (known: %s)" % [flag, flag, ", ".join(RelicDatabase.ids())])
	if max_count > 0 and ids.size() > max_count:
		problems.append("%s lists %d relics but an offer holds %d" % [flag, ids.size(), max_count])
	var seen: Dictionary = {}
	for id: String in ids:
		if not RelicDatabase.has_relic(id):
			problems.append("%s: unknown relic '%s' (known: %s)" % [flag, id, ", ".join(RelicDatabase.ids())])
		elif seen.has(id):
			problems.append("%s: '%s' is listed twice" % [flag, id])
		seen[id] = true
	return problems


## META2a: `--passives=<tree>:<node>+<node>` (";" between trees) -> an allocation {version, trees}. Problems (empty = fine) are the shape and unknown trees and nodes; the legality rules
## (adjacency, choice group, cap, scope) are PassiveAllocation.check's and run when the run starts.
static func parse_passives(text: String) -> Dictionary:
	var by_tree: Dictionary = {}
	for part: String in text.split(";", false):
		var pieces: PackedStringArray = part.split(":", false, 1)
		if pieces.size() != 2:
			return {}
		by_tree[pieces[0].strip_edges()] = parse_ids(pieces[1])
	return PassiveAllocation.make(by_tree)


static func passive_problems(allocation: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	if (allocation.get("trees", {}) as Dictionary).is_empty():
		problems.append("--passives needs <tree>:<node>+<node>, as --passives=%s:<node>+<node> (loaded trees: %s)" % ["<tree>", ", ".join(TreeDatabase.ids())])
		return problems
	var verdict: Dictionary = PassiveAllocation.check(allocation, -1)
	for message: String in verdict["messages"]:
		problems.append("--passives: " + message)
	return problems
