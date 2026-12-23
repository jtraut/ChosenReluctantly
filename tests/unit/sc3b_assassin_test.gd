class_name Sc3bAssassinTest
extends GdUnitTestSuite
## SC3b, the Assassin's shipped content (BUILD_DEPTH 15.7): the subclass file and passive, the two marks, the six cards, the relic, the generated card
## text, class gating, and the biggest hit a status detonation reaches (report figures, printed).

const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"
const POOL := "rogue_assassin"
const CARD_IDS: Array[String] = [
	"assassin_right_behind_you", "assassin_pointed_feedback", "assassin_lucky_guess",
	"assassin_overprepared", "assassin_group_critique", "assassin_effective_immediately",
]
const CRIT_MISS := 0.99


func before_test() -> void:
	BodyFlag.set_collide(false)
	CombatEvents.reset()
	RelicDatabase.load_all()


func after() -> void:
	LoadoutSession.reset()  # threed_qa: a suite that can end a run resets the session


func after_test() -> void:
	SubclassDatabase.reset()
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
	return main


func _target(main: Node, at: Vector3, hp: float = 1000.0) -> RelayTarget:
	var target := RelayTarget.new("enemy", hp)
	main.add_child(target)
	target.global_position = at
	return target


func _frames(count: int) -> void:
	for i in range(count):
		await get_tree().physics_frame


func _cast(main: Main, card_id: String) -> void:
	var context := EffectContext.new(main.player, main, "player")
	context.origin = "card:" + card_id
	for effect: Dictionary in CardDatabase.get_card(card_id)["effects"]:
		var params: Dictionary = (effect["params"] as Dictionary).duplicate(true)
		if effect.has("condition"):
			params[EffectCondition.PARAM_KEY] = effect["condition"]
		EffectTemplates.execute(String(effect["template"]), params, context)


func _mark(target: RelayTarget, id: String) -> void:
	target.status_manager.apply_status(id, StatusDatabase.get_status(id), 4.0, null, "card:t")


## HP a full cast removes from a fresh target 1.2 m ahead holding `marks`.
func _cast_damage(main: Main, card_id: String, marks: Array[String]) -> float:
	var target := _target(main, main.player.global_position + Vector3(0, 0, -1.2))
	for id: String in marks:
		_mark(target, id)
	await _frames(2)
	_cast(main, card_id)
	var removed: float = 1000.0 - target.health.current_health
	target.free()
	return removed


func _passive(main: Main) -> void:
	var state := RunState.new_run(1, [] as Array[String], 3, "rogue")
	assert_str(SubclassStart.grant(state, "assassin")).is_empty()
	var relic: Dictionary = SubclassStart.relic_of(state.subclass_passives[0])
	var manager := RelicManager.new()
	main.add_child(manager)
	manager.configure(main.player, main, RandomNumberGenerator.new(), CombatEvents, {String(relic["id"]): relic})
	manager.load_relics([String(relic["id"])] as Array[String])


## Puts the crit rng on a seed whose next roll lands in [low, high).
func _next_roll(rng: RandomNumberGenerator, low: float, high: float) -> void:
	for seed_value in range(4000):
		rng.seed = seed_value
		var roll: float = rng.randf()
		if roll >= low and roll < high:
			rng.seed = seed_value
			return
	fail("no seed found")


func test_the_data_matches_the_design() -> void:
	assert_array(SubclassDatabase.problems()).is_empty()
	assert_str(SubclassDatabase.pool_of("assassin")).is_equal(POOL)
	assert_str(SubclassDatabase.side_of("assassin")).is_equal("class")
	for row: Array in [["marked", 0.25], ["noted", 0.15]]:
		var status: Dictionary = StatusDatabase.get_status(row[0])
		assert_str(String(status["effect_type"])).is_equal("damage_taken_up")
		assert_float(float(status["bonus"])).is_equal(float(row[1]))
	var ids: Array[String] = []
	for card: Dictionary in CardDatabase.cards_for_pool(POOL):
		ids.append(String(card["id"]))
		assert_str(String(card["availability"])).is_equal("reward")
	assert_array(ids).contains_exactly_in_any_order(CARD_IDS)
	var rows: Array = []
	for id: String in CARD_IDS:
		var card: Dictionary = CardDatabase.get_card(id)
		rows.append([card["slot_type"], card["rarity"], float(card["cooldown_modifier"])])
	assert_array(rows).is_equal([
		["movement", "common", 1.0], ["attack_single", "common", 0.0], ["utility", "common", 0.0],
		["attack_single", "rare", 1.0], ["attack_aoe", "rare", 0.0], ["attack_single", "legendary", 1.0]])
	assert_array(CardDamageRule.check_shipped()).is_empty()
	var relic: Dictionary = RelicDatabase.get_relic("noted_thanks")
	assert_str(String(relic["pool"])).is_equal(POOL)
	assert_str(String(relic["rarity"])).is_equal("tier2")
	assert_array(relic["sources"]).is_equal(["elite", "relic_room", "merchant"])


