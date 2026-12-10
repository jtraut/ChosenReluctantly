class_name Sc2dPickPolishTest
extends GdUnitTestSuite
## SC2d: the pick screen's wording by act, the model-field reads, and the gamepad A confirm.

const PICKS: Array = [{"after_act": 1, "sides": ["class", "element"]}, {"after_act": 2, "sides": ["class", "element"]}]


func _state(act: int) -> RunState:
	var deck: Array[String] = []
	var state: RunState = RunState.new_run(1, deck, 3, "wizard")
	state.act = act
	return state


func test_skip_wording_follows_the_act() -> void:
	var texts: Dictionary = RunConfig.ui()["subclass"]
	assert_str(SubclassPick.skip_detail(_state(1), texts, PICKS)).is_equal("Not now: you'll be offered it again after act 2.")
	assert_str(SubclassPick.skip_detail(_state(2), texts, PICKS)).is_equal("Take no subclass this run.")
	assert_str(SubclassPick.skip_detail(_state(1), texts, [{"after_act": 1, "sides": ["class"]}])).is_equal("Take no subclass this run.")  # nothing later configured: final
	assert_str(SubclassPick.skip_detail(_state(1), {"skip_detail": "plain"}, PICKS)).is_equal("plain")  # data without the act keys falls back
	assert_int(SubclassPick.next_pick_act(1, PICKS)).is_equal(2)
	assert_int(SubclassPick.next_pick_act(2, PICKS)).is_equal(0)


func test_shipped_text_explains_what_a_subclass_is_and_where_offers_come_from() -> void:
	var texts: Dictionary = RunConfig.ui()["subclass"]
	assert_str(String(texts["line"])).contains("passive")
	assert_str(String(texts["line"])).contains("cards")
	assert_str(String(texts["peek_label"])).contains("come from")


func test_the_peek_reads_concept_and_pool_from_the_model_only() -> void:
	var option: Dictionary = {"subclass_id": "battlemage", "concept": "from the model", "pool": SubclassDatabase.pool_of("battlemage")}
	var out: Dictionary = SubclassPeek.enrich(option, 3, RunChoices.shipped_context([]))
	assert_str(String(out["concept"])).is_equal("from the model")
	var bare: Dictionary = SubclassPeek.enrich({"subclass_id": "battlemage"}, 3, RunChoices.shipped_context([]))
	assert_str(String(bare.get("concept", ""))).is_empty()  # no model field, no lookup
	assert_array(bare["peek"] as Array).is_empty()


func test_the_offer_title_names_the_models_subclass_id() -> void:
	var model: Dictionary = {"choice": "reward", "offer_rarity": "subclass", "options": [{"card_id": "any", "subclass_id": "battlemage"}]}
	var named: Dictionary = SubclassPeek.named_offer_texts(model, RunConfig.ui()["subclass"])
	assert_str(String(named["title"])).contains("Battlemage")


func test_gamepad_a_confirms_menus_and_no_combat_action_holds_it() -> void:
	assert_bool(InputBindings.add_menu_gamepad_accept()).is_true()
	var count: int = 0
	for event: InputEvent in InputMap.action_get_events(&"ui_accept"):
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A:
			count += 1
	assert_int(count).is_equal(1)  # added once, however many times it is called
	InputBindings.add_menu_gamepad_accept()
	for action: StringName in InputMap.get_actions():
		if String(action).begins_with("ui_"):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			assert_bool(event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A).override_failure_message("combat action %s holds gamepad A" % action).is_false()


## SC2d2: a lone real subclass pick keeps its panel near full size at 1152x648, so the peek text stays readable and a slot tag never overlaps a card name.
func test_one_option_pick_peek_text_is_readable_at_1152x648() -> void:
	var sub := SubViewport.new()
	sub.size = Vector2i(1152, 648)
	add_child(sub)
	var screen: RunPromptScreen = (load("res://scenes/ui/RunPromptScreen.tscn") as PackedScene).instantiate() as RunPromptScreen
	sub.add_child(screen)
	await get_tree().process_frame
	var state: RunState = _state(1)
	state.offer = ["battlemage"]
	state.pending = RunState.PENDING_SUBCLASS
	screen.show_choice(RunChoices.model(state, RunChoices.shipped_context([])))
	screen.disarm()
	await get_tree().process_frame
	await get_tree().process_frame
	var card: RunOptionCard = null
	for child: Node in screen.options_box.get_children():
		if child is RunOptionCard:
			card = child as RunOptionCard
	assert_object(card).is_not_null()
	assert_int(card.peek_rows.size()).is_greater(0)
	var fit: float = screen.panel.scale.x
	for row: Control in card.peek_rows:
		var detail: Label = (row.get_child(1) as Label)
		var px: float = float(detail.get_theme_font_size("font_size")) * fit
		assert_float(px).override_failure_message("peek line is %.1f px at fit %.2f" % [px, fit]).is_greater_equal(11.0)
		var head: HBoxContainer = row.get_child(0) as HBoxContainer
		var name_rect: Rect2 = (head.get_child(0) as Label).get_global_rect()
		var tag_rect: Rect2 = (head.get_child(1) as Label).get_global_rect()
		assert_bool(name_rect.end.x <= tag_rect.position.x + 0.5).override_failure_message("slot tag overlaps the card name").is_true()
		assert_int((head.get_child(0) as Label).get_line_count()).is_equal(1)  # the name sits on one line
	sub.queue_free()


func test_subclass_width_is_wider_for_one_or_two_and_unchanged_from_three() -> void:
	var cfg: Dictionary = UiConfig.run_ui()
	var narrow: float = float(cfg["option_subclass_width"])
	assert_float(RunPromptScreen.subclass_width(cfg, 1)).is_greater(narrow)
	assert_float(RunPromptScreen.subclass_width(cfg, 2)).is_greater(narrow)
	assert_float(RunPromptScreen.subclass_width(cfg, 3)).is_equal(narrow)
	assert_float(RunPromptScreen.subclass_width(cfg, 4)).is_equal(narrow)
