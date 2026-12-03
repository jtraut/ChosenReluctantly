class_name Meta2bQaRefreshTest
extends GdUnitTestSuite
## META2b re-review (qa): the buff template's opt-in `refresh: true`, and bounds for the Rogue tree's two refreshing buffs.

const TREE := "rogue"
const CONTEXT := {"character_id": "rogue", "element": "fire"}
const STAT := "slot_cooldown.attack_single"


class Buffee extends Node3D:
	var stat_modifiers: StatModifiers = StatModifiers.new()


func _params(refresh: Variant = null, duration: float = 0.4) -> Dictionary:
	var params: Dictionary = {"stat": STAT, "modifier_type": StatModifiers.ADDITIVE, "value": 1.0, "duration": duration}
	if refresh != null:
		params["refresh"] = refresh
	return params


func _caster() -> Buffee:
	var caster: Buffee = Buffee.new()
	add_child(caster)
	auto_free(caster)
	return caster


func _cast(caster: Buffee, params: Dictionary, origin: String = "") -> void:
	var context := EffectContext.new(caster, self)
	context.origin = origin
	EffectTemplates.execute("buff", params, context)


func _value(caster: Buffee) -> float:
	return caster.stat_modifiers.apply(STAT, 0.0)


# ---- validator ----

func test_validator_accepts_bool_refresh_and_rejects_everything_else() -> void:
	assert_array(EffectTemplates.validate_params("buff", _params(true))).is_empty()
	assert_array(EffectTemplates.validate_params("buff", _params(false))).is_empty()
	assert_array(EffectTemplates.validate_params("buff", _params())).is_empty()
	for bad: Variant in ["true", 1, 0, 1.0, null, [true], {}]:
		var params: Dictionary = _params(true)
		params["refresh"] = bad
		var errors: Array[String] = EffectTemplates.validate_params("buff", params)
		assert_bool(errors.size() > 0 and "refresh" in errors[0]).override_failure_message("refresh=%s was not rejected: %s" % [str(bad), str(errors)]).is_true()


func test_validator_rejects_refresh_with_consume_on_cast() -> void:
	var params: Dictionary = _params(true)
	params["consume_on_cast"] = "attack_single"
	var errors: Array[String] = EffectTemplates.validate_params("buff", params)
	assert_bool(errors.any(func(e: String) -> bool: return "refresh" in e and "consume_on_cast" in e)).override_failure_message(str(errors)).is_true()
	# refresh: false with consume_on_cast stays legal.
	params["refresh"] = false
	assert_array(EffectTemplates.validate_params("buff", params)).is_empty()


# ---- behaviour ----

func test_refreshed_buff_is_not_removed_by_the_older_timer() -> void:
	var caster: Buffee = _caster()
	_cast(caster, _params(true), "passive:a")
	await get_tree().create_timer(0.25).timeout
	_cast(caster, _params(true), "passive:a")
	assert_float(_value(caster)).is_equal_approx(1.0, 0.001)  # replaced, not doubled
	await get_tree().create_timer(0.25).timeout  # t=0.5: the first timer (0.4) has fired, the second (0.65) has not
	assert_float(_value(caster)).override_failure_message("the older timer removed the refreshed buff").is_equal_approx(1.0, 0.001)
	await get_tree().create_timer(0.3).timeout  # t=0.8: the second has fired
	assert_float(_value(caster)).is_equal_approx(0.0, 0.001)
	assert_bool(caster.stat_modifiers.has_modifier(STAT)).is_false()


func test_refreshed_buff_expires_normally_when_not_recast() -> void:
	var caster: Buffee = _caster()
	_cast(caster, _params(true, 0.2), "passive:a")
	assert_float(_value(caster)).is_equal_approx(1.0, 0.001)
	await get_tree().create_timer(0.35).timeout
	assert_bool(caster.stat_modifiers.has_modifier(STAT)).is_false()
	# A cast after expiry works again (the generation entry was cleaned up).
	_cast(caster, _params(true, 0.2), "passive:a")
	assert_float(_value(caster)).is_equal_approx(1.0, 0.001)


func test_two_origins_buffing_the_same_stat_do_not_overwrite_each_other() -> void:
	var caster: Buffee = _caster()
	_cast(caster, _params(true), "passive:a")
	_cast(caster, _params(true), "passive:b")
	assert_float(_value(caster)).is_equal_approx(2.0, 0.001)
	_cast(caster, _params(true), "passive:a")  # a refreshes, b is untouched
	assert_float(_value(caster)).is_equal_approx(2.0, 0.001)
	await get_tree().create_timer(0.55).timeout
	assert_bool(caster.stat_modifiers.has_modifier(STAT)).is_false()


func test_origin_a_refresh_does_not_extend_origin_b() -> void:
	var caster: Buffee = _caster()
	_cast(caster, _params(true), "passive:a")
	_cast(caster, _params(true), "passive:b")
	await get_tree().create_timer(0.25).timeout
	_cast(caster, _params(true), "passive:a")
	await get_tree().create_timer(0.25).timeout  # t=0.5: b (0.4) expired, a (0.65) alive
	assert_float(_value(caster)).override_failure_message("b should have expired and a should remain").is_equal_approx(1.0, 0.001)