func test_bonus_is_rejected_on_every_other_status_type() -> void:
	for id: String in ["burn", "regeneration", "leech", "stun", "charge"]:
		var entry: Dictionary = StatusDatabase.get_status(id).duplicate(true)
		assert_array(StatusDatabase.validate_entry(entry)).override_failure_message(id).is_empty()
		entry["bonus"] = 0.25
		assert_array(StatusDatabase.validate_entry(entry)).override_failure_message(id).is_not_empty()


func test_only_a_rogue_holding_the_assassin_reaches_its_cards_and_relic() -> void:
	var rogue := RunState.new_run(7, [] as Array[String], 3, "rogue")
	var wizard := RunState.new_run(7, [] as Array[String], 3, "wizard")
	rogue.act = 1
	wizard.act = 1
	assert_array(SubclassPick.options_for(rogue)).is_equal(["assassin", "thief"])  # SC3d: the Thief ships too
	assert_array(SubclassPick.options_for(wizard)).is_equal(["battlemage"])
	for class_id: String in ["rogue", "wizard"]:
		var base: Array = RunConfig.cards_in_pools(RunConfig.character_pools(class_id))
		for id: String in CARD_IDS:
			assert_bool(base.has(id)).override_failure_message(class_id + " " + id).is_false()
	var bare: Array[String] = RelicOffer.for_run("elite", 200, RandomNumberGenerator.new(), 1, rogue)
	assert_array(bare).not_contains(["noted_thanks"])
	assert_str(SubclassStart.grant(rogue, "assassin")).is_empty()
	assert_array(SubclassStart.held_pools(rogue)).is_equal([POOL])
	for source: String in ["elite", "relic_room", "merchant"]:
		assert_array(RelicOffer.for_run(source, 200, RandomNumberGenerator.new(), 1, rogue)).override_failure_message(source).contains(["noted_thanks"])
		assert_array(RelicOffer.for_run(source, 200, RandomNumberGenerator.new(), 1, wizard)).override_failure_message(source).not_contains(["noted_thanks"])
	assert_array(LoadoutCollection.starter_relics("rogue")).not_contains(["noted_thanks"])


func test_the_ambush_card_marks_and_the_relic_stacks_noted_on_top() -> void:
	var main := _spawn_main()
	main.player.global_position = Vector3.ZERO
	var enemy := _target(main, Vector3(0, 0, -2.0))
	var manager := RelicManager.new()
	main.add_child(manager)
	manager.configure(main.player, main, RandomNumberGenerator.new(), CombatEvents, {"noted_thanks": RelicDatabase.get_relic("noted_thanks")})
	manager.load_relics(["noted_thanks"] as Array[String])
	await _frames(2)
	_cast(main, "assassin_right_behind_you")
	await _frames(30)
	manager.flush()
	assert_bool(enemy.status_manager.has_status("marked")).is_true()
	assert_bool(enemy.status_manager.has_status("noted")).is_true()
	assert_float(enemy.status_manager.damage_taken_bonus()).is_equal_approx(0.4, 0.0001)
	assert_float(enemy.health.current_health).is_equal(1000.0)  # no damage


func test_if_marked_reads_marked_and_not_noted() -> void:
	var main := _spawn_main()
	main.player.global_position = Vector3.ZERO
	# card -> [unmarked, noted only, marked]
	var expected: Dictionary = {
		"assassin_pointed_feedback": [9.0, 9.0 * 1.15, 13.0 * 1.25],
		"assassin_overprepared": [20.0, 23.0, 25.0],
		"assassin_group_critique": [14.0, 14.0 * 1.15, 20.0 * 1.25],
		"assassin_effective_immediately": [22.0, 22.0 * 1.15, 36.0 * 1.25],
	}
	for card_id: String in expected:
		var want: Array = expected[card_id]
		var cases: Array = [[] as Array[String], ["noted"] as Array[String], ["marked"] as Array[String]]
		for i: int in range(3):
			var got: float = await _cast_damage(main, card_id, cases[i])
			assert_float(got).override_failure_message("%s case %d: %f" % [card_id, i, got]).is_equal_approx(float(want[i]), 0.001)


