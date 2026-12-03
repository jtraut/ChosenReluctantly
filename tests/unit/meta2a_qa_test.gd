class_name Meta2aQaTest
extends GdUnitTestSuite
## META2a qa: adversarial probes of the tree validator and the allocation check, built from small in-memory trees (the `trees` argument), so no file and no
## autoload state is needed beyond the pool and relic databases. Each rejection must start with the name of the rule it broke.

const MINI := "mini"


func before_test() -> void:
	MetaConfig.reset()
	RelicDatabase.load_all()
	TreeDatabase.reset()


func after_test() -> void:
	TreeDatabase.reset()
	MetaConfig.reset()


# ---- builders ----

func _small(id: String, links: Array, cost: Variant = null, group: String = "") -> Dictionary:
	var node: Dictionary = {"id": id, "kind": "small", "name": id.capitalize(), "links": links, "rule_text": "+1% damage.",
		"effect": {"modifiers": [{"stat": "damage_mult", "modifier_type": "multiplicative", "value": 0.01}]}}
	if cost != null:
		node["cost"] = cost
	if group != "":
		node["choice_group"] = group
	return node


func _start(links: Array) -> Dictionary:
	return {"id": "start", "kind": "start", "name": "Start", "links": links}


func _tree(pct: Variant, nodes: Array) -> Dictionary:
	return {"id": MINI, "name": "Mini", "scope": "class", "owner": "rogue", "spend_cap_pct": pct, "nodes": nodes}


## start - a(26) - b(24) chain: full 50, cap at 50% = 25.
func _chain(a_cost: int, b_cost: int, pct: Variant = 50) -> Dictionary:
	return _tree(pct, [_start(["a"]), _small("a", ["start", "b"], a_cost), _small("b", ["a"], b_cost)])


func _problems(tree: Dictionary) -> Array[String]:
	return PassiveTree.validate(tree, MINI, RelicDatabase.all_relics())


func _has(problems: Array[String], needle: String) -> bool:
	return problems.any(func(p: String) -> bool: return p.contains(needle))


func _check(tree: Dictionary, picks: Array, budget: int = -1) -> Dictionary:
	return PassiveAllocation.check(PassiveAllocation.make({MINI: picks}), budget, {}, {MINI: tree})


func _rules(verdict: Dictionary) -> Array[String]:
	var rules: Array[String] = []
	for problem: Dictionary in verdict["problems"]:
		rules.append(String(problem["rule"]))
	return rules


func _assert_named(verdict: Dictionary) -> void:
	for problem: Dictionary in verdict["problems"]:
		assert_bool(PassiveAllocation.RULES.has(String(problem["rule"]))).is_true()
		assert_bool(String(problem["message"]).begins_with(String(problem["rule"]) + ":")).is_true()


# ---- validator: the cap ----

func test_cap_percent_boundaries() -> void:
	assert_array(_problems(_chain(26, 24, 50))).is_empty()
	assert_array(_problems(_chain(26, 24, 75))).is_empty()
	assert_array(_problems(_chain(26, 24, 60.0))).is_empty()  # JSON gives floats
	for bad: Variant in [49, 76, 0, 100, -60, 60.5, "60", true, null]:
		var problems: Array[String] = _problems(_chain(26, 24, bad))
		assert_bool(_has(problems, "spend_cap_pct")).is_true()


func test_cap_must_be_below_the_full_cost_even_for_a_degenerate_tree() -> void:
	# A tree that is only a start node has a full cost of 0, so any cap is "at the full cost".
	var only_start: Dictionary = _tree(60, [_start([])])
	assert_bool(_has(_problems(only_start), "not below the tree's full cost")).is_true()
	# One node of cost 1 at 75% rounds the cap down to 0, which is below 1: legal, and nothing is affordable.
	var one: Dictionary = _tree(75, [_start(["a"]), _small("a", ["start"], 1)])
	assert_array(_problems(one)).is_empty()
	assert_int(PassiveTree.cap_shares(one)).is_equal(0)
	var verdict: Dictionary = _check(one, ["a"])
	assert_array(_rules(verdict)).is_equal(["cap"])


