class_name PassiveStart
extends RefCounted
## META2a: turns a loadout's passive_allocation into the power a run starts with, once (docs/META.md section 6: "each run reads them once into its stats").
##
## `apply` checks the allocation (PassiveAllocation.check) and, only when it is legal, writes a SNAPSHOT into the RunState: `state.passives` (one entry per owned node: its modifiers and
## triggers, copied from the tree at that moment) and `state.passive_max_hp` (the max HP smalls, added once to the starting HP). The snapshot is saved with the run, and a resumed run reads
## the snapshot, never the tree or the profile again, so a run keeps the power it started with whatever happens to the wallet or the trees meanwhile.
##
## Notables and keystones are NOT relics: they never enter `state.relics`, so the 20-relic cap, the act summary's "relics: N", relic-count triggers and the sim's relic medians do not see them.
## The run runs them through a second RelicManager ("PassiveRules", RunController._setup_passives), which has no UI connection.
## An illegal allocation applies nothing and logs why (a warning), and the run starts as if it had none.
##
## Nothing here runs for an empty allocation, so a run with no passives creates no node and draws no random number.

const ENTRY_KEYS: Array[String] = ["id", "tree", "node", "kind", "name", "rule_text", "modifiers", "triggers"]


## Applies `allocation` to a fresh `state`. `budget` is the shares the loadout can spend (PassiveAllocation.budget_for; -1 = not checked, the debug flag). `context` is
## {character_id, element} (the loadout's own class and element trees only). Returns the messages of the rules broken (empty = applied or nothing to apply).
static func apply(state: RunState, allocation: Dictionary, budget: int, context: Dictionary = {}, trees: Dictionary = {}) -> Array[String]:
	var none: Array[String] = []
	if PassiveAllocation.is_empty(allocation):
		return none
	var verdict: Dictionary = PassiveAllocation.check(allocation, budget, context, trees)
	if not bool(verdict["ok"]):
		var messages: Array[String] = []
		messages.assign(verdict["messages"])
		push_warning("Passives not applied (the loadout starts without them): " + "; ".join(messages))
		return messages
	var table: Dictionary = trees if not trees.is_empty() else TreeDatabase.all_trees()
	state.passives = entries_for(allocation, table)
	state.passive_max_hp = max_hp_of(state.passives)
	for line: String in applied_lines(state.passives, table):
		print(line)
	return none


## The run-start log lines, one per tree: "Passives applied: <tree> <n> nodes (<spend> shares)". Empty for no passives, so quiet runs stay quiet.
static func applied_lines(entries: Array[Dictionary], trees: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var counts: Dictionary = {}
	var owned: Dictionary = {}
	for entry: Dictionary in entries:
		var tree_id: String = String(entry["tree"])
		counts[tree_id] = int(counts.get(tree_id, 0)) + 1
		if not owned.has(tree_id):
			owned[tree_id] = []
		(owned[tree_id] as Array).append(String(entry["node"]))
	var tree_ids: Array = counts.keys()
	tree_ids.sort()
	for key: Variant in tree_ids:
		var tree_id: String = String(key)
		var spend: int = PassiveAllocation.spend_of(trees[tree_id], owned[tree_id]) if trees.has(tree_id) else 0
		lines.append("Passives applied: %s %d nodes (%d shares)" % [tree_id, int(counts[tree_id]), spend])
	return lines


## The snapshot entries of a legal allocation, in a fixed order (tree ids sorted, nodes in the tree's own order).
static func entries_for(allocation: Dictionary, trees: Dictionary) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var listed: Dictionary = allocation["trees"]
	var tree_ids: Array = listed.keys()
	tree_ids.sort()
	for key: Variant in tree_ids:
		var tree: Dictionary = trees[String(key)]
		var owned: Array = listed[key]
		for node: Variant in (tree["nodes"] as Array):
			var data: Dictionary = node
			if not owned.has(String(data["id"])) or String(data["kind"]) == PassiveTree.START_KIND:
				continue
			var effect: Dictionary = data["effect"]
			entries.append({
				"id": PassiveTree.relic_id(String(tree["id"]), String(data["id"])), "tree": String(tree["id"]), "node": String(data["id"]), "kind": String(data["kind"]),
				"name": String(data["name"]), "rule_text": String(data["rule_text"]),
				"modifiers": (effect.get("modifiers", []) as Array).duplicate(true), "triggers": (effect.get("triggers", []) as Array).duplicate(true),
			})
	return entries


## The relic-format dictionary a snapshot entry runs as (for a RelicManager catalog and RelicSchema).
static func relic_of(entry: Dictionary) -> Dictionary:
	return {
		"id": String(entry["id"]), "name": String(entry["name"]), "pool": "neutral", "rarity": "tier1", "sources": ["starter"], "keywords": [],
		"modifiers": entry["modifiers"], "triggers": entry["triggers"], "rule_text": String(entry["rule_text"]), "flavor_text": "",
	}


## The run-level max HP the snapshot adds once (RunMaxHp: the one stat a RelicManager never applies per room).
static func max_hp_of(entries: Array) -> float:
	var total: float = 0.0
	for entry: Variant in entries:
		total += RunMaxHp.flat_amount(relic_of(entry))
	return total


## Reads a saved `passives` list (RunState.from_dict). Entries that are not valid snapshot entries are dropped with an error, never half-applied.
static func entries_of(value: Variant) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if typeof(value) != TYPE_ARRAY:
		push_error("RunState.from_dict: 'passives' must be an array; using none")
		return entries
	for item: Variant in (value as Array):
		var reason: String = entry_problem(item)
		if reason.is_empty():
			entries.append((item as Dictionary).duplicate(true))
		else:
			push_error("RunState.from_dict: a 'passives' entry is invalid (%s); dropped" % reason)
	return entries


## "" when `item` is a sound snapshot entry, else why not.
static func entry_problem(item: Variant) -> String:
	if typeof(item) != TYPE_DICTIONARY:
		return "not an object"
	var entry: Dictionary = item
	for key: String in ENTRY_KEYS:
		if not entry.has(key):
			return "missing '%s'" % key
	for key: Variant in entry.keys():
		if not ENTRY_KEYS.has(String(key)):
			return "unknown key '%s'" % str(key)
	for key: String in ["id", "tree", "node", "name", "rule_text"]:
		if typeof(entry[key]) != TYPE_STRING:
			return "'%s' is not text" % key
	if not ["small", "notable", "keystone"].has(String(entry["kind"])):
		return "unknown kind"
	if typeof(entry["modifiers"]) != TYPE_ARRAY or typeof(entry["triggers"]) != TYPE_ARRAY:
		return "modifiers and triggers must be arrays"
	var problems: Array[String] = RelicSchema.validate(relic_of(entry), "")
	return "; ".join(problems) if not problems.is_empty() else ""
