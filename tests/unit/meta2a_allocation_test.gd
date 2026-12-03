class_name Meta2aAllocationTest
extends GdUnitTestSuite
## META2a: the passive_allocation shape (version 2, migration from the reserved version 1) and the legality check: adjacency, choice groups, the per-tree cap, the budget.
## Uses the fixture test tree (tests/fixtures/trees_valid/test_tree.json: smalls 10, notables 30, keystones 60; full 230, cap 60% = 138).

const TEST_TREE := "test_tree"


func before_test() -> void:
	MetaConfig.reset()
	RelicDatabase.load_all()
	TreeDatabase.load_all("res://tests/fixtures/trees_valid")


func after_test() -> void:
	TreeDatabase.reset()
	MetaConfig.reset()


func _alloc(nodes: Array) -> Dictionary:
	return PassiveAllocation.make({TEST_TREE: nodes})


func _rules(verdict: Dictionary) -> Array[String]:
	var rules: Array[String] = []
	for problem: Dictionary in verdict["problems"]:
		rules.append(String(problem["rule"]))
	return rules


func test_empty_and_a_legal_allocation_pass() -> void:
	assert_bool(bool(PassiveAllocation.check(PassiveAllocation.empty(), 0)["ok"])).is_true()
	var verdict: Dictionary = PassiveAllocation.check(_alloc(["dmg1", "fork_a", "notable_a"]), 100)
	assert_bool(bool(verdict["ok"])).is_true()
	assert_int(int(verdict["total"])).is_equal(50)
	assert_int(int((verdict["spend"] as Dictionary)[TEST_TREE])).is_equal(50)
	assert_int(int((verdict["caps"] as Dictionary)[TEST_TREE])).is_equal(138)


func test_adjacency_a_node_must_link_to_start_through_owned_nodes() -> void:
	var gap: Dictionary = PassiveAllocation.check(_alloc(["fork_a"]), 500)  # dmg1 not owned
	assert_array(_rules(gap)).is_equal(["adjacency"])
	assert_str(String((gap["messages"] as Array)[0])).starts_with("adjacency:")
	# An owned pair that links to each other but not back to the start is an island.
	var island: Dictionary = PassiveAllocation.check(_alloc(["fork_a", "notable_a"]), 500)
	assert_array(_rules(island)).is_equal(["adjacency", "adjacency"])
	# The same pair is fine once the path to start is owned.
	assert_bool(bool(PassiveAllocation.check(_alloc(["dmg1", "fork_a", "notable_a"]), 500)["ok"])).is_true()
	# The start is free and always owned: listing it changes nothing.
	assert_bool(bool(PassiveAllocation.check(_alloc(["start", "hp1"]), 500)["ok"])).is_true()


func test_choice_group_allows_one_owned_node() -> void:
	var verdict: Dictionary = PassiveAllocation.check(_alloc(["dmg1", "fork_a", "fork_b"]), 500)
	assert_array(_rules(verdict)).is_equal(["choice_group"])
	assert_str(String((verdict["messages"] as Array)[0])).starts_with("choice_group:")
	# Keystones form one group too: take one, not both (the spend stays under the cap so only the group rule speaks).
	var keys: Dictionary = PassiveAllocation.check(_alloc(["dmg1", "fork_a", "notable_a", "keystone_a"]), 500)
	assert_bool(bool(keys["ok"])).is_true()
	var both: Dictionary = PassiveAllocation.check(PassiveAllocation.make({TEST_TREE: ["dmg1", "fork_a", "notable_a", "keystone_a", "fork_b", "notable_b", "keystone_b"]}), 5000)
	assert_bool(_rules(both).has("choice_group")).is_true()


func test_paths_diverge_through_the_fork() -> void:
	# Past an unpicked fork node a node stays out of reach: notable_b needs fork_b.
	assert_array(_rules(PassiveAllocation.check(_alloc(["dmg1", "fork_a", "notable_b"]), 500))).is_equal(["adjacency"])


