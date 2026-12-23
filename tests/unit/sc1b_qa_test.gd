class_name Sc1bQaTest
extends GdUnitTestSuite
## SC1b qa: the real RunController wiring through RunMain (map on, three acts): the act-end boss's rows, then the pick, the card offer, the next act with the passive live and the pool in ctx.
## Fixture subclass data is injected test-only (SubclassDatabase.load_all + patching the live controller context's card list), no launch flag.

const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const VALID_DIR := "res://tests/fixtures/subclasses_valid"
const WIZARD_DIR := "res://tests/fixtures/subclasses_sc1b_wizard"
const PATH := "user://tests/sc1b_qa_run_save.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	RunSave.reset()
	RunSave.path = PATH
	RunSave.persist_override = true
	RunSave.delete_save()
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.acts_override = 0
	RelicDatabase.load_all()


func after() -> void:
	LoadoutSession.reset()  # these suites finish runs (threed_qa requires it)


func after_test() -> void:
	RunSave.delete_save()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.acts_override = 0
	RunSession.start_subclasses = []
	SubclassDatabase.reset()
	CardDatabase.load_all()
	RunConfig.reset_cache()
	MapConfig.reset_cache()
	ClassPickScreen.reset()
	Juice.reset()
	GamePause.reset()
	get_tree().paused = false


func _pools() -> Dictionary:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table["test_rogue_assassin"] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Assassin", "frame_color": "#d9b48a"}
	table["test_fire_pyro"] = {"kind": "subclass", "parent": "fire", "display_name": "Test Pyro", "frame_color": "#ff6a1f"}
	table["test_wizard_arcanist"] = {"kind": "subclass", "parent": "wizard", "display_name": "Test Arcanist", "frame_color": "#8a9ad9"}
	return table


func _load(dir: String) -> void:
	_inject_cards()
	assert_array(SubclassDatabase.load_all(dir, _pools())).is_empty()


## Fixture cards for the subclass pools: clones of a shipped card under new ids and pools, put in CardDatabase for the test (after_test reloads the shipped cards). The live controller's pool_defs
## get the fixture pools too (a controller builds its context from the shipped pool table).
func _inject_cards() -> void:
	var template: Dictionary = CardDatabase.get_card("rogue_quick_slash").duplicate(true)
	for pool: String in ["test_rogue_assassin", "test_fire_pyro", "test_wizard_arcanist"]:
		for suffix: String in ["a", "b", "c", "d"]:
			var card: Dictionary = template.duplicate(true)
			card["id"] = "%s_%s" % [pool, suffix]
			card["pool"] = pool
			card["rarity"] = "common"
			CardDatabase._cards[String(card["id"])] = card


func _patch(controller: RunController) -> void:
	var defs: Dictionary = controller._ctx["pool_defs"]
	for pool: String in ["test_rogue_assassin", "test_fire_pyro", "test_wizard_arcanist"]:
		defs[pool] = _pools()[pool]


func _spawn() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await _frames()
	_patch(main.run_controller)
	return main


func _frames(count: int = 3) -> void:
	for i in range(count):
		await get_tree().process_frame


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
			(child as Enemy).health.take_damage(100000.0)
	await _frames(2)


## Plays the act-end mini-boss's rows (relic pick, card reject) and leaves the controller where the pick, or the act screen, comes next.
func _clear_act_end(main: Main) -> void:
	await _win_room(main)
	var controller: RunController = main.run_controller
	assert_str(controller.state().pending).is_equal(RunState.PENDING_RELIC)
	controller.pick_relic(controller.state().offer[0])
	assert_str(controller.state().pending).is_equal(RunState.PENDING_REWARD)
	controller.choose("skip")


