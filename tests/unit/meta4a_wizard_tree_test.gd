class_name Meta4aWizardTreeTest
extends GdUnitTestSuite
## META4a: the shipped Wizard passive tree (data/trees/wizard.json). It validates, its trade-offs hold under PassiveAllocation.check, and each node kind
## (small, notable, keystone) does its work in a headless room. Scratch state only; the real profile is never touched.

const TREE := "wizard"
const CONTEXT := {"character_id": "wizard", "element": "fire"}
const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"

# A sensible capped build per branch: its smalls, one fork side, that side's notable (and its keystone where it has one), plus a little Tenure.
const THESIS: Array = ["th1", "th2", "th3", "th_fast", "th_n_fast", "th_k", "tn1", "tn2", "tn3"]
const DEPARTURE: Array = ["dl1", "dl2", "dl3", "dl_area", "dl_n_area", "tn1", "tn2", "tn3", "tn_hp", "tn_n_hp"]
const WARD: Array = ["wd1", "wd2", "wd3", "wd_util", "wd_n_util", "wd_k", "tn1", "tn2", "tn3"]
const TENURE: Array = ["tn1", "tn2", "tn3", "tn_armor", "tn_n_armor", "dl1", "dl2", "dl3", "dl_move", "dl_n_move", "th1", "th2", "th3", "th_stack", "th_n_stack"]

var _fired: Array[String] = []


func before_test() -> void:
	MetaConfig.reset()
	RunConfig.reset_cache()
	CardDatabase.load_all()
	RelicDatabase.load_all()
	RunSession.clear()
	RunSession.map_override = 0
	RunSession.start_passives = {}
	TreeDatabase.reset()
	TreeDatabase.load_all()
	_fired.clear()


func after_test() -> void:
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.start_passives = {}
	RunConfig.reset_cache()
	MetaConfig.reset()
	TreeDatabase.reset()
	Juice.reset()
	GamePause.reset()
	get_tree().paused = false


func _tree() -> Dictionary:
	return TreeDatabase.get_tree(TREE)


func _node(id: String) -> Dictionary:
	return PassiveTree.nodes_by_id(_tree())[id]


func _verdict(nodes: Array) -> Dictionary:
	return PassiveAllocation.check(PassiveAllocation.make({TREE: nodes}), 100000, CONTEXT)


func _rules(nodes: Array) -> Array[String]:
	var rules: Array[String] = []
	for problem: Dictionary in (_verdict(nodes)["problems"] as Array):
		rules.append(String(problem["rule"]))
	return rules


func _of_kind(kind: String) -> Array[String]:
	var ids: Array[String] = []
	for node: Variant in (_tree()["nodes"] as Array):
		if String((node as Dictionary)["kind"]) == kind:
			ids.append(String((node as Dictionary)["id"]))
	return ids


# ---- shape ----

func test_the_shipped_wizard_tree_loads_and_validates() -> void:
	assert_array(TreeDatabase.problems()).is_empty()
	assert_bool(TreeDatabase.has_tree(TREE)).is_true()
	assert_array(PassiveTree.validate(_tree(), TREE, RelicDatabase.all_relics())).is_empty()
	assert_str(String(_tree()["scope"])).is_equal("class")
	assert_str(String(_tree()["owner"])).is_equal("wizard")
	assert_int((_tree()["nodes"] as Array).size()).is_equal(31)
	assert_int(_of_kind("start").size()).is_equal(1)
	assert_int(_of_kind("small").size()).is_equal(20)
	assert_int(_of_kind("notable").size()).is_equal(8)
	assert_int(_of_kind("keystone").size()).is_equal(2)


func test_cost_and_cap() -> void:
	assert_int(PassiveTree.full_cost(_tree())).is_equal(560)
	assert_int(int(_tree()["spend_cap_pct"])).is_equal(60)
	assert_int(PassiveTree.cap_shares(_tree())).is_equal(336)


func test_smalls_use_modifiers_only_and_the_rest_carry_rule_text() -> void:
	for node: Variant in (_tree()["nodes"] as Array):
		var data: Dictionary = node
		if String(data["kind"]) == "start":
			continue
		assert_bool(String(data.get("rule_text", "")).length() > 0).override_failure_message("%s has no rule_text" % data["id"]).is_true()
		var effect: Dictionary = data["effect"]
		if String(data["kind"]) == "small":
			assert_bool(effect.has("triggers")).override_failure_message("small %s has a trigger" % data["id"]).is_false()
			assert_int((effect["modifiers"] as Array).size()).is_equal(1)


