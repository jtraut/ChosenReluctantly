class_name Sc2c1QaTest
extends GdUnitTestSuite
## SC2c1 qa: gaps found in review. Hazard pay beside Hands-On in the real two-manager run setup (SC2b1's B1 scenario with shipped data),
## the behaviour of cooldown_group (and of ungrouped triggers), save/resume with Battlemage and Hands-On held, and the card text.

const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"


class Body extends Node3D:
	var stat_modifiers: StatModifiers = StatModifiers.new()

	func set_attack_overrides(_source: int, _overrides: Dictionary) -> void:
		pass


var _positions: Array[Vector3] = []


func before_test() -> void:
	CombatEvents.reset()
	BodyFlag.set_collide(false)
	_positions = []
	EnemyProximity.positions_override = func() -> Array[Vector3]: return _positions
	SubclassDatabase.reset()


func after_test() -> void:
	EnemyProximity.positions_override = Callable()
	CombatEvents.reset()
	BodyFlag.reset()
	SubclassDatabase.reset()
	RelicDatabase.load_all()
	Juice.reset()


func _main(character: String) -> Main:
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(main.get_node("Player") as Player).character_id = character
	add_child(main)
	auto_free(main)
	main.player.camera = null
	return main


func _manager(main: Main, catalog: Dictionary = {}) -> RelicManager:
	var manager := RelicManager.new()
	main.add_child(manager)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	if catalog.is_empty():
		manager.configure(main.player, main, rng, CombatEvents)
	else:
		manager.configure(main.player, main, rng, CombatEvents, catalog)
	return manager


## What RunController does at run start / resume: the relic manager loads the relics, then the passive manager loads the subclass snapshot.
func _run_setup(main: Main, state: RunState) -> Array:
	var relics: RelicManager = _manager(main)
	relics.load_relics(state.relics)
	var catalog: Dictionary = {}
	var ids: Array[String] = []
	for entry: Dictionary in state.subclass_passives:
		catalog[String(entry["id"])] = SubclassStart.relic_of(entry)
		ids.append(String(entry["id"]))
	var passives: RelicManager = _manager(main, catalog)
	passives.load_relics(ids)
	return [relics, passives]


func _battlemage_state() -> RunState:
	var state: RunState = RunState.new_run(5, ["a"] as Array[String], 3, "wizard")
	assert_str(SubclassStart.grant(state, "battlemage")).is_empty()
	state.relics = ["hands_on_approach"] as Array[String]
	return state


func _assert_hands_on(main: Main) -> void:
	var light: Dictionary = main.player.attacks.get_def(&"light")
	var heavy: Dictionary = main.player.attacks.get_def(&"heavy")
	assert_str(String(light["shape"])).override_failure_message("Hands-On light override lost").is_equal("arc")
	assert_float(float(light["range"])).is_equal(2.0)
	assert_str(String(heavy["shape"])).override_failure_message("Hands-On heavy override lost").is_equal("targeted_aoe")
	assert_float(float(heavy["radius"])).is_equal(2.5)


# ---- Hazard pay + Hands-On, shipped data, two managers ----