func test_cap_is_a_share_of_the_full_cost() -> void:
	# dmg1 10 + fork_a 10 + notable_a 30 + keystone_a 60 + hp1 10 + spd1 10 = 130 (<= 138); one more small goes over.
	var base: Array = ["dmg1", "fork_a", "notable_a", "keystone_a", "hp1", "spd1"]
	assert_bool(bool(PassiveAllocation.check(_alloc(base), 500)["ok"])).is_true()
	var tree_over: Dictionary = TreeDatabase.get_tree(TEST_TREE).duplicate(true)
	tree_over["spend_cap_pct"] = 50  # 115
	var verdict: Dictionary = PassiveAllocation.check(_alloc(base), 500, {}, {TEST_TREE: tree_over})
	assert_array(_rules(verdict)).is_equal(["cap"])
	assert_str(String((verdict["messages"] as Array)[0])).starts_with("cap:")
	# 60% of 230 is 138: a 140-share set (add fork-less path) is over, shown with a rebuilt tree whose cap is just under.
	var tight: Dictionary = TreeDatabase.get_tree(TEST_TREE).duplicate(true)
	for node: Dictionary in tight["nodes"]:
		if node["id"] == "hp1":
			node["cost"] = 9  # total 229: cap 137, picks cost 129; keystone group etc unchanged
	assert_bool(bool(PassiveAllocation.check(_alloc(base), 500, {}, {TEST_TREE: tight})["ok"])).is_true()


func test_budget_is_the_total_over_trees() -> void:
	var verdict: Dictionary = PassiveAllocation.check(_alloc(["dmg1", "fork_a", "notable_a"]), 40)
	assert_array(_rules(verdict)).is_equal(["budget"])
	assert_str(String((verdict["messages"] as Array)[0])).starts_with("budget:")
	assert_bool(bool(PassiveAllocation.check(_alloc(["dmg1", "fork_a", "notable_a"]), 50)["ok"])).is_true()
	# -1 is "not checked" (the debug flag).
	assert_bool(bool(PassiveAllocation.check(_alloc(["dmg1", "fork_a", "notable_a"]), -1)["ok"])).is_true()
	assert_array(_rules(PassiveAllocation.check(_alloc(["dmg1"]), 0))).is_equal(["budget"])


func test_unknown_tree_node_and_duplicate_are_named() -> void:
	assert_array(_rules(PassiveAllocation.check(PassiveAllocation.make({"ghost": ["a"]}), 100))).is_equal(["unknown_tree"])
	assert_array(_rules(PassiveAllocation.check(_alloc(["nope"]), 100))).is_equal(["unknown_node"])
	assert_array(_rules(PassiveAllocation.check(_alloc(["dmg1", "dmg1"]), 100))).is_equal(["duplicate"])


func test_scope_ties_trees_to_the_loadouts_class_and_element() -> void:
	var ctx_ok: Dictionary = {"character_id": "rogue", "element": "fire"}
	assert_bool(bool(PassiveAllocation.check(_alloc(["dmg1"]), 100, ctx_ok)["ok"])).is_true()
	assert_array(_rules(PassiveAllocation.check(_alloc(["dmg1"]), 100, {"character_id": "wizard"}))).is_equal(["scope"])
	# Two trees of one scope in one loadout.
	var second: Dictionary = TreeDatabase.get_tree(TEST_TREE).duplicate(true)
	second["id"] = "test_tree_two"
	var trees: Dictionary = {TEST_TREE: TreeDatabase.get_tree(TEST_TREE), "test_tree_two": second}
	var two: Dictionary = PassiveAllocation.make({TEST_TREE: ["dmg1"], "test_tree_two": ["dmg1"]})
	assert_array(_rules(PassiveAllocation.check(two, 100, {}, trees))).is_equal(["scope"])


