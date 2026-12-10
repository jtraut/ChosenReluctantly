class_name Sc2dQaTest
extends GdUnitTestSuite
## qa review of SC2d / SC2d2: degraded data, the gamepad refusal path, and the two-option pick fit at 1152x648.


func test_offer_without_subclass_id_keeps_the_models_own_words() -> void:
	var model: Dictionary = {"choice": "reward", "offer_rarity": "subclass", "options": [{"card_id": "x"}, {"card_id": "y", "subclass_id": ""}]}
	assert_dict(SubclassPeek.named_offer_texts(model, RunConfig.ui()["subclass"])).is_empty()


func test_missing_width_keys_fall_back() -> void:
	var cfg: Dictionary = {"option_card_width": 268}
	assert_float(RunPromptScreen.subclass_width(cfg, 1)).is_equal(268.0)  # no wide list, no option_subclass_width
	cfg["option_subclass_width"] = 256
	assert_float(RunPromptScreen.subclass_width(cfg, 2)).is_equal(256.0)
	cfg["option_subclass_wide_widths"] = [820]
	assert_float(RunPromptScreen.subclass_width(cfg, 1)).is_equal(820.0)
	assert_float(RunPromptScreen.subclass_width(cfg, 2)).is_equal(256.0)  # list shorter than the count
	assert_bool(RunOptionCard.is_two_column(900.0, {})).is_false()  # no key means never
	assert_bool(RunOptionCard.is_two_column(900.0, {"subclass_two_column_min_inner": 600})).is_true()
	assert_bool(RunOptionCard.is_two_column(500.0, {"subclass_two_column_min_inner": 600})).is_false()


func test_gamepad_a_refused_when_a_non_ui_action_holds_it() -> void:
	var fake: StringName = &"qa_fake_combat"
	InputMap.add_action(fake)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	InputMap.action_add_event(fake, button)
	var added: bool = InputBindings.add_menu_gamepad_accept()
	InputMap.erase_action(fake)
	assert_bool(added).is_false()


func test_two_option_pick_fits_at_1152x648_without_overlap() -> void:
	var sub := SubViewport.new()
	sub.size = Vector2i(1152, 648)
	add_child(sub)
	var screen: RunPromptScreen = (load("res://scenes/ui/RunPromptScreen.tscn") as PackedScene).instantiate() as RunPromptScreen
	sub.add_child(screen)
	await get_tree().process_frame
	var deck: Array[String] = []
	var state: RunState = RunState.new_run(1, deck, 3, "wizard")
	state.offer = ["battlemage"]
	state.pending = RunState.PENDING_SUBCLASS
	var model: Dictionary = RunChoices.model(state, RunChoices.shipped_context([]))
	var extra: Dictionary = (model["options"] as Array)[0].duplicate()
	extra["id"] = "subclass:fake"
	(model["options"] as Array).insert(1, extra)
	screen.show_choice(model)
	screen.disarm()
	await get_tree().process_frame
	await get_tree().process_frame
	var fit: float = screen.panel.scale.x
	assert_float(fit).is_greater(0.5)
	var cards: int = 0
	for child: Node in screen.options_box.get_children():
		if child is RunOptionCard and (child as RunOptionCard).peek_rows.size() > 0:
			cards += 1
			for row: Control in (child as RunOptionCard).peek_rows:
				var head: HBoxContainer = row.get_child(0) as HBoxContainer
				var name_rect: Rect2 = (head.get_child(0) as Label).get_global_rect()
				var tag_rect: Rect2 = (head.get_child(1) as Label).get_global_rect()
				assert_bool(name_rect.end.x <= tag_rect.position.x + 0.5).is_true()
				var px: float = float((row.get_child(1) as Label).get_theme_font_size("font_size")) * fit
				assert_float(px).override_failure_message("2-option peek line %.1f px at fit %.2f" % [px, fit]).is_greater_equal(8.0)
	assert_int(cards).is_equal(2)
	sub.queue_free()
