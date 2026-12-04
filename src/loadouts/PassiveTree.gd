class_name PassiveTree
extends RefCounted
## META2a: the passive tree format and its validator (docs/META.md sections 3 and 3a). Pure over plain data: `validate` takes a parsed tree and the relic list, so tests feed it anything.
##
## A tree is one JSON file (`data/trees/<id>.json`, id = file name):
##   {id, name, scope: "class"|"element", owner: <pool id>, spend_cap_pct: 50..75, nodes: [node...]}
## A node: {id, kind: "start"|"small"|"notable"|"keystone", name, links: [node ids], cost?, choice_group?, rule_text, effect: {modifiers?, triggers?}}
##   - `cost` is optional: the default comes from data/meta.json `node_costs` (10 / 30 / 60). The start node is free and always owned.
##   - A small's `effect` is `modifiers` only (StatModifiers entries on existing stats, the relic modifier format). A notable or keystone's `effect` is the relic rule format
##     (BUILD_DEPTH 4.2: `modifiers` and `triggers`), so it needs no new engine code. It is NOT a relic: it never enters RunState.relics (see PassiveStart).
##   - `choice_group` makes the node one of a choose-one set: only one node of a group can be owned.
## The cap (`spend_cap_pct`) is of the tree's full cost, so it scales when a tree grows. The validator makes sure the cap is below the full cost.

const KINDS: Array[String] = ["start", "small", "notable", "keystone"]
const SCOPES: Array[String] = ["class", "element"]
const TOP_KEYS: Array[String] = ["id", "name", "scope", "owner", "spend_cap_pct", "nodes"]
const NODE_KEYS: Array[String] = ["id", "kind", "name", "links", "cost", "choice_group", "rule_text", "effect", "ui_pos"]
const EFFECT_KEYS: Array[String] = ["modifiers", "triggers"]
const START_KIND := "start"
const MIN_CAP_PCT := 50
const MAX_CAP_PCT := 75
const DEFAULT_CAP_PCT := 60


## Problems with one parsed tree (empty = fine). `expected_id` is the file name ("" skips that check); `relics` are the shipped relic dictionaries a notable must not copy.
static func validate(data: Variant, expected_id: String = "", relics: Array = []) -> Array[String]:
	var errors: Array[String] = []
	if typeof(data) != TYPE_DICTIONARY:
		errors.append("a tree file must be a JSON object")
		return errors
	var tree: Dictionary = data
	for key: Variant in tree.keys():
		if not TOP_KEYS.has(String(key)):
			errors.append("unknown key '%s'" % str(key))
	_validate_identity(tree, expected_id, errors)
	var nodes_value: Variant = tree.get("nodes")
	if typeof(nodes_value) != TYPE_ARRAY or (nodes_value as Array).is_empty():
		errors.append("'nodes' must be a non-empty array")
		return errors
	var by_id: Dictionary = {}
	for i in range((nodes_value as Array).size()):
		var node_value: Variant = (nodes_value as Array)[i]
		if typeof(node_value) != TYPE_DICTIONARY:
			errors.append("nodes[%d] must be an object" % i)
			continue
		_validate_node(tree, node_value, i, by_id, errors)
	_validate_links(by_id, errors)
	_validate_start_and_reach(by_id, errors)
	_validate_groups(by_id, errors)
	_validate_cap(tree, by_id, errors)
	_validate_copies(tree, by_id, relics, errors)
	return errors


static func _validate_identity(tree: Dictionary, expected_id: String, errors: Array[String]) -> void:
	var id: Variant = tree.get("id")
	if typeof(id) != TYPE_STRING or String(id).is_empty():
		errors.append("'id' must be a non-empty string")
	elif expected_id != "" and String(id) != expected_id:
		errors.append("'id' is '%s' but the file name says '%s'" % [String(id), expected_id])
	elif not String(id).is_valid_identifier():
		errors.append("'id' must be letters, digits and underscores only")
	if typeof(tree.get("name")) != TYPE_STRING or String(tree["name"]).is_empty():
		errors.append("'name' must be a non-empty string")
	var scope: Variant = tree.get("scope")
	if typeof(scope) != TYPE_STRING or not SCOPES.has(String(scope)):
		errors.append("'scope' must be one of %s" % [SCOPES])
	var owner: Variant = tree.get("owner")
	if typeof(owner) != TYPE_STRING or not PoolDatabase.has(String(owner)):
		errors.append("'owner' must be a known pool id (a class or an element)")
	elif typeof(scope) == TYPE_STRING and String(PoolDatabase.get_definition(String(owner)).get("kind", "")) != String(scope):
		errors.append("'owner' '%s' is not a %s pool" % [String(owner), String(scope)])