## A run in act `act` standing on its mini-boss room (act 2: arrives through a real act-1 state, the route walked by position only).
func _start_at_act_end(act: int, character: String = "rogue") -> RunState:
	RunSession.map_override = 1
	var state: RunState = RunSession.begin_new_run(31, character)
	state.max_hp = 30.0
	state.hp = 30.0
	state.jump_to_room(9 + 10 * (act - 1))
	assert_int(state.act).is_equal(act)
	return state


func _ids(options: Array) -> Array[String]:
	var out: Array[String] = []
	for option: Dictionary in options:
		out.append(String(option["id"]))
	return out


# ---- the Rogue: act 1 then the other side at act 2 ----

func test_rogue_picks_at_act_1_then_the_other_side_at_act_2_through_the_real_controller() -> void:
	_load(VALID_DIR)
	var state: RunState = _start_at_act_end(1)
	var main: Main = await _spawn()
	var controller: RunController = main.run_controller
	var requested: Array[Dictionary] = []
	controller.choice_requested.connect(func(model: Dictionary) -> void: requested.append(model))
	var acts: Array[int] = []
	controller.act_started.connect(func(act_number: int, _summary: Dictionary) -> void: acts.append(act_number))
	await _clear_act_end(main)
	# the pick is open; the act screen has not moved on
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_int(state.act).is_equal(1)
	assert_array(acts).is_empty()
	assert_int(state.subclass_hook_act).is_equal(1)
	var model: Dictionary = requested[requested.size() - 1]
	assert_str(String(model["title"])).is_equal("Choose a subclass")
	var options: Array = model["options"]
	assert_array(_ids(options)).is_equal(["subclass:test_assassin", "subclass:test_cleric", "subclass:test_pyro"])  # both sides, no skip
	assert_str(String((options[0] as Dictionary)["label"])).is_equal("Test Assassin (Class)")
	assert_str(String((options[0] as Dictionary)["detail"])).is_equal("+10% damage.")
	# a skip id is refused with three options, and so is a stale id; nothing changes
	assert_bool(bool(controller.choose("subclass_skip")["ok"])).is_false()
	assert_bool(bool(controller.choose("subclass:nope")["ok"])).is_false()
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	var rejects_before: int = state.rejects_remaining
	var result: Dictionary = controller.choose("subclass:test_assassin")
	assert_bool(bool(result["ok"])).is_true()
	assert_bool(bool(result["finished"])).is_false()
	assert_dict(state.subclasses).is_equal({"class": "test_assassin"})
	# the card offer: a normal reward from the new pool only, labelled as the subclass offer
	assert_str(state.pending).is_equal(RunState.PENDING_REWARD)
	assert_str(state.offer_rarity).is_equal(RunState.OFFER_SUBCLASS)
	assert_int(state.offer.size()).is_equal(3)
	for card_id: String in state.offer:
		assert_str(card_id).starts_with("test_rogue_assassin_")
	var card_model: Dictionary = requested[requested.size() - 1]
	assert_str(String(card_model["title"])).is_equal("Subclass cards")
	assert_array(acts).is_empty()  # still act 1
	var taken: String = state.offer[0]
	var deck_before: int = state.deck.size()
	controller.choose("card:" + taken)
	assert_int(state.deck.size()).is_equal(deck_before + 1)
	assert_int(state.rejects_remaining).is_equal(rejects_before)  # taking a card spends no reject
	# the act moves on, with the passive and pool in the next room
	assert_array(acts).is_equal([2])
	assert_int(state.act).is_equal(2)
	assert_str(state.pending).is_equal(RunState.PENDING_NODE)
	controller.pick_node(controller.reachable_nodes()[0])
	await _frames()
	var room: Main = null
	for child in get_children():
		if child is Main and child != main and not child.is_queued_for_deletion():
			room = child as Main
	assert_object(room).is_not_null()
	assert_array(room.run_controller._passive_rules.relic_ids()).contains(["subclass_test_assassin"])  # the passive is live in the next room (its own manager)
	assert_array(room.run_controller._ctx["pools"]).contains(["test_rogue_assassin"])
	for relic_id: String in room.run_controller.state().relics:
		assert_bool(relic_id.contains("test_assassin")).is_false()  # not a relic
	# act 2: the other side only (the class side is held), then the act 3 start
	var run: RunState = room.run_controller.state()
	assert_bool(run == state).is_true()
	assert_array(SubclassPick.options_for(run)).is_equal(["test_pyro"])
	state.subclass_hook_act = 1
	var route: Array[int] = MapGraph.first_route(state.map)
	state.path = route.slice(0, 10)
	state.room_index = 9
	state.pending = RunState.PENDING_NONE
	state.offer = []
	state.hp = 30.0
	RunSession.current = state
	var act2: Main = await _spawn()
	var act2_requested: Array[Dictionary] = []
	act2.run_controller.choice_requested.connect(func(m: Dictionary) -> void: act2_requested.append(m))
	var act2_acts: Array[int] = []
	act2.run_controller.act_started.connect(func(act_number: int, _summary: Dictionary) -> void: act2_acts.append(act_number))
	await _clear_act_end(act2)
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_int(state.act).is_equal(2)
	var act2_options: Array = act2_requested[act2_requested.size() - 1]["options"]
	assert_array(_ids(act2_options)).is_equal(["subclass:test_pyro", "subclass_skip"])  # one option: the skip appears
	var rejects_act2: int = state.rejects_remaining
	act2.run_controller.choose("subclass:test_pyro")
	assert_dict(state.subclasses).is_equal({"class": "test_assassin", "element": "test_pyro"})
	assert_str(state.offer_rarity).is_equal(RunState.OFFER_SUBCLASS)
	for card_id: String in state.offer:
		assert_str(card_id).starts_with("test_fire_pyro_")
	act2.run_controller.choose("card:" + state.offer[0])
	assert_array(act2_acts).is_equal([3])
	assert_int(state.act).is_equal(3)
	assert_int(state.rejects_remaining).is_equal(rejects_act2)
	assert_int(state.subclass_hook_act).is_equal(2)
	assert_int(state.subclass_passives.size()).is_equal(2)


