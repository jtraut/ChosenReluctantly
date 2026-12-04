class_name HqModel
extends RefCounted
## META3a: the HQ model (docs/META.md sections 3a, 4 and 7). What the HQ screen reads and calls for ONE loadout: pure over plain data (a class, an element, an allocation,
## a wallet and the loaded trees), so a test needs no scene and the screen never re-implements a rule. The rules are PassiveAllocation's (`check`, `can_add`).
##
## Build one with `HqModel.new(character_id, element, allocation, wallet, budget)` (pure), or `HqModel.for_slot(class_id, slot, profile, store)`: it reads that saved loadout and
## writes EVERY change back through `LoadoutStore.save_entry` at once (nothing is lost on a crash; an in-memory store only pretends). `allocation` is always the current
## {version: 2, trees: {tree id: [node ids]}}; a change that is refused leaves it as it was.
##
## `state()` returns:
##   {wallet, budget, spent, left, legal, problems: Array[Dictionary {rule, tree, node, message}], stale: bool, trees: [tree_state, tree_state]}
##     `budget` = wallet minus Company Benefits (0 until META5), `spent` = what the picks cost over all trees, `left` = budget - spent (never below 0),
##     `legal` = the whole allocation passes `PassiveAllocation.check` for this class and element; `stale` = it does not (a tree changed, or the wallet fell).
##   tree_state, one for the class tree then one for the element tree:
##     {scope: "class"|"element", owner: <class or element id>, has_tree: bool, tree_id, name,
##      spend, cap, full_cost, legal, problems (this tree's), nodes: Array[node_state]}
##     A scope with no tree gets {has_tree: false, tree_id: "", name: "", spend: 0, cap: 0, full_cost: 0, legal: true, problems: [], nodes: []}: Wizard and Fire today. Never an error.
##   node_state: {id, kind, name, rule_text, cost, links, choice_group, ui_pos (Array [x, y], or [] when the data has none),
##      state: "owned"|"buyable"|"blocked", reason ("" unless blocked: choice_group|cap|budget|adjacency|stale), message (the rule's words, "" unless blocked),
##      refundable: bool, refund_reason ("" when refundable or not owned; "start" for the free start node, "depends" = "other picks depend on it")}
## The start node is always `owned` and never refundable.
##
## Changes return {ok: bool, rule: String, message: String, allocation: Dictionary}. On ok the rule is "" and `allocation` is the new one; when refused `rule` is the broken rule
## (the PassiveAllocation ones, plus "no_tree", "unknown_node", "not_owned", "depends" and "save"). `buy(tree_id, node_id)`, `refund(tree_id, node_id)` (only if the allocation
## without that node still passes `check`), `respec_tree(tree_id)` (free, no confirm), `respec_all()`, `reset_stale()` (drops every tree that breaks a rule, or is not this loadout's).

const REASONS: Array[String] = ["choice_group", "cap", "budget", "adjacency", "stale"]
const NO_PROBLEMS: Array[Dictionary] = []

var character_id: String = ""
var element: String = ""
var wallet: int = 0
var budget: int = 0
var allocation: Dictionary = {}
## What the model saves to after each change (set by `for_slot`); an invalid Callable = nothing to save (a pure model). Called with the new allocation, returns an Array[String] of problems.
var sink: Callable = Callable()

var _trees: Dictionary = {}


func _init(for_character: String, for_element: String, for_allocation: Dictionary, for_wallet: int, for_budget: int = -2, trees: Dictionary = {}) -> void:
	character_id = for_character
	element = for_element
	wallet = for_wallet
	budget = for_wallet if for_budget == -2 else for_budget
	allocation = PassiveAllocation.make(for_allocation.get("trees", {})) if typeof(for_allocation.get("trees")) == TYPE_DICTIONARY else PassiveAllocation.empty()
	_trees = trees if not trees.is_empty() else TreeDatabase.all_trees()


## The model of a saved loadout, saving each change back to `store`. Null when the slot is empty or not usable. A loadout saved before META2a reads as an empty allocation.
static func for_slot(class_id: String, slot: int, profile: PlayerProfile, store: LoadoutStore, trees: Dictionary = {}) -> HqModel:
	var entry: Dictionary = store.entry(class_id, slot)
	if entry.is_empty():
		return null
	var model := HqModel.new(class_id, LoadoutCheck.element_of(class_id, entry), entry["passive_allocation"], profile.shares_wallet, PassiveAllocation.budget_for(profile), trees)
	model.sink = func(next: Dictionary) -> Array[String]:
		var saved: Dictionary = store.entry(class_id, slot)
		if saved.is_empty():
			return ["loadout %d is no longer usable" % (slot + 1)]
		saved["passive_allocation"] = next
		return store.save_entry(class_id, slot, saved)
	return model


func context() -> Dictionary:
	return {"character_id": character_id, "element": element}


