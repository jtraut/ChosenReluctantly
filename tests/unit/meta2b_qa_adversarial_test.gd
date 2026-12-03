class_name Meta2bQaAdversarialTest
extends GdUnitTestSuite
## qa (META2b): adversarial allocations against the shipped Rogue tree, independent of the gameplay-dev suite.
## Brute force over every subset of notables (each with its shortest path from the start), plus islands and cap edges.

const TREE := "rogue"
const CONTEXT := {"character_id": "rogue", "element": "fire"}


func before_test() -> void:
	TreeDatabase.reset()
	TreeDatabase.load_all()


func after_test() -> void:
	TreeDatabase.reset()


func _tree() -> Dictionary:
	return TreeDatabase.get_tree(TREE)


func _verdict(nodes: Array) -> Dictionary:
	return PassiveAllocation.check(PassiveAllocation.make({TREE: nodes}), 100000, CONTEXT)


func _rules(nodes: Array) -> Array[String]:
	var out: Array[String] = []
	for p: Dictionary in (_verdict(nodes)["problems"] as Array):
		out.append(String(p["rule"]))
	return out


# Shortest path (excluding start) from the start node to `target` over links.
func _path_to(target: String) -> Array[String]:
	var by_id: Dictionary = PassiveTree.nodes_by_id(_tree())
	var start: String = PassiveTree.start_id(_tree())
	var prev: Dictionary = {start: ""}
	var queue: Array[String] = [start]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == target:
			break
		for link: Variant in ((by_id[cur] as Dictionary)["links"] as Array):
			var next: String = String(link)
			if not prev.has(next):
				prev[next] = cur
				queue.append(next)
	var path: Array[String] = []
	var at: String = target
	while at != start and prev.has(at):
		path.push_front(at)
		at = String(prev[at])
	return path


func test_every_subset_of_five_or_more_notables_is_illegal_and_no_subset_is_all_eight() -> void:
	var notables: Array[String] = []
	for n: Variant in (_tree()["nodes"] as Array):
		if String((n as Dictionary)["kind"]) == "notable":
			notables.append(String((n as Dictionary)["id"]))
	assert_int(notables.size()).is_equal(8)
	var legal_max: int = 0
	for mask: int in range(1, 1 << notables.size()):
		var picks: Dictionary = {}
		var count: int = 0
		for i: int in range(notables.size()):
			if mask & (1 << i):
				count += 1
				for id: String in _path_to(notables[i]):
					picks[id] = true
		var rules: Array[String] = _rules(picks.keys())
		if rules.is_empty():
			legal_max = maxi(legal_max, count)
		if count >= 5:
			assert_array(rules).override_failure_message("mask %d (%d notables) was legal or lacked choice_group: %s" % [mask, count, str(rules)]).contains("choice_group")
	assert_int(legal_max).is_less(8)
	assert_int(legal_max).is_less_equal(4)


func test_an_island_has_no_path_to_start() -> void:
	assert_array(_rules(["bl_n_deep"])).contains("adjacency")
	assert_array(_rules(["bl1", "bl3"])).contains("adjacency")
	assert_array(_rules(["bl_k", "bl_deep", "bl_n_deep"])).contains("adjacency")
	assert_array(_rules(["gb_k"])).contains("adjacency")


