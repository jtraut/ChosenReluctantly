class_name Meta4bFireTreeTest
extends GdUnitTestSuite
## META4b: the shipped Fire passive tree (data/trees/fire.json). It validates, its trade-offs hold under PassiveAllocation.check, and it applies in a Rogue run and in
## a Wizard run (no node leans on one class). Scratch state only; the real profile is never touched.

const TREE := "fire"
const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"

# A sensible capped build per branch: its smalls, one fork side, that side's notable (and its keystone where it has one), plus a little of another branch.
const KINDLING: Array = ["kn1", "kn2", "kn3", "kn_tick", "kn_n_tick", "kn_k", "fs1", "fs2", "fs3"]
const CONTROLLED: Array = ["cb1", "cb2", "cb3", "cb_dur", "cb_n_dur", "cb_k", "of1", "of2", "of3"]
const FLAME: Array = ["of1", "of2", "of3", "of_dmg", "of_n_dmg", "kn1", "kn2", "kn3", "kn_stack", "kn_n_stack"]
const SAFETY: Array = ["fs1", "fs2", "fs3", "fs_armor", "fs_n_armor", "cb1", "cb2", "cb3", "cb_hit", "cb_n_hit"]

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
	LoadoutSession.reset()  # META5 qa D1: begin_new_run caches the in-memory profile in LoadoutSession
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.start_passives = {}
	RunConfig.reset_cache()
	MetaConfig.reset()
	TreeDatabase.reset()
	Juice.reset()
	GamePause.reset()
	get_tree().paused = false


func _context(character: String) -> Dictionary:
	return {"character_id": character, "element": "fire"}


func _tree() -> Dictionary:
	return TreeDatabase.get_tree(TREE)


func _node(id: String) -> Dictionary:
	return PassiveTree.nodes_by_id(_tree())[id]


func _verdict(nodes: Array, character: String = "rogue") -> Dictionary:
	return PassiveAllocation.check(PassiveAllocation.make({TREE: nodes}), 100000, _context(character))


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

func test_the_shipped_fire_tree_loads_and_validates() -> void:
	assert_array(TreeDatabase.problems()).is_empty()
	assert_bool(TreeDatabase.has_tree(TREE)).is_true()
	assert_array(PassiveTree.validate(_tree(), TREE, RelicDatabase.all_relics())).is_empty()
	assert_str(String(_tree()["scope"])).is_equal("element")
	assert_str(String(_tree()["owner"])).is_equal("fire")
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


func test_no_node_leans_on_one_class() -> void:
	# Both classes run Fire: no light/heavy attack stats (those are the class's own attacks) and no class-named cards in any rule.
	for node: Variant in (_tree()["nodes"] as Array):
		var text: String = JSON.stringify((node as Dictionary).get("effect", {}))
		assert_bool(text.contains("attack_damage_mult") or text.contains("attack_interval") or text.contains("attack_cooldown") or text.contains("rogue_") or text.contains("wizard_")).override_failure_message("%s leans on one class" % node["id"]).is_false()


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
	assert_array(groups["keystones"] as Array).contains_exactly_in_any_order(["kn_k", "cb_k"])
	for fork: String in ["fork_kindling", "fork_burn", "fork_flame", "fork_safety"]:
		for member: String in (groups[fork] as Array):
			assert_str(_notable_beyond(member)).is_not_empty()


func _notable_beyond(fork_node: String) -> String:
	for link: Variant in (_node(fork_node)["links"] as Array):
		if String(_node(String(link))["kind"]) == "notable":
			return String(link)
	return ""


# ---- the trade-off holds (META.md 3a) ----

func test_a_sensible_capped_build_for_each_branch_is_legal() -> void:
	for build: Array in [KINDLING, CONTROLLED, FLAME, SAFETY]:
		var verdict: Dictionary = _verdict(build)
		assert_bool(bool(verdict["ok"])).override_failure_message("%s: %s" % [str(build), str(verdict["messages"])]).is_true()
		assert_int(int((verdict["spend"] as Dictionary)[TREE])).is_less_equal(PassiveTree.cap_shares(_tree()))


func test_both_keystones_are_rejected_by_the_choice_group() -> void:
	var both: Array = ["kn1", "kn2", "kn3", "kn_tick", "kn_n_tick", "kn_k", "cb1", "cb2", "cb3", "cb_dur", "cb_n_dur", "cb_k"]
	assert_array(_rules(both)).contains("choice_group")