func test_the_ward_branch_has_no_melee_or_attack_replacement() -> void:
	# The spellblade is the Battlemage subclass, not a tree node (BUILD_DEPTH §5, D56).
	for node: Variant in (_tree()["nodes"] as Array):
		var text: String = JSON.stringify((node as Dictionary).get("effect", {}))
		assert_bool(text.contains("attack_damage_mult") or text.contains("attack_interval") or text.contains("attack_cooldown")).override_failure_message("%s touches light/heavy attacks" % node["id"]).is_false()


func _groups() -> Dictionary:
	var groups: Dictionary = {}
	for node: Variant in (_tree()["nodes"] as Array):
		var data: Dictionary = node
		if data.has("choice_group"):
			var list: Array = groups.get(String(data["choice_group"]), [])
			list.append(String(data["id"]))
			groups[String(data["choice_group"])] = list
	return groups


func test_every_branch_has_a_two_way_fork_with_a_notable_on_each_side() -> void:
	var groups: Dictionary = _groups()
	assert_int(groups.size()).is_equal(5)  # four forks and the keystones
	for group: String in groups.keys():
		assert_int((groups[group] as Array).size()).is_equal(2)
	assert_array(groups["keystones"] as Array).contains_exactly_in_any_order(["th_k", "wd_k"])
	for fork: String in ["fork_thesis", "fork_departure", "fork_ward", "fork_tenure"]:
		for member: String in (groups[fork] as Array):
			assert_str(_notable_beyond(member)).is_not_empty()


func _notable_beyond(fork_node: String) -> String:
	for link: Variant in (_node(fork_node)["links"] as Array):
		if String(_node(String(link))["kind"]) == "notable":
			return String(link)
	return ""


# ---- the trade-off holds (META.md 3a) ----

func test_a_sensible_capped_build_for_each_branch_is_legal() -> void:
	for build: Array in [THESIS, DEPARTURE, WARD, TENURE]:
		var verdict: Dictionary = _verdict(build)
		assert_bool(bool(verdict["ok"])).override_failure_message("%s: %s" % [str(build), str(verdict["messages"])]).is_true()
		assert_int(int((verdict["spend"] as Dictionary)[TREE])).is_less_equal(PassiveTree.cap_shares(_tree()))


func test_both_keystones_are_rejected_by_the_choice_group() -> void:
	var both: Array = ["th1", "th2", "th3", "th_fast", "th_n_fast", "th_k", "wd1", "wd2", "wd3", "wd_util", "wd_n_util", "wd_k"]
	assert_array(_rules(both)).contains("choice_group")


func test_both_sides_of_any_fork_are_rejected() -> void:
	var forks: Dictionary = {
		"fork_thesis": [["th1", "th2", "th3"], "th_stack", "th_fast"],
		"fork_departure": [["dl1", "dl2", "dl3"], "dl_move", "dl_area"],
		"fork_ward": [["wd1", "wd2", "wd3"], "wd_armor", "wd_util"],
		"fork_tenure": [["tn1", "tn2", "tn3"], "tn_hp", "tn_armor"],
	}
	for fork: String in forks.keys():
		var parts: Array = forks[fork]
		var nodes: Array = (parts[0] as Array) + [parts[1], parts[2]]
		assert_array(_rules(nodes)).override_failure_message(fork).contains("choice_group")
		var skipped: Array = (parts[0] as Array) + [parts[1], _notable_beyond(String(parts[2]))]
		assert_array(_rules(skipped)).override_failure_message(fork).contains("adjacency")


func test_the_whole_tree_is_rejected_by_the_cap() -> void:
	var everything: Array = []
	for node: Variant in (_tree()["nodes"] as Array):
		if String((node as Dictionary)["kind"]) != "start":
			everything.append(String((node as Dictionary)["id"]))
	assert_array(_rules(everything)).contains("cap")
	var forks_all: Array = ["th1", "th2", "th3", "th_fast", "th_n_fast", "dl1", "dl2", "dl3", "dl_area", "dl_n_area", "wd1", "wd2", "wd3", "wd_util", "wd_n_util", "tn1", "tn2", "tn3", "tn_hp", "tn_n_hp"]
	assert_array(_rules(forks_all)).is_empty()  # one side of each fork is 280 shares, under 336
	assert_array(_rules(forks_all + ["th_k"])).contains("cap")  # a keystone on top is 340, over 336


