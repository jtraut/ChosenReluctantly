class_name Sc3dQaTest
extends GdUnitTestSuite
## SC3d qa: a picked passive is applied once (pick, quit and continue, next room, next act) for all three shipped subclasses; a Thief's real fight pay
## (combat, elite, mini-boss, event fight) against the map hover; a real mini-boss fight into the pick and then a steal; the 2 s payoff window; buff recasts; cooldown floors.

const MAIN_PATH := "res://scenes/main/Main.tscn"
const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const PATH := "user://tests/sc3d_qa_run_save.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	RunSave.reset()
	RunSave.path = PATH
	RunSave.persist_override = true
	RunSave.delete_save()
	RunSession.clear()
	RunSession.map_override = 1
	RunSession.acts_override = 0
	BodyFlag.set_collide(false)
	RelicDatabase.load_all()
	CombatEvents.reset()


func after() -> void:
	LoadoutSession.reset()


func after_test() -> void:
	RunSave.delete_save()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.acts_override = 0
	RunSession.start_subclasses = []
	RunSession.forced_event = ""
	SubclassDatabase.reset()
	RunConfig.reset_cache()
	MapConfig.reset_cache()
	ClassPickScreen.reset()
	EnemyProximity.positions_override = Callable()
	BodyFlag.reset()
	CombatEvents.reset()
	CombatEvents.process_mode = Node.PROCESS_MODE_INHERIT
	Juice.reset()
	GamePause.reset()
	Engine.time_scale = 1.0
	get_tree().paused = false


func _frames(count: int = 3) -> void:
	for i in range(count):
		await get_tree().process_frame


func _spawn_run() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await _frames()
	return main


func _newest_main() -> Main:
	var found: Main = null
	for child in get_children():
		if child is Main and not child.is_queued_for_deletion():
			found = child as Main
	return found


func _drop(main: Main) -> void:
	main.queue_free()
	await _frames()


## Quit and continue through the real save file.
func _continue_run() -> Main:
	for child in get_children():
		if child is Main:
			child.queue_free()
	await _frames()
	RunSession.clear()
	RunSession.map_override = 1
	CombatEvents.reset()
	assert_bool(RunSave.load_save()).override_failure_message(RunSave.last_problem).is_true()
	var main: Main = await _spawn_run()
	await _frames(5)
	return main


func _win_room(main: Main) -> void:
	var table: Dictionary = WaveConfig.get_config().duplicate(true)
	table["stages"] = [{"delay": 0.0, "spawns": [{"enemy": "melee_chaser", "count": 1}]}]
	table["first_wave_delay"] = 0.0
	table["finite"] = true
	table["loop_from_stage"] = 0
	main.enemy_spawner.configure_room(table, 1)
	main.enemy_spawner._process(1.0)
	for child in main.get_children():
		if child is Enemy:
			(child as Enemy).health.take_damage(1000000.0)
	await _frames()


## The room's own waves (the real mini-boss included): everything that spawns dies until the room is won. Returns the enemy ids seen.
func _win_room_as_configured(main: Main) -> int:
	main.player.health.damage_immune = true
	var killed: int = 0
	for step: int in range(600):
		if main.run_controller.is_cleared():
			break
		await get_tree().create_timer(0.02, true, false, true).timeout  # a boss's death beat runs in real time
		main.enemy_spawner._process(1.0)
		for child in main.get_children():
			if child is Enemy and not (child as Enemy).health.is_dead():
				(child as Enemy).health.take_damage(10000000.0)
				killed += 1
		await _frames(1)
	if not main.run_controller.is_cleared():
		var left: Array[String] = []
		for child in main.get_children():
			if child is Enemy:
				left.append("%s dead=%s hp=%s" % [(child as Enemy).name, (child as Enemy).health.is_dead(), (child as Enemy).health.current_health])
		print("SC3d qa stuck | killed %d | alive %d | finished %s | time_scale %s paused %s | %s" % [killed, main.enemy_spawner.alive_count(), main.enemy_spawner.plan.is_finished(), Engine.time_scale, get_tree().paused, left])
	assert_bool(main.run_controller.is_cleared()).override_failure_message("the configured room never cleared").is_true()
	return killed


