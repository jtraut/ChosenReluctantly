class_name Sc3cQaTest
extends GdUnitTestSuite
## SC3c qa: quit on a stolen card reward and continue through the real save file (same offer, money paid once), steals in acts 2 and 3, and a skip over a stolen card.
## Fixtures only (tests/fixtures/subclasses_sc3c).

const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const DIR := "res://tests/fixtures/subclasses_sc3c"
const PATH := "user://tests/sc3c_qa_run_save.json"
const SUB_POOL := "rogue_t_thief"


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
	CombatEvents.reset()
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table[SUB_POOL] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Thief", "frame_color": "#d9b48a"}
	assert_array(SubclassDatabase.load_all(DIR, table)).is_empty()


func after() -> void:
	LoadoutSession.reset()


func after_test() -> void:
	RunSave.delete_save()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.acts_override = 0
	RunSession.start_subclasses = []
	SubclassDatabase.reset()
	RunConfig.reset_cache()
	MapConfig.reset_cache()
	ClassPickScreen.reset()
	BodyFlag.reset()
	CombatEvents.reset()
	Juice.reset()
	GamePause.reset()
	Engine.time_scale = 1.0
	get_tree().paused = false


func _ctx() -> Dictionary:
	return RunChoices.shipped_context(["rogue", "fire", "neutral", SUB_POOL])


func _card(card_id: String) -> Dictionary:
	return CardDatabase.get_card(card_id)


func _frames(count: int = 3) -> void:
	for i in range(count):
		await get_tree().process_frame


func _spawn_run() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await _frames()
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
			(child as Enemy).health.take_damage(100000.0)
	await _frames(2)


func _drop(main: Main) -> void:
	main.queue_free()
	await _frames()
	RunSession.clear()
	RunSession.start_subclasses = []
	RunSession.map_override = 1
	CombatEvents.reset()


func _saved() -> RunState:
	var state: RunState = RunSave.read_state()
	assert_object(state).override_failure_message(RunSave.last_problem).is_not_null()
	return state


func test_quit_on_a_stolen_reward_redraws_the_same_offer_and_pays_once() -> void:
	RunSession.map_override = 1
	RunSession.start_subclasses = ["t_thief"]
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.jump_to_room(1)
	var main: Main = await _spawn_run()
	assert_bool(RunSave.autosave(state)).is_true()  # the room-start save point (the first scene of a launch does not write its own)
	var start_gold: int = state.gold
	await _win_room(main)
	var offer: Array[String] = state.offer.duplicate()
	var paid: int = state.gold - start_gold
	assert_int(paid).is_greater(0)
	assert_str(String(_card(offer[2])["pool"])).is_equal("wizard")
	assert_bool(RunSave.autosave(state)).is_false()  # a normal card reward is not a save point
	assert_int(_saved().gold).is_equal(start_gold)
	await _drop(main)

	assert_bool(RunSave.load_save()).override_failure_message(RunSave.last_problem).is_true()
	var resumed: Main = await _spawn_run()
	var loaded: RunState = RunSession.current
	assert_bool(loaded.has_pending()).is_false()
	assert_int(loaded.gold).is_equal(start_gold)
	await _win_room(resumed)
	assert_array(loaded.offer).is_equal(offer)
	assert_int(loaded.gold).is_equal(start_gold + paid)
	var options: Array = resumed.run_controller.current_choice()["options"]
	assert_bool(bool((options[2] as Dictionary)["stolen"])).is_true()

	# Taken: the map screen's save holds the card once and the pay once; loading it again adds nothing.
	assert_bool(bool(resumed.run_controller.choose("card:" + offer[2])["ok"])).is_true()
	await _frames()
	var at_map: RunState = _saved()
	assert_str(at_map.pending).is_equal(RunState.PENDING_NODE)
	assert_int(at_map.gold).is_equal(start_gold + paid)
	assert_int(at_map.deck.count(offer[2])).is_equal(loaded.deck.count(offer[2]))
	assert_int(at_map.deck.size()).is_equal(CharacterDatabase.starting_deck("rogue").size() + 1)
	await _drop(resumed)
	assert_bool(RunSave.load_save()).is_true()
	var again: Main = await _spawn_run()
	await _frames(5)
	assert_int(RunSession.current.gold).is_equal(start_gold + paid)
	assert_int(RunSession.current.deck.size()).is_equal(CharacterDatabase.starting_deck("rogue").size() + 1)
	await _drop(again)


func _thief(seed_value: int, act: int, room: int) -> RunState:
	var state: RunState = RunState.new_run(seed_value, CharacterDatabase.starting_deck("rogue"), 3)
	state.character_id = "rogue"
	state.act = act
	state.room_index = room
	assert_str(SubclassStart.grant(state, "t_thief")).is_empty()
	return state