func test_no_allocation_reaches_every_notable() -> void:
	for notable: String in _of_kind("notable"):
		var entrances: Array[String] = []
		for link: Variant in (_node(notable)["links"] as Array):
			if String(_node(String(link))["kind"]) != "keystone":
				entrances.append(String(link))
		assert_int(entrances.size()).is_equal(1)
		assert_bool(_node(entrances[0]).has("choice_group")).is_true()
	var path: Array = ["th1", "th2", "th3", "th_fast", "th_stack", "dl1", "dl2", "dl3", "dl_move", "dl_area", "wd1", "wd2", "wd3", "wd_armor", "wd_util", "tn1", "tn2", "tn3", "tn_hp", "tn_armor"]
	assert_array(_rules(path + _of_kind("notable"))).contains("choice_group")


func test_a_capped_sample_and_the_passives_flag_are_legal() -> void:
	var sample: Array = THESIS + ["wd1", "wd2", "wd3", "dl1", "dl2", "dl3", "tn_hp", "tn_n_hp"]
	var verdict: Dictionary = _verdict(sample)
	assert_bool(bool(verdict["ok"])).override_failure_message(str(verdict["messages"])).is_true()
	var flag: Dictionary = RelicArgs.parse_passives("wizard:" + "+".join(sample))
	assert_bool(flag.is_empty()).is_false()


# ---- each node kind does its work ----

func _spawn_run() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	return main


func test_smalls_and_the_thesis_keystone_apply_in_a_room() -> void:
	var state: RunState = RunSession.begin_new_run(31, "wizard")
	assert_array(PassiveStart.apply(state, PassiveAllocation.make({TREE: THESIS}), -1, CONTEXT)).is_empty()
	var main: Main = _spawn_run()
	await get_tree().process_frame
	await get_tree().process_frame
	var mods: StatModifiers = main.player.stat_modifiers
	assert_float(mods.apply("armor", 0.0)).is_equal_approx(3.0, 0.0001)  # tn2
	assert_float(state.passive_max_hp).is_equal(2.0)  # tn1
	assert_float(mods.apply("damage_mult", 1.0)).is_equal_approx(1.03, 0.0001)  # th3
	assert_float(mods.apply("slot_cooldown.recovery", 10.0)).is_equal_approx(9.7, 0.001)  # tn3
	# keystone th_k: Charge stacks 10 + 1 (th1) + 8; Attack: AoE cooldown +30%
	assert_float(mods.apply("status_max_stacks.charge", 10.0)).is_equal_approx(19.0, 0.0001)
	assert_float(mods.apply("slot_cooldown.attack_aoe", 10.0)).is_equal_approx(13.0, 0.001)
	assert_float(mods.apply("slot_cooldown.attack_single", 10.0)).is_equal_approx(10.0 * (1.0 - 0.08), 0.001)  # th2 + th_fast
	assert_object(main.run_controller.relic_manager()).is_null()


func test_the_ward_keystone_trades_mobility_for_armor() -> void:
	var state: RunState = RunSession.begin_new_run(31, "wizard")
	assert_array(PassiveStart.apply(state, PassiveAllocation.make({TREE: WARD}), -1, CONTEXT)).is_empty()
	var main: Main = _spawn_run()
	await get_tree().process_frame
	await get_tree().process_frame
	var mods: StatModifiers = main.player.stat_modifiers
	assert_float(mods.apply("armor", 0.0)).is_equal_approx(21.0, 0.0001)  # wd1 3 + tn2 3 + wd_k 15
	assert_float(mods.apply("slot_cooldown.movement", 10.0)).is_equal_approx(15.0, 0.001)
	assert_float(mods.apply("move_speed", 10.0)).is_equal_approx(9.0, 0.001)
	assert_float(mods.apply("slot_cooldown.utility", 10.0)).is_equal_approx(10.0 * (1.0 - 0.08), 0.001)


func _manager(main: Main, node_id: String) -> RelicManager:
	var relic: Dictionary = PassiveTree.as_relic(TREE, _node(node_id))
	var manager := RelicManager.new()
	main.add_child(manager)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	manager.configure(main.player, main, rng, CombatEvents, {String(relic["id"]): relic})
	manager.load_relics([String(relic["id"])] as Array[String])
	return manager