func test_cap_pct_of_the_shipped_default_costs_is_integer_floored() -> void:
	# 3 smalls = 30, 75% = 22 (floored), so two smalls (20) fit and three (30) do not.
	var tree: Dictionary = _tree(75, [_start(["a"]), _small("a", ["start", "b"]), _small("b", ["a", "c"]), _small("c", ["b"])])
	assert_int(PassiveTree.cap_shares(tree)).is_equal(22)
	assert_bool(bool(_check(tree, ["a", "b"])["ok"])).is_true()
	assert_array(_rules(_check(tree, ["a", "b", "c"]))).is_equal(["cap"])


# ---- validator: malformed node values never crash and always say something ----

func test_bad_cost_values_are_reported_not_crashed_on() -> void:
	for bad: Variant in [null, [1], {"x": 1}, "10", true, 0, -5, 1.5, 1.0e30]:
		var tree: Dictionary = _chain(26, 24)
		(tree["nodes"] as Array)[1]["cost"] = bad
		var problems: Array[String] = _problems(tree)
		if typeof(bad) == TYPE_FLOAT and float(bad) == 1.0e30:
			continue  # whole and huge: allowed by the whole-number rule; only checking it does not crash
		assert_bool(_has(problems, "'cost' must be a whole number from 1")).is_true()


func test_start_node_cost_and_effect_are_rejected() -> void:
	var tree: Dictionary = _chain(26, 24)
	(tree["nodes"] as Array)[0]["cost"] = 5
	assert_bool(_has(_problems(tree), "the start node is free")).is_true()
	var tree2: Dictionary = _chain(26, 24)
	(tree2["nodes"] as Array)[0]["effect"] = {"modifiers": [{"stat": "damage_mult", "modifier_type": "multiplicative", "value": 1}]}
	assert_bool(_has(_problems(tree2), "the start node has no effect")).is_true()


func test_empty_effect_notable_is_rejected() -> void:
	var tree: Dictionary = _chain(26, 24)
	var node: Dictionary = (tree["nodes"] as Array)[2]
	node["kind"] = "notable"
	node["effect"] = {}
	assert_array(_problems(tree)).is_not_empty()


func test_non_object_and_non_array_inputs() -> void:
	for bad: Variant in [null, 5, "x", [], [1]]:
		assert_array(PassiveTree.validate(bad, MINI, [])).is_not_empty()
	assert_bool(_has(PassiveTree.validate({"id": MINI, "nodes": "no"}, MINI, []), "'nodes' must be a non-empty array")).is_true()
	assert_bool(_has(PassiveTree.validate({"id": MINI, "nodes": [5]}, MINI, []), "nodes[0] must be an object")).is_true()


# ---- validator: links, reach, groups ----

func test_one_way_links_are_rejected_in_each_direction() -> void:
	var forward: Dictionary = _chain(26, 24)
	(forward["nodes"] as Array)[2]["links"] = []  # a lists b, b does not list a
	assert_bool(_has(_problems(forward), "does not link back")).is_true()
	var backward: Dictionary = _chain(26, 24)
	(backward["nodes"] as Array)[1]["links"] = ["start"]  # b lists a, a does not list b
	assert_bool(_has(_problems(backward), "does not link back")).is_true()


func test_unreachable_node_and_an_island_pair_are_named() -> void:
	var tree: Dictionary = _chain(26, 24)
	(tree["nodes"] as Array).append(_small("x", ["y"]))
	(tree["nodes"] as Array).append(_small("y", ["x"]))
	var problems: Array[String] = _problems(tree)
	assert_bool(_has(problems, "nodes not reachable from the start: x, y")).is_true()


