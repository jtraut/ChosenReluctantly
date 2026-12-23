class_name Sc3dThiefTest
extends GdUnitTestSuite
## SC3d, the Thief's shipped content (BUILD_DEPTH 15.8): the subclass file, the six cards and their generated text, the two-option Rogue pick, the cards' real effects
## through the card slots, the map hover's pay range, the pick-time offer's subclass_id and the wave sim's forced pick.

const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"
const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const POOL := "rogue_thief"
const CARD_IDS: Array[String] = [
	"thief_petty_cash", "thief_sticky_fingers", "thief_leaving_with_your_stapler",
	"thief_expense_fraud", "thief_inventory_shrinkage", "thief_hostile_acquisition",
]
const RULE_TEXT := "Fights pay 25% more. Utility slot (F) cooldown -15%. One card in each room reward is stolen from another class."


func before_test() -> void:
	BodyFlag.set_collide(false)
	CombatEvents.reset()
	RelicDatabase.load_all()


func after() -> void:
	LoadoutSession.reset()


func after_test() -> void:
	SubclassDatabase.reset()
	RunSession.clear()
	BodyFlag.reset()
	CombatEvents.reset()
	Juice.reset()
	GamePause.reset()
	Engine.time_scale = 1.0


func _spawn_main() -> Main:
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.camera = null
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	main.player.health.damage_immune = true
	main.player.global_position = Vector3.ZERO
	return main


func _target(main: Node, at: Vector3, hp: float = 1000.0) -> RelayTarget:
	var target := RelayTarget.new("enemy", hp)
	main.add_child(target)
	target.global_position = at
	return target


func _frames(count: int = 3) -> void:
	for i in range(count):
		await get_tree().physics_frame


## Casts `card_id` from its slot, ready or not before. The slot controller records the cast, so conditions see it.
func _use(main: Main, card_id: String) -> void:
	var slots: CardSlotController = main.player.card_slots
	var slot_type: String = String(CardDatabase.get_card(card_id)["slot_type"])
	assert_bool(slots.reveal_first(card_id)).is_true()
	assert_bool(slots.try_use(slot_type)).override_failure_message(card_id + " did not cast").is_true()


func _deck(main: Main, ids: Array[String]) -> void:
	main.player.card_slots.set_deck(ids)


func _hurt(main: Main, card_id: String) -> float:
	var target := _target(main, Vector3(0, 0, -1.2))
	await _frames(2)
	_use(main, card_id)
	await _frames(2)
	var removed: float = 1000.0 - target.health.current_health
	target.free()
	return removed


func test_the_data_matches_the_design() -> void:
	assert_array(SubclassDatabase.problems()).is_empty()
	var thief: Dictionary = SubclassDatabase.get_subclass("thief")
	assert_str(String(thief["pool"])).is_equal(POOL)
	assert_dict(thief["steal"]).is_equal({"pools": ["wizard"], "slots": 1.0})
	assert_str(String((thief["passive"] as Dictionary)["rule_text"])).is_equal(RULE_TEXT)
	# [slot, rarity, cooldown modifier]
	var rows: Dictionary = {
		"thief_petty_cash": ["attack_single", "common", 0.0], "thief_sticky_fingers": ["utility", "common", 0.0],
		"thief_leaving_with_your_stapler": ["movement", "common", 0.0], "thief_expense_fraud": ["attack_single", "rare", 0.2],
		"thief_inventory_shrinkage": ["attack_aoe", "rare", 0.0], "thief_hostile_acquisition": ["utility", "legendary", 2.0],
	}
	var pool_ids: Array[String] = []
	for card: Dictionary in CardDatabase.cards_for_pool(POOL):
		pool_ids.append(String(card["id"]))
	assert_array(pool_ids).contains_exactly_in_any_order(CARD_IDS)
	for id: String in rows:
		var card: Dictionary = CardDatabase.get_card(id)
		assert_str(String(card["slot_type"])).override_failure_message(id).is_equal(rows[id][0])
		assert_str(CardSchema.rarity_of(card)).override_failure_message(id).is_equal(rows[id][1])
		assert_float(float(card["cooldown_modifier"])).override_failure_message(id).is_equal_approx(float(rows[id][2]), 0.0001)
	assert_array(CardDamageRule.check_shipped()).is_empty()