## The tree id of a scope's tree for this loadout ("" = no tree yet).
func tree_id_for(scope: String) -> String:
	var owner: String = character_id if scope == "class" else element
	var ids: Array = _trees.keys()
	ids.sort()
	for key: Variant in ids:
		var tree: Dictionary = _trees[key]
		if String(tree.get("scope", "")) == scope and String(tree.get("owner", "")) == owner:
			return String(key)
	return ""


func owned_ids(tree_id: String) -> Array[String]:
	var out: Array[String] = []
	out.assign((allocation["trees"] as Dictionary).get(tree_id, []))
	return out


func verdict() -> Dictionary:
	return PassiveAllocation.check(allocation, budget, context(), _trees)


func state() -> Dictionary:
	var check: Dictionary = verdict()
	var problems: Array[Dictionary] = []
	problems.assign(check["problems"])
	var spent: int = int(check["total"])
	var out: Dictionary = {
		"wallet": wallet, "budget": budget, "spent": spent, "left": maxi(budget - spent, 0),
		"legal": bool(check["ok"]), "stale": not bool(check["ok"]), "problems": problems, "trees": [],
	}
	for scope: String in ["class", "element"]:
		(out["trees"] as Array).append(_tree_state(scope, check))
	return out


func _tree_state(scope: String, check: Dictionary) -> Dictionary:
	var owner: String = character_id if scope == "class" else element
	var tree_id: String = tree_id_for(scope)
	if tree_id.is_empty():
		return {"scope": scope, "owner": owner, "has_tree": false, "tree_id": "", "name": "", "spend": 0, "cap": 0, "full_cost": 0, "legal": true, "problems": NO_PROBLEMS.duplicate(), "nodes": []}
	var tree: Dictionary = _trees[tree_id]
	var mine: Array[Dictionary] = []
	for problem: Dictionary in (check["problems"] as Array):
		if String(problem["tree"]) == tree_id:
			mine.append(problem)
	var owned: Array[String] = owned_ids(tree_id)
	var nodes: Array[Dictionary] = []
	for node: Variant in (tree["nodes"] as Array):
		nodes.append(_node_state(tree_id, node, owned, mine.is_empty() and bool(check["ok"])))
	return {
		"scope": scope, "owner": owner, "has_tree": true, "tree_id": tree_id, "name": String(tree["name"]),
		"spend": int((check["spend"] as Dictionary).get(tree_id, 0)), "cap": PassiveTree.cap_shares(tree), "full_cost": PassiveTree.full_cost(tree),
		"legal": mine.is_empty(), "problems": mine, "nodes": nodes,
	}


func _node_state(tree_id: String, node: Dictionary, owned: Array[String], allocation_ok: bool) -> Dictionary:
	var id: String = String(node["id"])
	var kind: String = String(node["kind"])
	var out: Dictionary = {
		"id": id, "kind": kind, "name": String(node["name"]), "rule_text": String(node.get("rule_text", "")), "cost": PassiveTree.node_cost(node),
		"links": (node["links"] as Array).duplicate(), "choice_group": String(node.get("choice_group", "")), "ui_pos": (node.get("ui_pos", []) as Array).duplicate(),
		"state": "blocked", "reason": "", "message": "", "refundable": false, "refund_reason": "",
	}
	if kind == PassiveTree.START_KIND:
		out["state"] = "owned"
		out["refund_reason"] = "start"
	elif owned.has(id):
		out["state"] = "owned"
		if _refund_verdict(tree_id, id)["ok"]:
			out["refundable"] = true
		else:
			out["refund_reason"] = "depends"
	else:
		var why: Dictionary = _buy_verdict(tree_id, id, allocation_ok)
		if bool(why["ok"]):
			out["state"] = "buyable"
		else:
			out["reason"] = String(why["rule"])
			out["message"] = String(why["message"])
	return out


## Could this node be bought now? {ok, rule, message}. A lost choice group is named first (the screen greys the other fork), then `can_add`'s first broken rule.
func _buy_verdict(tree_id: String, node_id: String, allocation_ok: bool) -> Dictionary:
	if tree_id.is_empty() or not _trees.has(tree_id):
		return {"ok": false, "rule": "no_tree", "message": "no_tree: there is no tree here yet"}
	var by_id: Dictionary = PassiveTree.nodes_by_id(_trees[tree_id])
	if not by_id.has(node_id):
		return {"ok": false, "rule": "unknown_node", "message": "unknown_node: tree '%s' has no node '%s'" % [tree_id, node_id]}
	if owned_ids(tree_id).has(node_id) or PassiveTree.start_id(_trees[tree_id]) == node_id:
		return {"ok": false, "rule": "duplicate", "message": "duplicate: node '%s' is already owned" % node_id}
	var group: String = String((by_id[node_id] as Dictionary).get("choice_group", ""))
	if not group.is_empty():
		for held: String in owned_ids(tree_id):
			if by_id.has(held) and String((by_id[held] as Dictionary).get("choice_group", "")) == group:
				return {"ok": false, "rule": "choice_group", "message": "choice_group: you already took '%s' of the group '%s'; choose one" % [held, group]}
	if not allocation_ok:
		return {"ok": false, "rule": "stale", "message": "stale: the picks on this loadout break a rule; reset the tree first"}
	return PassiveAllocation.can_add(allocation, tree_id, node_id, budget, context(), _trees)