func test_steals_in_every_act_keep_the_other_slots_and_follow_the_rarity_row() -> void:
	var ctx: Dictionary = _ctx()
	var wizard: Array[String] = []
	var others: Array[String] = []
	for card: Dictionary in CardDatabase.all_cards():
		if String(card["pool"]) == "wizard":
			wizard.append(String(card["id"]))
		elif String(card["pool"]) == "rogue":
			others.append(String(card["id"]))
	var seen: Dictionary = {}
	var bad: Array[String] = []
	for act: int in [1, 2, 3]:
		var row: Dictionary = RewardOffer.rarity_weights_for(ctx["rewards"], act)
		var tally: Dictionary = {}
		for seed_value: int in range(600):
			var plain: RunState = _thief(seed_value, act, seed_value % 9)
			var held: RunState = _thief(seed_value, act, seed_value % 9)
			for state: RunState in [plain, held]:
				state.deck.append(others[seed_value % others.size()])
				state.deck.append(wizard[seed_value % wizard.size()])
				state.removed_cards.append(wizard[(seed_value * 7 + 3) % wizard.size()])
			(plain.subclass_passives[0] as Dictionary).erase("steal")
			RunChoices.open_for_room(plain, "combat", false, ctx)
			RunChoices.open_for_room(held, "combat", false, ctx)
			var offer: Array[String] = held.offer
			if offer.size() != 3 or offer.slice(0, 2) != plain.offer.slice(0, 2):
				bad.append("act %d seed %d: %s vs %s" % [act, seed_value, offer, plain.offer])
				continue
			var card: Dictionary = _card(offer[2])
			if String(card["pool"]) != "wizard" or CardSchema.is_curse(card) or offer.count(offer[2]) != 1 or held.removed_cards.has(offer[2]):
				bad.append("act %d seed %d: stolen %s" % [act, seed_value, offer[2]])
			var rarity: String = CardSchema.rarity_of(card)
			tally[rarity] = int(tally.get(rarity, 0)) + 1
			if rarity != "common" and not row.has(rarity):
				bad.append("act %d seed %d: %s is %s, not in the row" % [act, seed_value, offer[2], rarity])
			seen[offer[2]] = true
		print("SC3c qa: act %d stolen rarity tally %s (row %s)" % [act, tally, row])
	assert_array(bad).is_empty()
	var never: Array = wizard.filter(func(id: String) -> bool: return not seen.has(id))
	for id: String in never:
		print("SC3c qa: never stolen: %s (%s, requires %s)" % [id, CardSchema.rarity_of(_card(id)), _card(id).get("requires", {})])
	print("SC3c qa: %d of %d wizard cards stolen at least once" % [seen.size(), wizard.size()])


func test_skipping_an_offer_with_a_stolen_card_costs_one_reject_and_adds_nothing() -> void:
	var ctx: Dictionary = _ctx()
	var state: RunState = _thief(11, 2, 1)
	RunChoices.open_for_room(state, "combat", false, ctx)
	var deck: Array[String] = state.deck.duplicate()
	assert_bool(bool(RunChoices.apply(state, "skip", ctx)["ok"])).is_true()
	assert_int(state.rejects_remaining).is_equal(2)
	assert_array(state.deck).is_equal(deck)


func test_picking_the_subclass_then_reaching_act_2_steals() -> void:
	var ctx: Dictionary = _ctx()
	var state: RunState = RunState.new_run(11, CharacterDatabase.starting_deck("rogue"), 3)
	state.character_id = "rogue"
	state.pending = RunState.PENDING_SUBCLASS
	state.offer = ["t_thief"] as Array[String]
	assert_bool(bool(SubclassPick.apply(state, SubclassPick.OPTION_PREFIX + "t_thief", ctx)["ok"])).is_true()
	assert_dict(SubclassStart.steal_of(state)).is_equal({"pools": ["wizard"], "slots": 1})
	state.act = 2
	state.room_index = 1
	RunChoices.open_for_room(state, "combat", false, ctx)
	assert_str(String(_card(state.offer[2])["pool"])).is_equal("wizard")


## A stolen card moves the status lean and `requires` only through the statuses it really applies (printed), and is counted like any card.
func test_a_stolen_card_counts_like_any_card_in_lean_requires_and_owned_counts() -> void:
	var ctx: Dictionary = _ctx()
	var starter: Array = CharacterDatabase.starting_deck("rogue")
	var base_cards: Array[Dictionary] = []
	for card_id: String in starter:
		base_cards.append(_card(card_id))
	var base_candidates: Array[String] = RewardOffer.candidate_ids(ctx["cards"], ctx["pools"], base_cards, ctx["pool_defs"])
	for card: Dictionary in CardDatabase.all_cards():
		if String(card["pool"]) != "wizard":
			continue
		var id: String = String(card["id"])
		var with_card: Array[Dictionary] = base_cards.duplicate()
		with_card.append(card)
		var unlocked: Array = RewardOffer.candidate_ids(ctx["cards"], ctx["pools"], with_card, ctx["pool_defs"]).filter(func(c: String) -> bool: return not base_candidates.has(c))
		var shared: Array = []
		for status_id: String in RewardOffer.status_counts([card] as Array[Dictionary]):
			for other: String in base_candidates:
				if CardSummary.status_ids(_card(other)).has(status_id) and not shared.has(status_id):
					shared.append(status_id)
		if not unlocked.is_empty() or not shared.is_empty():
			print("SC3c qa: %s leans the Rogue's offers toward %s, unlocks %s" % [id, shared, unlocked])

		var state: RunState = _thief(5, 2, 1)
		state.deck.append(id)
		RunChoices.open_for_room(state, "combat", false, ctx)
		assert_int(state.offer.size()).is_equal(3)
		var model: Dictionary = RunChoices.model(state, ctx, "combat")
		assert_int(int((model["owned"] as Dictionary)[id])).is_equal(1)
		assert_int((model["options"] as Array).size()).is_equal(4)


func test_the_act_summary_of_a_run_holding_a_stolen_card_builds() -> void:
	RunSession.map_override = 1
	RunSession.start_subclasses = ["t_thief"]
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.jump_to_room(1)
	state.deck.append("wizard_footnotes")
	var main: Main = await _spawn_run()
	var summary: Dictionary = main.run_controller.act_summary()
	assert_int(int(summary["gold"])).is_equal(state.gold)
	assert_array(main.player.card_slots.owned_card_ids()).contains(["wizard_footnotes"])
	assert_int(main.run_controller.state().deck.count("wizard_footnotes")).is_equal(1)