func test_the_generated_text() -> void:
	var expected: Dictionary = {
		"thief_petty_cash": "7 physical damage (cone), Take 0.5 s off your Utility cooldown. Cooldown 1 s",
		"thief_sticky_fingers": "Move speed +15% for 5 s, Attack: AoE cooldown -0.8 s for 5 s. Cooldown 4 s",
		"thief_leaving_with_your_stapler": "Dash 4.5 m through enemies, Take 1 s off your Utility cooldown. Cooldown 3 s",
		"thief_expense_fraud": "9 physical damage (cone). Cooldown 1.2 s\nIf you used your Utility slot in the last 2 s: 9 physical damage (cone)",
		"thief_inventory_shrinkage": "13 physical damage (area), up to 2.5 m. Cooldown 2.5 s\nIf you used your Utility slot in the last 2 s: 7 physical damage (area), up to 2.5 m",
		"thief_hostile_acquisition": "Damage +25% for 5 s, Your Attack: Single cooldown is ready again, Your Attack: AoE cooldown is ready again. Cooldown 6 s",
	}
	var ctx: Dictionary = RunChoices.shipped_context([POOL] as Array[String])
	for id: String in expected:
		var line: String = String(RunChoices.card_option("card:" + id, "card", id, ctx)["detail"])
		print("SC3d text | %s | %s" % [CardDatabase.get_card(id)["name"], line.replace("\n", " / ")])
		assert_str(line).override_failure_message(id + ": " + line).is_equal(expected[id])


