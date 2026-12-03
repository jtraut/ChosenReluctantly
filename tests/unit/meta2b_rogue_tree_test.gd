class_name Meta2bRogueTreeTest
extends GdUnitTestSuite
## META2b: the shipped Rogue passive tree (data/trees/rogue.json). It validates, its trade-offs hold under PassiveAllocation.check, and each node kind
## (small, notable, keystone) does its work in a headless room. Scratch state only; the real profile is never touched.

const TREE := "rogue"
const CONTEXT := {"character_id": "rogue", "element": "fire"}
const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"

# A sensible capped build per branch: its smalls, one fork side, that side's notable (and its keystone where it has one).
const HIT_AND_RUN: Array = ["hr1", "hr2", "hr3", "hr_hit", "hr_n_hit", "bl1", "sv1", "sv2", "sv3"]
const BLEED: Array = ["bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "bl_k", "sv1", "sv2", "sv3", "sv_hp", "sv_n_hp"]
const GRUDGE: Array = ["gb1", "gb2", "gb3", "gb_heavy", "gb_n_heavy", "gb_k", "sv1", "sv2", "sv3", "sv_armor", "sv_n_armor"]
const SURVIVAL: Array = ["sv1", "sv2", "sv3", "sv_armor", "sv_n_armor", "hr1", "hr2", "hr3", "hr_run", "hr_n_run", "gb1", "gb2", "gb3", "gb_light", "gb_n_light"]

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

func test_the_shipped_rogue_tree_loads_and_validates() -> void:
	assert_array(TreeDatabase.problems()).is_empty()
	assert_bool(TreeDatabase.has_tree(TREE)).is_true()
	assert_array(PassiveTree.validate(_tree(), TREE, RelicDatabase.all_relics())).is_empty()
	assert_str(String(_tree()["scope"])).is_equal("class")
	assert_str(String(_tree()["owner"])).is_equal("rogue")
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
		else:
			assert_bool(effect.has("triggers") or (effect.get("modifiers", []) as Array).size() > 1 or String(data["kind"]) == "keystone").is_true()


func test_every_branch_has_a_two_way_fork_with_a_notable_on_each_side() -> void:
	var groups: Dictionary = {}
	for node: Variant in (_tree()["nodes"] as Array):
		var data: Dictionary = node
		if data.has("choice_group"):
			var list: Array = groups.get(String(data["choice_group"]), [])
			list.append(String(data["id"]))
			groups[String(data["choice_group"])] = list
	assert_int(groups.size()).is_equal(5)  # four forks and the keystones
	for group: String in groups.keys():
		assert_int((groups[group] as Array).size()).is_equal(2)
	assert_array(groups["keystones"] as Array).contains_exactly_in_any_order(["bl_k", "gb_k"])
	for fork: String in ["fork_hit_and_run", "fork_bleed_out", "fork_grudge_brawler", "fork_survival"]:
		for member: String in (groups[fork] as Array):
			var onward: Array[String] = []
			for link: Variant in (_node(member)["links"] as Array):
				if String(_node(String(link))["kind"]) == "notable":
					onward.append(String(link))
			assert_int(onward.size()).override_failure_message("%s needs exactly one notable beyond it" % member).is_equal(1)


# ---- the trade-off holds (META.md 3a) ----

func test_a_sensible_capped_build_for_each_branch_is_legal() -> void:
	for build: Array in [HIT_AND_RUN, BLEED, GRUDGE, SURVIVAL]:
		var verdict: Dictionary = _verdict(build)
		assert_bool(bool(verdict["ok"])).override_failure_message("%s: %s" % [str(build), str(verdict["messages"])]).is_true()
		assert_int(int((verdict["spend"] as Dictionary)[TREE])).is_less_equal(PassiveTree.cap_shares(_tree()))


func test_both_keystones_are_rejected_by_the_choice_group() -> void:
	var both: Array = ["bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "bl_k", "gb1", "gb2", "gb3", "gb_heavy", "gb_n_heavy", "gb_k"]
	assert_array(_rules(both)).contains("choice_group")
	# Either one alone is fine (under the cap).
	assert_bool(bool(_verdict(BLEED)["ok"])).is_true()
	assert_bool(bool(_verdict(GRUDGE)["ok"])).is_true()


func test_both_sides_of_any_fork_are_rejected() -> void:
	var forks: Dictionary = {
		"fork_hit_and_run": [["hr1", "hr2", "hr3"], "hr_hit", "hr_run"],
		"fork_bleed_out": [["bl1", "bl2", "bl3"], "bl_deep", "bl_fast"],
		"fork_grudge_brawler": [["gb1", "gb2", "gb3"], "gb_light", "gb_heavy"],
		"fork_survival": [["sv1", "sv2", "sv3"], "sv_armor", "sv_hp"],
	}
	for fork: String in forks.keys():
		var parts: Array = forks[fork]
		var nodes: Array = (parts[0] as Array) + [parts[1], parts[2]]
		assert_array(_rules(nodes)).override_failure_message(fork).contains("choice_group")
		# Taking a notable on the far side of a fork you did not pick is out of reach.
		var skipped: Array = (parts[0] as Array) + [parts[1], _notable_beyond(String(parts[2]))]
		assert_array(_rules(skipped)).override_failure_message(fork).contains("adjacency")


func _notable_beyond(fork_node: String) -> String:
	for link: Variant in (_node(fork_node)["links"] as Array):
		if String(_node(String(link))["kind"]) == "notable":
			return String(link)
	return ""


func test_the_whole_tree_is_rejected_by_the_cap() -> void:
	var everything: Array = []
	for node: Variant in (_tree()["nodes"] as Array):
		if String((node as Dictionary)["kind"]) != "start":
			everything.append(String((node as Dictionary)["id"]))
	assert_array(_rules(everything)).contains("cap")
	# One side of every fork is legal (4 notables of 8), but the cap leaves no room for a keystone on top.
	var forks_all: Array = ["hr1", "hr2", "hr3", "hr_hit", "hr_n_hit", "bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "gb1", "gb2", "gb3", "gb_heavy", "gb_n_heavy", "sv1", "sv2", "sv3", "sv_hp", "sv_n_hp"]
	assert_array(_rules(forks_all)).is_empty()  # one side of each fork is 280 shares, under 336
	assert_array(_rules(forks_all + ["bl_k"])).contains("cap")  # a keystone on top is 340, over 336


func test_no_allocation_reaches_every_notable() -> void:
	# Each notable's only way in (apart from a keystone, which is a dead end) is its own fork node, and the two fork nodes of a fork share a group.
	for notable: String in _of_kind("notable"):
		var entrances: Array[String] = []
		for link: Variant in (_node(notable)["links"] as Array):
			if String(_node(String(link))["kind"]) != "keystone":
				entrances.append(String(link))
		assert_int(entrances.size()).is_equal(1)
		assert_bool(_node(entrances[0]).has("choice_group")).is_true()
	var all_notables: Array = _of_kind("notable")
	var path: Array = ["hr1", "hr2", "hr3", "hr_hit", "hr_run", "bl1", "bl2", "bl3", "bl_deep", "bl_fast", "gb1", "gb2", "gb3", "gb_light", "gb_heavy", "sv1", "sv2", "sv3", "sv_armor", "sv_hp"]
	assert_array(_rules(path + all_notables)).contains("choice_group")


func test_a_cap_of_the_bleed_sample_and_the_playtest_string_are_legal() -> void:
	var sample: Array = ["bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "bl_k", "sv1", "sv2", "sv3", "sv_hp", "sv_n_hp", "hr1", "hr2", "hr3", "hr_run", "gb1", "gb2", "gb3", "gb_light", "gb_n_light"]
	var verdict: Dictionary = _verdict(sample)
	assert_bool(bool(verdict["ok"])).override_failure_message(str(verdict["messages"])).is_true()
	assert_int(int((verdict["spend"] as Dictionary)[TREE])).is_equal(310)
	var flag: Dictionary = RelicArgs.parse_passives("rogue:" + "+".join(sample))
	assert_bool(flag.is_empty()).is_false()


# ---- each node kind does its work ----

func _spawn_run() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	return main


func test_smalls_and_a_keystone_apply_in_a_room() -> void:
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	var base_hp: float = state.max_hp
	assert_array(PassiveStart.apply(state, PassiveAllocation.make({TREE: BLEED}), -1, CONTEXT)).is_empty()
	var main: Main = _spawn_run()
	await get_tree().process_frame
	await get_tree().process_frame
	var mods: StatModifiers = main.player.stat_modifiers
	# smalls: sv2 +3 armor; sv1 and sv_hp +2 max HP each; bl1 +4% card damage vs Bleed; sv3 -3% Recovery cooldown
	assert_float(mods.apply("armor", 0.0)).is_equal_approx(3.0, 0.0001)
	assert_float(main.player.health.max_health).is_equal(state.max_hp)
	assert_float(state.passive_max_hp).is_equal(4.0)
	assert_float(mods.apply("card_damage_mult_vs_status.bleed", 100.0)).is_equal_approx(104.0, 0.001)
	assert_float(mods.apply("slot_cooldown.recovery", 10.0)).is_equal_approx(9.7, 0.001)
	# keystone bl_k: Bleed stacks to 1 + 1 (bl_deep) + 2 (bl_n_deep) + 7 = 11 (the status's hard cap stops it at 10); light and heavy deal 35% less
	assert_float(mods.apply("status_max_stacks.bleed", 1.0)).is_equal_approx(11.0, 0.0001)
	assert_float(mods.apply("attack_damage_mult.light", 1.0)).is_equal_approx(0.65, 0.0001)
	assert_float(mods.apply("attack_damage_mult.heavy", 1.0)).is_equal_approx(0.65, 0.0001)
	assert_float(mods.apply("status_damage_mult.bleed", 1.0)).is_equal_approx(1.30, 0.0001)  # bl2 +5% and the keystone +25%, summed
	assert_object(main.run_controller.relic_manager()).is_null()  # passives are not relics


func test_the_grudge_keystone_removes_the_heavy_cooldown_meter() -> void:
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	assert_array(PassiveStart.apply(state, PassiveAllocation.make({TREE: GRUDGE}), -1, CONTEXT)).is_empty()
	var main: Main = _spawn_run()
	await get_tree().process_frame
	await get_tree().process_frame
	var mods: StatModifiers = main.player.stat_modifiers
	# gb_heavy -5% and gb_k -90%: the factors add (0.05 + 0.9), so the 1.8 s heavy cooldown is 0.09 s, then the 0.05 floor
	assert_float(mods.apply("attack_cooldown.heavy", 1.8)).is_less(0.2)
	assert_float(mods.apply("attack_damage_mult.heavy", 1.0)).is_equal_approx(1.04 - 0.3, 0.0001)  # gb2 +4% and gb_k -30%


func _manager(main: Main, node_id: String) -> RelicManager:
	var relic: Dictionary = PassiveTree.as_relic(TREE, _node(node_id))
	var manager := RelicManager.new()
	main.add_child(manager)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	manager.configure(main.player, main, rng, CombatEvents, {String(relic["id"]): relic})
	manager.load_relics([String(relic["id"])] as Array[String])
	return manager


func _enemy(main: Main, at: Vector3 = Vector3.ZERO) -> RelayTarget:
	var target := RelayTarget.new("enemy", 100.0)
	main.add_child(target)
	target.global_position = at
	return target


func _spawn_main() -> Main:
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.camera = null
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	return main


func _hit(main: Main, origin: String, statuses: Array = []) -> Dictionary:
	var target: RelayTarget = _enemy(main)
	return {"event": "hit_landed", "origin": origin, "kind": "hit", "damage_type": "physical", "target": target, "position": Vector3.ZERO, "amount": 3.0, "statuses": statuses, "tags": [] as Array[String]}


func test_every_notable_fires_on_its_event_and_not_on_a_wrong_one() -> void:
	var main: Main = _spawn_main()
	var manager: RelicManager = null
	var cases: Array = [
		["hr_n_hit", {"event": "dash_ended", "position": Vector3.ZERO, "card_id": "x", "origin": ""}, 1, {"event": "room_cleared", "room_type": "combat", "origin": ""}],
		["hr_n_run", {"event": "dash_ended", "position": Vector3.ZERO, "card_id": "x", "origin": ""}, 1, {"event": "room_cleared", "room_type": "combat", "origin": ""}],
		["bl_n_deep", _hit(main, "card:rogue_quick_slash", ["bleed"]), 3, _hit(main, "card:rogue_quick_slash", [])],
		["bl_n_fast", {"event": "enemy_killed", "statuses": ["bleed"], "position": Vector3.ZERO, "origin": "light"}, 1, {"event": "enemy_killed", "statuses": [], "position": Vector3.ZERO, "origin": "light"}],
		["gb_n_light", _hit(main, "light"), 6, _hit(main, "heavy")],
		["gb_n_heavy", _hit(main, "heavy"), 1, _hit(main, "light")],
		["sv_n_armor", {"event": "player_damaged", "origin": "enemy", "amount": 5.0, "melee": true}, 1, {"event": "player_damaged", "origin": "enemy", "amount": 5.0, "melee": false}],
		["sv_n_hp", {"event": "room_cleared", "room_type": "combat", "origin": ""}, 1, {"event": "dash_ended", "position": Vector3.ZERO, "card_id": "x", "origin": ""}],
	]
	assert_int(cases.size()).is_equal(_of_kind("notable").size())
	for entry: Array in cases:
		var node_id: String = entry[0]
		_fired.clear()
		manager = _manager(main, node_id)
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
	# Combo Meal: a dash that ends puts +25% damage on the player for a while.
	var combo: RelicManager = _manager(main, "hr_n_hit")
	var before: float = main.player.stat_modifiers.apply("damage_mult", 1.0)
	combo.handle_event({"event": "dash_ended", "position": Vector3.ZERO, "card_id": "x", "origin": ""})
	combo.flush()
	assert_float(main.player.stat_modifiers.apply("damage_mult", 1.0)).is_equal_approx(before * 1.25, 0.0001)
	# Sick Leave: clearing a room heals 4.
	main.player.health.current_health = 10.0
	var leave: RelicManager = _manager(main, "sv_n_hp")
	leave.handle_event({"event": "room_cleared", "room_type": "combat", "origin": ""})
	leave.flush()
	assert_float(main.player.health.current_health).is_equal_approx(14.0, 0.0001)
	# Landing Fee: an enemy near the dash's end takes 4 physical damage.
	var enemy: RelayTarget = _enemy(main, Vector3(1.0, 0.0, 0.0))
	var landing: RelicManager = _manager(main, "hr_n_run")
	landing.handle_event({"event": "dash_ended", "position": Vector3.ZERO, "card_id": "x", "origin": ""})
	landing.flush()
	assert_float(enemy.health.current_health).is_less(100.0)