## Puts the run in `room_index` of its current act on the map's first route and loads that room as a fresh scene.
func _load_room(state: RunState, room_index: int) -> Main:
	for child in get_children():
		if child is Main:
			child.queue_free()
	await _frames()
	state.path = MapGraph.first_route(state.map).slice(0, room_index + 1)
	state.room_index = room_index
	state.pending = RunState.PENDING_NONE
	state.offer = []
	state.offer_rarity = ""
	CombatEvents.reset()
	return await _spawn_run()


func _assert_single(main: Main, subclass_id: String, label: String) -> void:
	var mods: StatModifiers = main.player.stat_modifiers
	var message: String = "%s %s" % [subclass_id, label]
	match subclass_id:
		"thief":
			assert_float(StatCaps.final("money_mult", mods, 1.0)).override_failure_message(message + " money").is_equal_approx(1.25, 0.0001)
			assert_float(mods.apply("slot_cooldown.utility", 4.0)).override_failure_message(message + " utility cd").is_equal_approx(3.4, 0.0001)
		"assassin":
			assert_float(StatCaps.final("crit_chance", mods, 0.0)).override_failure_message(message + " chance").is_equal_approx(0.15, 0.0001)
			assert_float(StatCaps.final("crit_mult", mods, float(StatCaps.entry("crit_mult")["base"]))).override_failure_message(message + " mult").is_equal_approx(2.0, 0.0001)
		"battlemage":
			var at: Vector3 = main.player.global_position
			var tree_managers: Array[RelicManager] = []
			for node: Node in main.run_controller.find_children("*", "RelicManager", true, false):
				tree_managers.append(node as RelicManager)
			for count: int in [2, 1]:
				EnemyProximity.positions_override = func() -> Array[Vector3]:
					var out: Array[Vector3] = []
					for i: int in range(count):
						out.append(at + Vector3(1.0, 0.0, 0.0))
					return out
				for manager: RelicManager in tree_managers:
					manager.tick_proximity()
				assert_float(mods.apply("damage_taken_mult", 1.0)).override_failure_message("%s near %d" % [message, count]).is_equal_approx(0.85 if count == 2 else 1.0, 0.0001)
			EnemyProximity.positions_override = Callable()


func _pick_flow(character: String, subclass_id: String) -> void:
	var state: RunState = RunSession.begin_new_run(31, character)
	state.max_hp = 30.0
	state.hp = 30.0
	state.jump_to_room(9)
	var main: Main = await _spawn_run()
	assert_int(await _win_room_as_configured(main)).is_greater(0)
	var controller: RunController = main.run_controller
	controller.pick_relic(state.offer[0])
	controller.choose("skip")
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_bool(bool(controller.choose(SubclassPick.OPTION_PREFIX + subclass_id)["ok"])).is_true()
	assert_str(state.offer_rarity).is_equal(RunState.OFFER_SUBCLASS)
	await _frames()
	_assert_single(main, subclass_id, "right after the pick")

	controller.choose("skip")
	assert_int(state.act).is_equal(2)
	await _frames()
	_assert_single(main, subclass_id, "on the act 2 map, same scene")

	# Quit on the act 2 map and continue.
	var resumed: Main = await _continue_run()
	state = RunSession.current
	assert_int(state.act).is_equal(2)
	assert_int(state.subclass_passives.size()).is_equal(1)
	_assert_single(resumed, subclass_id, "continued on the act 2 map")

	# The next room, reached by the real node choice (a fresh scene).
	assert_bool(bool(resumed.run_controller.choose(String(resumed.run_controller.current_choice()["options"][0]["id"]))["ok"])).is_true()
	await _frames(5)
	var room: Main = _newest_main()
	_assert_single(room, subclass_id, "next room")
	await _win_room(room)
	_assert_single(room, subclass_id, "next room cleared")

	# The next act change: the act 2 mini-boss into act 3.
	var boss: Main = await _load_room(state, 9)
	_assert_single(boss, subclass_id, "act 2 mini-boss room")
	await _win_room_as_configured(boss)
	var harmless: Array = state.offer.filter(func(id: String) -> bool: return id != "corporate_buyout")
	boss.run_controller.pick_relic(String(harmless[0]))
	boss.run_controller.choose("skip")
	assert_int(state.act).is_equal(3)
	assert_int(state.subclass_passives.size()).is_equal(1)
	await _frames()
	_assert_single(boss, subclass_id, "act 3 map")
	var last: Main = await _continue_run()
	_assert_single(last, subclass_id, "continued in act 3")