func test_one_keystone_in_each_group_is_rejected_and_either_alone_is_not_over_cap() -> void:
	var bl: Array = ["bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "bl_k"]
	var gb: Array = ["gb1", "gb2", "gb3", "gb_heavy", "gb_n_heavy", "gb_k"]
	assert_bool(bool(_verdict(bl)["ok"])).is_true()
	assert_bool(bool(_verdict(gb)["ok"])).is_true()
	assert_array(_rules(bl + gb)).contains("choice_group")


func test_cap_is_strict_just_over_and_just_under() -> void:
	# 336 cap; costs are multiples of 10 so 330 is the largest legal spend and 340 the least over.
	var base: Array = ["hr1", "hr2", "hr3", "hr_hit", "hr_n_hit", "bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "gb1", "gb2", "gb3", "gb_heavy", "gb_n_heavy", "sv1", "sv2", "sv3", "sv_hp", "sv_n_hp"]
	var v: Dictionary = _verdict(base)
	assert_int(int((v["spend"] as Dictionary)[TREE])).is_equal(280)
	assert_bool(bool(v["ok"])).is_true()
	var over: Dictionary = _verdict(base + ["bl_k"])
	assert_int(int((over["spend"] as Dictionary)[TREE])).is_equal(340)
	assert_array(_rules(base + ["bl_k"])).contains("cap")
	# A duplicate and an unknown node fail loudly.
	assert_array(_rules(["bl1", "bl1"])).contains("duplicate")
	assert_array(_rules(["nope"])).contains("unknown_node")
	# Another class's context: the Rogue tree in a Wizard loadout is refused.
	var wiz: Dictionary = PassiveAllocation.check(PassiveAllocation.make({TREE: ["bl1"]}), 1000, {"character_id": "wizard", "element": "fire"})
	assert_bool(bool(wiz["ok"])).is_false()


# ---- live wiring: real events through the run's own PassiveRules manager (no stubbed runner) ----

const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"


func _live_run(nodes: Array) -> Main:
	MetaConfig.reset()
	RunConfig.reset_cache()
	CardDatabase.load_all()
	RelicDatabase.load_all()
	RunSession.clear()
	RunSession.map_override = 0
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	assert_array(PassiveStart.apply(state, PassiveAllocation.make({TREE: nodes}), -1, CONTEXT)).is_empty()
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	await get_tree().process_frame
	return main


func test_live_run_sick_leave_and_combo_meal_fire_from_real_events() -> void:
	var main: Main = await _live_run(["sv1", "sv2", "sv3", "sv_hp", "sv_n_hp", "hr1", "hr2", "hr3", "hr_hit", "hr_n_hit"])
	assert_object(main.run_controller.find_child("PassiveRules", false, false)).is_not_null()
	main.player.health.current_health = 5.0
	CombatLink.events().notify_room_cleared(1, "combat")
	await get_tree().process_frame
	assert_float(main.player.health.current_health).is_equal_approx(9.0, 0.001)
	var before: float = main.player.stat_modifiers.apply("damage_mult", 1.0)
	CombatLink.events().notify_dash_ended(Vector3.ZERO, Vector3(3, 0, 0), "x")
	await get_tree().process_frame
	assert_float(main.player.stat_modifiers.apply("damage_mult", 1.0)).is_greater(before * 1.2)
	RunSession.clear()
	RunSession.map_override = -1


# Escalation Notice (0.5 s internal cooldown, 3 s buff, a new modifier id each time) stacks. This measures how far.
func test_live_run_escalation_notice_stacking_is_bounded_sanely() -> void:
	var main: Main = await _live_run(["gb1", "gb2", "gb3", "gb_heavy", "gb_n_heavy"])
	var enemy := RelayTarget.new("enemy", 1000.0)
	main.add_child(enemy)
	var base: float = main.player.stat_modifiers.apply("attack_interval.light", 0.6)
	var lowest: float = base
	for i: int in range(8):
		CombatLink.events().notify_hit(enemy, 5.0, "physical", &"hit", "heavy")
		lowest = minf(lowest, main.player.stat_modifiers.apply("attack_interval.light", 0.6))
		await get_tree().create_timer(0.55).timeout
	var stacked: float = lowest
	print("QA stacking: light interval base %.3f, lowest after 8 heavy hits 0.55 s apart %.3f" % [base, stacked])
	# A buff described as 25% faster should not drive the interval below half of base.
	assert_float(stacked).override_failure_message("Escalation Notice stacked: interval %.3f from %.3f" % [stacked, base]).is_greater_equal(base * 0.5)
	RunSession.clear()
	RunSession.map_override = -1