func test_choice_group_of_one_two_and_the_start() -> void:
	var one: Dictionary = _chain(26, 24)
	(one["nodes"] as Array)[1]["choice_group"] = "solo"
	assert_bool(_has(_problems(one), "choice_group 'solo' has 1 node")).is_true()
	var two: Dictionary = _chain(26, 24)
	(two["nodes"] as Array)[1]["choice_group"] = "pair"
	(two["nodes"] as Array)[2]["choice_group"] = "pair"
	assert_array(_problems(two)).is_empty()
	var with_start: Dictionary = _chain(26, 24)
	(with_start["nodes"] as Array)[0]["choice_group"] = "pair"
	(with_start["nodes"] as Array)[1]["choice_group"] = "pair"
	assert_bool(_has(_problems(with_start), "the start node cannot be in a choice_group")).is_true()


# ---- allocation: spend, cap, budget at the edges ----

func test_cap_exactly_met_and_over_by_one() -> void:
	var tree: Dictionary = _chain(25, 25)  # full 50, cap 25
	assert_int(PassiveTree.cap_shares(tree)).is_equal(25)
	assert_bool(bool(_check(tree, ["a"])["ok"])).is_true()  # exactly at the cap
	var over: Dictionary = _chain(26, 24)  # full 50, cap 25: a alone is 26, one over
	var verdict: Dictionary = _check(over, ["a"])
	assert_array(_rules(verdict)).is_equal(["cap"])
	assert_bool(String((verdict["problems"] as Array)[0]["message"]).contains("spends 26, over its cap of 25")).is_true()
	_assert_named(verdict)


func test_budget_exact_and_one_short() -> void:
	var tree: Dictionary = _chain(25, 25)
	assert_bool(bool(_check(tree, ["a"], 25)["ok"])).is_true()
	var short: Dictionary = _check(tree, ["a"], 24)
	assert_array(_rules(short)).is_equal(["budget"])
	_assert_named(short)
	assert_array(_rules(_check(tree, ["a"], 0))).is_equal(["budget"])
	assert_bool(bool(_check(tree, [], 0)["ok"])).is_true()  # nothing owned costs nothing, even on an empty wallet


func test_cap_and_budget_both_broken_report_both() -> void:
	var verdict: Dictionary = _check(_chain(26, 24), ["a"], 3)
	assert_array(_rules(verdict)).is_equal(["cap", "budget"])
	_assert_named(verdict)


func test_start_listed_is_free_and_harmless() -> void:
	var tree: Dictionary = _chain(25, 25)
	var verdict: Dictionary = _check(tree, ["start", "a"])
	assert_bool(bool(verdict["ok"])).is_true()
	assert_int(int(verdict["total"])).is_equal(25)
	# Only the start listed: legal, free, and applies no node.
	assert_bool(bool(_check(tree, ["start"], 0)["ok"])).is_true()
	var state: RunState = RunState.new()
	var messages: Array[String] = PassiveStart.apply(state, PassiveAllocation.make({MINI: ["start"]}), 0, {}, {MINI: tree})
	assert_array(messages).is_empty()
	assert_array(state.passives).is_empty()


# ---- allocation: adjacency and groups ----

func _fork_tree() -> Dictionary:
	# start - d - (f1 | f2 grouped) - n - k ; plus a second arm start - h
	var nodes: Array = [
		_start(["d", "h"]),
		_small("d", ["start", "f1", "f2"], 10),
		_small("f1", ["d", "n"], 10, "fork"),
		_small("f2", ["d"], 10, "fork"),
		_small("n", ["f1", "k"], 10),
		_small("k", ["n"], 10),
		_small("h", ["start"], 10),
	]
	return _tree(75, nodes)  # full 60, cap 45


