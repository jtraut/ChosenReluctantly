class_name Sc3cThiefTest
extends GdUnitTestSuite
## SC3c, the Thief's engine (fixtures only): `money_mult` on won-fight pay, the subclass `steal` field (validation, the snapshot, the offer's stolen slot and its model flag) and a stolen Wizard
## card working in a Rogue's run. The fixture is tests/fixtures/subclasses_sc3c/t_thief.json; nothing here ships.

const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const DIR := "res://tests/fixtures/subclasses_sc3c"
const PATH := "user://tests/sc3c_run_save.json"
const SUB_POOL := "rogue_t_thief"
const STEAL := {"pools": ["wizard"], "slots": 1}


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
	assert_array(SubclassDatabase.load_all(DIR, _pools())).is_empty()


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


func _pools() -> Dictionary:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table[SUB_POOL] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Thief", "frame_color": "#d9b48a"}
	return table


func _ctx() -> Dictionary:
	return RunChoices.shipped_context(["rogue", "fire", "neutral", SUB_POOL])


func _state(seed_value: int, thief: bool) -> RunState:
	var state: RunState = RunState.new_run(seed_value, CharacterDatabase.starting_deck("rogue"), 3)
	state.character_id = "rogue"
	if thief:
		assert_str(SubclassStart.grant(state, "t_thief")).is_empty()
	return state


func _pool_of(card_id: String) -> String:
	return String(CardDatabase.get_card(card_id).get("pool", ""))


func _offer(state: RunState, room_type: String = "combat", ctx: Dictionary = {}) -> Array[String]:
	RunChoices.open_for_room(state, room_type, false, _ctx() if ctx.is_empty() else ctx)
	return state.offer.duplicate()


# --- money ---------------------------------------------------------------------------------------

func test_won_pay_applies_the_capped_money_mult_and_rounds() -> void:
	var mods := StatModifiers.new()
	assert_int(RunNodes.won_pay(17, mods)).is_equal(17)
	mods.add_modifier("money_mult", "a", StatModifiers.ADDITIVE, 0.25)
	assert_int(RunNodes.won_pay(10, mods)).is_equal(13)
	assert_int(RunNodes.won_pay(0, mods)).is_equal(0)
	mods.add_modifier("money_mult", "b", StatModifiers.ADDITIVE, 2.0)
	assert_int(RunNodes.won_pay(10, mods)).is_equal(15)


# --- validation and the snapshot ------------------------------------------------------------------

func test_steal_is_validated() -> void:
	var base: Dictionary = SubclassDatabase.get_subclass("t_thief").duplicate(true)
	assert_array(SubclassDatabase.validate(base, "t_thief", _pools())).is_empty()
	var bad: Dictionary = {
		"not in pools.json": {"pools": ["nope"], "slots": 1},
		"own parent": {"pools": ["rogue"], "slots": 1},
		"subclass pool": {"pools": [SUB_POOL], "slots": 1},
		"non-empty array": {"pools": [], "slots": 1},
		"whole number": {"pools": ["wizard"], "slots": 0},
		"at most": {"pools": ["wizard"], "slots": 9},
		"unknown key": {"pools": ["wizard"], "slots": 1, "extra": 1},
		"must be an object": "wizard",
	}
	for expected: String in bad:
		var data: Dictionary = base.duplicate(true)
		data["steal"] = bad[expected]
		assert_str("; ".join(SubclassDatabase.validate(data, "t_thief", _pools()))).contains(expected)


func test_the_steal_is_snapshotted_survives_json_and_an_entry_without_it_still_loads() -> void:
	var state: RunState = _state(5, true)
	SubclassDatabase.reset()  # the snapshot alone is what runs: a data change does not move a run already started
	var loaded: RunState = RunState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_dict(SubclassStart.steal_of(loaded)).is_equal({"pools": ["wizard"], "slots": 1})
	var old: Dictionary = state.to_dict()
	(old["subclass_passives"][0] as Dictionary).erase("steal")
	var older: RunState = RunState.from_dict(JSON.parse_string(JSON.stringify(old)))
	assert_int(older.subclass_passives.size()).is_equal(1)
	assert_dict(SubclassStart.steal_of(older)).is_empty()


# --- the offer ------------------------------------------------------------------------------------

