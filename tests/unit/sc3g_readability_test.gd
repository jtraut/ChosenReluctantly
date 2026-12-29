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


const MARKED_CARD := "assassin_pointed_feedback"


func _view(enemies: Array[Dictionary]) -> Dictionary:
	return {"origin": Vector3.ZERO, "forward": Vector3.FORWARD, "enemies": enemies}


func _enemy(at: Vector3, statuses: Array, dead: bool = false) -> Dictionary:
	return {"pos": at, "statuses": statuses, "dead": dead}


func test_out_of_reach_only_when_a_living_marked_enemy_is_outside_the_area() -> void:
	var card: Dictionary = CardDatabase.get_card(MARKED_CARD)
	var near := Vector3(0.0, 0.0, -1.0)
	var far := Vector3(0.0, 0.0, -12.0)
	assert_bool(SlotSynergy.out_of_reach(card, _view([_enemy(near, [])]))).override_failure_message("none marked").is_false()
	assert_bool(SlotSynergy.out_of_reach(card, _view([_enemy(far, ["marked"])]))).is_true()
	assert_bool(SlotSynergy.out_of_reach(card, _view([_enemy(near, []), _enemy(far, ["marked"])]))).is_true()
	assert_bool(SlotSynergy.out_of_reach(card, _view([_enemy(near, ["marked"]), _enemy(far, ["marked"])]))).override_failure_message("one in reach").is_false()
	assert_bool(SlotSynergy.out_of_reach(card, _view([_enemy(far, ["noted"])]))).override_failure_message("Noted is not Marked").is_false()
	assert_bool(SlotSynergy.out_of_reach(card, _view([_enemy(far, ["marked"], true)]))).override_failure_message("dead").is_false()
	assert_bool(SlotSynergy.out_of_reach(CardDatabase.get_card("thief_expense_fraud"), _view([_enemy(far, ["marked"])]))).override_failure_message("a caster condition").is_false()


func test_the_slot_says_out_of_reach_and_goes_back() -> void:
	var widget: CardSlotWidget = (load("res://scenes/ui/CardSlotWidget.tscn") as PackedScene).instantiate()
	add_child(widget)
	auto_free(widget)
	widget._refresh_condition_short(MARKED_CARD)
	assert_str(widget.condition_short()).is_equal("Needs Marked")
	widget.update_synergy({"condition_out_of_reach": true}, 0.016)
	assert_str(widget.condition_short()).is_equal("Out of reach")
	widget.update_synergy({"condition_out_of_reach": false}, 0.016)
	assert_str(widget.condition_short()).is_equal("Needs Marked")


func test_the_new_strings_are_validated() -> void:
	var ui: Dictionary = RunConfig.ui()
	assert_array(RunConfig._validate_held_subclass_text(ui)).is_empty()
	for bad: Variant in [5, null, true, [], ""]:
		var broken: Dictionary = ui.duplicate(true)
		broken["slot_condition"]["out_of_reach"] = bad
		broken["subclass"]["pause_title"] = bad
		assert_int(RunConfig._validate_held_subclass_text(broken).size()).override_failure_message(str(bad)).is_equal(2)


func _run_state(character: String, subclass_ids: Array) -> RunState:
	var state := RunState.new_run(7, [] as Array[String], 3, character)
	for id: String in subclass_ids:
		assert_str(SubclassStart.grant(state, id)).is_empty()
	return state


func test_the_chip_lists_every_shipped_subclass_from_data_and_survives_a_save() -> void:
	for id: String in ["battlemage", "assassin", "thief"]:
		var data: Dictionary = SubclassDatabase.get_subclass(id)
		var state: RunState = _run_state(String(data["parent"]), [id])
		var loaded: RunState = RunState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
		for shown: RunState in [state, loaded]:
			var held: Array[Dictionary] = SubclassChip.held(shown)
			assert_int(held.size()).override_failure_message(id).is_equal(1)
			assert_str(String(held[0]["name"])).is_equal(String(data["display_name"]))
			assert_str(String(held[0]["rule_text"])).is_equal(String((data["passive"] as Dictionary)["rule_text"]))
	assert_array(SubclassChip.held(_run_state("rogue", []))).is_empty()
	assert_array(SubclassChip.held(null)).is_empty()


func test_the_chip_shows_only_when_something_is_held() -> void:
	var chip := SubclassChip.new()
	add_child(chip)
	auto_free(chip)
	chip.configure(UiConfig.hud(), 1.0)
	assert_float(chip.row_height()).is_equal(0.0)
	chip.set_entries(SubclassChip.held(_run_state("rogue", ["thief"])))
	assert_bool(chip.visible).is_true()
	assert_float(chip.row_height()).is_greater(20.0)
	chip.set_entries(SubclassChip.held(_run_state("rogue", [])))
	assert_bool(chip.visible).is_false()
	assert_float(chip.row_height()).is_equal(0.0)


const CHASER := "res://scenes/enemies/MeleeChaser.tscn"