func test_thief_passive_is_applied_once() -> void:
	await _pick_flow("rogue", "thief")


func test_assassin_passive_is_applied_once() -> void:
	await _pick_flow("rogue", "assassin")


func test_battlemage_passive_is_applied_once() -> void:
	await _pick_flow("wizard", "battlemage")


## The closest quit point to the pick: the pick-time card offer is still open. Continuing runs the passive once, and so does the act 2 map after it.
func _quit_on_the_pick_offer(character: String, subclass_id: String) -> void:
	var state: RunState = RunSession.begin_new_run(31, character)
	state.max_hp = 30.0
	state.hp = 30.0
	state.jump_to_room(9)
	var main: Main = await _spawn_run()
	await _win_room(main)
	main.run_controller.pick_relic(state.offer[0])
	main.run_controller.choose("skip")
	assert_bool(bool(main.run_controller.choose(SubclassPick.OPTION_PREFIX + subclass_id)["ok"])).is_true()
	var offer: Array[String] = state.offer.duplicate()
	assert_bool(RunSave.autosave(state)).override_failure_message("the pick-time offer did not save").is_true()
	var resumed: Main = await _continue_run()
	var loaded: RunState = RunSession.current
	assert_str(loaded.offer_rarity).is_equal(RunState.OFFER_SUBCLASS)
	assert_array(loaded.offer).is_equal(offer)
	assert_int(loaded.subclass_passives.size()).is_equal(1)
	_assert_single(resumed, subclass_id, "continued on the pick-time offer")
	assert_bool(bool(resumed.run_controller.choose("skip")["ok"])).is_true()
	assert_int(loaded.act).is_equal(2)
	await _frames()
	_assert_single(resumed, subclass_id, "act 2 map after the continued offer")


func test_quit_on_the_thief_offer_keeps_one_passive() -> void:
	await _quit_on_the_pick_offer("rogue", "thief")


func test_quit_on_the_assassin_offer_keeps_one_passive() -> void:
	await _quit_on_the_pick_offer("rogue", "assassin")


func test_quit_on_the_battlemage_offer_keeps_one_passive() -> void:
	await _quit_on_the_pick_offer("wizard", "battlemage")


func test_a_wizard_skipping_the_shipped_battlemage_reaches_act_two_with_no_passive() -> void:
	var state: RunState = RunSession.begin_new_run(31, "wizard")
	state.jump_to_room(9)
	var main: Main = await _spawn_run()
	await _win_room(main)
	main.run_controller.pick_relic(state.offer[0])
	main.run_controller.choose("skip")
	assert_bool(bool(main.run_controller.choose(SubclassPick.SKIP_ID)["ok"])).is_true()
	assert_int(state.act).is_equal(2)
	assert_array(state.subclass_passives).is_empty()
	assert_int(main.run_controller.find_children("PickedPassiveRules", "RelicManager", true, false).size()).is_equal(0)


## Wins the current room and checks the pay against the map hover's range for that node. Returns the pay.
func _paid_in_range(main: Main, state: RunState, node_type: String) -> int:
	var node_id: int = int(main.run_controller.current_room()["node_id"])
	var shown: Dictionary = main.run_controller.node_info(node_id)
	assert_str(String(shown["type"])).is_equal(node_type)
	var before: int = state.gold
	await _win_room_as_configured(main)
	var paid: int = state.gold - before
	var rolled: int = RunNodes.roll_gold(state.current_act_seed(), node_id, node_type, RunConfig.gold(), 1.0)
	print("SC3d qa pay | act %d %s node %d | rolled %d | paid %d | hover %d-%d | %s" % [state.act, node_type, node_id, rolled, paid, int(shown["gold_low"]), int(shown["gold_high"]), shown["hover"]])
	assert_int(paid).is_equal(roundi(float(rolled) * 1.25))
	assert_int(paid).is_between(int(shown["gold_low"]), int(shown["gold_high"]))
	assert_str(String(shown["hover"])).contains("$%d-%d" % [int(shown["gold_low"]), int(shown["gold_high"])])
	return paid