static func _validate_node(tree: Dictionary, node: Dictionary, index: int, by_id: Dictionary, errors: Array[String]) -> void:
	var label: String = "nodes[%d]" % index
	for key: Variant in node.keys():
		if not NODE_KEYS.has(String(key)):
			errors.append("%s: unknown key '%s'" % [label, str(key)])
	var id: Variant = node.get("id")
	if typeof(id) != TYPE_STRING or not String(id).is_valid_identifier():
		errors.append("%s: 'id' must be letters, digits and underscores only" % label)
		return
	label = "node '%s'" % String(id)
	if by_id.has(String(id)):
		errors.append("%s: duplicate node id" % label)
		return
	by_id[String(id)] = node
	var kind: Variant = node.get("kind")
	if typeof(kind) != TYPE_STRING or not KINDS.has(String(kind)):
		errors.append("%s: 'kind' must be one of %s" % [label, KINDS])
		return
	if typeof(node.get("name")) != TYPE_STRING or String(node["name"]).is_empty():
		errors.append("%s: 'name' must be a non-empty string" % label)
	if typeof(node.get("links")) != TYPE_ARRAY:
		errors.append("%s: 'links' must be an array of node ids" % label)
	else:
		for link: Variant in (node["links"] as Array):
			if typeof(link) != TYPE_STRING:
				errors.append("%s: 'links' must hold node ids (strings)" % label)
	if node.has("choice_group") and (typeof(node["choice_group"]) != TYPE_STRING or not String(node["choice_group"]).is_valid_identifier()):
		errors.append("%s: 'choice_group' must be a name of letters, digits and underscores" % label)
	if node.has("ui_pos"):  # META3a: an optional layout hint for the HQ screen, [x, y], numbers only (any value, ux decides the scale)
		var pos: Variant = node["ui_pos"]
		if typeof(pos) != TYPE_ARRAY or (pos as Array).size() != 2 or not _is_number((pos as Array)[0]) or not _is_number((pos as Array)[1]):
			errors.append("%s: 'ui_pos' must be [x, y], two numbers" % label)
	if node.has("cost"):
		var cost: Variant = node["cost"]
		if not UserJson.is_whole(cost) or int(cost) < 1:
			errors.append("%s: 'cost' must be a whole number from 1" % label)
		elif String(kind) == START_KIND:
			errors.append("%s: the start node is free; it has no 'cost'" % label)
	var rule: Variant = node.get("rule_text")
	if String(kind) != START_KIND:
		if typeof(rule) != TYPE_STRING or String(rule).strip_edges().is_empty():
			errors.append("%s: 'rule_text' must be a non-empty string (the effect in one plain line)" % label)
		elif String(rule).contains("\n") or String(rule).length() > RelicSchema.MAX_RULE_TEXT_LENGTH:
			errors.append("%s: 'rule_text' must be one line of at most %d characters" % [label, RelicSchema.MAX_RULE_TEXT_LENGTH])
	_validate_effect(tree, node, String(kind), label, errors)


static func _validate_effect(tree: Dictionary, node: Dictionary, kind: String, label: String, errors: Array[String]) -> void:
	if kind == START_KIND:
		if node.has("effect") and not (typeof(node["effect"]) == TYPE_DICTIONARY and (node["effect"] as Dictionary).is_empty()):
			errors.append("%s: the start node has no effect" % label)
		return
	var effect: Variant = node.get("effect")
	if typeof(effect) != TYPE_DICTIONARY:
		errors.append("%s: 'effect' must be an object {modifiers, triggers}" % label)
		return
	for key: Variant in (effect as Dictionary).keys():
		if not EFFECT_KEYS.has(String(key)):
			errors.append("%s: effect has an unknown key '%s'" % [label, str(key)])
	if kind == "small" and (effect as Dictionary).has("triggers"):
		errors.append("%s: a small node is stat modifiers only (no 'triggers'); a trigger makes it a notable" % label)
	for modifier: Variant in ((effect as Dictionary).get("modifiers", []) as Array) if typeof((effect as Dictionary).get("modifiers", [])) == TYPE_ARRAY else []:
		if typeof(modifier) == TYPE_DICTIONARY and (modifier as Dictionary).has("per_run_stat"):
			errors.append("%s: 'per_run_stat' is not supported in a passive node (its numbers are fixed at the run start)" % label)
	# Everything else is the relic validator's job: build the node as a relic and let RelicSchema check the modifiers and triggers (so the stats, the max_hp rule and the events are the relic ones).
	for problem: String in RelicSchema.validate(as_relic(String(tree.get("id", "tree")), node), ""):
		if not problem.contains("'id'") and not problem.contains("'pool'") and not problem.contains("rarity") and not problem.contains("sources") and not problem.contains("flavor_text"):
			errors.append("%s: %s" % [label, problem])