func _marked_enemy(statuses: Array, seconds: float = 4.0) -> Enemy:
	var enemy: Enemy = (load(CHASER) as PackedScene).instantiate()
	add_child(enemy)
	auto_free(enemy)
	enemy.set_physics_process(false)
	await get_tree().process_frame
	enemy.status_manager.set_process(false)  # the remaining time moves only when the test moves it
	for id: String in statuses:
		enemy.status_manager.apply_status(id, StatusDatabase.get_status(id), seconds)
	return enemy


func test_the_blink_covers_only_the_last_second() -> void:
	var cfg: Dictionary = UiConfig.mark_cue()
	var dim: float = float(cfg["blink_alpha"])
	for left: float in [4.0, 1.5, 1.01]:
		assert_float(StatusMarkCue.blink_alpha(left, cfg)).is_equal(1.0)
	assert_float(StatusMarkCue.blink_alpha(0.99, cfg)).is_equal(dim)
	assert_float(StatusMarkCue.blink_alpha(0.75, cfg)).is_equal(1.0)  # 2.5 Hz: half a cycle is 0.2 s
	assert_float(StatusMarkCue.blink_alpha(0.55, cfg)).is_equal(dim)


func test_the_icon_blinks_from_the_status_time_and_a_refresh_stops_it() -> void:
	var enemy: Enemy = await _marked_enemy(["marked"], 0.95)
	var cue := enemy.get_node(StatusMarkCue.NODE_NAME) as StatusMarkCue
	await get_tree().process_frame
	var icon: Sprite3D = cue.icon_of("marked")
	assert_float(icon.modulate.a).is_equal_approx(float(UiConfig.mark_cue()["blink_alpha"]), 0.01)
	assert_bool(icon.visible).is_true()
	enemy.status_manager.apply_status("marked", StatusDatabase.get_status("marked"), 4.0)
	await get_tree().process_frame
	assert_float(icon.modulate.a).is_equal(1.0)


func test_noted_is_smaller_and_thinner_and_marked_wins() -> void:
	var noted: Enemy = await _marked_enemy(["noted"])
	var both: Enemy = await _marked_enemy(["noted", "marked"])
	var noted_cue := noted.get_node(StatusMarkCue.NODE_NAME) as StatusMarkCue
	var both_cue := both.get_node(StatusMarkCue.NODE_NAME) as StatusMarkCue
	var weak: ShaderMaterial = noted.body_mesh.material_overlay
	var strong: ShaderMaterial = both.body_mesh.material_overlay
	assert_float(float(weak.get_shader_parameter("width"))).is_less(float(strong.get_shader_parameter("width")) * 0.8)
	assert_that(strong.get_shader_parameter("tint")).is_equal(Color.html(String(StatusMarkCue.cue_of("marked")["outline_color"])))
	assert_float(noted_cue.icon_of("noted").pixel_size).is_less(both_cue.icon_of("marked").pixel_size * 0.8)
	assert_array(both_cue.shown_ids()).contains_exactly(["marked", "noted"])
	# Marked ends first: the weak look comes back.
	both.status_manager.consume_status("marked")
	await get_tree().process_frame
	assert_object(both.body_mesh.material_overlay).is_same(weak)


func test_the_new_mark_keys_are_validated() -> void:
	var entry: Dictionary = StatusDatabase.get_status("noted").duplicate(true)
	assert_array(StatusDatabase.validate_entry(entry)).is_empty()
	for key: String in ["scale", "priority"]:
		for bad: Variant in ["1", null, true, [], -1, 101, 0.5 if key == "priority" else 1.5]:
			var broken: Dictionary = entry.duplicate(true)
			(broken["mark_cue"] as Dictionary)[key] = bad
			assert_int(StatusDatabase.validate_entry(broken).size()).override_failure_message("%s = %s" % [key, bad]).is_equal(1)
	for key: String in ["blink_window", "blink_hz", "blink_alpha"]:
		for bad: Variant in ["1", null, true, [], 0, 4.0 if key == "blink_hz" else -1.0]:
			var block: Dictionary = UiConfig.mark_cue()
			block[key] = bad
			assert_int(UiConfig.validate_mark_cue(block).size()).override_failure_message("%s = %s" % [key, bad]).is_equal(1)


func test_a_bonus_cone_of_another_size_keeps_its_shape_word() -> void:
	var base: Dictionary = {"template": "cone", "params": {"damage": 9, "damage_type": "physical", "range": 1.8, "half_angle_degrees": 45}}
	for change: Dictionary in [{"range": 3.0}, {"half_angle_degrees": 60}, {}]:
		var bonus: Dictionary = base.duplicate(true)
		bonus["params"].merge({"damage": 4}, true)
		bonus["params"].merge(change, true)
		bonus["condition"] = {"type": "zone_active"}
		var line: String = _line({"effects": [base, bonus]})
		assert_bool(line.get_slice("\n", 1).contains("(cone)")).override_failure_message(line).is_equal(not change.is_empty())


func test_the_battlemage_bonus_text() -> void:
	for id: String in ["battlemage_mandatory_hug", "battlemage_open_door_policy"]:
		var line: String = _line(CardDatabase.get_card(id))
		print("SC3g text | ", id, " | ", line.replace("\n", " // "))
		assert_str(line).contains(" neutral damage with at least 2 enemies within 2.5 m")