func test_can_add_names_the_rule_that_blocks() -> void:
	var held: Dictionary = _alloc(["dmg1", "fork_a"])
	assert_bool(bool(PassiveAllocation.can_add(held, TEST_TREE, "notable_a", 100)["ok"])).is_true()
	assert_str(String(PassiveAllocation.can_add(held, TEST_TREE, "fork_b", 100)["rule"])).is_equal("choice_group")
	assert_str(String(PassiveAllocation.can_add(held, TEST_TREE, "keystone_a", 100)["rule"])).is_equal("adjacency")
	assert_str(String(PassiveAllocation.can_add(held, TEST_TREE, "notable_a", 25)["rule"])).is_equal("budget")
	assert_str(String(PassiveAllocation.can_add(held, TEST_TREE, "dmg1", 100)["rule"])).is_equal("duplicate")


func test_shape_checks_and_migration() -> void:
	assert_array(PassiveAllocation.shape_problems({"version": 1})).is_empty()
	assert_array(PassiveAllocation.shape_problems({"version": 1.0})).is_empty()
	assert_array(PassiveAllocation.shape_problems({"version": 1, "trees": {}})).is_not_empty()
	assert_array(PassiveAllocation.shape_problems({"version": 2, "trees": {"t": ["a"]}})).is_empty()
	assert_array(PassiveAllocation.shape_problems({"version": 2})).is_not_empty()
	assert_array(PassiveAllocation.shape_problems({"version": 2, "trees": {"t": "a"}})).is_not_empty()
	assert_array(PassiveAllocation.shape_problems({"version": 2, "trees": {"t": [1]}})).is_not_empty()
	assert_array(PassiveAllocation.shape_problems({"version": 3, "trees": {}})).is_not_empty()
	assert_array(PassiveAllocation.shape_problems({})).is_not_empty()
	assert_array(PassiveAllocation.shape_problems("x")).is_not_empty()
	var old: Dictionary = PassiveAllocation.normalised({"version": 1.0})
	assert_int(typeof(old["version"])).is_equal(TYPE_INT)
	assert_int(int(old["version"])).is_equal(2)
	assert_bool(PassiveAllocation.is_empty(old)).is_true()
	var kept: Dictionary = PassiveAllocation.normalised({"version": 2.0, "trees": {"t": ["a", "b"]}})
	assert_array((kept["trees"] as Dictionary)["t"]).is_equal(["a", "b"])
	assert_bool(PassiveAllocation.is_empty(kept)).is_false()


func test_loadout_entries_carry_and_migrate_the_allocation() -> void:
	var entry: Dictionary = LoadoutCheck.make_entry("A", CharacterDatabase.starting_deck("rogue"))
	assert_int(int((entry["passive_allocation"] as Dictionary)["version"])).is_equal(2)
	assert_array(LoadoutCheck.entry_problems("rogue", entry)).is_empty()
	# A version 1 entry on disk still loads and migrates; a stored allocation survives normalisation; a bad one is a problem.
	var old: Dictionary = entry.duplicate(true)
	old["passive_allocation"] = {"version": 1}
	assert_array(LoadoutCheck.entry_problems("rogue", old)).is_empty()
	assert_int(int((LoadoutCheck.normalised(old)["passive_allocation"] as Dictionary)["version"])).is_equal(2)
	var picked: Dictionary = LoadoutCheck.make_entry("A", CharacterDatabase.starting_deck("rogue"), [], "", _alloc(["dmg1"]))
	assert_array(((LoadoutCheck.normalised(picked)["passive_allocation"] as Dictionary)["trees"] as Dictionary)[TEST_TREE]).is_equal(["dmg1"])
	var bad: Dictionary = entry.duplicate(true)
	bad["passive_allocation"] = {"version": 2, "trees": 5}
	assert_array(LoadoutCheck.entry_problems("rogue", bad)).is_not_empty()


func test_the_editor_draft_keeps_the_allocation() -> void:
	var entry: Dictionary = LoadoutCheck.make_entry("A", CharacterDatabase.starting_deck("rogue"), [], "", _alloc(["dmg1"]))
	var draft: LoadoutDraft = LoadoutDraft.from_entry("rogue", 0, entry)
	assert_array(((draft.entry()["passive_allocation"] as Dictionary)["trees"] as Dictionary)[TEST_TREE]).is_equal(["dmg1"])
	assert_array(draft.problems()).is_empty()