# ---- the Wizard: one option, skip, re-offer at act 2 ----

func test_wizard_with_one_option_can_skip_free_and_is_offered_again_at_act_2() -> void:
	_load(WIZARD_DIR)
	var state: RunState = _start_at_act_end(1, "wizard")
	var main: Main = await _spawn()
	var controller: RunController = main.run_controller
	var requested: Array[Dictionary] = []
	controller.choice_requested.connect(func(model: Dictionary) -> void: requested.append(model))
	await _clear_act_end(main)
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_array(_ids(requested[requested.size() - 1]["options"])).is_equal(["subclass:test_arcanist", "subclass_skip"])
	var rejects: int = state.rejects_remaining
	var result: Dictionary = controller.choose("subclass_skip")
	assert_bool(bool(result["ok"])).is_true()
	assert_int(state.rejects_remaining).is_equal(rejects)  # a skip costs no reject
	assert_dict(state.subclasses).is_empty()
	assert_array(state.subclass_passives).is_empty()
	assert_int(state.act).is_equal(2)  # the act screen follows
	assert_str(state.pending).is_equal(RunState.PENDING_NODE)
	assert_int(state.subclass_hook_act).is_equal(1)
	# act 2 offers the unpicked option again (D62 = C)
	assert_array(SubclassPick.options_for(state)).is_equal(["test_arcanist"])
	var route: Array[int] = MapGraph.first_route(state.map)
	state.path = route.slice(0, 10)
	state.room_index = 9
	state.pending = RunState.PENDING_NONE
	state.offer = []
	state.hp = 30.0
	RunSession.current = state
	var act2: Main = await _spawn()
	await _clear_act_end(act2)
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_array(state.offer).is_equal(["test_arcanist"])


# ---- save at the pick, reload ----

