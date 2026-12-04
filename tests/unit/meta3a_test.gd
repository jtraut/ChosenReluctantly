class_name Meta3aTest
extends GdUnitTestSuite
## META3a: the loadout element, the run's element, the HQ model and the layout hint. Files live under user://tests/ only; the real profile and loadouts are never touched.

const STORE_PATH := "user://tests/meta3a_loadouts.json"
const PROFILE_PATH := "user://tests/meta3a_profile.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	CardDatabase.load_all()
	RelicDatabase.load_all()
	MetaConfig.reset()
	TreeDatabase.reset()
	_wipe()


func after_test() -> void:
	_wipe()
	LoadoutSession.reset()
	TreeDatabase.reset()
	MetaConfig.reset()


func _wipe() -> void:
	for base: String in [STORE_PATH, PROFILE_PATH]:
		for suffix: String in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(base + suffix):
				DirAccess.remove_absolute(base + suffix)


func _model(allocation: Dictionary = {}, wallet: int = 400, character: String = "rogue", element: String = "fire") -> HqModel:
	return HqModel.new(character, element, allocation, wallet)


func _node(state: Dictionary, tree_index: int, id: String) -> Dictionary:
	for node: Dictionary in (state["trees"][tree_index]["nodes"] as Array):
		if String(node["id"]) == id:
			return node
	return {}


func _buy_all(model: HqModel, ids: Array) -> void:
	for id: String in ids:
		assert_bool(bool(model.buy("rogue", id)["ok"])).is_true()


# ---- element on the loadout ----

func test_an_entry_without_an_element_still_passes_and_migrates_to_the_class_element() -> void:
	var old: Dictionary = LoadoutCheck.make_entry("Old", CharacterDatabase.starting_deck("rogue"))
	assert_bool(old.has("element")).is_false()
	assert_array(LoadoutCheck.entry_problems("rogue", old)).is_empty()
	assert_str(LoadoutCheck.element_of("rogue", old)).is_equal("fire")
	assert_str(String(LoadoutCheck.normalised(old, "rogue")["element"])).is_equal("fire")


func test_only_elements_the_class_allows_validate() -> void:
	var entry: Dictionary = LoadoutCheck.make_entry("X", CharacterDatabase.starting_deck("rogue"), [], "", {}, "fire")
	assert_array(LoadoutCheck.entry_problems("rogue", entry)).is_empty()
	entry["element"] = "water"
	assert_array(LoadoutCheck.entry_problems("rogue", entry)).is_not_empty()
	entry["element"] = 3
	assert_array(LoadoutCheck.entry_problems("rogue", entry)).is_not_empty()


func test_the_store_fills_in_the_element_for_an_old_file_and_writes_it_back() -> void:
	var old: Dictionary = LoadoutCheck.make_entry("Old", CharacterDatabase.starting_deck("rogue"))
	var file := FileAccess.open(STORE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "classes": {"rogue": {"last_used": -1, "slots": [old]}}}))
	file.close()
	var store := LoadoutStore.new(STORE_PATH)
	assert_array(store.flagged()).is_empty()
	assert_str(String(store.entry("rogue", 0)["element"])).is_equal("fire")
	assert_array(store.save_entry("rogue", 1, LoadoutCheck.make_entry("New", CharacterDatabase.starting_deck("rogue")))).is_empty()
	assert_str(String(LoadoutStore.new(STORE_PATH).entry("rogue", 1)["element"])).is_equal("fire")


func test_a_draft_keeps_the_element() -> void:
	var entry: Dictionary = LoadoutCheck.normalised(LoadoutCheck.make_entry("D", CharacterDatabase.starting_deck("rogue")), "rogue")
	var draft: LoadoutDraft = LoadoutDraft.from_entry("rogue", 0, entry)
	assert_str(String(draft.entry()["element"])).is_equal("fire")


# ---- the run's element ----

