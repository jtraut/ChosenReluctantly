class_name Sc3eReadabilityTest
extends GdUnitTestSuite
## SC3e: the stolen tag on a reward card, and the two-option Rogue pick's layout with the shipped Assassin and Thief.

const PROMPT_SCENE := "res://scenes/ui/RunPromptScreen.tscn"


func after() -> void:
	GamePause.reset()


func _card(extra: Dictionary) -> RunOptionCard:
	var opt: Dictionary = RunChoices.card_option("card:wizard_hostile_feedback", "card", "wizard_hostile_feedback", RunChoices.shipped_context([]))
	opt.merge(extra, true)
	var card := RunOptionCard.new()
	card.setup(opt, RunOptionCard.Look.CARD, 268.0, UiConfig.run_ui(), 1.0, {"texts": RunConfig.ui()["option"]})
	add_child(card)
	auto_free(card)
	return card


func _label_texts(node: Node) -> PackedStringArray:
	var out: PackedStringArray = []
	for child: Node in node.find_children("*", "Label", true, false):
		out.append((child as Label).text)
	return out


func test_a_stolen_card_names_the_class_it_came_from() -> void:
	var card: RunOptionCard = _card({"stolen": true, "source_pool": "wizard"})
	assert_object(card.stolen_tag).is_not_null()
	assert_array(_label_texts(card.stolen_tag)).contains_exactly(["Stolen from Wizard"])


func test_an_ordinary_card_has_no_stolen_tag() -> void:
	assert_object(_card({}).stolen_tag).is_null()


## The pick as the game shows it, in a viewport of `size`.
func _pick(klass: String, ids: Array[String], size: Vector2i) -> RunPromptScreen:
	var sub := SubViewport.new()
	sub.size = size
	add_child(sub)
	auto_free(sub)
	var screen: RunPromptScreen = (load(PROMPT_SCENE) as PackedScene).instantiate()
	sub.add_child(screen)
	var deck: Array[String] = []
	var state: RunState = RunState.new_run(1, deck, 3, klass)
	state.offer = ids
	state.pending = RunState.PENDING_SUBCLASS
	screen.show_choice(RunChoices.model(state, RunChoices.shipped_context([])))
	for i in range(8):
		await get_tree().process_frame
	return screen


func test_the_rogue_pick_is_two_wide_panels_with_text_of_11_px_or_more() -> void:
	for size: Vector2i in [Vector2i(1152, 648), Vector2i(1366, 768)]:
		var screen: RunPromptScreen = await _pick("rogue", ["assassin", "thief"] as Array[String], size)
		var tiles: Array[Node] = screen.find_children("*", "Button", true, false).filter(func(n: Node) -> bool: return n is RunOptionCard and (n as RunOptionCard).look == RunOptionCard.Look.SUBCLASS)
		assert_int(tiles.size()).is_equal(2)
		var smallest: int = 999
		for label: Node in (tiles[0] as Node).find_children("*", "Label", true, false) + (tiles[1] as Node).find_children("*", "Label", true, false):
			smallest = mini(smallest, (label as Label).get_theme_font_size("font_size"))
		assert_float(float(smallest) * screen.fit_factor()).is_greater_equal(11.0)
		var panel: Control = screen.get("panel") as Control
		var used: Vector2 = panel.get_combined_minimum_size() * screen.fit_factor()
		assert_float(used.x).is_less_equal(float(size.x))
		assert_float(used.y).is_less_equal(float(size.y))
		for child: Node in screen.find_children("*", "Button", true, false):
			assert_str(str((child as Button).get("option").get("kind", "")) if child is RunOptionCard else "").is_not_equal("subclass_skip")


func test_the_wizards_lone_pick_keeps_its_skip() -> void:
	var screen: RunPromptScreen = await _pick("wizard", ["battlemage"] as Array[String], Vector2i(1152, 648))
	var kinds: Array[String] = []
	for child: Node in screen.find_children("*", "Button", true, false):
		if child is RunOptionCard:
			kinds.append(String((child as RunOptionCard).option.get("kind", "")))
	assert_array(kinds).contains_exactly(["subclass", "subclass_skip"])
	assert_float(screen.fit_factor()).is_greater_equal(0.85)


func test_the_subclass_layout_keys_have_defaults_and_are_checked() -> void:
	assert_array(UiConfig.validate_subclass_layout(UiConfig.DEFAULT_RUN_UI)).is_empty()
	assert_array(UiConfig.validate_subclass_layout(UiConfig.run_ui())).is_empty()
	var bad: Dictionary = UiConfig.DEFAULT_RUN_UI.duplicate(true)
	bad["option_subclass_wide_widths"] = [820, "wide"]
	bad["subclass_two_column_min_inner"] = -1
	assert_int(UiConfig.validate_subclass_layout(bad).size()).is_equal(2)