## Loads the first node of `node_type` in the current act as a fresh scene.
func _load_type(state: RunState, node_type: String) -> Main:
	for child in get_children():
		if child is Main:
			child.queue_free()
	await _frames()
	for entry: Variant in (state.map["nodes"] as Array):
		if String((entry as Dictionary)["type"]) == node_type:
			assert_bool(state.jump_to_node(int((entry as Dictionary)["id"]))).is_true()
			CombatEvents.reset()
			return await _spawn_run()
	assert_bool(false).override_failure_message("no %s node in act %d" % [node_type, state.act]).is_true()
	return null


func test_a_thief_is_paid_what_the_hover_says_for_combat_elite_and_mini_boss_and_steals_after_the_real_pick() -> void:
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.max_hp = 500.0
	state.hp = 500.0
	state.jump_to_room(9)
	var main: Main = await _spawn_run()
	assert_int(await _win_room_as_configured(main)).is_greater(0)  # the act 1 mini-boss, its own waves
	main.run_controller.pick_relic(state.offer[0])
	main.run_controller.choose("skip")
	assert_bool(bool(main.run_controller.choose("subclass:thief")["ok"])).is_true()
	main.run_controller.choose("skip")
	assert_int(state.act).is_equal(2)

	# A steal in act 2, after the real pick: the next combat room by the real node choice.
	assert_bool(bool(main.run_controller.choose(String(main.run_controller.current_choice()["options"][0]["id"]))["ok"])).is_true()
	await _frames(5)
	var room: Main = _newest_main()
	await _paid_in_range(room, state, "combat")
	assert_str(state.pending).is_equal(RunState.PENDING_REWARD)
	assert_str(String(CardDatabase.get_card(state.offer[state.offer.size() - 1])["pool"])).is_equal("wizard")
	var options: Array = room.run_controller.current_choice()["options"]
	assert_bool(bool((options[state.offer.size() - 1] as Dictionary)["stolen"])).is_true()
	var stolen: String = state.offer[state.offer.size() - 1]
	assert_bool(bool(room.run_controller.choose("card:" + stolen)["ok"])).is_true()
	assert_array(state.deck).contains([stolen])

	await _paid_in_range(await _load_type(state, "elite"), state, "elite")
	await _paid_in_range(await _load_type(state, "mini_boss"), state, "mini_boss")


## An event fight pays no room money; the event's own $40 is flat ("not to events", SC3c). The event node's hover names no amount.
func test_a_thief_event_fight_pays_the_flat_event_money_only() -> void:
	RunSession.start_subclasses = ["thief"]
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.max_hp = 500.0
	state.hp = 500.0
	RunSession.forced_event = "exit_interview"
	var event_node: int = -1
	for entry: Variant in (state.map["nodes"] as Array):
		if String((entry as Dictionary)["type"]) == "event":
			event_node = int((entry as Dictionary)["id"])
			break
	assert_int(event_node).is_greater_equal(0)
	assert_bool(state.jump_to_node(event_node)).is_true()
	state.event_id = "exit_interview"
	state.pending = RunState.PENDING_EVENT
	var main: Main = await _spawn_run()
	assert_str(String(main.run_controller.node_info(event_node)["hover"])).not_contains("$")
	var before: int = state.gold
	assert_bool(bool(main.run_controller.choose("event_choice:1")["ok"])).is_true()
	await _frames(5)
	var fight: Main = _newest_main()
	assert_float(StatCaps.final("money_mult", fight.player.stat_modifiers, 1.0)).is_equal_approx(1.25, 0.0001)
	await _win_room_as_configured(fight)
	assert_int(state.gold).is_equal(before)
	fight.run_controller.pick_relic(state.offer[0])
	print("SC3d qa pay | event fight | paid %d" % (state.gold - before))
	assert_int(state.gold - before).is_equal(40)