func test_save_at_the_pick_and_at_the_card_offer_reloads_with_the_same_options() -> void:
	_load(VALID_DIR)
	var state: RunState = _start_at_act_end(1)
	var main: Main = await _spawn()
	await _clear_act_end(main)
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	var saved: RunState = RunSave.read_state()
	assert_object(saved).is_not_null()
	assert_bool(saved.equals(state)).is_true()
	var expected: Array[String] = _ids(main.run_controller.current_choice()["options"])
	var json: String = state.to_json()
	RunSession.clear()
	main.queue_free()
	await _frames()
	assert_bool(RunSave.load_save()).is_true()
	assert_str(RunSession.current.to_json()).is_equal(json)
	var seen: Array[Dictionary] = []
	var resumed: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(resumed)
	auto_free(resumed)
	resumed.run_controller.choice_requested.connect(func(m: Dictionary) -> void: seen.append(m))
	await _frames()
	_patch(resumed.run_controller)
	assert_array(_ids(resumed.run_controller.current_choice()["options"])).is_equal(expected)
	assert_int(seen.size()).is_greater(0)
	assert_str(RunSession.current.pending).is_equal(RunState.PENDING_SUBCLASS)
	# the pick from the reloaded run, then the card offer is a save point too
	resumed.run_controller.choose("subclass:test_pyro")
	assert_str(RunSession.current.pending).is_equal(RunState.PENDING_REWARD)
	var at_cards: RunState = RunSave.read_state()
	assert_object(at_cards).is_not_null()
	assert_str(at_cards.offer_rarity).is_equal(RunState.OFFER_SUBCLASS)
	assert_array(at_cards.offer).is_equal(RunSession.current.offer)
	assert_dict(at_cards.subclasses).is_equal({"element": "test_pyro"})
	# a save naming a subclass the data no longer has: the pick is dropped, not shown
	var data: Dictionary = JSON.parse_string(json)
	assert_str(String(data["pending"])).is_equal("subclass")
	SubclassDatabase.reset()
	var stale: RunState = RunState.from_dict(data)
	assert_str(stale.pending).is_not_equal(RunState.PENDING_SUBCLASS)
	assert_array(stale.offer).is_empty()


# ---- no pick after act 3, zero options ----

func test_no_pick_after_the_act_3_boss() -> void:
	_load(VALID_DIR)
	var state: RunState = _start_at_act_end(3)
	var main: Main = await _spawn()
	var won: Array[bool] = [false]
	main.run_controller.run_won.connect(func() -> void: won[0] = true)
	main.run_controller._finish_room(0.0)
	assert_bool(won[0]).is_true()
	assert_str(state.pending).is_not_equal(RunState.PENDING_SUBCLASS)
	assert_dict(state.subclasses).is_empty()
	assert_int(state.subclass_hook_act).is_equal(0)


func test_zero_options_the_act_screen_comes_exactly_as_before_and_the_save_has_no_new_key() -> void:
	SubclassDatabase.load_all("res://tests/fixtures/__none__", {})  # SC2c: shipped data holds Battlemage now, so "no subclass data" is an empty directory
	assert_array(SubclassDatabase.ids()).is_empty()
	var state: RunState = _start_at_act_end(1)
	var main: Main = await _spawn()
	var acts: Array[int] = []
	main.run_controller.act_started.connect(func(act_number: int, _summary: Dictionary) -> void: acts.append(act_number))
	await _clear_act_end(main)
	assert_array(acts).is_equal([2])
	assert_int(state.act).is_equal(2)
	assert_str(state.pending).is_equal(RunState.PENDING_NODE)
	assert_int(state.subclass_hook_act).is_equal(0)
	assert_bool(state.to_dict().has("subclass_hook_act")).is_false()
	assert_bool(state.to_dict().has("subclasses")).is_false()
	# a held-everything run offers nothing either
	_load(VALID_DIR)
	var full: RunState = RunSession.begin_new_run(5, "rogue")
	SubclassStart.grant(full, "test_assassin")
	SubclassStart.grant(full, "test_pyro")
	assert_array(SubclassPick.options_for(full)).is_empty()