func test_owned_island_without_a_path_to_start_names_every_stranded_node() -> void:
	var tree: Dictionary = _fork_tree()
	var verdict: Dictionary = _check(tree, ["f1", "n"])  # connected to each other, not to the start
	assert_array(_rules(verdict)).is_equal(["adjacency", "adjacency"])
	var nodes: Array[String] = []
	for problem: Dictionary in verdict["problems"]:
		nodes.append(String(problem["node"]))
	assert_array(nodes).is_equal(["f1", "n"])
	_assert_named(verdict)
	# A gap in the middle strands only the far side.
	var gap: Dictionary = _check(tree, ["d", "n", "k"])
	assert_array(_rules(gap)).is_equal(["adjacency", "adjacency"])
	# A path that exists only through an unowned node is not a path.
	assert_array(_rules(_check(tree, ["d", "n"]))).is_equal(["adjacency"])


func test_two_owned_in_one_group_is_choice_group_and_order_independent() -> void:
	var tree: Dictionary = _fork_tree()
	var forward: Dictionary = _check(tree, ["d", "f1", "f2"])
	var reversed: Dictionary = _check(tree, ["f2", "f1", "d"])
	assert_array(_rules(forward)).is_equal(["choice_group"])
	assert_array(_rules(reversed)).is_equal(["choice_group"])
	_assert_named(forward)
	# The pick is allowed on its own and the other arm stays open.
	assert_bool(bool(_check(tree, ["d", "f2", "h"])["ok"])).is_true()


func test_a_choice_group_name_is_per_tree() -> void:
	# The same group name in two trees does not collide: each tree is checked alone.
	var other: Dictionary = _fork_tree()
	other["id"] = "mini2"
	other["scope"] = "element"
	other["owner"] = "fire"
	var allocation: Dictionary = PassiveAllocation.make({MINI: ["d", "f1"], "mini2": ["d", "f2"]})
	var verdict: Dictionary = PassiveAllocation.check(allocation, -1, {}, {MINI: _fork_tree(), "mini2": other})
	assert_bool(bool(verdict["ok"])).is_true()


func test_duplicate_unknown_and_wrong_tree_each_name_their_rule() -> void:
	var tree: Dictionary = _fork_tree()
	assert_array(_rules(_check(tree, ["d", "d"]))).is_equal(["duplicate"])
	assert_array(_rules(_check(tree, ["d", "ghost"]))).is_equal(["unknown_node"])
	var other_tree: Dictionary = PassiveAllocation.check(PassiveAllocation.make({"nope": ["d"]}), -1, {}, {MINI: tree})
	assert_array(_rules(other_tree)).is_equal(["unknown_tree"])
	# An empty list for an unknown tree is nothing to check.
	assert_bool(bool(PassiveAllocation.check(PassiveAllocation.make({"nope": []}), -1, {}, {MINI: tree})["ok"])).is_true()


func test_two_class_trees_in_one_loadout_is_a_scope_problem() -> void:
	var second: Dictionary = _fork_tree()
	second["id"] = "mini_b"
	var allocation: Dictionary = PassiveAllocation.make({MINI: ["d"], "mini_b": ["d"]})
	var verdict: Dictionary = PassiveAllocation.check(allocation, -1, {}, {MINI: _fork_tree(), "mini_b": second})
	assert_array(_rules(verdict)).is_equal(["scope"])
	# A class tree for another class is refused when the context names the class.
	var wrong: Dictionary = PassiveAllocation.check(PassiveAllocation.make({MINI: ["d"]}), -1, {"character_id": "wizard"}, {MINI: _fork_tree()})
	assert_array(_rules(wrong)).is_equal(["scope"])


