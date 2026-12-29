class_name Sc3gReadabilityTest
extends GdUnitTestSuite
## SC3g: conditional bonus damage reads as an addition, and "take N s off" is lower case in mid-sentence.


func _line(card: Dictionary) -> String:
	return CardSummary.effect_line(card, 1.0, SlotSynergy.default_text())


## Every shipped card with conditional damage on top of plain damage words it as "+N ... if/while ...", whatever the condition type or class.
func test_every_conditional_damage_bonus_reads_as_an_addition() -> void:
	var checked: int = 0
	var types: Dictionary = {}
	for card: Variant in CardDatabase.all_cards():
		var plain: bool = not CardSummary._plain_damage_effects(card).is_empty()
		for effect: Dictionary in SlotSynergy.conditional_effects(card):
			if not plain or not CardSummary._deals_area_damage(effect):
				continue
			checked += 1
			types[String((effect["condition"] as Dictionary)["type"])] = true
			var line: String = _line(card)
			var id: String = String((card as Dictionary)["id"])
			assert_str(line).override_failure_message(id + ": " + line).contains("\n+")
			var bonus: String = line.get_slice("\n+", 1).get_slice("\n", 0)
			assert_bool(bonus.contains(" if ") or bonus.contains(" while ") or bonus.contains(" with ")).override_failure_message(id + ": " + line).is_true()
	assert_int(checked).is_greater(10)
	assert_array(types.keys()).contains(["target_has_status", "cast_within", "zone_active", "hp_below", "enemies_within"])


func test_a_bonus_with_its_own_shape_keeps_it_and_one_with_no_plain_damage_is_not_a_bonus() -> void:
	var condition: Dictionary = {"type": "zone_active"}
	var wider: Dictionary = {"effects": [
		{"template": "aoe", "params": {"damage": 5, "damage_type": "fire", "radius": 2.0}},
		{"template": "aoe", "params": {"damage": 3, "damage_type": "fire", "radius": 4.0}, "condition": condition},
	]}
	assert_str(_line(wider)).contains("\n+3 fire damage (area) while you have a Zone active")
	var only: Dictionary = {"effects": [{"template": "aoe", "params": {"damage": 3, "damage_type": "fire", "radius": 4.0}, "condition": condition}]}
	assert_str(_line(only)).contains("While you have a Zone active: 3 fire damage (area)")
	assert_str(_line(only)).not_contains("+3")


## A conditional part that is not damage keeps the "If ...: ..." form.
func test_a_conditional_status_keeps_its_wording() -> void:
	var card: Dictionary = {"effects": [{"template": "apply_status", "params": {"status_id": "stun", "duration": 1.0}, "condition": {"type": "has_bonus_armor"}}]}
	assert_str(_line(card)).contains("While you have bonus armor: Stun for 1 s")


func test_take_off_is_lower_case_only_mid_sentence() -> void:
	var cut: Dictionary = {"template": "reduce_cooldown", "params": {"slot_type": "utility", "seconds": 1.0}}
	assert_str(_line({"effects": [cut]})).starts_with("Take 1 s off")
	assert_str(_line({"effects": [{"template": "heal", "params": {"amount": 4}}, cut]})).contains(", take 1 s off")
	var conditional: Dictionary = cut.duplicate(true)
	conditional["condition"] = {"type": "zone_active"}
	assert_str(_line({"effects": [conditional]})).contains(": take 1 s off")
	assert_str(_line(CardDatabase.get_card("thief_leaving_with_your_stapler"))).contains("through enemies, take 1 s off your Utility")


func test_the_shipped_strings_are_checked() -> void:
	var ui: Dictionary = RunConfig.ui().duplicate(true)
	assert_array(RunConfig._validate_effect_text(ui["effect"])).is_empty()
	for bad: Variant in [5, null, true, [], "%s only"]:
		var effect: Dictionary = (ui["effect"] as Dictionary).duplicate(true)
		effect["condition_bonus_line"] = bad
		assert_array(RunConfig._validate_effect_text(effect)).override_failure_message(str(bad)).is_not_empty()