func test_lucky_guess_raises_the_passive_crit_chance_and_refreshes() -> void:
	var main := _spawn_main()
	_passive(main)
	assert_float(StatCaps.final("crit_chance", main.player.stat_modifiers, 0.0)).is_equal_approx(0.15, 0.0001)
	assert_float(StatCaps.final("crit_mult", main.player.stat_modifiers, 1.5)).is_equal_approx(2.0, 0.0001)
	_cast(main, "assassin_lucky_guess")
	_cast(main, "assassin_lucky_guess")
	assert_float(StatCaps.final("crit_chance", main.player.stat_modifiers, 0.0)).is_equal_approx(0.30, 0.0001)


func test_the_generated_card_text() -> void:
	var expected: Dictionary = {
		"assassin_right_behind_you": "Dash 4 m, enemies you pass through get Marked (+25% damage from your direct hits) for 4 s. Cooldown 4 s",
		"assassin_pointed_feedback": "9 physical damage (cone). Cooldown 1 s\nIf the target is Marked: 4 physical damage (cone)",
		"assassin_lucky_guess": "+15% card crit chance for 6 s. Cooldown 4 s",
		"assassin_overprepared": "20 physical damage (cone). Cooldown 2 s",
		"assassin_group_critique": "14 physical damage (area), up to 2.5 m. Cooldown 2.5 s\nIf the target is Marked: 6 physical damage (area), up to 2.5 m",
		"assassin_effective_immediately": "22 physical damage (cone). Cooldown 2 s\nIf the target is Marked: 14 physical damage (cone)",
	}
	var ctx: Dictionary = RunChoices.shipped_context([POOL] as Array[String])
	var shipped: Dictionary = ((ctx["ui"] as Dictionary)["effect"] as Dictionary).duplicate()
	shipped["slot_names"] = ctx["slot_names"]
	shipped["statuses"] = ctx["statuses"]
	for card_id: String in expected:
		var card: Dictionary = CardDatabase.get_card(card_id)
		var base: float = float((ctx["slot_base"] as Dictionary)[card["slot_type"]])
		var line: String = CardSummary.effect_line(card, base, shipped)
		print("SC3b text | %s | %s" % [card["name"], line.replace("\n", " / ")])
		assert_str(line).override_failure_message(card_id + ": " + line).is_equal(expected[card_id])
		# the built-in defaults word it the same way
		assert_str(CardSummary.effect_line(card, base, {"statuses": ctx["statuses"]})).is_equal(expected[card_id])


## Seeds the crit rng so the next `count` rolls all crit. The chance is capped at 69%, so a big modifier alone does not force one.
func _force_crits(main: Main, count: int) -> void:
	var cap: float = float(StatCaps.entry("crit_chance")["cap"])
	var rng: RandomNumberGenerator = main.player.crit_rng
	for seed_value in range(4000):
		rng.seed = seed_value
		var all_crit: bool = true
		for i: int in range(count):
			all_crit = all_crit and rng.randf() < 0.15  # the passive's own chance, under the cap
		if all_crit:
			rng.seed = seed_value
			assert_float(cap).is_greater(0.15)
			return
	fail("no seed found")