# ---- the bot (tools/wave_sim.gd's real _policy_choose) ----

func _bot() -> Node:
	var sim: Node = (load("res://tools/wave_sim.gd") as GDScript).new()
	auto_free(sim)
	return sim


func test_the_wave_sim_bot_picks_never_skips_and_repeats_per_seed() -> void:
	_load(WIZARD_DIR)
	var state: RunState = _start_at_act_end(1, "wizard")
	var main: Main = await _spawn()
	await _clear_act_end(main)
	assert_array(state.offer).is_equal(["test_arcanist"])
	var controller: RunController = main.run_controller
	var skip_offered: bool = false
	for option: Dictionary in controller.current_choice()["options"]:
		skip_offered = skip_offered or String(option["id"]) == "subclass_skip"
	assert_bool(skip_offered).is_true()  # a skip is on offer; the bot must still never take it
	for run_seed: int in range(1, 25):
		var first: Node = _bot()
		first._subclass_rng.seed = run_seed * 1873 + 29
		assert_str(String(first._policy_choose(controller))).is_equal("subclass:test_arcanist")
	var rejects_before: int = state.rejects_remaining
	# the card offer goes through the existing reward logic: a card pick or a reject, never anything else
	var bot: Node = _bot()
	bot._subclass_rng.seed = 1873 + 29
	bot._policy_rng.seed = 1 * 977 + 13
	controller.choose(String(bot._policy_choose(controller)))
	assert_str(state.pending).is_equal(RunState.PENDING_REWARD)
	assert_str(state.offer_rarity).is_equal(RunState.OFFER_SUBCLASS)
	var card_choice: String = String(bot._policy_choose(controller))
	assert_bool(card_choice == "skip" or card_choice.begins_with("card:test_wizard_arcanist_")).is_true()
	controller.choose(card_choice)
	assert_str(state.pending).is_equal(RunState.PENDING_NODE)  # the act screen follows either way
	assert_dict(state.subclasses).is_equal({"class": "test_arcanist"})
	# a reject of the pick-time card offer spends a reject, like any reward (reported as a nit, not changed)
	assert_int(state.rejects_remaining).is_equal(rejects_before - (1 if card_choice == "skip" else 0))


func test_the_bot_draw_covers_every_option_across_seeds_and_a_reject_of_the_card_offer_spends_one() -> void:
	_load(VALID_DIR)
	var state: RunState = _start_at_act_end(1)
	var main: Main = await _spawn()
	await _clear_act_end(main)
	var controller: RunController = main.run_controller
	var seen: Dictionary = {}
	for run_seed: int in range(1, 40):
		var bot: Node = _bot()
		bot._subclass_rng.seed = run_seed * 1873 + 29
		var pick: String = String(bot._policy_choose(controller))
		seen[pick] = int(seen.get(pick, 0)) + 1
		var again: Node = _bot()
		again._subclass_rng.seed = run_seed * 1873 + 29
		assert_str(String(again._policy_choose(controller))).is_equal(pick)
	assert_array(seen.keys()).contains_exactly_in_any_order(["subclass:test_assassin", "subclass:test_cleric", "subclass:test_pyro"])
	# the human path: reject the pick-time offer
	var rejects: int = state.rejects_remaining
	controller.choose("subclass:test_assassin")
	assert_bool(bool(controller.choose("skip")["ok"])).is_true()
	assert_int(state.rejects_remaining).is_equal(rejects - 1)


# ---- a save whose subclass data is gone, and the other D62 shapes ----