func test_the_last_slot_is_stolen_and_the_other_slots_are_the_ones_without_the_steal() -> void:
	for seed_value: int in range(40):
		var plain: RunState = _state(seed_value, true)
		(plain.subclass_passives[0] as Dictionary).erase("steal")
		var without: Array[String] = _offer(plain)
		var with: Array[String] = _offer(_state(seed_value, true))
		assert_int(with.size()).is_equal(without.size())
		assert_array(with.slice(0, 2)).is_equal(without.slice(0, 2))
		assert_str(_pool_of(with[2])).is_equal("wizard")
		for card_id: String in without:
			assert_str(_pool_of(card_id)).is_not_equal("wizard")


func test_a_run_without_the_steal_offers_no_wizard_card_and_marks_nothing() -> void:
	var state: RunState = _state(3, false)
	var ctx: Dictionary = _ctx()
	_offer(state, "combat", ctx)
	for option: Dictionary in RunChoices.options(state, ctx):
		assert_bool(option.has("stolen")).is_false()


func test_nothing_eligible_keeps_the_normal_card_and_a_removed_card_is_not_stolen_again() -> void:
	var state: RunState = _state(7, true)
	var first: String = _offer(state)[2]
	state.removed_cards.append(first)
	assert_str(_offer(state)[2]).is_not_equal(first)
	for card: Dictionary in CardDatabase.all_cards():
		if String(card["pool"]) == "wizard":
			state.removed_cards.append(String(card["id"]))
	var offered: Array[String] = _offer(state)
	assert_int(offered.size()).is_equal(3)
	for card_id: String in offered:
		assert_str(_pool_of(card_id)).is_not_equal("wizard")


func test_requires_on_a_stolen_card_reads_the_runs_own_pools_and_a_short_offer_is_appended_to() -> void:
	var cards: Array = [
		{"id": "own", "pool": "rogue", "slot_type": "movement", "rarity": "common"},
		{"id": "needs_fire", "pool": "wizard", "slot_type": "movement", "rarity": "common", "requires": {"pools": ["rogue"], "status_sources": ["burn"]}},
	]
	var ctx: Dictionary = _ctx()
	var normal: Array[String] = ["own"]
	var out: Array[String] = RewardOffer.steal_into(normal, STEAL, 1, 0, [], cards, ["rogue", "fire"], ctx["pool_defs"], ctx["rewards"])
	assert_array(out).is_equal(["own", "needs_fire"])
	assert_array(RewardOffer.steal_into(normal, STEAL, 1, 0, [], cards, ["rogue"], ctx["pool_defs"], ctx["rewards"])).is_equal(["own"])
	assert_array(RewardOffer.steal_into(normal, STEAL, 1, 0, [], cards, ["rogue", "fire", "wizard"], ctx["pool_defs"], ctx["rewards"])).is_equal(["own"])


func test_the_mini_boss_the_pick_time_offer_and_the_merchant_never_steal() -> void:
	var ctx: Dictionary = _ctx()
	var no_row: Dictionary = _ctx()
	no_row["rewards"] = (no_row["rewards"] as Dictionary).duplicate()
	no_row["rewards"]["mini_boss_rarity"] = {}
	for seed_value: int in range(20):
		var state: RunState = _state(seed_value, true)
		var cards: Array[String] = _offer(state, "mini_boss", ctx)
		cards.append_array(_offer(state, "mini_boss", no_row))
		cards.append_array(SubclassPick.card_offer(state, "t_thief", ctx))
		cards.append_array(Merchant._draw_cards(state, 3, 0, ctx, {"card_stock": 4}, [] as Array[String]))
		for card_id: String in cards:
			assert_str(_pool_of(card_id)).is_not_equal("wizard")


func test_the_model_marks_the_stolen_card_and_a_resumed_offer_marks_itself() -> void:
	var state: RunState = _state(11, true)
	var ctx: Dictionary = _ctx()
	_offer(state, "combat", ctx)
	var loaded: RunState = RunState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_array(loaded.offer).is_equal(state.offer)
	for current: RunState in [state, loaded]:
		var options: Array[Dictionary] = RunChoices.options(current, ctx)
		assert_bool(options[0].has("stolen") or options[1].has("stolen")).is_false()
		assert_bool(bool(options[2]["stolen"])).is_true()
		assert_str(String(options[2]["source_pool"])).is_equal("wizard")


# --- a real run ------------------------------------------------------------------------------------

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