func test_both_sides_of_any_fork_are_rejected() -> void:
	var forks: Dictionary = {
		"fork_kindling": [["kn1", "kn2", "kn3"], "kn_stack", "kn_tick"],
		"fork_burn": [["cb1", "cb2", "cb3"], "cb_dur", "cb_hit"],
		"fork_flame": [["of1", "of2", "of3"], "of_aoe", "of_dmg"],
		"fork_safety": [["fs1", "fs2", "fs3"], "fs_hp", "fs_armor"],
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
	var forks_all: Array = ["kn1", "kn2", "kn3", "kn_tick", "kn_n_tick", "cb1", "cb2", "cb3", "cb_dur", "cb_n_dur", "of1", "of2", "of3", "of_dmg", "of_n_dmg", "fs1", "fs2", "fs3", "fs_hp", "fs_n_hp"]
	assert_array(_rules(forks_all)).is_empty()  # one side of each fork is 280 shares, under 336
	assert_array(_rules(forks_all + ["kn_k"])).contains("cap")  # a keystone on top is 340, over 336


func test_no_allocation_reaches_every_notable() -> void:
	for notable: String in _of_kind("notable"):
		var entrances: Array[String] = []
		for link: Variant in (_node(notable)["links"] as Array):
			if String(_node(String(link))["kind"]) != "keystone":
				entrances.append(String(link))
		assert_int(entrances.size()).is_equal(1)
		assert_bool(_node(entrances[0]).has("choice_group")).is_true()
	var path: Array = ["kn1", "kn2", "kn3", "kn_stack", "kn_tick", "cb1", "cb2", "cb3", "cb_dur", "cb_hit", "of1", "of2", "of3", "of_aoe", "of_dmg", "fs1", "fs2", "fs3", "fs_hp", "fs_armor"]
	assert_array(_rules(path + _of_kind("notable"))).contains("choice_group")


func test_a_capped_sample_and_the_passives_flag_are_legal() -> void:
	var sample: Array = KINDLING + ["of1", "of2", "of3", "of_dmg", "of_n_dmg"]
	var verdict: Dictionary = _verdict(sample)
	assert_bool(bool(verdict["ok"])).override_failure_message(str(verdict["messages"])).is_true()
	var flag: Dictionary = RelicArgs.parse_passives("fire:" + "+".join(sample))
	assert_bool(flag.is_empty()).is_false()


# ---- it applies in a Rogue run and in a Wizard run ----

func _spawn_run() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	return main


func _applied_in(character: String) -> void:
	var state: RunState = RunSession.begin_new_run(31, character)
	assert_array(PassiveStart.apply(state, PassiveAllocation.make({TREE: KINDLING}), -1, _context(character))).is_empty()
	var main: Main = _spawn_run()
	await get_tree().process_frame
	await get_tree().process_frame
	var mods: StatModifiers = main.player.stat_modifiers
	assert_float(state.passive_max_hp).is_equal(2.0)  # fs1
	assert_float(mods.apply("armor", 0.0)).is_equal_approx(3.0, 0.0001)  # fs2
	assert_float(mods.apply("slot_cooldown.movement", 10.0)).is_equal_approx(9.7, 0.001)  # fs3
	# keystone kn_k: Burn stacks 10 + 1 (kn1) + 4; ticks 1 + 0.04 + 0.06 + 0.5; direct damage -10% (and kn3's +3% to Burning enemies only)
	assert_float(mods.apply("status_max_stacks.burn", 10.0)).is_equal_approx(15.0, 0.0001)
	assert_float(mods.apply("status_tick_rate.burn", 1.0)).is_equal_approx(1.6, 0.0001)
	assert_float(mods.apply("damage_mult", 1.0)).is_equal_approx(0.9, 0.0001)
	assert_float(mods.apply("card_damage_mult_vs_status.burn", 1.0)).is_equal_approx(1.03, 0.0001)


func test_the_fire_tree_applies_in_a_rogue_run() -> void:
	await _applied_in("rogue")


func test_the_fire_tree_applies_in_a_wizard_run() -> void:
	await _applied_in("wizard")


func test_the_zone_keystone_trades_movement_for_zone_time() -> void:
	var state: RunState = RunSession.begin_new_run(31, "wizard")
	assert_array(PassiveStart.apply(state, PassiveAllocation.make({TREE: CONTROLLED}), -1, _context("wizard"))).is_empty()
	var main: Main = _spawn_run()
	await get_tree().process_frame
	await get_tree().process_frame
	var mods: StatModifiers = main.player.stat_modifiers
	assert_float(mods.apply("zone_duration_mult", 1.0)).is_equal_approx(1.0 + 0.05 + 0.1 + 1.0, 0.0001)
	assert_float(mods.apply("zone_status_chance", 0.0)).is_equal_approx(0.05, 0.0001)
	assert_float(mods.apply("move_speed", 10.0)).is_equal_approx(10.0 * (1.0 + 0.02 - 0.08), 0.001)  # of3 and cb_k
	assert_float(mods.apply("damage_mult", 1.0)).is_equal_approx(1.0 + 0.03 + 0.04, 0.0001)  # cb3, of1


# ---- each notable fires, and some land for real ----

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


func _enemy(main: Main, at: Vector3 = Vector3.ZERO) -> RelayTarget:
	var target := RelayTarget.new("enemy", 100.0)
	main.add_child(target)
	target.global_position = at
	return target


func _hit(main: Main, origin: String, damage_type: String, statuses: Array = []) -> Dictionary:
	return {"event": "hit_landed", "origin": origin, "kind": "hit", "damage_type": damage_type, "target": _enemy(main), "position": Vector3.ZERO, "amount": 3.0, "statuses": statuses, "tags": [] as Array[String]}


func _cast(slot_type: String) -> Dictionary:
	return {"event": "card_cast", "slot_type": slot_type, "card_id": "x", "tags": [] as Array[String], "origin": ""}


func _killed(statuses: Array) -> Dictionary:
	return {"event": "enemy_killed", "statuses": statuses, "position": Vector3.ZERO, "origin": "light"}


func test_every_notable_fires_on_its_event_and_not_on_a_wrong_one() -> void:
	var main: Main = _spawn_main()
	var cleared: Dictionary = {"event": "room_cleared", "room_type": "combat", "origin": ""}
	var zone: Dictionary = {"event": "zone_started", "shape": "circle", "position": Vector3.ZERO, "origin": ""}
	var hurt: Dictionary = {"event": "player_damaged", "origin": "enemy", "amount": 5.0, "melee": true}
	var cases: Array = [
		["kn_n_stack", _hit(main, "card:rogue_quick_slash", "fire", ["burn"]), 4, _hit(main, "card:rogue_quick_slash", "fire", [])],
		["kn_n_tick", _killed(["burn"]), 3, _killed([])],
		["cb_n_dur", zone, 1, cleared],
		["cb_n_hit", _cast("attack_aoe"), 1, _cast("movement")],
		["of_n_aoe", _cast("attack_aoe"), 3, _cast("utility")],
		["of_n_dmg", _hit(main, "light", "fire"), 1, _hit(main, "light", "physical")],
		["fs_n_hp", {"event": "player_damaged", "origin": "enemy", "amount": 5.0, "melee": false}, 1, {"event": "player_damaged", "origin": "enemy", "amount": 2.0, "melee": false}],
		["fs_n_armor", hurt, 1, {"event": "player_damaged", "origin": "enemy", "amount": 5.0, "melee": false}],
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
	# Standing Desk (was Hot Desking): placing a Zone puts +10% damage on the player; a second one refreshes instead of stacking.
	var desk: RelicManager = _manager(main, "cb_n_dur")
	var before: float = main.player.stat_modifiers.apply("damage_mult", 1.0)
	var zone: Dictionary = {"event": "zone_started", "shape": "circle", "position": Vector3.ZERO, "origin": ""}
	desk.handle_event(zone)
	desk.flush()
	assert_float(main.player.stat_modifiers.apply("damage_mult", 1.0)).is_equal_approx(before * 1.1, 0.0001)
	# Burn Rate: a fire hit gives +8% on top.
	var streak: RelicManager = _manager(main, "of_n_dmg")
	streak.handle_event(_hit(main, "light", "fire"))
	streak.flush()
	assert_float(main.player.stat_modifiers.apply("damage_mult", 1.0)).is_equal_approx(before + 0.18, 0.0001)  # multiplicative modifiers add: 0.10 + 0.08
	# Cremation Policy: the 3rd Burning kill heals 1.
	main.player.health.current_health = 10.0
	var cremation: RelicManager = _manager(main, "kn_n_tick")
	for i in range(3):
		cremation.handle_event(_killed(["burn"]))
		cremation.flush()
	assert_float(main.player.health.current_health).is_equal_approx(11.0, 0.0001)
	# Sprinkler System: a hit of 4 or more heals 1.
	var sprinkler: RelicManager = _manager(main, "fs_n_hp")
	sprinkler.handle_event({"event": "player_damaged", "origin": "enemy", "amount": 5.0, "melee": false})
	sprinkler.flush()
	assert_float(main.player.health.current_health).is_equal_approx(12.0, 0.0001)
	# Backdraft: the 3rd Attack: AoE cast bursts 8 fire damage on a foe in 3 m.
	var foe: RelayTarget = _enemy(main, Vector3(1.0, 0.0, 0.0))
	var backdraft: RelicManager = _manager(main, "of_n_aoe")
	for i in range(3):
		backdraft.handle_event(_cast("attack_aoe"))
		backdraft.flush()
	assert_float(foe.health.current_health).is_less(100.0)