## Could this node be refunded? Only if the allocation without it still passes `check`. {ok, rule, message}.
func _refund_verdict(tree_id: String, node_id: String) -> Dictionary:
	var by_id: Dictionary = PassiveTree.nodes_by_id(_trees[tree_id]) if _trees.has(tree_id) else {}
	if by_id.is_empty():
		return {"ok": false, "rule": "no_tree", "message": "no_tree: there is no tree here yet"}
	if not by_id.has(node_id):
		return {"ok": false, "rule": "unknown_node", "message": "unknown_node: tree '%s' has no node '%s'" % [tree_id, node_id]}
	if PassiveTree.start_id(_trees[tree_id]) == node_id:
		return {"ok": false, "rule": "depends", "message": "The start node is free and always owned"}
	if not owned_ids(tree_id).has(node_id):
		return {"ok": false, "rule": "not_owned", "message": "not_owned: node '%s' is not owned" % node_id}
	var rest: Array[String] = owned_ids(tree_id)
	rest.erase(node_id)
	var next: Dictionary = PassiveAllocation.make((allocation["trees"] as Dictionary))
	(next["trees"] as Dictionary)[tree_id] = rest
	if not bool(PassiveAllocation.check(next, budget, context(), _trees)["ok"]):
		return {"ok": false, "rule": "depends", "message": "Other picks depend on it"}
	return {"ok": true, "rule": "", "message": ""}


# ---- changes ----

func buy(tree_id: String, node_id: String) -> Dictionary:
	var why: Dictionary = _buy_verdict(tree_id, node_id, verdict()["ok"])
	if not bool(why["ok"]):
		return _refused(String(why["rule"]), String(why["message"]))
	var next: Dictionary = PassiveAllocation.make(allocation["trees"])
	var list: Array = (next["trees"] as Dictionary).get(tree_id, [])
	list.append(node_id)
	(next["trees"] as Dictionary)[tree_id] = list
	return _commit(next)


func refund(tree_id: String, node_id: String) -> Dictionary:
	var why: Dictionary = _refund_verdict(tree_id, node_id)
	if not bool(why["ok"]):
		return _refused(String(why["rule"]), String(why["message"]))
	var next: Dictionary = PassiveAllocation.make(allocation["trees"])
	var list: Array = (next["trees"] as Dictionary)[tree_id]
	list.erase(node_id)
	if list.is_empty():
		(next["trees"] as Dictionary).erase(tree_id)
	return _commit(next)


## Free, and no confirm step. Clears one tree's picks (also a stale one, or one this loadout can't use).
func respec_tree(tree_id: String) -> Dictionary:
	var next: Dictionary = PassiveAllocation.make(allocation["trees"])
	(next["trees"] as Dictionary).erase(tree_id)
	return _commit(next)


func respec_all() -> Dictionary:
	return _commit(PassiveAllocation.empty())


## The stale allocation's reset: drops each tree that breaks a rule or is not this loadout's own, and everything when only the budget is broken. The legal trees stay.
func reset_stale() -> Dictionary:
	var check: Dictionary = verdict()
	if bool(check["ok"]):
		return {"ok": true, "rule": "", "message": "", "allocation": allocation.duplicate(true)}
	var next: Dictionary = PassiveAllocation.make(allocation["trees"])
	var mine: Array[String] = [tree_id_for("class"), tree_id_for("element")]
	for key: Variant in (next["trees"] as Dictionary).keys():
		if not mine.has(String(key)):
			(next["trees"] as Dictionary).erase(key)
	for problem: Dictionary in (check["problems"] as Array):
		if not String(problem["tree"]).is_empty():
			(next["trees"] as Dictionary).erase(String(problem["tree"]))
	if not bool(PassiveAllocation.check(next, budget, context(), _trees)["ok"]):
		next = PassiveAllocation.empty()
	return _commit(next)


func _refused(rule: String, message: String) -> Dictionary:
	return {"ok": false, "rule": rule, "message": message, "allocation": allocation.duplicate(true)}


## Keeps `next` and saves it. A failed save keeps the old allocation and says why (rule "save").
func _commit(next: Dictionary) -> Dictionary:
	if sink.is_valid():
		var problems: Array[String] = sink.call(next)
		if not problems.is_empty():
			return _refused("save", "; ".join(problems))
	allocation = next
	return {"ok": true, "rule": "", "message": "", "allocation": allocation.duplicate(true)}