func test_the_rogue_pick_has_two_options_and_no_skip_then_nothing_after_act_two() -> void:
	var rogue := RunState.new_run(7, [] as Array[String], 3, "rogue")
	rogue.act = 1
	var ids: Array[String] = SubclassPick.options_for(rogue)
	assert_array(ids).is_equal(["assassin", "thief"])
	rogue.offer = ids
	rogue.pending = RunState.PENDING_SUBCLASS
	assert_bool(SubclassPick.skip_allowed(rogue)).is_false()
	var ctx: Dictionary = RunChoices.shipped_context(["rogue"] as Array[String])
	assert_int(SubclassPick.options(rogue, ctx).size()).is_equal(2)
	assert_bool(bool(SubclassPick.apply(rogue, SubclassPick.SKIP_ID, ctx)["ok"])).is_false()
	assert_str(rogue.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_bool(bool(SubclassPick.apply(rogue, "subclass:thief", ctx)["ok"])).is_true()
	assert_str(rogue.offer_rarity).is_equal(RunState.OFFER_SUBCLASS)
	for card_id: String in rogue.offer:
		assert_str(String(CardDatabase.get_card(card_id)["pool"])).is_equal(POOL)
	rogue.act = 2
	assert_array(SubclassPick.options_for(rogue)).is_empty()  # the class side is held and no Fire subclass ships
	var wizard := RunState.new_run(7, [] as Array[String], 3, "wizard")
	wizard.act = 2
	wizard.offer = SubclassPick.options_for(wizard)
	wizard.pending = RunState.PENDING_SUBCLASS
	assert_array(wizard.offer).is_equal(["battlemage"])
	assert_bool(SubclassPick.skip_allowed(wizard)).is_true()


func test_the_pick_time_offer_names_the_held_pick_even_when_two_subclasses_share_a_pool() -> void:
	var state := RunState.new_run(7, [] as Array[String], 3, "rogue")
	state.act = 1
	assert_str(SubclassStart.grant(state, "thief")).is_empty()
	state.subclass_passives[0]["subclass"] = "zz_second_on_this_pool"  # a pool lookup would still say "thief"
	state.offer = ["thief_petty_cash"] as Array[String]
	state.offer_rarity = RunState.OFFER_SUBCLASS
	state.pending = RunState.PENDING_REWARD
	var ctx: Dictionary = RunChoices.shipped_context([POOL] as Array[String])
	assert_str(String(RunChoices.options(state, ctx)[0]["subclass_id"])).is_equal("zz_second_on_this_pool")


func test_the_passive_modifiers_on_a_live_player() -> void:
	var main := _spawn_main()
	var mods: StatModifiers = main.player.stat_modifiers
	var state := RunState.new_run(1, [] as Array[String], 3, "rogue")
	assert_str(SubclassStart.grant(state, "thief")).is_empty()
	var relic: Dictionary = SubclassStart.relic_of(state.subclass_passives[0])
	var manager := RelicManager.new()
	main.add_child(manager)
	manager.configure(main.player, main, RandomNumberGenerator.new(), CombatEvents, {String(relic["id"]): relic})
	manager.load_relics([String(relic["id"])] as Array[String])
	assert_float(StatCaps.final("money_mult", mods, 1.0)).is_equal_approx(1.25, 0.0001)
	assert_float(mods.apply("slot_cooldown.utility", 4.0)).is_equal_approx(3.4, 0.0001)


func test_sticky_fingers_and_hostile_acquisition_are_percentages() -> void:
	var main := _spawn_main()
	var mods: StatModifiers = main.player.stat_modifiers
	_deck(main, ["thief_sticky_fingers", "thief_hostile_acquisition", "rogue_quick_slash"] as Array[String])
	_use(main, "thief_sticky_fingers")
	assert_float(mods.apply("move_speed", 10.0)).is_equal_approx(11.5, 0.0001)
	assert_float(mods.apply("slot_cooldown.attack_aoe", 2.5)).is_equal_approx(1.7, 0.0001)
	var plain: float = await _hurt(main, "rogue_quick_slash")
	assert_float(plain).is_greater(0.0)
	main.player.card_slots.advance(60.0)
	_use(main, "thief_hostile_acquisition")
	assert_float(mods.apply("damage_mult", 100.0)).is_equal_approx(125.0, 0.0001)
	assert_float(await _hurt(main, "rogue_quick_slash")).is_equal_approx(plain * 1.25, 0.001)


func test_hostile_acquisition_readies_both_attack_slots() -> void:
	var main := _spawn_main()
	_deck(main, ["thief_hostile_acquisition", "rogue_quick_slash", "thief_inventory_shrinkage"] as Array[String])
	_use(main, "rogue_quick_slash")
	_use(main, "thief_inventory_shrinkage")
	var slots: CardSlotController = main.player.card_slots
	assert_bool(slots.get_slot("attack_single").is_ready()).is_false()
	assert_bool(slots.get_slot("attack_aoe").is_ready()).is_false()
	_use(main, "thief_hostile_acquisition")
	assert_bool(slots.get_slot("attack_single").is_ready()).is_true()
	assert_bool(slots.get_slot("attack_aoe").is_ready()).is_true()


## The utility slot's cooldown is 4 s: Petty Cash takes 0.5 s off it and the Stapler 1 s.
func test_petty_cash_and_the_stapler_take_time_off_the_utility_slot() -> void:
	var main := _spawn_main()
	_deck(main, ["thief_sticky_fingers", "thief_petty_cash", "thief_leaving_with_your_stapler"] as Array[String])
	var slots: CardSlotController = main.player.card_slots
	_use(main, "thief_sticky_fingers")
	var before: float = slots.get_slot("utility").cooldown_remaining
	_use(main, "thief_petty_cash")
	assert_float(before - slots.get_slot("utility").cooldown_remaining).is_equal_approx(0.5, 0.0001)
	_use(main, "thief_leaving_with_your_stapler")
	assert_float(before - slots.get_slot("utility").cooldown_remaining).is_equal_approx(1.5, 0.0001)


func test_the_payoffs_need_a_utility_cast_within_two_seconds() -> void:
	for row: Array in [["thief_expense_fraud", 9.0, 18.0], ["thief_inventory_shrinkage", 13.0, 20.0]]:
		var main := _spawn_main()
		_deck(main, ["thief_sticky_fingers", String(row[0])] as Array[String])
		var cold: float = await _hurt(main, String(row[0]))
		main.player.card_slots.advance(60.0)
		_use(main, "thief_sticky_fingers")
		var primed: float = await _hurt(main, String(row[0]))
		assert_float(primed / cold).override_failure_message("%s %s -> %s" % [row[0], cold, primed]).is_equal_approx(float(row[2]) / float(row[1]), 0.001)
		main.free()


func test_the_map_hover_shows_what_a_thief_is_paid() -> void:
	RunSession.map_override = 1
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	var ctx: Dictionary = RunChoices.shipped_context(["rogue"] as Array[String])
	var mods := StatModifiers.new()
	mods.add_modifier("money_mult", "t", StatModifiers.ADDITIVE, 0.25)
	var seen: Dictionary = {}
	for entry: Variant in (state.map["nodes"] as Array):
		var node_id: int = int((entry as Dictionary)["id"])
		var plain: Dictionary = RunNodes.node_info(state, node_id, ctx)
		var with_thief: Dictionary = ctx.duplicate()
		with_thief["stat_modifiers"] = mods
		var shown: Dictionary = RunNodes.node_info(state, node_id, with_thief)
		assert_int(int(shown["gold_low"])).is_equal(RunNodes.won_pay(int(plain["gold_low"]), mods))
		assert_int(int(shown["gold_high"])).is_equal(RunNodes.won_pay(int(plain["gold_high"]), mods))
		seen[String(plain["type"])] = String(shown["hover"])
	assert_str(String(seen["combat"])).contains("30-45")
	assert_str(String(seen["elite"])).contains("75-100")


## A live `--subclass=thief` run: the controller hands the map the player's modifiers.
func test_a_live_thief_run_shows_the_raised_range() -> void:
	RunSession.map_override = 1
	RunSession.start_subclasses = ["thief"]
	RunSession.begin_new_run(31, "rogue")
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await _frames()
	var highs: Array[int] = []
	for info: Dictionary in main.run_controller.node_infos():
		if String(info["type"]) == "combat":
			highs.append(int(info["gold_high"]))
	assert_array(highs).contains([45])
	RunSession.start_subclasses = []


## The pick and the next act's map happen in the same scene, so the passive has to be live before that map is read.
func test_the_first_act_two_map_after_picking_the_thief_shows_the_raised_range() -> void:
	RunSession.map_override = 1
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.jump_to_room(9)
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await _frames()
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
	var controller: RunController = main.run_controller
	controller.pick_relic(state.offer[0])
	controller.choose("skip")
	assert_bool(bool(controller.choose("subclass:thief")["ok"])).is_true()
	controller.choose("skip")
	assert_int(state.act).is_equal(2)
	assert_str(state.pending).is_equal(RunState.PENDING_NODE)
	assert_float(StatCaps.final("money_mult", main.player.stat_modifiers, 1.0)).is_equal_approx(1.25, 0.0001)
	var highs: Array[int] = []
	for info: Dictionary in controller.node_infos():
		if String(info["type"]) == "combat":
			highs.append(int(info["gold_high"]))
	assert_array(highs).contains([45])
	for option: Dictionary in (controller.current_choice()["nodes"] as Array):
		if String(option["type"]) == "combat":
			assert_str(String(option["hover"])).contains("30-45")


func test_the_sim_can_force_a_pick_and_refuses_a_wrong_one() -> void:
	var picks: Array[Dictionary] = [{"id": "subclass:assassin"}, {"id": "subclass:thief"}]
	assert_str(SubclassTally.forced_choice(picks, "thief", "subclass:assassin")).is_equal("subclass:thief")
	assert_str(SubclassTally.forced_choice(picks, "", "subclass:assassin")).is_equal("subclass:assassin")
	assert_str(SubclassTally.forced_choice(picks, "battlemage", "subclass:thief")).is_equal("subclass:thief")
	assert_str(SubclassTally.forced_problem("thief", "rogue")).is_empty()
	assert_str(SubclassTally.forced_problem("thief", "wizard")).contains("not to the wizard")
	assert_str(SubclassTally.forced_problem("nobody", "rogue")).contains("unknown subclass")


## Figures for the hand-back: what damage_mult +25% does to the largest hits a Thief can reach (no armour on the target, no crit).
func test_report_hostile_acquisition_on_big_hits() -> void:
	var main := _spawn_main()
	var source: Player = main.player
	source.stat_modifiers.add_modifier("status_max_stacks.bleed", "sc3d", StatModifiers.ADDITIVE, 4.0)
	var multiplier: float = 0.0
	for effect: Dictionary in CardDatabase.get_card("rogue_exsanguinate")["effects"]:
		if effect["template"] == "detonate_status":
			multiplier = float(effect["params"]["multiplier"])
	var totals: Array[float] = []
	for boosted: bool in [false, true]:
		if boosted:
			source.stat_modifiers.add_modifier("damage_mult", "sc3d", StatModifiers.MULTIPLICATIVE, 0.25)
		var target := _target(main, Vector3(0, 0, -1.2), 100000.0)
		for i: int in range(5):
			target.status_manager.apply_status("bleed", StatusDatabase.get_status("bleed"), 4.0, source, "card:x")
		var hits: Array[float] = []
		var on_hit := func(amount: float, _type: String, _knockback: Vector3) -> void: hits.append(amount)
		target.health.damaged.connect(on_hit)
		await _frames(2)
		target.status_manager.detonate_status("bleed", multiplier, source, "card:rogue_exsanguinate")
		totals.append(hits[0])
		print("SC3d hit | 5-stack Exsanguinate detonation | damage_mult %s | %s" % [boosted, str(hits)])
		target.free()
	assert_float(totals[1]).is_equal_approx(totals[0] * 1.25, 0.001)