func _arena(deck: Array[String]) -> Main:
	var main: Main = (load(MAIN_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.camera = null
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	main.player.health.damage_immune = true
	main.player.global_position = Vector3.ZERO
	main.player.card_slots.set_deck(deck)
	return main


func _use(main: Main, card_id: String) -> void:
	var slot_type: String = String(CardDatabase.get_card(card_id)["slot_type"])
	var slots: CardSlotController = main.player.card_slots
	slots.get_slot(slot_type).cooldown_remaining = 0.0
	assert_bool(slots.reveal_first(card_id)).is_true()
	assert_bool(slots.try_use(slot_type)).override_failure_message(card_id + " did not cast").is_true()


func test_the_payoff_window_is_inclusive_at_two_seconds() -> void:
	for row: Array in [["thief_expense_fraud", 9.0, 18.0], ["thief_inventory_shrinkage", 13.0, 20.0]]:
		for edge: Array in [[1.99, true], [2.0, true], [2.01, false]]:
			var main: Main = _arena(["thief_sticky_fingers", String(row[0])] as Array[String])
			var target := RelayTarget.new("enemy", 1000.0)
			main.add_child(target)
			target.global_position = Vector3(0, 0, -1.2)
			await _frames()
			CombatEvents.reset()
			CombatEvents.process_mode = Node.PROCESS_MODE_DISABLED  # the test steps the clock by hand
			var before: float = target.health.current_health
			_use(main, "thief_sticky_fingers")
			CombatEvents.step(float(edge[0]))
			_use(main, String(row[0]))
			await _frames()
			assert_float(before - target.health.current_health).override_failure_message("%s at %s s (relay clock %.6f)" % [row[0], edge[0], CombatEvents.now()]).is_equal_approx(float(row[2]) if bool(edge[1]) else float(row[1]), 0.001)
			CombatEvents.process_mode = Node.PROCESS_MODE_INHERIT
			main.free()


func test_recasting_the_thief_buffs_does_not_stack_and_restarts_the_timer() -> void:
	var main: Main = _arena(["thief_hostile_acquisition", "thief_sticky_fingers"] as Array[String])
	var mods: StatModifiers = main.player.stat_modifiers
	_use(main, "thief_hostile_acquisition")
	_use(main, "thief_sticky_fingers")
	await get_tree().create_timer(3.0).timeout
	_use(main, "thief_hostile_acquisition")
	_use(main, "thief_sticky_fingers")
	assert_float(mods.apply("damage_mult", 100.0)).is_equal_approx(125.0, 0.0001)
	assert_float(mods.apply("move_speed", 10.0)).is_equal_approx(11.5, 0.0001)
	assert_float(mods.apply("slot_cooldown.attack_aoe", 2.5)).is_equal_approx(1.7, 0.0001)
	await get_tree().create_timer(3.0).timeout  # 6 s after the first cast: still up, on the second cast's timer
	assert_float(mods.apply("damage_mult", 100.0)).is_equal_approx(125.0, 0.0001)
	await get_tree().create_timer(2.5).timeout
	assert_float(mods.apply("damage_mult", 100.0)).is_equal_approx(100.0, 0.0001)
	assert_float(mods.apply("move_speed", 10.0)).is_equal_approx(10.0, 0.0001)
	assert_float(mods.apply("slot_cooldown.attack_aoe", 2.5)).is_equal_approx(2.5, 0.0001)


func test_petty_cash_and_the_stapler_never_push_a_cooldown_below_zero() -> void:
	var main: Main = _arena(["thief_sticky_fingers", "thief_petty_cash", "thief_leaving_with_your_stapler"] as Array[String])
	var utility: CardSlot = main.player.card_slots.get_slot("utility")
	for row: Array in [["thief_petty_cash", 0.3], ["thief_petty_cash", 0.0], ["thief_leaving_with_your_stapler", 0.6], ["thief_leaving_with_your_stapler", 0.0]]:
		utility.cooldown_remaining = float(row[1])
		_use(main, String(row[0]))
		assert_float(utility.cooldown_remaining).override_failure_message("%s at %s" % row).is_equal(0.0)
		assert_bool(utility.is_ready()).is_true()
		await _frames(30)


## DF1-A: a curse cast enters no cast history, so a Utility-slot curse does not turn on the Thief's payoffs (map4_qa's listener list names them).
func test_a_utility_curse_cast_does_not_turn_on_a_thief_payoff() -> void:
	var curse: String = ""
	for card: Dictionary in CardDatabase.all_cards():
		if CardSchema.is_curse(card) and String(card["slot_type"]) == "utility":
			curse = String(card["id"])
	assert_str(curse).is_not_empty()
	var main: Main = _arena([curse, "thief_expense_fraud"] as Array[String])
	var target := RelayTarget.new("enemy", 1000.0)
	main.add_child(target)
	target.global_position = Vector3(0, 0, -1.2)
	await _frames()
	var before: float = target.health.current_health
	_use(main, curse)
	_use(main, "thief_expense_fraud")
	await _frames()
	assert_float(before - target.health.current_health).is_equal_approx(9.0, 0.001)