static func _validate_links(by_id: Dictionary, errors: Array[String]) -> void:
	for id: String in by_id.keys():
		var node: Dictionary = by_id[id]
		if typeof(node.get("links")) != TYPE_ARRAY:
			continue
		var seen: Dictionary = {}
		for link: Variant in (node["links"] as Array):
			if typeof(link) != TYPE_STRING:
				continue
			var other: String = String(link)
			if other == id:
				errors.append("node '%s' links to itself" % id)
			elif seen.has(other):
				errors.append("node '%s' lists the link '%s' twice" % [id, other])
			elif not by_id.has(other):
				errors.append("node '%s' links to '%s', which does not exist" % [id, other])
			elif typeof((by_id[other] as Dictionary).get("links")) == TYPE_ARRAY and not ((by_id[other] as Dictionary)["links"] as Array).has(id):
				errors.append("node '%s' links to '%s', which does not link back (links are two-way)" % [id, other])
			seen[other] = true


static func _validate_start_and_reach(by_id: Dictionary, errors: Array[String]) -> void:
	var starts: Array[String] = []
	for id: String in by_id.keys():
		if String((by_id[id] as Dictionary).get("kind", "")) == START_KIND:
			starts.append(id)
	if starts.size() != 1:
		errors.append("a tree needs exactly one start node (found %d)" % starts.size())
		return
	var reached: Dictionary = reachable(by_id, starts[0])
	var lost: Array[String] = []
	for id: String in by_id.keys():
		if not reached.has(id):
			lost.append(id)
	lost.sort()
	if not lost.is_empty():
		errors.append("nodes not reachable from the start: %s" % ", ".join(lost))


static func _validate_groups(by_id: Dictionary, errors: Array[String]) -> void:
	var groups: Dictionary = {}
	for id: String in by_id.keys():
		var node: Dictionary = by_id[id]
		if node.has("choice_group") and typeof(node["choice_group"]) == TYPE_STRING:
			if String(node.get("kind", "")) == START_KIND:
				errors.append("the start node cannot be in a choice_group")
			var members: Array = groups.get(String(node["choice_group"]), [])
			members.append(id)
			groups[String(node["choice_group"])] = members
	for group: String in groups.keys():
		if (groups[group] as Array).size() < 2:
			errors.append("choice_group '%s' has %d node; a group needs 2 or more" % [group, (groups[group] as Array).size()])


static func _validate_cap(tree: Dictionary, by_id: Dictionary, errors: Array[String]) -> void:
	var pct: Variant = tree.get("spend_cap_pct")
	if not UserJson.is_whole(pct) or int(pct) < MIN_CAP_PCT or int(pct) > MAX_CAP_PCT:
		errors.append("spend_cap_pct must be a whole number from %d to %d" % [MIN_CAP_PCT, MAX_CAP_PCT])
		return
	var full: int = full_cost(tree)
	if full <= 0 or cap_shares(tree) >= full:
		errors.append("spend_cap_pct %d gives a cap of %d, which is not below the tree's full cost of %d" % [int(pct), cap_shares(tree), full])


static func _validate_copies(tree: Dictionary, by_id: Dictionary, relics: Array, errors: Array[String]) -> void:
	var shipped: Dictionary = {}
	for relic: Variant in relics:
		if typeof(relic) == TYPE_DICTIONARY:
			var rule: String = rule_key(relic)
			if not rule.is_empty():
				shipped[rule] = String((relic as Dictionary).get("id", ""))
	for id: String in by_id.keys():
		var node: Dictionary = by_id[id]
		if not ["notable", "keystone"].has(String(node.get("kind", ""))) or typeof(node.get("effect")) != TYPE_DICTIONARY:
			continue
		var key: String = rule_key(node["effect"])
		if shipped.has(key):
			errors.append("node '%s' copies the rule of relic '%s' exactly (a run could get it twice); change it" % [id, String(shipped[key])])