func test_run_element_reads_the_run_then_the_class() -> void:
	var state: RunState = RunState.new_run(1, CharacterDatabase.starting_deck("rogue"), 3, "rogue")
	assert_str(MetaShares.run_element(state)).is_equal("fire")  # no loadout: the class's element
	state.element = "water"
	assert_str(MetaShares.run_element(state)).is_equal("water")  # read from the state, not a constant
	assert_str(MetaShares.run_element(null)).is_equal(MetaShares.DEFAULT_ELEMENT)


func test_a_loadout_start_sets_the_run_element_and_the_save_keeps_it() -> void:
	var state: RunState = RunState.new_run(1, CharacterDatabase.starting_deck("rogue"), 3, "rogue")
	var entry: Dictionary = LoadoutCheck.make_entry("E", CharacterDatabase.starting_deck("rogue"))
	assert_array(LoadoutStart.apply(state, entry)).is_empty()
	assert_str(state.element).is_equal("fire")
	var back: RunState = RunState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_str(back.element).is_equal("fire")


func test_a_pre_meta3_save_resumes_as_the_class_element() -> void:
	var state: RunState = RunState.new_run(1, CharacterDatabase.starting_deck("rogue"), 3, "rogue")
	var data: Dictionary = JSON.parse_string(JSON.stringify(state.to_dict()))
	data.erase("element")
	var back: RunState = RunState.from_dict(data)
	assert_object(back).is_not_null()
	assert_str(back.element).is_equal("")
	assert_str(MetaShares.run_element(back)).is_equal("fire")


func test_shares_bank_under_the_run_element() -> void:
	LoadoutSession.reset()
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE_PATH
	var state: RunState = RunState.new_run(1, CharacterDatabase.starting_deck("rogue"), 3, "rogue")
	state.element = "fire"
	MetaShares.on_room_cleared(state, "mini_boss")
	assert_int(int(LoadoutSession.profile().shares_by_element["fire"])).is_greater(0)


# ---- the HQ model: states ----

func test_an_empty_rogue_tree_reads_start_owned_first_nodes_buyable_the_rest_blocked_by_adjacency() -> void:
	var state: Dictionary = _model().state()
	assert_int(int(state["wallet"])).is_equal(400)
	assert_int(int(state["budget"])).is_equal(400)
	assert_int(int(state["spent"])).is_equal(0)
	assert_int(int(state["left"])).is_equal(400)
	assert_bool(bool(state["legal"])).is_true()
	var tree: Dictionary = state["trees"][0]
	assert_bool(bool(tree["has_tree"])).is_true()
	assert_int(int(tree["full_cost"])).is_equal(560)
	assert_int(int(tree["cap"])).is_equal(336)
	assert_str(String(_node(state, 0, "start")["state"])).is_equal("owned")
	assert_str(String(_node(state, 0, "bl1")["state"])).is_equal("buyable")
	var far: Dictionary = _node(state, 0, "bl_k")
	assert_str(String(far["state"])).is_equal("blocked")
	assert_str(String(far["reason"])).is_equal("adjacency")
	assert_str(String(far["message"])).starts_with("adjacency")


func test_a_lost_fork_is_blocked_by_its_choice_group() -> void:
	var model: HqModel = _model()
	_buy_all(model, ["bl1", "bl2", "bl3", "bl_deep"])
	var state: Dictionary = model.state()
	assert_str(String(_node(state, 0, "bl_deep")["state"])).is_equal("owned")
	var lost: Dictionary = _node(state, 0, "bl_fast")
	assert_str(String(lost["state"])).is_equal("blocked")
	assert_str(String(lost["reason"])).is_equal("choice_group")
	assert_int(int(state["spent"])).is_equal(40)
	assert_int(int(state["trees"][0]["spend"])).is_equal(40)


