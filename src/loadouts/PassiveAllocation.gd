class_name PassiveAllocation
extends RefCounted
## META2a: a loadout's passive picks and the legality check (docs/META.md sections 3a and 4). Pure over plain data, so the HQ screen (META3) calls the same functions.
##
## The stored shape, `LoadoutCheck` entry key `passive_allocation`:
##   version 2: {version: 2, trees: {<tree id>: [<node id>, ...]}}      the start node is always owned and never listed
##   version 1: {version: 1}                                            the reserved empty field (before META2a); it loads as {version: 2, trees: {}}
## `normalised` is the migration. `shape_problems` checks only the shape (what a file may hold); whether the picks are legal against the current trees and wallet is `check`,
## run when a run starts, so a changed tree or a spent wallet costs the loadout its passives and logs why, never its deck.
##
## `check(allocation, budget, context)` rules, each rejection starts with its rule name:
##   unknown_tree  the tree id is not loaded.        unknown_node  a node id is not in that tree.        duplicate  a node is listed twice.
##   scope         the tree is not this loadout's class or element tree, or two trees of one scope (only when `context` names a class / element).
##   adjacency     every owned node must link to the start through owned nodes (the start is free): you buy only next to what you own.
##   choice_group  at most one owned node per choice_group.
##   cap           a tree's spend is at most its `spend_cap_pct` of the tree's full cost.
##   budget        the total spend over all trees is at most `budget` (the wallet minus Benefits, META.md section 4; -1 = not checked).

const VERSION := 2
const RULES: Array[String] = ["unknown_tree", "unknown_node", "duplicate", "scope", "adjacency", "choice_group", "cap", "budget"]


## A fresh, empty allocation.
static func empty() -> Dictionary:
	return {"version": VERSION, "trees": {}}


## An allocation of `nodes_by_tree` ({tree id: [node ids]}).
static func make(nodes_by_tree: Dictionary) -> Dictionary:
	var trees: Dictionary = {}
	for tree_id: Variant in nodes_by_tree.keys():
		var ids: Array[String] = []
		for node_id: Variant in (nodes_by_tree[tree_id] as Array):
			ids.append(String(node_id))
		trees[String(tree_id)] = ids
	return {"version": VERSION, "trees": trees}


## Problems with the stored shape (empty = readable). Does not look at the trees.
static func shape_problems(value: Variant) -> Array[String]:
	var problems: Array[String] = []
	if typeof(value) != TYPE_DICTIONARY or not UserJson.is_whole((value as Dictionary).get("version")) or int((value as Dictionary)["version"]) < 1:
		problems.append("passive_allocation must be an object with a whole-number version")
		return problems
	var data: Dictionary = value
	var version: int = int(data["version"])
	if version == 1:
		for key: Variant in data.keys():
			if String(key) != "version":
				problems.append("passive_allocation (version 1) has an unknown key '%s'" % str(key))
		return problems
	if version != VERSION:
		problems.append("passive_allocation version %d is newer than this game reads (%d)" % [version, VERSION])
		return problems
	for key: Variant in data.keys():
		if not ["version", "trees"].has(String(key)):
			problems.append("passive_allocation has an unknown key '%s'" % str(key))
	if typeof(data.get("trees")) != TYPE_DICTIONARY:
		problems.append("passive_allocation.trees must be an object {tree id: [node ids]}")
		return problems
	for tree_id: Variant in (data["trees"] as Dictionary).keys():
		var list: Variant = (data["trees"] as Dictionary)[tree_id]
		if typeof(list) != TYPE_ARRAY:
			problems.append("passive_allocation.trees['%s'] must be a list of node ids" % str(tree_id))
			continue
		for node_id: Variant in (list as Array):
			if typeof(node_id) != TYPE_STRING:
				problems.append("passive_allocation.trees['%s'] holds an entry that is not a node id" % str(tree_id))
				break
	return problems


