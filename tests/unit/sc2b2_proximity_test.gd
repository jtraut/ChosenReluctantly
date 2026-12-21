class_name Sc2b2ProximityTest
extends GdUnitTestSuite
## SC2b2: the generic `enemies_within` condition (a relic modifier's `condition` and a trigger condition on the proximity_tick event) and the `damage_taken_mult` stat applied after armour.
## Fixtures only: no shipped relic uses either yet.

const DIR := "res://tests/fixtures/relics_proximity"


class Body extends Node3D:
	var stat_modifiers: StatModifiers = StatModifiers.new()
	var calls: Array[Dictionary] = []

	func set_attack_overrides(source: int, overrides: Dictionary) -> void:
		calls.append({"source": source, "overrides": overrides})


var _positions: Array[Vector3] = []


func before_test() -> void:
	CombatEvents.reset()
	_positions = []
	EnemyProximity.positions_override = func() -> Array[Vector3]: return _positions


func after_test() -> void:
	EnemyProximity.positions_override = Callable()
	CombatEvents.reset()


func _relic(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DIR + "/" + file + ".json")) as Dictionary


func _at(distance: float) -> Vector3:
	return Vector3(distance, 0.0, 0.0)


func _setup(file: String) -> Array:
	var body := Body.new()
	add_child(body)
	auto_free(body)
	var manager := RelicManager.new()
	add_child(manager)
	auto_free(manager)
	manager.configure(body, self, RandomNumberGenerator.new(), CombatEvents, {file: _relic(file)})
	return [body, manager]


# ---- pure count ----

func test_count_within_is_flat_and_includes_the_edge() -> void:
	var list: Array[Vector3] = [_at(2.99), _at(3.0), _at(3.01), Vector3(0.0, 5.0, 2.0)]
	assert_int(EnemyProximity.count_within(Vector3.ZERO, list, 3.0)).is_equal(3)  # the edge counts, height is ignored
	assert_int(EnemyProximity.count_within(Vector3.ZERO, [] as Array[Vector3], 3.0)).is_equal(0)


func test_condition_below_at_and_above_the_count() -> void:
	var body := Body.new()
	add_child(body)
	auto_free(body)
	var condition: Dictionary = {"type": "enemies_within", "radius": 3.0, "count": 2}
	_positions = [_at(1.0)]
	assert_bool(EnemyProximity.condition_met(condition, body)).is_false()
	_positions = [_at(1.0), _at(3.0)]
	assert_bool(EnemyProximity.condition_met(condition, body)).is_true()
	_positions = [_at(1.0), _at(3.0), _at(2.0)]
	assert_bool(EnemyProximity.condition_met(condition, body)).is_true()
	_positions = [_at(1.0), _at(3.01)]  # just outside the radius
	assert_bool(EnemyProximity.condition_met(condition, body)).is_false()
	assert_bool(EnemyProximity.condition_met(condition, null)).is_false()


func test_effect_condition_type_validates_and_evaluates() -> void:
	assert_array(EffectCondition.validate({"type": "enemies_within", "radius": 3.0, "count": 2}, "buff")).is_empty()
	for bad: Dictionary in [{"type": "enemies_within", "radius": 0.0, "count": 2}, {"type": "enemies_within", "radius": 3.0, "count": 0}, {"type": "enemies_within", "radius": 3.0}, {"type": "enemies_within", "radius": 3.0, "count": 2, "x": 1}, {"type": "enemies_within", "radius": 99.0, "count": 2}]:
		assert_array(EffectCondition.validate(bad, "buff")).is_not_empty()
	var body := Body.new()
	add_child(body)
	auto_free(body)
	_positions = [_at(1.0), _at(1.5)]
	var context := EffectContext.new(body, self, "player")
	assert_bool(EffectCondition.caster_ok({"type": "enemies_within", "radius": 2.0, "count": 2}, context)).is_true()
	assert_bool(EffectCondition.caster_ok({"type": "enemies_within", "radius": 2.0, "count": 3}, context)).is_false()


# ---- fixtures validate ----

func test_fixtures_validate_and_bad_conditions_fail() -> void:
	assert_array(RelicSchema.validate(_relic("test_hazard_pay"), "test_hazard_pay")).is_empty()
	assert_array(RelicSchema.validate(_relic("test_crowd_nova"), "test_crowd_nova")).is_empty()
	var wrong: Dictionary = _relic("test_hazard_pay")
	(wrong["modifiers"][0] as Dictionary)["condition"] = {"type": "hp_below", "fraction": 0.5}
	assert_array(RelicSchema.validate(wrong, "test_hazard_pay")).is_not_empty()
	var broken: Dictionary = _relic("test_hazard_pay")
	(broken["modifiers"][0] as Dictionary)["condition"] = {"type": "enemies_within", "radius": -1.0, "count": 2}
	assert_array(RelicSchema.validate(broken, "test_hazard_pay")).is_not_empty()
	var floor_break: Dictionary = _relic("test_hazard_pay")
	(floor_break["modifiers"][0] as Dictionary)["value"] = -1.0
	assert_array(RelicSchema.validate(floor_break, "test_hazard_pay")).is_not_empty()


# ---- conditional modifier ----

func test_conditional_modifier_follows_the_condition_on_the_tick() -> void:
	var made: Array = _setup("test_hazard_pay")
	var body: Body = made[0]
	var manager: RelicManager = made[1]
	assert_bool(manager.add_relic("test_hazard_pay")).is_true()
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)  # nobody near: off
	assert_bool(manager.is_processing()).is_true()
	_positions = [_at(1.0)]
	manager.tick_proximity()
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)  # below the count
	_positions = [_at(1.0), _at(3.0)]
	manager.tick_proximity()
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal_approx(0.75, 0.0001)  # at the count, at the radius edge
	_positions = [_at(1.0), _at(3.5)]
	manager.tick_proximity()
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)  # one stepped out
	_positions = [_at(1.0), _at(2.0), _at(2.5)]
	manager.tick_proximity()
	assert_bool(manager.is_conditional_active("relic:test_hazard_pay:0")).is_true()
	manager.remove_relic("test_hazard_pay")
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)
	assert_bool(manager.is_processing()).is_false()  # nothing left to tick