func test_hazard_pay_works_and_hands_on_survives_in_the_two_manager_setup() -> void:
	var main: Main = _main("wizard")
	var made: Array = _run_setup(main, _battlemage_state())
	var passives: RelicManager = made[1]
	_assert_hands_on(main)
	assert_float(main.player.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)
	_positions = [Vector3(1, 0, 0), Vector3(0, 0, 2.9)]
	passives.tick_proximity()
	assert_float(main.player.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal_approx(0.85, 0.0001)
	_assert_hands_on(main)  # the passive manager's update did not reset the relic manager's override
	_positions = [Vector3(1, 0, 0)]
	passives.tick_proximity()
	assert_float(main.player.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)
	_assert_hands_on(main)


func test_the_override_survives_hands_on_being_added_after_the_passive_manager() -> void:
	# A mid-run relic add (chest, event) goes to the relic manager after the passive manager exists.
	var main: Main = _main("wizard")
	var state: RunState = _battlemage_state()
	state.relics = [] as Array[String]
	var made: Array = _run_setup(main, state)
	var relics: RelicManager = made[0]
	var passives: RelicManager = made[1]
	assert_bool(relics.add_relic("hands_on_approach")).is_true()
	_positions = [Vector3(1, 0, 0), Vector3(0, 0, 2.0)]
	passives.tick_proximity()
	_assert_hands_on(main)
	assert_float(main.player.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal_approx(0.85, 0.0001)


# ---- save / resume ----

func test_save_and_resume_with_battlemage_and_hands_on_held() -> void:
	var state: RunState = _battlemage_state()
	var back: RunState = RunState.from_json(JSON.parse_string(JSON.stringify(state.to_json())))  # through real JSON text, as a file does
	assert_dict(back.subclasses).is_equal({"class": "battlemage"})
	assert_array(back.relics).is_equal(["hands_on_approach"])
	assert_int(back.subclass_passives.size()).is_equal(1)
	assert_array(SubclassStart.held_pools(back)).is_equal(["wizard_battlemage"])
	var main: Main = _main("wizard")
	var made: Array = _run_setup(main, back)
	var passives: RelicManager = made[1]
	_assert_hands_on(main)
	assert_float(main.player.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)  # not an unconditional -15% after resume
	_positions = [Vector3(1, 0, 0), Vector3(2, 0, 0)]
	passives.tick_proximity()
	assert_float(main.player.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal_approx(0.85, 0.0001)
	_assert_hands_on(main)


# ---- cooldown_group behaviour ----

func _nova(event: String, group: String, condition: Dictionary = {}) -> Dictionary:
	var spec: Dictionary = {"event": event, "filter": {}, "at": "player", "internal_cooldown": 0.5, "effects": [{"template": "aoe", "params": {"damage": 1, "damage_type": "neutral", "radius": 1.0}}]}
	if not group.is_empty():
		spec["cooldown_group"] = group
	if not condition.is_empty():
		spec["condition"] = condition
	return spec


func _rig(specs_by_source: Dictionary) -> Array:
	var body := Body.new()
	add_child(body)
	auto_free(body)
	var manager := RelicManager.new()
	add_child(manager)
	auto_free(manager)
	manager.configure(body, self, RandomNumberGenerator.new(), CombatEvents, {"": {}})
	var fired: Array[String] = []
	manager.effect_runner = func(trigger: Dictionary, _event: Dictionary) -> void: fired.append(String(trigger["relic_id"]) + ":" + String(trigger["event"]))
	for source: String in specs_by_source.keys():
		manager.add_buff_triggers(source, specs_by_source[source], 10.0)
	return [manager, fired]


func _dash() -> Dictionary:
	return {"event": "dash_ended", "card_id": "x", "position": Vector3.ZERO, "path_start": Vector3(-4, 0, 0), "origin": ""}


func _hit() -> Dictionary:
	return {"event": "player_damaged", "amount": 3.0, "origin": "enemy", "melee": true, "attacker": null}


func test_ungrouped_triggers_each_keep_their_own_cooldown() -> void:
	var made: Array = _rig({"card:u": [_nova("dash_ended", ""), _nova("player_damaged", "")]})
	var manager: RelicManager = made[0]
	var fired: Array[String] = made[1]
	manager.handle_event(_dash())
	manager.flush()
	manager.handle_event(_hit())
	manager.flush()
	assert_array(fired).is_equal(["card:u:dash_ended", "card:u:player_damaged"])  # both inside 0.5 s: no sharing without a group
	manager.handle_event(_dash())
	manager.handle_event(_hit())
	manager.flush()
	assert_int(fired.size()).is_equal(2)  # each is still on its own cooldown
	CombatEvents.step(0.6)
	manager.handle_event(_dash())
	manager.flush()
	assert_int(fired.size()).is_equal(3)
	manager.handle_event(_hit())
	manager.flush()
	assert_int(fired.size()).is_equal(4)


func test_a_group_is_shared_only_within_its_name_and_its_owner() -> void:
	var made: Array = _rig({
		"card:a": [_nova("dash_ended", "g"), _nova("player_damaged", "g")],
		"card:b": [_nova("dash_ended", "g")],  # the same group name on another owner
	})
	var manager: RelicManager = made[0]
	var fired: Array[String] = made[1]
	manager.handle_event(_dash())  # fires a:dash and b:dash (different owners)
	manager.flush()
	assert_int(fired.size()).is_equal(2)
	manager.handle_event(_hit())  # a's group is cooling: suppressed
	manager.flush()
	assert_int(fired.size()).is_equal(2)
	var made2: Array = _rig({"card:c": [_nova("dash_ended", "g1"), _nova("player_damaged", "g2")]})
	var manager2: RelicManager = made2[0]
	var fired2: Array[String] = made2[1]
	manager2.handle_event(_dash())
	manager2.flush()
	manager2.handle_event(_hit())
	manager2.flush()
	assert_int(fired2.size()).override_failure_message("two group names must not share").is_equal(2)


func test_a_suppressed_trigger_does_not_extend_the_shared_cooldown() -> void:
	var made: Array = _rig({"card:a": [_nova("dash_ended", "g"), _nova("player_damaged", "g")]})
	var manager: RelicManager = made[0]
	var fired: Array[String] = made[1]
	manager.handle_event(_dash())
	manager.flush()
	CombatEvents.step(0.4)
	manager.handle_event(_hit())  # suppressed at t=0.4; must not push the ready time to 0.9
	manager.flush()
	assert_int(fired.size()).is_equal(1)
	CombatEvents.step(0.15)  # t=0.55
	manager.handle_event(_hit())
	manager.flush()
	assert_int(fired.size()).is_equal(2)


func test_a_failed_condition_does_not_start_the_shared_cooldown() -> void:
	# The ward's dash trigger has a proximity condition: a dash into nothing must not eat the crowd nova's cooldown.
	var cond: Dictionary = {"type": "enemies_within", "radius": 2.5, "count": 1}
	var made: Array = _rig({"card:a": [_nova("dash_ended", "g", cond), _nova("player_damaged", "g")]})
	var manager: RelicManager = made[0]
	var fired: Array[String] = made[1]
	_positions = []
	manager.handle_event(_dash())
	manager.flush()
	manager.handle_event(_hit())
	manager.flush()
	assert_array(fired).is_equal(["card:a:player_damaged"])


func test_cooldown_group_validation_failures() -> void:
	var base: Dictionary = {"id": "x", "name": "x", "pool": "neutral", "rarity": "tier1", "sources": ["starter"], "keywords": [], "modifiers": [], "rule_text": "x", "flavor_text": ""}
	for bad: Variant in ["", 3, null, ["a"]]:
		var spec: Dictionary = _nova("dash_ended", "g")
		spec["cooldown_group"] = bad
		var relic: Dictionary = base.duplicate(true)
		relic["triggers"] = [spec]
		assert_array(RelicSchema.validate(relic, "x")).override_failure_message("cooldown_group %s should fail" % str(bad)).is_not_empty()
	var no_cd: Dictionary = _nova("dash_ended", "g")
	no_cd.erase("internal_cooldown")
	var relic2: Dictionary = base.duplicate(true)
	relic2["triggers"] = [no_cd]
	var errors: Array[String] = RelicSchema.validate(relic2, "x")
	assert_array(errors).is_not_empty()
	assert_str(" ".join(errors)).contains("cooldown_group")
	var ok: Dictionary = base.duplicate(true)
	ok["triggers"] = [_nova("dash_ended", "g")]
	assert_array(RelicSchema.validate(ok, "x")).is_empty()


# ---- card text ----

func test_battlemage_card_text_reads_sensibly() -> void:
	var run_text: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/run.json")) as Dictionary)["ui"]["effect"]
	for id: String in Sc2c1BattlemageTest.CARD_IDS:
		var card: Dictionary = CardDatabase.get_card(id)
		var slot_table := JsonDataTable.new("res://data/slot_types.json")
		var base: float = float((slot_table.get_raw(String(card["slot_type"])) as Dictionary)["base_cooldown"])
		var line: String = CardSummary.effect_line(card, base, run_text)
		print("CARDTEXT %s | %s" % [id, line.replace("\n", " // ")])
		assert_str(line).is_not_empty()
		for banned: String in ["null", "nan", "inf", "%s", "%d", "<"]:
			assert_bool(line.to_lower().contains(banned)).override_failure_message("%s text has '%s': %s" % [id, banned, line]).is_false()


# ---- the +15% rule, both sides ----

## BUILD_DEPTH 15.2 says "+15% over the comparable ranged card", not "at least": sc2c1_battlemage only checks the floor. A card at +60% would pass that.
## One-decimal rounding of the damage allows a little over 15%; more than +20% is flagged for game-lead, not changed here.
func test_each_card_is_close_to_fifteen_percent_over_its_comparable_not_just_above_it() -> void:
	var cards: Dictionary = Sc2c1BattlemageTest.COMPARABLE
	var slot_table := JsonDataTable.new("res://data/slot_types.json")
	var status_table := JsonDataTable.new("res://data/statuses.json")
	var statuses: Dictionary = {}
	for status_id: String in status_table.ids():
		statuses[status_id] = status_table.get_raw(status_id)
	for id: String in cards.keys():
		var values: Array[float] = []
		for card_id: String in [id, String(cards[id])]:
			var card: Dictionary = CardDatabase.get_card(card_id)
			var base: float = float((slot_table.get_raw(String(card["slot_type"])) as Dictionary)["base_cooldown"])
			var cycle: float = CardDamageRule.cycle_cooldown(card, base)
			values.append(CardDamageRule.cast_damage(card, statuses, cycle) / cycle)
		var ratio: float = values[0] / values[1]
		print("RATIO %s vs %s: dps %.3f / %.3f = %.3f" % [id, cards[id], values[0], values[1], ratio])
		assert_float(ratio).override_failure_message("%s is %.1f%% over %s" % [id, (ratio - 1.0) * 100.0, cards[id]]).is_between(1.15 - 0.000001, 1.20)


func test_enemies_within_condition_has_card_text() -> void:
	var run_text: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/run.json")) as Dictionary)["ui"]["effect"]
	assert_str(CardSummary.condition_text({"type": "enemies_within", "radius": 2.5, "count": 2}, run_text)).is_equal("With at least 2 enemies within 2.5 m")
	for id: String in ["battlemage_open_door_policy", "battlemage_mandatory_hug"]:
		var card: Dictionary = CardDatabase.get_card(id)
		var conditioned: int = 0
		for effect: Dictionary in card["effects"]:
			if effect.has("condition"):
				conditioned += 1
				assert_str(CardSummary.condition_text(effect["condition"], run_text)).is_not_empty()
		assert_int(conditioned).is_greater_equal(1)
