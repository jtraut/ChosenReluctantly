extends GdUnitTestSuite
## META6a: the sim account presets (data/sim_accounts.json) are legal against their own share totals, follow the average-player rule, and the sim flags are refused or applied.

const CLASSES: Array[String] = ["rogue", "wizard"]
const SHARES: Dictionary = {"early": 150, "mid": 500, "max": 1200}


func after_test() -> void:
	LoadoutSession.reset()
	RunSession.start_passives = {}
	RunSession.start_benefits = {}
	RunSession.clear()


func _tool(args: PackedStringArray) -> Dictionary:
	var output: Array = []
	var full: PackedStringArray = ["--headless", "--fixed-fps", "60"] + ToolLog.args("meta6a") + ["--path", ProjectSettings.globalize_path("res://")]
	full.append_array(args)
	var code: int = OS.execute(OS.get_executable_path(), full, output, true)
	return {"code": code, "text": String(output[0]) if not output.is_empty() else ""}


func test_the_shipped_file_is_valid() -> void:
	assert_array(SimAccounts.problems(SimAccounts.read())).is_empty()


func test_every_preset_is_legal_against_its_own_share_total() -> void:
	var data: Dictionary = SimAccounts.read()
	for class_id: String in CLASSES:
		for name: String in SimAccounts.PRESETS:
			var preset: Dictionary = (data["classes"][class_id] as Dictionary)[name]
			var ranks: Dictionary = SimAccounts.ranks_of(preset)
			var budget: int = int(preset["shares"]) - Benefits.held(ranks)
			var verdict: Dictionary = PassiveAllocation.check(SimAccounts.allocation_of(preset), budget, {"character_id": class_id, "element": "fire"})
			assert_bool(bool(verdict["ok"])).override_failure_message("%s %s: %s" % [class_id, name, str(verdict["messages"])]).is_true()
			# The shares are the whole account: the trees and the Benefits add up to the stated total, within one node of it for max (the 60% cap, 336, is not a multiple of 10).
			assert_int(int(verdict["total"]) + Benefits.held(ranks)).is_equal(int(SHARES[name]))
			assert_int(int(preset["shares"])).is_equal(int(SHARES[name]))


func test_max_is_at_the_cap_and_a_keystone_is_only_in_max() -> void:
	var data: Dictionary = SimAccounts.read()
	for class_id: String in CLASSES:
		for name: String in SimAccounts.PRESETS:
			var preset: Dictionary = (data["classes"][class_id] as Dictionary)[name]
			var keystones: int = 0
			for tree_id: String in (preset["passives"] as Dictionary).keys():
				var by_id: Dictionary = PassiveTree.nodes_by_id(TreeDatabase.get_tree(tree_id))
				for node_id: Variant in (preset["passives"][tree_id] as Array):
					if String((by_id[String(node_id)] as Dictionary)["kind"]) == "keystone":
						keystones += 1
			assert_int(keystones).is_equal(2 if name == "max" else 0)
		var max_preset: Dictionary = (data["classes"][class_id] as Dictionary)["max"]
		for tree_id: String in (max_preset["passives"] as Dictionary).keys():
			var tree: Dictionary = TreeDatabase.get_tree(tree_id)
			var spend: int = PassiveAllocation.spend_of(tree, max_preset["passives"][tree_id])
			assert_int(spend).is_greater_equal(PassiveTree.cap_shares(tree) - 30)
		var all_ranks: bool = true
		for id: String in Benefits.ids():
			all_ranks = all_ranks and int((max_preset["benefits"] as Dictionary).get(id, 0)) == Benefits.max_rank(id)
		assert_bool(all_ranks).is_true()


func test_benefits_are_bought_cheapest_first() -> void:
	# For each preset, no unbought next rank is cheaper than a rank that was bought.
	var data: Dictionary = SimAccounts.read()
	for class_id: String in CLASSES:
		for name: String in SimAccounts.PRESETS:
			var ranks: Dictionary = SimAccounts.ranks_of((data["classes"][class_id] as Dictionary)[name])
			var dearest_bought: int = 0
			var cheapest_left: int = 1000000
			for id: String in Benefits.ids():
				var rank: int = Benefits.rank_of(ranks, id)
				if rank > 0:
					dearest_bought = maxi(dearest_bought, Benefits.next_cost(id, rank - 1))
				if Benefits.next_cost(id, rank) > 0:
					cheapest_left = mini(cheapest_left, Benefits.next_cost(id, rank))
			assert_int(dearest_bought).is_less_equal(cheapest_left)


func test_a_bad_file_is_named() -> void:
	var data: Dictionary = SimAccounts.read()
	var broken: Dictionary = data.duplicate(true)
	((broken["classes"]["rogue"] as Dictionary)["early"] as Dictionary)["shares"] = 100  # 110 of tree spend + 40 of Benefits no longer fit
	var found: Array[String] = SimAccounts.problems(broken)
	assert_bool(not found.is_empty() and "budget" in found[0]).is_true()
	broken = data.duplicate(true)
	((broken["classes"]["wizard"] as Dictionary)["mid"] as Dictionary)["passives"]["fire"] = ["of3"]  # not next to the start
	assert_bool(not SimAccounts.problems(broken).is_empty()).is_true()
	(broken["classes"] as Dictionary)["bard"] = {}
	assert_bool("unknown class" in " ".join(SimAccounts.problems(broken))).is_true()


func test_resolve_never_touches_a_profile() -> void:
	var problems: Array[String] = []
	var resolved: Dictionary = SimAccounts.resolve("rogue", "max", problems)
	assert_array(problems).is_empty()
	assert_int(int(resolved["shares"])).is_equal(1200)
	assert_bool((resolved["benefits"] as Dictionary).has("health_plan")).is_true()
	var bad: Array[String] = []
	assert_dict(SimAccounts.resolve("rogue", "huge", bad)).is_empty()
	assert_bool(not bad.is_empty()).is_true()


func test_begin_new_run_with_an_account_applies_it_and_leaves_no_cached_profile() -> void:
	LoadoutSession.reset()
	var problems: Array[String] = []
	var resolved: Dictionary = SimAccounts.resolve("rogue", "max", problems)
	RunSession.start_passives = resolved["passives"]
	RunSession.start_benefits = resolved["benefits"]
	var state: RunState = RunSession.begin_new_run(7, "rogue")
	assert_bool(state.passives.is_empty()).is_false()
	assert_bool(state.benefits.is_empty()).is_false()
	assert_float(state.benefit_max_hp).is_equal(10.0)
	# META5 qa D1: a run start that only reads the profile does not create or cache one.
	RunSession.start_benefits = {}
	LoadoutSession.reset()
	RunSession.begin_new_run(8, "rogue")
	assert_object(LoadoutSession._profile).is_null()


func test_sim_flags_are_refused_with_exit_2() -> void:
	var base: Array[String] = ["res://tools/WaveSim.tscn", "--", "--seed=1", "--seconds=5"]
	for extra: Array in [["--sim-account=max", "--sim-passives=rogue:sv1"], ["--sim-account=max"], ["--run", "--sim-account=huge"], ["--run", "--sim-passives=rogue:zz"], ["--run", "--sim-benefits=health_plan:9"], ["--run", "--sim-class=wizard", "--sim-passives=rogue:sv1"]]:
		var args: PackedStringArray = PackedStringArray(base)
		args.append_array(PackedStringArray(extra))
		var result: Dictionary = _tool(args)
		assert_int(int(result["code"])).override_failure_message("%s: %s" % [str(extra), String(result["text"]).right(300)]).is_equal(2)
