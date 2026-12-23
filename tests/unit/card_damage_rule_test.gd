class_name CardDamageRuleTest
extends GdUnitTestSuite
## The cards-beat-light rule (GDD §3) and the click-rate cap (3b-1).

const LIGHT := {"damage": 3.0, "interval": 0.6}
const SLOTS := {"attack_single": {"base_cooldown": 1.0}, "attack_aoe": {"base_cooldown": 2.5}, "utility": {"base_cooldown": 4.0}}
const STATUSES := {"burn": {"effect_type": "damage_over_time", "damage_per_tick": 2.0, "tick_interval": 1.0}}


func _card(id: String, slot: String, modifier: float, effects: Array) -> Dictionary:
	return {"id": id, "slot_type": slot, "cooldown_modifier": modifier, "effects": effects}


func _cone(damage: float) -> Dictionary:
	return {"template": "cone", "params": {"damage": damage}}


func test_shipped_cards_obey_the_rule() -> void:
	CardDatabase.load_all()
	assert_array(CardDamageRule.check_shipped()).is_empty()


func test_shipped_damage_cards_are_found() -> void:
	CardDatabase.load_all()
	var count := 0
	for card: Dictionary in CardDatabase.all_cards():
		if CardDamageRule.is_damage_card(card) and not CardSchema.is_curse(card):
			count += 1
	assert_int(count).is_equal(50)  # SC3d: + 3 Thief attack cards (Petty Cash, Expense Fraud, Inventory Shrinkage); SC3b: + 4 Assassin attack cards (Pointed Feedback, Overprepared, Group Critique, Effective Immediately); SC2c: + 5 Battlemage attack cards (Point-Blank Review, Double Take, Personal Space Violated, Open Door Policy, Mandatory Team Hug); MAP3b B: + 9 rare and legendary attack cards; BD1-B: + Fan the Flames, Heat Sink, Slow Burn, Drive-By, Well, Actually; BD3a: + Open a Vein, Paper Cuts, Cutting Corners, The Knife Drawer; BD3b-C1: + Thesis Defense, Footnotes, Citation Needed, Literature Review, Hostile Feedback


func test_compliant_fixture_passes() -> void:
	var card := _card("ok", "attack_single", 0.0, [_cone(6.0)])
	assert_array(CardDamageRule.check_all([card], SLOTS, LIGHT, STATUSES)).is_empty()


func test_fails_on_cast_below_one_and_a_half_light() -> void:
	# 4 < 4.5 even though 4 / 0.6 s is fine DPS.
	var card := _card("weak", "attack_single", -0.4, [_cone(4.0)])
	var problems := CardDamageRule.check_all([card], SLOTS, LIGHT, STATUSES)
	assert_int(problems.size()).is_equal(1)
	assert_str(problems[0]).contains("weak").contains("below")


func test_fails_on_slow_cycle_dps() -> void:
	# Cast 8 passes (a) but 8 / 2.5 = 3.2 DPS loses to light's 5.
	var card := _card("slow", "attack_aoe", 0.0, [{"template": "aoe", "params": {"damage": 8.0}}])
	var problems := CardDamageRule.check_all([card], SLOTS, LIGHT, STATUSES)
	assert_int(problems.size()).is_equal(1)
	assert_str(problems[0]).contains("DPS")


func test_dps_must_be_strictly_above_light() -> void:
	# 5 / 1.0 == light 5 DPS exactly: not enough.
	var card := _card("tie", "attack_single", 0.0, [_cone(5.0)])
	assert_int(CardDamageRule.check_all([card], SLOTS, LIGHT, STATUSES).size()).is_equal(1)


func test_status_damage_counts_whole_ticks() -> void:
	var card := _card("burny", "attack_single", 0.0, [_cone(1.0), {"template": "apply_status", "params": {"status_id": "burn", "duration": 4.5}}])
	# 1 direct + 4 ticks x 2 when the card is recast no sooner than the Burn lasts.
	assert_float(CardDamageRule.cast_damage(card, STATUSES, 10.0)).is_equal(9.0)