## A clean version-2 copy of a readable allocation (a version 1 migrates to no nodes; ids become strings). Call only when shape_problems is empty.
static func normalised(value: Dictionary) -> Dictionary:
	if int(value["version"]) < VERSION:
		return empty()
	var nodes_by_tree: Dictionary = {}
	for tree_id: Variant in (value["trees"] as Dictionary).keys():
		nodes_by_tree[String(tree_id)] = (value["trees"] as Dictionary)[tree_id]
	return make(nodes_by_tree)


## True when the allocation owns no node.
static func is_empty(allocation: Dictionary) -> bool:
	for list: Variant in (allocation.get("trees", {}) as Dictionary).values():
		if not (list as Array).is_empty():
			return false
	return true


## The shares the wallet leaves a loadout: the wallet minus what Company Benefits hold (META5a).
static func budget_for(profile: PlayerProfile) -> int:
	return maxi(profile.shares_wallet - benefits_held(profile), 0)


static func benefits_held(profile: PlayerProfile) -> int:
	return Benefits.held(profile.benefit_ranks)


## What one tree's picks cost (the start node is free). Unknown nodes count 0 (check names them).
static func spend_of(tree: Dictionary, node_ids: Array) -> int:
	var by_id: Dictionary = PassiveTree.nodes_by_id(tree)
	var total: int = 0
	for node_id: Variant in node_ids:
		if by_id.has(String(node_id)):
			total += PassiveTree.node_cost(by_id[String(node_id)])
	return total


## The full verdict. `trees` is {tree id: tree} (empty = the loaded TreeDatabase). `context`: {character_id, element} to enforce the loadout's own class and element
## trees. Returns {ok: bool, problems: Array[Dictionary {rule, tree, node, message}], messages: Array[String], spend: {tree id: shares}, caps: {tree id: shares}, total: int}.
static func check(allocation: Dictionary, budget: int, context: Dictionary = {}, trees: Dictionary = {}) -> Dictionary:
	var table: Dictionary = trees if not trees.is_empty() else TreeDatabase.all_trees()
	var problems: Array[Dictionary] = []
	var spend: Dictionary = {}
	var caps: Dictionary = {}
	var total: int = 0
	var scope_seen: Dictionary = {}
	var listed: Dictionary = allocation.get("trees", {}) if typeof(allocation.get("trees")) == TYPE_DICTIONARY else {}
	var tree_ids: Array = listed.keys()
	tree_ids.sort()
	for key: Variant in tree_ids:
		var tree_id: String = String(key)
		var picks: Array = listed[key]
		if picks.is_empty():
			continue
		if not table.has(tree_id):
			problems.append(_problem("unknown_tree", tree_id, "", "unknown_tree: no tree '%s'" % tree_id))
			continue
		var tree: Dictionary = table[tree_id]
		_check_scope(tree, context, scope_seen, problems)
		var tree_spend: int = _check_tree(tree, picks, problems)
		spend[tree_id] = tree_spend
		caps[tree_id] = PassiveTree.cap_shares(tree)
		total += tree_spend
		if tree_spend > int(caps[tree_id]):
			problems.append(_problem("cap", tree_id, "", "cap: tree '%s' spends %d, over its cap of %d (%d%% of %d)" % [tree_id, tree_spend, int(caps[tree_id]), int(tree.get("spend_cap_pct", 0)), PassiveTree.full_cost(tree)]))
	if budget >= 0 and total > budget:
		problems.append(_problem("budget", "", "", "budget: the picks cost %d shares, over the %d you can spend" % [total, budget]))
	var messages: Array[String] = []
	for problem: Dictionary in problems:
		messages.append(String(problem["message"]))
	return {"ok": problems.is_empty(), "problems": problems, "messages": messages, "spend": spend, "caps": caps, "total": total}