# ---- helpers (the allocation check and the run start use them) ----

static func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


## {node id: node dictionary} for a valid tree.
static func nodes_by_id(tree: Dictionary) -> Dictionary:
	var by_id: Dictionary = {}
	for node: Variant in (tree.get("nodes", []) as Array):
		by_id[String((node as Dictionary)["id"])] = node
	return by_id


static func start_id(tree: Dictionary) -> String:
	for node: Variant in (tree.get("nodes", []) as Array):
		if String((node as Dictionary).get("kind", "")) == START_KIND:
			return String((node as Dictionary)["id"])
	return ""


## What a node costs: its own `cost`, else the data default of its kind (the start node is 0).
static func node_cost(node: Dictionary) -> int:
	if String(node.get("kind", "")) == START_KIND:
		return 0
	if node.has("cost"):
		var raw: Variant = node["cost"]
		# A non-numeric cost is reported by the validator; count it as 0 here instead of crashing.
		if typeof(raw) == TYPE_INT or typeof(raw) == TYPE_FLOAT:
			return int(raw)
		return 0
	return MetaConfig.node_cost(String(node.get("kind", "")))


static func full_cost(tree: Dictionary) -> int:
	var total: int = 0
	for node: Variant in (tree.get("nodes", []) as Array):
		if typeof(node) == TYPE_DICTIONARY:
			total += node_cost(node)
	return total


## The most shares a loadout can spend on this tree: `spend_cap_pct` of the full cost, rounded down.
static func cap_shares(tree: Dictionary) -> int:
	return full_cost(tree) * int(tree.get("spend_cap_pct", DEFAULT_CAP_PCT)) / 100


## Ids reachable from `from_id` along links (a Dictionary used as a set).
static func reachable(by_id: Dictionary, from_id: String, allowed: Dictionary = {}) -> Dictionary:
	var seen: Dictionary = {from_id: true}
	var queue: Array[String] = [from_id]
	while not queue.is_empty():
		var id: String = queue.pop_front()
		var links: Variant = (by_id.get(id, {}) as Dictionary).get("links", [])
		if typeof(links) != TYPE_ARRAY:
			continue
		for link: Variant in (links as Array):
			var other: String = String(link)
			if seen.has(other) or not by_id.has(other) or (not allowed.is_empty() and not allowed.has(other)):
				continue
			seen[other] = true
			queue.append(other)
	return seen


## A node as a relic dictionary (the relic rule format), so RelicSchema validates it and a second RelicManager can run it. The id is "passive_<tree>_<node>".
static func as_relic(tree_id: String, node: Dictionary) -> Dictionary:
	var effect: Dictionary = node.get("effect", {}) if typeof(node.get("effect")) == TYPE_DICTIONARY else {}
	return {
		"id": relic_id(tree_id, String(node.get("id", ""))), "name": String(node.get("name", "")), "pool": "neutral", "rarity": "tier1", "sources": ["starter"], "keywords": [],
		"modifiers": effect.get("modifiers", []), "triggers": effect.get("triggers", []), "rule_text": String(node.get("rule_text", "")), "flavor_text": "",
	}


static func relic_id(tree_id: String, node_id: String) -> String:
	return "passive_%s_%s" % [tree_id, node_id]


## A canonical text of a rule's modifiers and triggers (numbers normalised: JSON gives 10 and 10.0 alike), "" when it has neither. Two rules with the same key are the same rule.
static func rule_key(source: Dictionary) -> String:
	var modifiers: Variant = source.get("modifiers", [])
	var triggers: Variant = source.get("triggers", [])
	if (typeof(modifiers) == TYPE_ARRAY and (modifiers as Array).is_empty()) and (typeof(triggers) == TYPE_ARRAY and (triggers as Array).is_empty()):
		return ""
	return JSON.stringify({"modifiers": _canon(modifiers), "triggers": _canon(triggers)}, "", true)


static func _canon(value: Variant) -> Variant:
	match typeof(value):
		TYPE_FLOAT:
			return int(value) if float(value) == floorf(float(value)) and absf(float(value)) < 1.0e15 else value
		TYPE_ARRAY:
			var list: Array = []
			for item: Variant in (value as Array):
				list.append(_canon(item))
			return list
		TYPE_DICTIONARY:
			var table: Dictionary = {}
			for key: Variant in (value as Dictionary).keys():
				table[key] = _canon((value as Dictionary)[key])
			return table
	return value