func _spawn_main() -> Main:
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.camera = null
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	return main


func _cast(slot_type: String) -> Dictionary:
	return {"event": "card_cast", "slot_type": slot_type, "card_id": "x", "tags": [] as Array[String], "origin": ""}


func test_every_notable_fires_on_its_event_and_not_on_a_wrong_one() -> void:
	var main: Main = _spawn_main()
	var dash: Dictionary = {"event": "dash_ended", "position": Vector3.ZERO, "card_id": "x", "origin": ""}
	var cleared: Dictionary = {"event": "room_cleared", "room_type": "combat", "origin": ""}
	var cases: Array = [
		["th_n_stack", _cast("attack_single"), 3, _cast("utility")],
		["th_n_fast", _cast("attack_single"), 1, _cast("attack_aoe")],
		["dl_n_move", dash, 1, cleared],
		["dl_n_area", _cast("attack_aoe"), 1, _cast("movement")],
		["wd_n_armor", {"event": "player_damaged", "origin": "enemy", "amount": 5.0, "melee": true}, 1, {"event": "player_damaged", "origin": "enemy", "amount": 5.0, "melee": false}],
		["wd_n_util", _cast("utility"), 1, _cast("attack_single")],
		["tn_n_hp", {"event": "enemy_killed", "statuses": [], "position": Vector3.ZERO, "origin": "light"}, 5, cleared],
		["tn_n_armor", {"event": "player_damaged", "origin": "enemy", "amount": 5.0, "melee": true}, 1, {"event": "player_damaged", "origin": "enemy", "amount": 2.0, "melee": true}],
	]
	assert_int(cases.size()).is_equal(_of_kind("notable").size())
	for entry: Array in cases:
		var node_id: String = entry[0]
		_fired.clear()
		var manager: RelicManager = _manager(main, node_id)
		manager.effect_runner = func(_trigger: Dictionary, _event: Dictionary) -> void: _fired.append(node_id)
		manager.handle_event(entry[3])
		manager.flush()
		assert_int(_fired.size()).override_failure_message("%s fired on the wrong event" % node_id).is_equal(0)
		for i in range(int(entry[2])):
			assert_int(_fired.size()).override_failure_message("%s fired early (%d)" % [node_id, i]).is_equal(0)
			manager.handle_event(entry[1])
			manager.flush()
		assert_int(_fired.size()).override_failure_message("%s did not fire after %d events" % [node_id, int(entry[2])]).is_equal(1)
		manager.queue_free()


func test_notable_effects_land_for_real() -> void:
	var main: Main = _spawn_main()
	# Rapid Revisions: an Attack: Single cast puts +10% damage on the player; a second cast refreshes instead of stacking.
	var rapid: RelicManager = _manager(main, "th_n_fast")
	var before: float = main.player.stat_modifiers.apply("damage_mult", 1.0)
	rapid.handle_event(_cast("attack_single"))
	rapid.flush()
	assert_float(main.player.stat_modifiers.apply("damage_mult", 1.0)).is_equal_approx(before * 1.1, 0.0001)
	# Faculty Parking: a hit of 5 gives +5 armor.
	var armor_before: float = main.player.stat_modifiers.apply("armor", 0.0)
	var parking: RelicManager = _manager(main, "tn_n_armor")
	parking.handle_event({"event": "player_damaged", "origin": "enemy", "amount": 5.0, "melee": true})
	parking.flush()
	assert_float(main.player.stat_modifiers.apply("armor", 0.0)).is_equal_approx(armor_before + 5.0, 0.0001)
	# Standing Order: a Utility cast gives +6 armor on top.
	var order: RelicManager = _manager(main, "wd_n_util")
	order.handle_event(_cast("utility"))
	order.flush()
	assert_float(main.player.stat_modifiers.apply("armor", 0.0)).is_equal_approx(armor_before + 11.0, 0.0001)
	# Paid Time Off: the 5th kill heals 1.
	main.player.health.current_health = 10.0
	var leave: RelicManager = _manager(main, "tn_n_hp")
	for i in range(5):
		leave.handle_event({"event": "enemy_killed", "statuses": [], "position": Vector3.ZERO, "origin": "light"})
		leave.flush()
	assert_float(main.player.health.current_health).is_equal_approx(11.0, 0.0001)