## Could `node_id` of `tree_id` be added to `allocation` now? Returns {ok, rule, message} ("" when ok): the first rule the allocation with that node would break
## (for the HQ screen's greyed-out nodes, with the rule as the reason).
static func can_add(allocation: Dictionary, tree_id: String, node_id: String, budget: int, context: Dictionary = {}, trees: Dictionary = {}) -> Dictionary:
	var next: Dictionary = make(allocation.get("trees", {}))
	var list: Array = (next["trees"] as Dictionary).get(tree_id, [])
	if list.has(node_id):
		return {"ok": false, "rule": "duplicate", "message": "duplicate: node '%s' is already owned" % node_id}
	list.append(node_id)
	(next["trees"] as Dictionary)[tree_id] = list
	var verdict: Dictionary = check(next, budget, context, trees)
	if bool(verdict["ok"]):
		return {"ok": true, "rule": "", "message": ""}
	var first: Dictionary = (verdict["problems"] as Array)[0]
	return {"ok": false, "rule": String(first["rule"]), "message": String(first["message"])}


static func _problem(rule: String, tree_id: String, node_id: String, message: String) -> Dictionary:
	return {"rule": rule, "tree": tree_id, "node": node_id, "message": message}


static func _check_scope(tree: Dictionary, context: Dictionary, scope_seen: Dictionary, problems: Array[Dictionary]) -> void:
	var tree_id: String = String(tree["id"])
	var scope: String = String(tree["scope"])
	if scope_seen.has(scope):
		problems.append(_problem("scope", tree_id, "", "scope: a loadout takes one %s tree; '%s' and '%s' are both %s trees" % [scope, String(scope_seen[scope]), tree_id, scope]))
	scope_seen[scope] = tree_id
	var wanted: String = String(context.get("character_id" if scope == "class" else "element", ""))
	if not wanted.is_empty() and String(tree["owner"]) != wanted:
		problems.append(_problem("scope", tree_id, "", "scope: tree '%s' is the %s tree of '%s', not this loadout's (%s)" % [tree_id, scope, String(tree["owner"]), wanted]))


## Adjacency, duplicates, unknown nodes and choice groups for one tree; returns what the picks cost.
static func _check_tree(tree: Dictionary, picks: Array, problems: Array[Dictionary]) -> int:
	var tree_id: String = String(tree["id"])
	var by_id: Dictionary = PassiveTree.nodes_by_id(tree)
	var start: String = PassiveTree.start_id(tree)
	var owned: Dictionary = {}
	var spend: int = 0
	for pick: Variant in picks:
		var node_id: String = String(pick)
		if not by_id.has(node_id):
			problems.append(_problem("unknown_node", tree_id, node_id, "unknown_node: tree '%s' has no node '%s'" % [tree_id, node_id]))
		elif node_id == start:
			continue  # the start is always owned and free; listing it changes nothing
		elif owned.has(node_id):
			problems.append(_problem("duplicate", tree_id, node_id, "duplicate: node '%s' is listed twice" % node_id))
		else:
			owned[node_id] = true
			spend += PassiveTree.node_cost(by_id[node_id])
	var connected: Dictionary = PassiveTree.reachable(by_id, start, _with_start(owned, start))
	var groups: Dictionary = {}
	var ids: Array = owned.keys()
	ids.sort()
	for node_id: String in ids:
		if not connected.has(node_id):
			problems.append(_problem("adjacency", tree_id, node_id, "adjacency: node '%s' of tree '%s' does not connect to the start through owned nodes" % [node_id, tree_id]))
		var group: String = String((by_id[node_id] as Dictionary).get("choice_group", ""))
		if not group.is_empty():
			if groups.has(group):
				problems.append(_problem("choice_group", tree_id, node_id, "choice_group: '%s' and '%s' are both in the group '%s'; choose one" % [String(groups[group]), node_id, group]))
			else:
				groups[group] = node_id
	return spend


static func _with_start(owned: Dictionary, start: String) -> Dictionary:
	var allowed: Dictionary = owned.duplicate()
	allowed[start] = true
	return allowed
