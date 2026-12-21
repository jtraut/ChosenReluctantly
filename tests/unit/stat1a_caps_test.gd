class_name Stat1aCapsTest
extends GdUnitTestSuite
## STAT1a: data/stats.json, the one cap reader (StatCaps) and the StatSheet rows.


func before_test() -> void:
	StatCaps.reset()


func after_test() -> void:
	StatCaps.reset()


func _stack(stat: String, kind: String, value: float) -> StatModifiers:
	var mods := StatModifiers.new()
	mods.add_modifier(stat, "test", kind, value)
	return mods


func test_shipped_file_is_valid() -> void:
	assert_array(StatCaps.problems()).is_empty()
	for id: String in ["crit_chance", "crit_chance.light", "crit_chance.heavy", "crit_mult", "evade_chance", "money_mult", "damage_taken_mult", "move_speed", "damage_mult", "armor", "max_hp", "dodge_charges"]:
		assert_bool(StatCaps.has_stat(id)).override_failure_message("missing " + id).is_true()


func test_validate_names_each_problem() -> void:
	var good: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(StatCaps.PATH)) as Dictionary)
	assert_array(StatCaps.validate(good)).is_empty()
	assert_array(StatCaps.validate([])).is_not_empty()
	var bad: Dictionary = good.duplicate(true)
	(bad["stats"] as Array).append({"id": "crit_chance", "name": "x", "group": "Nope", "kind": "weird", "base": "a", "floor": 2.0, "cap": 1.0, "enforced": 1, "unit": "percent", "colour": 1})
	var text: String = "; ".join(StatCaps.validate(bad))
	for needle: String in ["listed twice", "group must be", "kind must be", "numeric 'base'", "floor is above its cap", "'enforced'", "unknown key 'colour'"]:
		assert_str(text).contains(needle)
	var soft_bad: Dictionary = good.duplicate(true)
	for entry: Dictionary in (soft_bad["stats"] as Array):
		if entry["id"] == "evade_chance":
			entry["soft_cap"] = {"above": 0.99, "rate": 0.5}
	assert_str("; ".join(StatCaps.validate(soft_bad))).contains("'above' must be below the cap")


func test_a_stack_past_each_cap_reads_as_the_cap() -> void:
	assert_float(StatCaps.final("crit_chance", _stack("crit_chance", StatModifiers.ADDITIVE, 0.9), 0.0)).is_equal(0.69)
	assert_float(StatCaps.final("crit_chance.light", _stack("crit_chance.light", StatModifiers.ADDITIVE, 0.9), 0.0)).is_equal(0.69)
	assert_float(StatCaps.final("crit_chance.heavy", _stack("crit_chance.heavy", StatModifiers.ADDITIVE, 0.9), 0.0)).is_equal(0.69)
	assert_float(StatCaps.final("crit_mult", _stack("crit_mult", StatModifiers.ADDITIVE, 5.0), 1.5)).is_equal(4.2)
	assert_float(StatCaps.final("money_mult", _stack("money_mult", StatModifiers.MULTIPLICATIVE, 0.9), 1.0)).is_equal(1.5)
	assert_float(StatCaps.final("damage_taken_mult", _stack("damage_taken_mult", StatModifiers.MULTIPLICATIVE, -0.9), 1.0)).is_equal_approx(0.6, 0.0001)
	assert_float(StatCaps.final("evade_chance", _stack("evade_chance", StatModifiers.ADDITIVE, 2.0), 0.0)).is_equal(0.95)


func test_crit_damage_adds_in_points() -> void:
	assert_float(StatCaps.final("crit_mult", _stack("crit_mult", StatModifiers.ADDITIVE, 0.5), 1.5)).is_equal(2.0)
	assert_float(StatCaps.final("crit_mult", null, 1.5)).is_equal(1.5)


func test_below_the_cap_nothing_changes() -> void:
	assert_float(StatCaps.final("crit_chance", _stack("crit_chance", StatModifiers.ADDITIVE, 0.15), 0.0)).is_equal_approx(0.15, 0.0001)
	assert_float(StatCaps.final("damage_taken_mult", _stack("damage_taken_mult", StatModifiers.MULTIPLICATIVE, -0.15), 1.0)).is_equal_approx(0.85, 0.0001)
	assert_float(StatCaps.final("evade_chance", null, 0.0)).is_equal(0.0)


func test_evade_soft_cap_maps_raw_to_effective() -> void:
	assert_float(StatCaps.limit("evade_chance", 0.5, 0.0)).is_equal(0.5)
	assert_float(StatCaps.limit("evade_chance", 0.75, 0.0)).is_equal_approx(0.75, 0.0001)
	assert_float(StatCaps.limit("evade_chance", 0.95, 0.0)).is_equal_approx(0.85, 0.0001)
	assert_float(StatCaps.limit("evade_chance", 1.15, 0.0)).is_equal_approx(0.95, 0.0001)
	assert_float(StatCaps.limit("evade_chance", 3.0, 0.0)).is_equal_approx(0.95, 0.0001)
	assert_bool(StatCaps.is_capped("evade_chance", 0.95, 0.0)).is_true()
	assert_bool(StatCaps.is_capped("evade_chance", 0.5, 0.0)).is_false()


func test_move_speed_cap_is_listed_but_not_enforced() -> void:
	# STAT1a step 0: Chasing Paper's +30% buff over the permanent sources reaches +45%, so the +40% cap is not applied.
	assert_float(StatCaps.limit("move_speed", 6.0 * 1.45, 6.0)).is_equal_approx(8.7, 0.0001)
	var def: Dictionary = StatCaps.entry("move_speed")
	assert_bool(bool(def["enforced"])).is_false()
	assert_float(float(def["cap"])).is_equal(1.4)


func test_unknown_stat_is_never_capped() -> void:
	assert_float(StatCaps.limit("zone_duration_mult", 99.0)).is_equal(99.0)


func test_sheet_row_reports_raw_final_cap_and_flag() -> void:
	var mods := _stack("evade_chance", StatModifiers.ADDITIVE, 0.95)
	var row: Dictionary = StatSheet.row("evade_chance", mods)
	assert_float(float(row["raw"])).is_equal_approx(0.95, 0.0001)
	assert_float(float(row["final"])).is_equal_approx(0.85, 0.0001)
	assert_float(float(row["cap"])).is_equal(0.95)
	assert_bool(bool(row["capped"])).is_true()
	assert_bool(bool(row["changed"])).is_true()
	var plain: Dictionary = StatSheet.row("crit_chance", null)
	assert_bool(bool(plain["capped"])).is_false()
	assert_bool(bool(plain["changed"])).is_false()
	assert_dict(StatSheet.row("not_a_stat", null)).is_empty()


func test_sheet_flags_an_unenforced_cap_that_is_passed() -> void:
	var row: Dictionary = StatSheet.row("move_speed", _stack("move_speed", StatModifiers.MULTIPLICATIVE, 0.45))
	assert_bool(bool(row["over_design_cap"])).is_true()
	assert_bool(bool(row["capped"])).is_false()
	assert_float(float(row["final"])).is_equal_approx(1.45, 0.0001)


func test_sheet_rows_skip_patterns_and_read_without_a_stack() -> void:
	var rows: Array[Dictionary] = StatSheet.rows(null)
	assert_bool(rows.is_empty()).is_false()
	for row: Dictionary in rows:
		assert_bool(String(row["id"]).ends_with(".*")).is_false()
		assert_bool(bool(row["changed"])).is_false()