func _mini_tree() -> Dictionary:
	var nodes: Array = [{"id": "start", "kind": "start", "name": "Start", "links": ["a"]}]
	var ids: Array[String] = ["a", "b", "c", "d"]
	for i in range(ids.size()):
		var links: Array = ["start" if i == 0 else ids[i - 1]]
		if i + 1 < ids.size():
			links.append(ids[i + 1])
		nodes.append({"id": ids[i], "kind": "small", "name": ids[i], "links": links, "rule_text": "+1% damage.",
			"effect": {"modifiers": [{"stat": "damage_mult", "modifier_type": "multiplicative", "value": 0.01}]}})
	return {"id": "mini", "name": "Mini", "scope": "class", "owner": "rogue", "spend_cap_pct": 50, "nodes": nodes}


func test_the_spend_cap_names_cap() -> void:
	var tree: Dictionary = _mini_tree()  # four smalls of 10: full 40, cap 20
	var model := HqModel.new("rogue", "fire", {}, 400, -2, {"mini": tree})
	assert_int(int(model.state()["trees"][0]["cap"])).is_equal(20)
	assert_bool(bool(model.buy("mini", "a")["ok"])).is_true()
	assert_bool(bool(model.buy("mini", "b")["ok"])).is_true()
	var over: Dictionary = _node(model.state(), 0, "c")
	assert_str(String(over["state"])).is_equal("blocked")
	assert_str(String(over["reason"])).is_equal("cap")
	assert_str(String(model.buy("mini", "c")["rule"])).is_equal("cap")
	assert_int(int(model.state()["spent"])).is_equal(20)


func test_the_budget_names_budget() -> void:
	var model := HqModel.new("rogue", "fire", {}, 15, -2, {"mini": _mini_tree()})
	assert_bool(bool(model.buy("mini", "a")["ok"])).is_true()
	var broke: Dictionary = _node(model.state(), 0, "b")
	assert_str(String(broke["state"])).is_equal("blocked")
	assert_str(String(broke["reason"])).is_equal("budget")
	assert_int(int(model.state()["left"])).is_equal(5)