func test_a_pick_saved_then_its_data_removed_reloads_without_a_soft_lock() -> void:
	_load(VALID_DIR)
	var state: RunState = _start_at_act_end(1)
	var main: Main = await _spawn()
	await _clear_act_end(main)
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	RunSession.clear()
	main.queue_free()
	await _frames()
	SubclassDatabase.reset()  # the data the save names is gone
	assert_bool(RunSave.load_save()).is_true()
	var resumed: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(resumed)
	auto_free(resumed)
	await _frames(5)
	var loaded: RunState = RunSession.current
	assert_str(loaded.pending).is_not_equal(RunState.PENDING_SUBCLASS)
	# whatever opens must let the run go on: a choice that can be answered, or the act screen
	var controller: RunController = resumed.run_controller
	var can_go_on: bool = false
	if loaded.pending == RunState.PENDING_NODE:
		can_go_on = RunNodes.reachable_ids(loaded).size() > 0 or loaded.act > 1
	assert_bool(can_go_on).override_failure_message("soft lock: pending '%s', reachable %s, act %d of %d, node pick opened at the act's last node with no way on (a pick saved, then its data removed)" % [
			loaded.pending, str(RunNodes.reachable_ids(loaded)), loaded.act, loaded.acts_total]).is_true()
	assert_object(controller).is_not_null()


func test_the_a_and_b_timing_shapes_validate_and_an_older_save_has_no_hook_marker() -> void:
	var a: Array = [{"after_act": 1, "sides": ["class"]}, {"after_act": 2, "sides": ["element"]}]
	var b: Array = [{"after_act": 1, "sides": ["class", "element"]}]
	assert_array(RunConfig.validate_subclass_picks(a)).is_empty()
	assert_array(RunConfig.validate_subclass_picks(b)).is_empty()
	assert_array(RunConfig.validate_subclass_picks([])).is_empty()  # absent or empty: no pick
	assert_array(RunConfig.validate_subclass_picks([{"after_act": 1.5, "sides": ["class"]}])).is_not_empty()
	assert_array(RunConfig.validate_subclass_picks([{"after_act": 1, "sides": ["class", "class"]}])).is_not_empty()
	var data: Dictionary = RunState.new_run(3, [] as Array[String], 3).to_dict()
	assert_bool(data.has("subclass_hook_act")).is_false()
	assert_int(RunState.from_dict(data).subclass_hook_act).is_equal(0)
	data["subclass_hook_act"] = -4
	assert_int(RunState.from_dict(data).subclass_hook_act).is_equal(0)  # a negative marker is clamped


# ---- re-check of the B1 fix (ab9b00f): the transient resume_to_act_end flag ----

## Saves `state`, drops the live run and loads the save into a fresh RunMain; returns the loaded state after a few frames.
func _reload_main() -> Main:
	RunSession.clear()
	assert_bool(RunSave.load_save()).is_true()
	var resumed: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(resumed)
	auto_free(resumed)
	await _frames(5)
	return resumed


func test_b1_recheck_the_stale_pick_reload_reaches_act_2_and_a_second_reload_stays_there() -> void:
	_load(VALID_DIR)
	var state: RunState = _start_at_act_end(1)
	var main: Main = await _spawn()
	await _clear_act_end(main)
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	RunSession.clear()
	main.queue_free()
	await _frames()
	SubclassDatabase.reset()
	var resumed: Main = await _reload_main()
	var loaded: RunState = RunSession.current
	assert_int(loaded.act).is_equal(2)  # really on to act 2, not just "not locked"
	assert_str(loaded.pending).is_equal(RunState.PENDING_NODE)
	assert_bool(RunNodes.reachable_ids(loaded).size() > 0).is_true()
	assert_bool(loaded.resume_to_act_end).is_false()  # consumed
	assert_bool(RunSave.load_save() and RunSession.current.act == 2).is_true()
	assert_bool(JSON.stringify(RunSession.current.to_dict()).contains("resume_to_act_end")).is_false()  # never saved
	# a second reload straight after: still act 2, not act 3, nothing replayed
	resumed.queue_free()
	await _frames()
	var again: Main = await _reload_main()
	assert_int(RunSession.current.act).is_equal(2)
	assert_str(RunSession.current.pending).is_equal(RunState.PENDING_NODE)
	assert_bool(RunSession.current.resume_to_act_end).is_false()
	assert_object(again).is_not_null()