## A Rogue Thief (as `--subclass=t_thief`) who has just won a room of its map run.
func _won_first_room() -> Main:
	RunSession.map_override = 1
	RunSession.start_subclasses = ["t_thief"]
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.jump_to_room(1)
	var main: Main = await _spawn_run()
	var paid: Array[int] = []
	main.run_controller.gold_changed.connect(func(_total: int, delta: int) -> void: paid.append(delta))
	var gold_before: int = state.gold
	await _win_room(main)
	var rolled: int = RunNodes.roll_gold(state.current_act_seed(), int(main.run_controller.current_room()["node_id"]), main.run_controller.room_type(), RunConfig.gold(), float(RunConfig.act_scale(state.act)["gold"]))
	assert_int(rolled).is_greater(0)
	assert_array(paid).is_equal([roundi(rolled * 1.25)])
	assert_int(state.gold - gold_before).is_equal(roundi(rolled * 1.25))
	return main


func test_a_thief_is_paid_more_drafts_casts_saves_resumes_and_removes_a_wizard_card() -> void:
	var main: Main = await _won_first_room()
	var controller: RunController = main.run_controller
	var state: RunState = controller.state()
	assert_str(state.pending).is_equal(RunState.PENDING_REWARD)
	var stolen: String = state.offer[2]
	assert_str(_pool_of(stolen)).is_equal("wizard")
	assert_bool(bool(controller.current_choice()["options"][2]["stolen"])).is_true()
	assert_bool(bool(controller.choose("card:" + stolen)["ok"])).is_true()
	assert_array(state.deck).contains([stolen])

	# Every Wizard card fires from its slot in the Rogue's hands (this shows each casts, not that each does something useful).
	var slots: CardSlotController = main.player.card_slots
	var deck: Array[String] = state.deck.duplicate()
	for card: Dictionary in CardDatabase.all_cards():
		if String(card["pool"]) != "wizard":
			continue
		var id: String = String(card["id"])
		var slot_type: String = String(card["slot_type"])
		slots.set_deck([id] as Array[String])
		assert_bool(slots.reveal_first(id)).is_true()
		assert_bool(slots.try_use(slot_type)).override_failure_message(id + " did not cast").is_true()
		await _frames(2)
	assert_array(slots.set_deck(deck)).contains([stolen])

	# Saved and resumed: a fresh scene loaded from the file holds the card in its slot, casts it, and keeps the pay bonus.
	state.deck = deck
	assert_bool(RunSave.write(state)).is_true()
	main.queue_free()
	await _frames()
	RunSession.clear()
	RunSession.start_subclasses = []
	RunSession.map_override = 1
	assert_bool(RunSave.load_save()).override_failure_message(RunSave.last_problem).is_true()
	var resumed: Main = await _spawn_run()
	await _frames(5)
	var loaded: RunState = RunSession.current
	assert_array(loaded.deck).contains([stolen])
	assert_dict(SubclassStart.steal_of(loaded)).is_equal({"pools": ["wizard"], "slots": 1})
	var resumed_slots: CardSlotController = resumed.player.card_slots
	assert_array(resumed_slots.owned_card_ids()).contains([stolen])
	assert_bool(resumed_slots.reveal_first(stolen)).is_true()
	assert_bool(resumed_slots.try_use(String(CardDatabase.get_card(stolen)["slot_type"]))).is_true()
	assert_float(StatCaps.final("money_mult", resumed.player.stat_modifiers, 1.0)).is_equal_approx(1.25, 0.0001)

	# The merchant's removal list holds it too.
	var shop_ctx: Dictionary = _ctx()
	var merchant_state: RunState = RunState.from_dict(loaded.to_dict())
	merchant_state.pending = RunState.PENDING_MERCHANT_REMOVE
	merchant_state.merchant_visit = {"node": 1, "relics": [], "cards": [], "sold_relics": [], "sold_cards": [], "rerolls_used": 0}
	merchant_state.gold = 999
	assert_int(RunMerchant.options(merchant_state, shop_ctx).filter(func(o: Dictionary) -> bool: return o["card_id"] == stolen).size()).is_equal(1)

	# Removed at a rest (the list is the run's deck view), and never offered again.
	var ctx: Dictionary = _ctx()
	loaded.pending = RunState.PENDING_REST_REMOVE
	var listed: Array = RunChoices.options(loaded, ctx).filter(func(o: Dictionary) -> bool: return o["card_id"] == stolen)
	assert_int(listed.size()).is_equal(1)
	assert_str(String(listed[0]["label"])).is_equal(String(CardDatabase.get_card(stolen)["name"]))
	assert_str(String(listed[0]["detail"])).is_not_empty()
	assert_bool(bool(RunChoices.apply(loaded, "remove:" + stolen, ctx)["ok"])).is_true()
	assert_array(loaded.deck).not_contains([stolen])
	assert_array(loaded.removed_cards).contains([stolen])
