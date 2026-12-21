class_name Sc2b2QaTest
extends GdUnitTestSuite
## SC2b2 qa: gaps found in review (real Player stack, removal while active, validation failure paths, DoT path, enemy Health untouched, Sideways Blink is a dash card).

const DIR := "res://tests/fixtures/relics_proximity"
const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"


func before_test() -> void:
	BodyFlag.set_collide(false)
	CombatEvents.reset()
	EnemyProximity.positions_override = func() -> Array[Vector3]: return _positions


func after_test() -> void:
	EnemyProximity.positions_override = Callable()
	BodyFlag.reset()
	Juice.reset()
	CombatEvents.reset()


var _positions: Array[Vector3] = []


func _relic(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DIR + "/" + file + ".json")) as Dictionary


func _main() -> Main:
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.camera = null
	return main


func _manager(main: Main, file: String) -> RelicManager:
	var manager := RelicManager.new()
	main.add_child(manager)
	auto_free(manager)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	manager.configure(main.player, main, rng, CombatEvents, {file: _relic(file)})
	return manager


func _near(count: int) -> Array[Vector3]:
	var list: Array[Vector3] = []
	for i in range(count):
		list.append(Vector3(1.0, 0.0, 0.0) + main_origin)
	return list


var main_origin: Vector3 = Vector3.ZERO


func test_real_player_conditional_modifier_turns_on_off_and_never_doubles() -> void:
	var main := _main()
	main_origin = main.player.global_position
	var manager := _manager(main, "test_hazard_pay")
	assert_bool(manager.is_processing()).is_false()
	manager.add_relic("test_hazard_pay")
	assert_bool(manager.is_processing()).is_true()
	var stack: StatModifiers = main.player.stat_modifiers
	assert_float(stack.apply("damage_taken_mult", 1.0)).is_equal(1.0)
	_positions = _near(2)
	for i in range(5):
		manager.tick_proximity()  # repeated ticks while met: no stacking
	assert_float(stack.apply("damage_taken_mult", 1.0)).is_equal_approx(0.75, 0.0001)
	_positions = _near(1)
	manager.tick_proximity()
	assert_float(stack.apply("damage_taken_mult", 1.0)).is_equal(1.0)
	_positions = _near(2)
	manager.tick_proximity()
	assert_float(stack.apply("damage_taken_mult", 1.0)).is_equal_approx(0.75, 0.0001)


func test_removing_the_relic_while_active_strips_the_modifier_and_stops_processing() -> void:
	var main := _main()
	main_origin = main.player.global_position
	var manager := _manager(main, "test_hazard_pay")
	_positions = _near(3)
	manager.add_relic("test_hazard_pay")
	var stack: StatModifiers = main.player.stat_modifiers
	assert_float(stack.apply("damage_taken_mult", 1.0)).is_equal_approx(0.75, 0.0001)
	assert_bool(manager.remove_relic("test_hazard_pay")).is_true()
	assert_float(stack.apply("damage_taken_mult", 1.0)).is_equal(1.0)
	assert_bool(manager.is_processing()).is_false()
	manager.tick_proximity()  # a stray tick after removal must not re-add it
	assert_float(stack.apply("damage_taken_mult", 1.0)).is_equal(1.0)
	assert_bool(manager.is_conditional_active("relic:test_hazard_pay:0")).is_false()


func test_load_relics_replacing_the_set_clears_the_conditional_modifier() -> void:
	var main := _main()
	main_origin = main.player.global_position
	var manager := _manager(main, "test_hazard_pay")
	_positions = _near(3)
	manager.add_relic("test_hazard_pay")
	var none: Array[String] = []
	manager.load_relics(none)
	assert_float(main.player.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)
	assert_bool(manager.is_processing()).is_false()


func test_dot_hit_takes_armour_then_damage_taken_mult() -> void:
	var health := Health.new()
	health.max_health = 100.0
	health.base_armor = 50.0
	health.stat_modifiers = StatModifiers.new()
	add_child(health)
	auto_free(health)
	health.stat_modifiers.add_modifier("damage_taken_mult", "t", StatModifiers.MULTIPLICATIVE, -0.25)  # STAT1a qa: was -0.5, now past the -40% floor; -0.25 keeps the armour-then-mult order check
	var reduction: float = health.get_armor_reduction()
	health.take_damage(10.0, "physical", Vector3.ZERO, null, Health.KIND_DOT, "status:burn")
	assert_float(100.0 - health.current_health).is_equal_approx(10.0 * (1.0 - reduction) * 0.75, 0.0001)
	assert_float(health.last_reduction).is_equal_approx(1.0 - (1.0 - reduction) * 0.75, 0.0001)