func test_b1_recheck_act_2_end_stale_pick_goes_to_act_3_not_further() -> void:
	_load(VALID_DIR)
	var state: RunState = _start_at_act_end(2)
	state.subclasses = {"class": "test_assassin"}
	var main: Main = await _spawn()
	await _clear_act_end(main)
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	RunSession.clear()
	main.queue_free()
	await _frames()
	SubclassDatabase.reset()
	var resumed: Main = await _reload_main()
	assert_int(RunSession.current.act).is_equal(3)
	assert_str(RunSession.current.pending).is_equal(RunState.PENDING_NODE)
	assert_object(resumed).is_not_null()


## A non-subclass dropped choice at an act's last node: the mini-boss's relic row saved with its offer gone (no subclass data at all).
func test_b1_recheck_a_dropped_relic_row_at_the_act_1_boss_goes_to_the_act_end_flow() -> void:
	SubclassDatabase.load_all("res://tests/fixtures/__none__", {})  # SC3b: the Rogue has a shipped subclass now, so "no subclass data" is loaded on purpose
	var state: RunState = _start_at_act_end(1)
	var main: Main = await _spawn()
	await _win_room(main)
	assert_str(state.pending).is_equal(RunState.PENDING_RELIC)
	state.offer = []  # the relic offer is unreadable
	assert_bool(RunSave.write(state)).is_true()  # autosave skips a mid-room state (not a boundary); write it as a hand-edited or stale save
	RunSession.clear()
	main.queue_free()
	await _frames()
	var resumed: Main = await _reload_main()
	assert_int(RunSession.current.act).is_equal(2)
	assert_str(RunSession.current.pending).is_equal(RunState.PENDING_NODE)
	assert_bool(RunNodes.reachable_ids(RunSession.current).size() > 0).is_true()
	assert_bool(RunSession.current.resume_to_act_end).is_false()
	assert_object(resumed).is_not_null()


func test_b1_recheck_a_dropped_card_reward_at_the_act_2_boss_goes_to_act_3() -> void:
	SubclassDatabase.load_all("res://tests/fixtures/__none__", {})  # SC3b: the Rogue has a shipped subclass now, so "no subclass data" is loaded on purpose
	var state: RunState = _start_at_act_end(2)
	var main: Main = await _spawn()
	await _clear_act_end(main)
	assert_str(state.pending).is_equal(RunState.PENDING_NODE)
	assert_int(state.act).is_equal(3)  # no subclass data: the act screen followed at once
	# now the same at act 2 with the reward row's offer lost
	RunSession.clear()
	main.queue_free()
	await _frames()
	RunSave.delete_save()
	var s2: RunState = _start_at_act_end(2)
	var m2: Main = await _spawn()
	await _win_room(m2)
	m2.run_controller.pick_relic(s2.offer[0])
	assert_str(s2.pending).is_equal(RunState.PENDING_REWARD)
	s2.offer = []
	assert_bool(RunSave.write(s2)).is_true()
	RunSession.clear()
	m2.queue_free()
	await _frames()
	var resumed: Main = await _reload_main()
	assert_int(RunSession.current.act).is_equal(3)
	assert_bool(RunSession.current.resume_to_act_end).is_false()
	assert_object(resumed).is_not_null()


func test_b1_recheck_the_final_boss_drops_a_choice_without_setting_the_flag() -> void:
	var state: RunState = _start_at_act_end(3)
	state.pending = RunState.PENDING_REWARD
	state.offer = []
	var loaded: RunState = RunState.from_dict(state.to_dict())
	assert_bool(loaded.resume_to_act_end).is_false()  # no next act: the flag stays off
	assert_int(loaded.act).is_equal(3)