func test_conditional_modifier_is_read_at_apply_time() -> void:
	_positions = [_at(0.5), _at(0.5)]
	var made: Array = _setup("test_hazard_pay")
	var body: Body = made[0]
	var manager: RelicManager = made[1]
	manager.add_relic("test_hazard_pay")
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal_approx(0.75, 0.0001)
	manager.apply_modifiers()  # a re-apply keeps one entry
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal_approx(0.75, 0.0001)


func test_a_manager_with_no_proximity_use_never_processes() -> void:
	var made: Array = _setup("test_hazard_pay")
	var manager: RelicManager = made[1]
	assert_bool(manager.is_processing()).is_false()


# ---- trigger on the tick ----

func test_trigger_fires_on_the_tick_with_condition_and_cooldown() -> void:
	var made: Array = _setup("test_crowd_nova")
	var manager: RelicManager = made[1]
	var fired: Array[int] = [0]
	manager.effect_runner = func(_trigger: Dictionary, _event: Dictionary) -> void: fired[0] += 1
	manager.add_relic("test_crowd_nova")
	assert_int(manager.listening_count()).is_equal(0)  # no relay connection: the tick raises it
	assert_bool(manager.is_processing()).is_true()
	_positions = [_at(1.0), _at(2.0)]
	manager.tick_proximity()
	manager.flush()
	assert_int(fired[0]).is_equal(0)  # below
	_positions = [_at(1.0), _at(2.0), _at(4.0)]
	manager.tick_proximity()
	manager.flush()
	assert_int(fired[0]).is_equal(1)  # at the count, radius edge
	manager.tick_proximity()
	manager.flush()
	assert_int(fired[0]).is_equal(1)  # on its internal cooldown (relay clock has not moved)
	_positions = [_at(1.0), _at(2.0), _at(4.01)]
	manager.tick_proximity()
	manager.flush()
	assert_int(fired[0]).is_equal(1)


func test_a_buff_trigger_can_use_the_tick() -> void:
	var made: Array = _setup("test_hazard_pay")
	var manager: RelicManager = made[1]
	var fired: Array[int] = [0]
	manager.effect_runner = func(_trigger: Dictionary, _event: Dictionary) -> void: fired[0] += 1
	var spec: Dictionary = (_relic("test_crowd_nova")["triggers"] as Array)[0]
	manager.add_buff_triggers("card:fixture_buff", [spec], 30.0)
	assert_bool(manager.is_processing()).is_true()
	_positions = [_at(0.0), _at(1.0), _at(2.0)]
	manager.tick_proximity()
	manager.flush()
	assert_int(fired[0]).is_equal(1)
	manager.remove_buff_triggers("card:fixture_buff", "cleared")
	assert_bool(manager.is_processing()).is_false()


# ---- damage_taken_mult ----

func _health(armor: float) -> Health:
	var health := Health.new()
	health.max_health = 100.0
	health.base_armor = armor
	health.stat_modifiers = StatModifiers.new()
	add_child(health)
	auto_free(health)
	return health


func test_damage_taken_mult_applies_after_armour() -> void:
	var plain: Health = _health(0.0)
	plain.take_damage(10.0, "physical")
	assert_float(plain.current_health).is_equal_approx(90.0, 0.0001)
	var armoured: Health = _health(50.0)  # armour K = 50: 50% reduction
	var reduction: float = armoured.get_armor_reduction()
	armoured.stat_modifiers.add_modifier("damage_taken_mult", "t", StatModifiers.MULTIPLICATIVE, -0.25)
	armoured.take_damage(10.0, "physical")
	assert_float(100.0 - armoured.current_health).is_equal_approx(10.0 * (1.0 - reduction) * 0.75, 0.0001)
	var elemental: Health = _health(0.0)
	elemental.stat_modifiers.add_modifier("damage_taken_mult", "t", StatModifiers.MULTIPLICATIVE, -0.3)
	elemental.take_damage(10.0, "fire")
	assert_float(100.0 - elemental.current_health).is_equal_approx(7.0, 0.0001)  # the elemental path too (STAT1a qa: was -0.5 -> 5.0, which is now past the -40% floor)
	var huge: Health = _health(0.0)
	huge.stat_modifiers.add_modifier("damage_taken_mult", "t", StatModifiers.MULTIPLICATIVE, -3.0)
	huge.take_damage(10.0, "physical")
	assert_float(100.0 - huge.current_health).is_equal_approx(6.0, 0.0001)  # STAT1a: a stack past -40% reads as the 0.6 floor (was: zero damage, "no cap yet")


# ---- exit_tree override clean-up ----

func test_exit_tree_pushes_an_empty_override_for_its_source() -> void:
	var body := Body.new()
	add_child(body)
	auto_free(body)
	var manager := RelicManager.new()
	add_child(manager)
	manager.configure(body, self, RandomNumberGenerator.new(), CombatEvents, {"x": {}})
	var source: int = manager.get_instance_id()
	remove_child(manager)
	manager.free()
	assert_int(body.calls.size()).is_equal(1)
	assert_int(int(body.calls[0]["source"])).is_equal(source)
	assert_bool((body.calls[0]["overrides"] as Dictionary).is_empty()).is_true()