func test_enemy_health_without_a_stack_is_untouched() -> void:
	var health := Health.new()
	health.max_health = 100.0
	add_child(health)
	auto_free(health)
	assert_object(health.stat_modifiers).is_null()
	health.take_damage(10.0, "fire")
	assert_float(health.current_health).is_equal_approx(90.0, 0.0001)


func test_a_stack_past_the_floor_reads_as_the_floor_not_zero() -> void:
	# STAT1a qa: this was test_zero_factor_means_no_damage_and_no_events (a -100% stack dealt nothing). The -40% floor (data/stats.json) makes
	# zero unreachable by design, so the test now pins the floor: 10 damage becomes 6, and the hit still raises its event.
	var health := Health.new()
	health.max_health = 100.0
	health.stat_modifiers = StatModifiers.new()
	add_child(health)
	auto_free(health)
	health.stat_modifiers.add_modifier("damage_taken_mult", "t", StatModifiers.MULTIPLICATIVE, -1.0)
	var hits: Array[int] = [0]
	health.damaged.connect(func(_a: float, _t: String, _k: Vector3) -> void: hits[0] += 1)
	health.take_damage(10.0, "physical")
	assert_float(100.0 - health.current_health).is_equal_approx(6.0, 0.0001)
	assert_int(hits[0]).is_equal(1)


func test_bad_condition_blocks_fail_loudly() -> void:
	var bads: Array = [
		{"type": "enemies_within", "radius": 0.0, "count": 2},
		{"type": "enemies_within", "radius": 30.5, "count": 2},
		{"type": "enemies_within", "radius": 3.0, "count": 0},
		{"type": "enemies_within", "radius": 3.0, "count": 1000},
		{"type": "enemies_within", "radius": 3.0, "count": 1.5},
		{"type": "enemies_within", "radius": "3", "count": 2},
		{"type": "enemies_within", "count": 2},
		{"type": "enemies_within", "radius": 3.0},
		{"type": "enemies_within", "radius": 3.0, "count": 2, "extra": 1},
		{"type": "cast_within", "seconds": 2.0},
		{"type": "nope"},
		{},
		"enemies_within",
		null,
	]
	for bad: Variant in bads:
		var relic: Dictionary = _relic("test_hazard_pay")
		(relic["modifiers"][0] as Dictionary)["condition"] = bad
		assert_array(RelicSchema.validate(relic, "test_hazard_pay")).override_failure_message("accepted: %s" % str(bad)).is_not_empty()
	var maxhp: Dictionary = {"id": "t", "name": "T", "pool": "neutral", "rarity": "tier2", "sources": ["relic_room"], "rule_text": "x", "flavor_text": "x", "modifiers": [{"stat": RunMaxHp.STAT, "modifier_type": "additive", "value": 5, "condition": {"type": "enemies_within", "radius": 3.0, "count": 2}}]}
	assert_array(RelicSchema.validate(maxhp, "t")).is_not_empty()
	# trigger-side bad condition
	var trig: Dictionary = _relic("test_crowd_nova")
	((trig["triggers"] as Array)[0] as Dictionary)["condition"] = {"type": "enemies_within", "radius": 99.0, "count": 2}
	assert_array(RelicSchema.validate(trig, "test_crowd_nova")).is_not_empty()


func test_sideways_blink_is_a_dash_card() -> void:
	var card: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards/wizard_sideways_blink.json")) as Dictionary
	var templates: Array[String] = []
	for effect: Variant in card.get("effects", []):
		templates.append(String((effect as Dictionary).get("template", "")))
	assert_array(templates).contains(["dash"])


func test_condition_with_missing_caster_is_false() -> void:
	var cond: Dictionary = {"type": "enemies_within", "radius": 3.0, "count": 0 + 1}
	_positions = [Vector3.ZERO]
	assert_bool(EnemyProximity.condition_met(cond, null)).is_false()
	# A freed caster cannot be passed at all (GDScript rejects a freed object for a typed Node parameter), so RelicManager guards with _player_modifiers() first.