## DECISIONS 2026-12-23: a detonation never gets the mark's bonus (card or relic origin), can still crit (cards only: relic damage never
## crits), and the card's own hit still gets the mark. 5 Bleed stacks at x1.5 tick rate, Exsanguinate's 21 area hit plus the burst.
func test_a_detonation_ignores_the_mark_and_can_still_crit() -> void:
	var main := _spawn_main()
	main.player.global_position = Vector3.ZERO
	main.player.stat_modifiers.add_modifier("status_max_stacks.bleed", "sc3b", StatModifiers.ADDITIVE, 4.0)
	main.player.stat_modifiers.add_modifier("status_tick_rate.bleed", "sc3b", StatModifiers.MULTIPLICATIVE, 0.5)
	var multiplier: float = 0.0
	for effect: Dictionary in CardDatabase.get_card("rogue_exsanguinate")["effects"]:
		if effect["template"] == "detonate_status":
			multiplier = float(effect["params"]["multiplier"])
	# [marked and noted, forced crit, card area hit, card burst, relic burst]
	for row: Array in [[false, false, 21.0, 180.0, 180.0], [true, false, 29.4, 180.0, 180.0], [false, true, 42.0, 360.0, 180.0], [true, true, 58.8, 360.0, 180.0]]:
		if bool(row[1]) and not main.player.stat_modifiers.has_modifier("crit_mult"):
			_passive(main)  # the plain rows run with no crit chance at all
		for origin: String in ["card", "relic"]:
			var label: String = "%s %s" % [origin, str(row)]
			var target := _target(main, Vector3(0, 0, -1.2), 100000.0)
			if bool(row[0]):
				_mark(target, "marked")
				_mark(target, "noted")
			for i: int in range(5):
				target.status_manager.apply_status("bleed", StatusDatabase.get_status("bleed"), 4.0, main.player, "card:x")
			var hits: Array[float] = []
			var kinds: Array[StringName] = []
			var on_hit := func(amount: float, _type: String, _knockback: Vector3) -> void:
				hits.append(amount)
				kinds.append(target.health.last_kind)
			target.health.damaged.connect(on_hit)
			await _frames(2)
			if bool(row[1]):
				_force_crits(main, 2)
			if origin == "card":
				_cast(main, "rogue_exsanguinate")
				assert_int(hits.size()).override_failure_message(label + str(hits)).is_equal(2)
				assert_float(hits.min()).override_failure_message(label + str(hits)).is_equal_approx(float(row[2]), 0.001)
				assert_float(hits.max()).override_failure_message(label + str(hits)).is_equal_approx(float(row[3]), 0.001)
			else:
				target.status_manager.detonate_status("bleed", multiplier, main.player, "relic:closing_argument")
				assert_int(hits.size()).override_failure_message(label + str(hits)).is_equal(1)
				assert_float(hits[0]).override_failure_message(label + str(hits)).is_equal_approx(float(row[4]), 0.001)
			assert_array(kinds).not_contains([Health.KIND_DOT, Health.KIND_ECHO])
			target.free()


## Figures for the hand-back (DECISIONS 2026-12-21, "a status detonation may crit"). No armor on the target.
func test_report_the_biggest_hits() -> void:
	var main := _spawn_main()
	main.player.global_position = Vector3.ZERO
	_passive(main)
	var hard_cap: int = 10
	# [label, bleed stacks, bleed seconds, tick rate]
	var setups: Array = [["1 stack, 4 s", 1, 4.0, 1.0], ["5 stacks, 4 s, x1.5 tick rate (Bad Influence)", 5, 4.0, 1.5], ["10 stacks, 4 s", hard_cap, 4.0, 1.0], ["10 stacks, 4 s, x1.5 tick rate", hard_cap, 4.0, 1.5]]
	for setup: Array in setups:
		for card_id: String in ["rogue_exsanguinate", "rogue_open_a_vein"]:
			main.player.stat_modifiers.add_modifier("status_max_stacks.bleed", "sc3b", StatModifiers.ADDITIVE, float(int(setup[1]) - 1))
			main.player.stat_modifiers.add_modifier("status_tick_rate.bleed", "sc3b", StatModifiers.MULTIPLICATIVE, float(setup[3]) - 1.0)
			var target := _target(main, Vector3(0, 0, -1.2), 100000.0)
			_mark(target, "marked")
			_mark(target, "noted")
			for i: int in range(int(setup[1])):
				target.status_manager.apply_status("bleed", StatusDatabase.get_status("bleed"), float(setup[2]), main.player, "card:x")
			assert_int(target.status_manager.stacks_of("bleed")).is_equal(int(setup[1]))
			var hits: Array[float] = []
			var on_hit := func(amount: float, _type: String, _knockback: Vector3) -> void: hits.append(amount)
			target.health.damaged.connect(on_hit)
			await _frames(2)
			_force_crits(main, 2)  # both instances crit: the reachable maximum, not the average
			_cast(main, card_id)
			print("SC3b hit | %s | bleed %s | hits %s | total %.1f" % [card_id, setup[0], str(hits), 100000.0 - target.health.current_health])
			assert_array(hits).is_not_empty()
			target.free()
			main.player.stat_modifiers.remove_modifier("status_max_stacks.bleed", "sc3b")
			main.player.stat_modifiers.remove_modifier("status_tick_rate.bleed", "sc3b")
	for card_id: String in ["assassin_overprepared", "assassin_effective_immediately"]:
		var target := _target(main, Vector3(0, 0, -1.2), 100000.0)
		_mark(target, "marked")
		_mark(target, "noted")
		var hits: Array[float] = []
		var on_hit := func(amount: float, _type: String, _knockback: Vector3) -> void: hits.append(amount)
		target.health.damaged.connect(on_hit)
		await _frames(2)
		_force_crits(main, 2)
		_cast(main, card_id)
		var total: float = 100000.0 - target.health.current_health
		target.free()
		print("SC3b hit | %s | marked+noted, all crit | hits %s | total %.1f" % [card_id, str(hits), total])