func test_can_add_reports_the_first_rule_for_each_blocked_node() -> void:
	var tree: Dictionary = _fork_tree()
	var trees: Dictionary = {MINI: tree}
	var base: Dictionary = PassiveAllocation.make({MINI: ["d", "f1"]})
	assert_str(String(PassiveAllocation.can_add(base, MINI, "f2", -1, {}, trees)["rule"])).is_equal("choice_group")
	assert_str(String(PassiveAllocation.can_add(base, MINI, "k", -1, {}, trees)["rule"])).is_equal("adjacency")
	assert_str(String(PassiveAllocation.can_add(base, MINI, "f1", -1, {}, trees)["rule"])).is_equal("duplicate")
	assert_str(String(PassiveAllocation.can_add(base, MINI, "n", 20, {}, trees)["rule"])).is_equal("budget")
	assert_bool(bool(PassiveAllocation.can_add(base, MINI, "n", 30, {}, trees)["ok"])).is_true()
	# can_add never edits the allocation it was given.
	assert_array(((base["trees"] as Dictionary)[MINI] as Array)).is_equal(["d", "f1"])


# ---- migration and stored shapes ----

func test_shape_edge_cases() -> void:
	for bad: Variant in [{"version": 0}, {"version": "2", "trees": {}}, {"version": 2.5, "trees": {}}, {"version": null}, {"version": 3, "trees": {}},
			{"version": 2, "trees": {}, "extra": 1}, {"version": 1, "nodes": []}, {"version": 2, "trees": []}, [], null, 7]:
		assert_array(PassiveAllocation.shape_problems(bad)).is_not_empty()
	for good: Variant in [{"version": 1}, {"version": 1.0}, {"version": 2, "trees": {}}, {"version": 2.0, "trees": {"t": []}}]:
		assert_array(PassiveAllocation.shape_problems(good)).is_empty()


func test_a_loadout_file_saved_by_an_older_build_still_loads_and_migrates() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	var path: String = "user://tests/meta2a_qa_old_loadouts.json"
	var entry: Dictionary = {"name": "Old", "deck": CharacterDatabase.starting_deck("rogue"), "plan": [], "starter_relic": "", "passive_allocation": {"version": 1}}
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": LoadoutStore.VERSION, "classes": {"rogue": {"slots": [entry]}}}))
	file.close()
	var store := LoadoutStore.new(path)
	var loaded: Dictionary = store.entry("rogue", 0)
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	assert_array(store.flagged()).is_empty()
	assert_bool(loaded.is_empty()).is_false()
	assert_int(int((loaded["passive_allocation"] as Dictionary)["version"])).is_equal(2)
	assert_bool(PassiveAllocation.is_empty(loaded["passive_allocation"])).is_true()


func test_shipped_loadout_data_has_no_passive_keys_the_new_check_could_reject() -> void:
	var text: String = FileAccess.get_file_as_string("res://data/loadouts.json")
	assert_bool(text.contains("passive_allocation")).is_false()
	for path: String in DirAccess.get_files_at("res://data/debug_decks"):
		assert_bool(FileAccess.get_file_as_string("res://data/debug_decks/" + path).contains("passive_allocation")).is_false()


# ---- the run state snapshot ----

func test_saved_max_hp_cannot_disagree_with_the_snapshot() -> void:
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = 0
	LoadoutSession.reset()
	# a (10, +4 max HP) plus a 30-share filler: full 40, cap 75% = 30, so a alone is legal.
	var tree: Dictionary = _tree(75, [_start(["a"]), {"id": "a", "kind": "small", "name": "A", "links": ["start", "b"], "cost": 10, "rule_text": "+4 max HP.",
		"effect": {"modifiers": [{"stat": "max_hp", "modifier_type": "additive", "value": 4}]}}, _small("b", ["a"], 30)])
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	var messages: Array[String] = PassiveStart.apply(state, PassiveAllocation.make({MINI: ["a"]}), -1, {}, {MINI: tree})
	assert_array(messages).is_empty()
	assert_float(state.passive_max_hp).is_equal(4.0)
	var data: Dictionary = JSON.parse_string(state.to_json())
	data["passive_max_hp"] = 999
	assert_float(RunState.from_dict(data).passive_max_hp).is_equal(4.0)
	RunSession.map_override = -1
	RunSession.clear()