func test_the_shipped_tree_allows_one_keystone() -> void:
	var model: HqModel = _model()
	_buy_all(model, ["bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "bl_k", "gb1", "gb2", "gb3", "gb_heavy", "gb_n_heavy"])
	var state: Dictionary = model.state()
	assert_str(String(_node(state, 0, "gb_k")["reason"])).is_equal("choice_group")
	assert_int(int(state["trees"][0]["spend"])).is_equal(200)


# ---- buy, refund, respec ----

func test_buy_returns_the_new_allocation_and_a_refused_buy_names_the_rule() -> void:
	var model: HqModel = _model()
	var result: Dictionary = model.buy("rogue", "bl1")
	assert_bool(bool(result["ok"])).is_true()
	assert_array(result["allocation"]["trees"]["rogue"]).contains_exactly(["bl1"])
	var refused: Dictionary = model.buy("rogue", "bl3")
	assert_bool(bool(refused["ok"])).is_false()
	assert_str(String(refused["rule"])).is_equal("adjacency")
	assert_array(model.allocation["trees"]["rogue"]).contains_exactly(["bl1"])  # unchanged
	assert_str(String(model.buy("rogue", "nope")["rule"])).is_equal("unknown_node")
	assert_str(String(model.buy("rogue", "bl1")["rule"])).is_equal("duplicate")


func test_refund_is_allowed_for_a_leaf_and_refused_when_picks_depend_on_it() -> void:
	var model: HqModel = _model()
	_buy_all(model, ["bl1", "bl2"])
	var state: Dictionary = model.state()
	assert_bool(bool(_node(state, 0, "bl2")["refundable"])).is_true()
	assert_bool(bool(_node(state, 0, "bl1")["refundable"])).is_false()
	assert_str(String(_node(state, 0, "bl1")["refund_reason"])).is_equal("depends")
	var refused: Dictionary = model.refund("rogue", "bl1")
	assert_bool(bool(refused["ok"])).is_false()
	assert_str(String(refused["rule"])).is_equal("depends")
	assert_str(String(refused["message"])).is_equal("Other picks depend on it")
	assert_bool(bool(model.refund("rogue", "bl2")["ok"])).is_true()
	assert_bool(bool(model.refund("rogue", "bl1")["ok"])).is_true()
	assert_bool(PassiveAllocation.is_empty(model.allocation)).is_true()
	assert_str(String(model.refund("rogue", "bl1")["rule"])).is_equal("not_owned")
	assert_str(String(_node(model.state(), 0, "start")["refund_reason"])).is_equal("start")


func test_respec_tree_and_respec_all_are_free_and_complete() -> void:
	var model: HqModel = _model()
	_buy_all(model, ["bl1", "bl2", "gb1"])
	assert_bool(bool(model.respec_tree("rogue")["ok"])).is_true()
	assert_bool(PassiveAllocation.is_empty(model.allocation)).is_true()
	_buy_all(model, ["bl1", "gb1"])
	assert_bool(bool(model.respec_all()["ok"])).is_true()
	assert_bool(PassiveAllocation.is_empty(model.allocation)).is_true()
	assert_int(int(model.state()["spent"])).is_equal(0)


# ---- no tree yet ----

func test_wizard_and_fire_ship_trees_and_a_scope_with_none_is_not_an_error() -> void:
	var state: Dictionary = _model({}, 400, "wizard", "water").state()  # META4: Wizard and Fire ship; Water has no tree yet
	var class_tree: Dictionary = state["trees"][0]
	var element_tree: Dictionary = state["trees"][1]
	assert_bool(bool(class_tree["has_tree"])).is_true()
	assert_bool(bool(element_tree["has_tree"])).is_false()
	assert_str(String(class_tree["scope"])).is_equal("class")
	assert_str(String(class_tree["owner"])).is_equal("wizard")
	assert_str(String(element_tree["owner"])).is_equal("water")
	assert_array(element_tree["nodes"]).is_empty()
	assert_bool(bool(state["legal"])).is_true()
	var rogue_state: Dictionary = _model().state()
	assert_bool(bool(rogue_state["trees"][1]["has_tree"])).is_true()  # META4b: Rogue and Wizard share the Fire tree
	assert_str(String(rogue_state["trees"][1]["tree_id"])).is_equal("fire")
	assert_bool(bool(_model({}, 400, "wizard", "fire").state()["trees"][1]["has_tree"])).is_true()
	assert_str(String(_model({}, 400, "wizard").buy("rogue", "bl1")["rule"])).is_equal("scope")
	assert_str(String(_model().buy("", "x")["rule"])).is_equal("no_tree")


# ---- stale allocations ----

func test_a_stale_allocation_is_reported_with_its_rules_and_reset() -> void:
	var stale: Dictionary = PassiveAllocation.make({"rogue": ["bl1", "bl_k"], "ghost": ["a"]})
	var model: HqModel = _model(stale)
	var state: Dictionary = model.state()
	assert_bool(bool(state["legal"])).is_false()
	assert_bool(bool(state["stale"])).is_true()
	var rules: Array[String] = []
	for problem: Dictionary in (state["problems"] as Array):
		rules.append(String(problem["rule"]))
	assert_array(rules).contains(["adjacency", "unknown_tree"])
	assert_bool(bool(state["trees"][0]["legal"])).is_false()
	assert_str(String(_node(state, 0, "bl2")["reason"])).is_equal("stale")
	assert_bool(bool(model.buy("rogue", "bl2")["ok"])).is_false()
	assert_bool(bool(model.reset_stale()["ok"])).is_true()
	assert_bool(bool(model.state()["legal"])).is_true()
	assert_bool(PassiveAllocation.is_empty(model.allocation)).is_true()


func test_reset_stale_keeps_the_trees_that_are_fine() -> void:
	var model: HqModel = _model(PassiveAllocation.make({"rogue": ["bl1", "bl2"], "ghost": ["a"]}))
	assert_bool(bool(model.state()["stale"])).is_true()
	model.reset_stale()
	assert_array(model.allocation["trees"]["rogue"]).contains_exactly(["bl1", "bl2"])
	assert_bool(model.allocation["trees"].has("ghost")).is_false()


func test_a_budget_that_fell_below_the_spend_is_stale_and_reset_clears_all() -> void:
	var model: HqModel = HqModel.new("rogue", "fire", PassiveAllocation.make({"rogue": ["bl1", "bl2", "bl3"]}), 20)
	assert_bool(bool(model.state()["stale"])).is_true()
	assert_bool(bool(model.refund("rogue", "bl3")["ok"])).is_true()  # a refund can fix it too
	assert_bool(bool(model.state()["stale"])).is_false()


# ---- saving ----

func test_every_change_is_saved_through_the_store_to_the_loadouts_file() -> void:
	var store := LoadoutStore.new(STORE_PATH)
	assert_array(store.save_entry("rogue", 0, LoadoutCheck.make_entry("Bleed", CharacterDatabase.starting_deck("rogue")))).is_empty()
	var profile := PlayerProfile.new(PROFILE_PATH)
	profile.shares_wallet = 400
	var model: HqModel = HqModel.for_slot("rogue", 0, profile, store)
	assert_object(model).is_not_null()
	assert_bool(bool(model.buy("rogue", "bl1")["ok"])).is_true()
	assert_bool(bool(model.buy("rogue", "bl2")["ok"])).is_true()
	var disk: LoadoutStore = LoadoutStore.new(STORE_PATH)  # a fresh read of the file
	assert_array(disk.entry("rogue", 0)["passive_allocation"]["trees"]["rogue"]).contains_exactly(["bl1", "bl2"])
	assert_array(disk.entry("rogue", 0)["deck"]).contains_exactly(CharacterDatabase.starting_deck("rogue"))
	model.refund("rogue", "bl2")
	assert_array(LoadoutStore.new(STORE_PATH).entry("rogue", 0)["passive_allocation"]["trees"]["rogue"]).contains_exactly(["bl1"])
	model.respec_all()
	assert_bool(PassiveAllocation.is_empty(LoadoutStore.new(STORE_PATH).entry("rogue", 0)["passive_allocation"])).is_true()
	assert_object(HqModel.for_slot("rogue", 3, profile, store)).is_null()  # an empty slot has no model


func test_the_saved_picks_reach_a_new_run() -> void:
	var store := LoadoutStore.new(STORE_PATH)
	assert_array(store.save_entry("rogue", 0, LoadoutCheck.make_entry("Bleed", CharacterDatabase.starting_deck("rogue")))).is_empty()
	var profile := PlayerProfile.new(PROFILE_PATH)
	profile.shares_wallet = 400
	var model: HqModel = HqModel.for_slot("rogue", 0, profile, store)
	_buy_all(model, ["bl1", "bl2", "bl3"])
	var state: RunState = RunState.new_run(1, CharacterDatabase.starting_deck("rogue"), 3, "rogue")
	LoadoutSession.reset()
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE_PATH
	profile.write()
	assert_array(LoadoutStart.apply(state, LoadoutStore.new(STORE_PATH).entry("rogue", 0))).is_empty()
	assert_int(state.passives.size()).is_equal(3)


func test_an_in_memory_store_keeps_the_edit_and_writes_no_file() -> void:
	var store: LoadoutStore = LoadoutStore.in_memory()
	store.save_entry("rogue", 0, LoadoutCheck.make_entry("Mem", CharacterDatabase.starting_deck("rogue")))
	var model: HqModel = HqModel.for_slot("rogue", 0, PlayerProfile.in_memory(), store)
	assert_object(model).is_not_null()
	assert_int(model.budget).is_equal(0)
	var memory_model: HqModel = HqModel.new("rogue", "fire", {}, 50)
	assert_bool(bool(memory_model.buy("rogue", "bl1")["ok"])).is_true()


# ---- ui_pos ----

func _tree_with_pos(pos: Variant) -> Dictionary:
	var tree: Dictionary = (TreeDatabase.get_tree("rogue") as Dictionary).duplicate(true)
	for node: Dictionary in tree["nodes"]:
		if String(node["id"]) == "bl1":
			node["ui_pos"] = pos
	return tree


func test_ui_pos_is_optional_numbers_only() -> void:
	assert_array(PassiveTree.validate(TreeDatabase.get_tree("rogue"), "rogue", RelicDatabase.all_relics())).is_empty()
	assert_array(PassiveTree.validate(_tree_with_pos([1, 2.5]), "rogue", RelicDatabase.all_relics())).is_empty()
	for bad: Variant in ["x", [1], [1, 2, 3], ["a", 2], [1, null], {"x": 1}]:
		assert_array(PassiveTree.validate(_tree_with_pos(bad), "rogue", RelicDatabase.all_relics())).is_not_empty()


func test_ui_pos_reaches_the_node_state() -> void:
	var tree: Dictionary = _tree_with_pos([3, 4])
	var model := HqModel.new("rogue", "fire", {}, 100, -2, {"rogue": tree})
	assert_array(_node(model.state(), 0, "bl1")["ui_pos"]).contains_exactly([3, 4])
	assert_array(_node(model.state(), 0, "bl2")["ui_pos"]).is_empty()


# ---- per-act elites ----

func test_elite_severance_counts_one_act_only() -> void:
	var state: RunState = RunState.new_run(1, CharacterDatabase.starting_deck("rogue"), 3, "rogue")
	state.kills_counted.assign(["a1_r3", "a1_r5_event", "a2_r2"])
	var one: Dictionary = MetaShares.elite_summary_for_act(state, 1)
	assert_int(int(one["count"])).is_equal(2)
	assert_int(int(one["total"])).is_equal(2 * MetaConfig.shares_per_elite())
	assert_int(int(MetaShares.elite_summary_for_act(state, 2)["count"])).is_equal(1)
	assert_int(int(MetaShares.elite_summary_for_act(state, 3)["count"])).is_equal(0)
	assert_int(int(MetaShares.elite_summary(state)["count"])).is_equal(3)  # the run total is unchanged


# ---- the seeded scratch fixtures ----

func test_the_hq_fixtures_load_clean_with_400_shares() -> void:
	var profile := PlayerProfile.new("res://tests/fixtures/hq/profile_400.json")
	assert_str(profile.problem).is_empty()
	assert_int(profile.shares_wallet).is_equal(400)
	var store := LoadoutStore.new("res://tests/fixtures/hq/loadouts.json")
	assert_array(store.flagged()).is_empty()
	assert_array(store.usable_indices("rogue")).contains_exactly([0])
	assert_array(store.usable_indices("wizard")).contains_exactly([0])
	var rogue: HqModel = HqModel.for_slot("rogue", 0, profile, store)
	assert_int(int(rogue.state()["budget"])).is_equal(400)
	assert_bool(bool(rogue.state()["trees"][0]["has_tree"])).is_true()
	var wizard: HqModel = HqModel.for_slot("wizard", 0, profile, store)
	assert_bool(bool(wizard.state()["trees"][0]["has_tree"])).is_true()  # META4a


func test_the_hq_rogue_preset_seeds_scratch_files_from_the_fixtures() -> void:
	var presets: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tools/capture_presets.json"))
	var preset: Dictionary = (presets as Dictionary)["hq_rogue"]
	for key: String in ["seed_profile", "seed_loadouts"]:
		assert_bool(FileAccess.file_exists("res://" + String(preset[key]))).override_failure_message(key).is_true()
	assert_str(String(preset.get("screen", ""))).is_equal("hq")  # META3b: HQ has an entry point now, so the preset lands on it