func test_status_damage_is_capped_by_the_cycle_time() -> void:
	var card := _card("burny", "attack_single", 0.0, [_cone(1.0), {"template": "apply_status", "params": {"status_id": "burn", "duration": 4.5}}])
	# Recast every 1.1 s: only 1 tick lands before the refresh, the rest is not extra.
	assert_float(CardDamageRule.cast_damage(card, STATUSES, 1.1)).is_equal(3.0)
	# Recast every 2.0 s: 2 whole ticks (the cap is the cycle, not the duration).
	assert_float(CardDamageRule.cast_damage(card, STATUSES, 2.0)).is_equal(5.0)


func test_a_card_that_only_passed_on_full_duration_credit_now_fails() -> void:
	# 7 direct + Burn 5 s on a 3.3 s cycle: 10 credited by the old rule (5.15 DPS), 6 now (3.94).
	var card := _card("old_fine", "attack_aoe", 0.8, [{"template": "aoe", "params": {"damage": 7.0}}, {"template": "apply_status", "params": {"status_id": "burn", "duration": 5.0}}])
	var problems := CardDamageRule.check_all([card], SLOTS, LIGHT, STATUSES)
	assert_int(problems.size()).is_equal(1)
	assert_str(problems[0]).contains("DPS")


func test_nan_and_inf_values_are_rejected() -> void:
	for bad: float in [NAN, INF, -INF]:
		var card := _card("bad", "attack_single", 0.0, [_cone(bad)])
		var problems := CardDamageRule.check_all([card], SLOTS, LIGHT, STATUSES)
		assert_int(problems.size()).override_failure_message("damage %s" % bad).is_equal(1)
		assert_str(problems[0]).contains("NaN or INF")
	var bad_modifier := _card("badmod", "attack_single", NAN, [_cone(9.0)])
	assert_int(CardDamageRule.check_all([bad_modifier], SLOTS, LIGHT, STATUSES).size()).is_equal(1)
	var bad_duration := _card("baddur", "attack_single", 0.0, [_cone(1.0), {"template": "apply_status", "params": {"status_id": "burn", "duration": NAN}}])
	assert_int(CardDamageRule.check_all([bad_duration], SLOTS, LIGHT, STATUSES).size()).is_equal(1)


func test_status_damage_lets_a_low_direct_card_pass() -> void:
	# Cycle 1.0 s credits 1 tick (2): 4 direct + 2 = 6 passes (>= 4.5 and 6 DPS > 5).
	var card := _card("burny", "attack_single", 0.0, [_cone(4.0), {"template": "apply_status", "params": {"status_id": "burn", "duration": 4.0}}])
	assert_array(CardDamageRule.check_all([card], SLOTS, LIGHT, STATUSES)).is_empty()


func test_exempt_slots_and_exception_reason() -> void:
	var utility := _card("util", "utility", 0.0, [_cone(0.5)])
	assert_array(CardDamageRule.check_all([utility], SLOTS, LIGHT, STATUSES)).is_empty()
	var fast := _card("fast", "attack_single", -0.9, [_cone(1.0)])
	assert_int(CardDamageRule.check_all([fast], SLOTS, LIGHT, STATUSES).size()).is_greater(0)
	fast["rule_exception"] = "fast filler, logged in DECISIONS"
	assert_array(CardDamageRule.check_all([fast], SLOTS, LIGHT, STATUSES)).is_empty()
	fast["rule_exception"] = "  "
	assert_int(CardDamageRule.check_all([fast], SLOTS, LIGHT, STATUSES).size()).is_greater(0)


func test_cooldown_modifier_can_be_negative() -> void:
	assert_float(CardDamageRule.cycle_cooldown(_card("q", "attack_single", -0.4, []), 1.0)).is_equal_approx(0.6, 0.0001)