func test_same_origin_different_stats_are_independent() -> void:
	var caster: Buffee = _caster()
	_cast(caster, _params(true), "passive:a")
	var other: Dictionary = _params(true)
	other["stat"] = "slot_cooldown.movement"
	_cast(caster, other, "passive:a")
	assert_float(_value(caster)).is_equal_approx(1.0, 0.001)
	assert_float(caster.stat_modifiers.apply("slot_cooldown.movement", 0.0)).is_equal_approx(1.0, 0.001)


func test_two_casters_with_the_same_origin_do_not_share_a_refresh_slot() -> void:
	var first: Buffee = _caster()
	var second: Buffee = _caster()
	_cast(first, _params(true), "passive:a")
	await get_tree().create_timer(0.25).timeout
	_cast(second, _params(true), "passive:a")
	await get_tree().create_timer(0.2).timeout  # t=0.45: first expired, second alive
	assert_bool(first.stat_modifiers.has_modifier(STAT)).is_false()
	assert_float(_value(second)).is_equal_approx(1.0, 0.001)


func test_a_buff_without_refresh_still_stacks_as_before() -> void:
	var caster: Buffee = _caster()
	_cast(caster, _params(), "passive:a")
	_cast(caster, _params(false), "passive:a")
	_cast(caster, _params(), "passive:a")
	assert_float(_value(caster)).is_equal_approx(3.0, 0.001)
	await get_tree().create_timer(0.55).timeout
	assert_bool(caster.stat_modifiers.has_modifier(STAT)).is_false()


func test_mixing_refresh_and_plain_buffs_on_one_stat() -> void:
	var caster: Buffee = _caster()
	_cast(caster, _params(), "passive:a")
	_cast(caster, _params(true), "passive:a")
	_cast(caster, _params(true), "passive:a")
	assert_float(_value(caster)).is_equal_approx(2.0, 0.001)


# ---- D2 and D3 bounds on the real tree data ----

func test_shipped_refreshing_notables_declare_refresh() -> void:
	var tree: Dictionary = TreeDatabase.get_tree(TREE)
	for id: String in ["gb_n_heavy", "hr_n_hit"]:
		var found: bool = false
		for node: Dictionary in tree["nodes"]:
			if String(node["id"]) != id:
				continue
			found = true
			for trigger: Dictionary in node["effect"]["triggers"]:
				for effect: Dictionary in trigger["effects"]:
					if effect["template"] == "buff":
						assert_bool(bool((effect["params"] as Dictionary).get("refresh", false))).override_failure_message("%s buff must refresh" % id).is_true()
		assert_bool(found).is_true()


func test_live_run_combo_meal_is_bounded() -> void:
	MetaConfig.reset()
	RunConfig.reset_cache()
	CardDatabase.load_all()
	RelicDatabase.load_all()
	RunSession.clear()
	RunSession.map_override = 0
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	assert_array(PassiveStart.apply(state, PassiveAllocation.make({TREE: ["hr1", "hr2", "hr3", "hr_hit", "hr_n_hit"]}), -1, CONTEXT)).is_empty()
	var main: Main = (load("res://scenes/main/RunMain.tscn") as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var base: float = main.player.stat_modifiers.apply("damage_mult", 1.0)
	var highest: float = base
	for i: int in range(8):
		CombatLink.events().notify_dash_ended(Vector3.ZERO, Vector3(3, 0, 0), "x")
		await get_tree().process_frame
		highest = maxf(highest, main.player.stat_modifiers.apply("damage_mult", 1.0))
		await get_tree().create_timer(0.55).timeout
	print("QA stacking: damage_mult base %.3f, highest after 8 dashes 0.55 s apart %.3f" % [base, highest])
	# One 25% buff on top of the +4% small node: never a second stack.
	assert_float(highest).override_failure_message("Combo Meal stacked: %.3f from %.3f" % [highest, base]).is_less_equal(base * 1.25 + 0.001)
	assert_float(highest).is_greater(base * 1.2)
	RunSession.clear()
	RunSession.map_override = -1


func test_open_wound_policy_bleed_cap_matches_its_text() -> void:
	# D3: the text says "up to 10"; with the keystone and its prerequisite notable the real cap must be exactly 10.
	var tree: Dictionary = TreeDatabase.get_tree(TREE)
	for node: Dictionary in tree["nodes"]:
		if String(node["id"]) == "bl_k":
			assert_str(String(node["rule_text"])).contains("up to 10")
	var caster: Buffee = _caster()
	caster.stat_modifiers.add_modifier("status_max_stacks.bleed", "bl_n_deep", StatModifiers.ADDITIVE, 2.0)
	caster.stat_modifiers.add_modifier("status_max_stacks.bleed", "bl_k", StatModifiers.ADDITIVE, 7.0)
	var target := RelayTarget.new("enemy", 100000.0)
	add_child(target)
	auto_free(target)
	for i: int in range(30):
		target.status_manager.apply_status("bleed", StatusDatabase.get_status("bleed"), 5.0, caster, "card:x")
	assert_int(target.status_manager.stacks_of("bleed")).is_equal(10)
	assert_int(target.status_manager.max_stacks_of("bleed")).is_equal(10)
