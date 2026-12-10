class_name Sc1cSubclassScreenTest
extends GdUnitTestSuite
## SC1c: the subclass pick screen. It builds from a model of 1-4 options, shows the skip only when the model has it, walks focus in order, fits at 1152x648 and 1366x768, and its card peek is a fixed choice that draws no random number.

const VALID_DIR := "res://tests/fixtures/subclasses_valid"
const WIZARD_DIR := "res://tests/fixtures/subclasses_sc1b_wizard"
const POOLS: Array[String] = ["test_rogue_assassin", "test_fire_pyro", "test_wizard_arcanist"]


func before_test() -> void:
	RunConfig.reset_cache()


func after_test() -> void:
	SubclassDatabase.reset()
	CardDatabase.load_all()
	RunConfig.reset_cache()
	GamePause.reset()


func _pools() -> Dictionary:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table["test_rogue_assassin"] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Assassin", "frame_color": "#d9b48a"}
	table["test_fire_pyro"] = {"kind": "subclass", "parent": "fire", "display_name": "Test Pyro", "frame_color": "#ff6a1f"}
	table["test_wizard_arcanist"] = {"kind": "subclass", "parent": "wizard", "display_name": "Test Arcanist", "frame_color": "#8a9ad9"}
	return table


func _load(dir: String) -> void:
	var template: Dictionary = CardDatabase.get_card("rogue_quick_slash").duplicate(true)
	for pool: String in POOLS:
		for suffix: String in ["a", "b", "c", "d"]:
			var card: Dictionary = template.duplicate(true)
			card["id"] = "%s_%s" % [pool, suffix]
			card["pool"] = pool
			card["rarity"] = "rare" if suffix == "a" else "common"  # so the peek's rarity order is visible
			CardDatabase._cards[String(card["id"])] = card
	assert_array(SubclassDatabase.load_all(dir, _pools())).is_empty()


## The pick's options for `ids` (a held-nothing rogue or wizard), through the real SubclassPick model.
func _options(ids: Array[String], character: String = "rogue") -> Array[Dictionary]:
	var deck: Array[String] = []
	var state: RunState = RunState.new_run(1, deck, 3, character)
	state.pending = RunState.PENDING_SUBCLASS
	state.offer = ids
	var ctx: Dictionary = RunChoices.shipped_context([])
	return SubclassPick.options(state, ctx)


func _open(options: Array[Dictionary], size: Vector2i = Vector2i(1152, 648)) -> RunPromptScreen:
	var sub := SubViewport.new()
	sub.size = size
	add_child(sub)
	auto_free(sub)
	var screen: RunPromptScreen = (load("res://scenes/ui/RunPromptScreen.tscn") as PackedScene).instantiate() as RunPromptScreen
	sub.add_child(screen)
	await get_tree().process_frame
	screen.show_content({"title": "Choose a subclass", "line": "Pick one.", "options": options, "rejects_remaining": 3, "rejects_max": 3})
	screen.disarm()
	await get_tree().process_frame
	await get_tree().process_frame
	return screen


func _tiles(screen: RunPromptScreen) -> Array[RunOptionCard]:
	var out: Array[RunOptionCard] = []
	for child: Node in screen.options_box.get_children():
		if child is RunOptionCard:
			out.append(child as RunOptionCard)
	return out


func _four() -> Array[Dictionary]:
	var options: Array[Dictionary] = _options(["test_assassin", "test_cleric", "test_pyro"])
	var extra: Dictionary = options[0].duplicate()
	extra["id"] = "subclass:fourth"
	options.append(extra)
	return options


func test_builds_from_one_to_four_options() -> void:
	_load(VALID_DIR)
	var all: Array[Dictionary] = _four()
	for count in range(1, 5):
		var screen: RunPromptScreen = await _open(all.slice(0, count))
		var tiles: Array[RunOptionCard] = _tiles(screen)
		assert_int(tiles.size()).is_equal(count)
		for tile: RunOptionCard in tiles:
			assert_int(tile.look).is_equal(RunOptionCard.Look.SUBCLASS)
			assert_int(tile.peek_rows.size()).is_equal(3)
			assert_bool(tile.concept_label != null).is_true()
			assert_bool(tile.detail_label.text != "").is_true()
		screen.get_parent().queue_free()


func test_side_badge_uses_the_parents_name_and_differs_by_shape() -> void:
	_load(VALID_DIR)
	var screen: RunPromptScreen = await _open(_options(["test_assassin", "test_pyro"]))
	var tiles: Array[RunOptionCard] = _tiles(screen)
	assert_str(tiles[0].title_label.text).is_equal("Test Assassin")  # no baked "(Class)"
	assert_str((tiles[0].side_tag.get_child(0) as Label).text).is_equal("Class")
	assert_str((tiles[1].side_tag.get_child(0) as Label).text).is_equal("Element")
	var filled: StyleBoxFlat = tiles[0].side_tag.get_theme_stylebox("panel") as StyleBoxFlat
	var outlined: StyleBoxFlat = tiles[1].side_tag.get_theme_stylebox("panel") as StyleBoxFlat
	assert_float(filled.bg_color.a).is_equal(1.0)
	assert_float(outlined.bg_color.a).is_equal(0.0)  # outline vs fill: not colour alone


func test_skip_only_when_the_model_has_it() -> void:
	_load(VALID_DIR)
	var three: Array[Dictionary] = _options(["test_assassin", "test_cleric", "test_pyro"])
	var screen: RunPromptScreen = await _open(three)
	assert_bool(screen.footer_box.visible).is_false()
	assert_int(_tiles(screen).size()).is_equal(3)
	screen.get_parent().queue_free()
	var one: Array[Dictionary] = _options(["test_assassin"])
	assert_str(String(one[one.size() - 1]["id"])).is_equal("subclass_skip")
	var screen_one: RunPromptScreen = await _open(one)
	assert_bool(screen_one.footer_box.visible).is_true()
	assert_int(screen_one.footer_box.get_child_count()).is_equal(1)
	assert_int((screen_one.footer_box.get_child(0) as RunOptionCard).look).is_equal(RunOptionCard.Look.SKIP_FREE)
	assert_int(_tiles(screen_one).size()).is_equal(1)  # the skip is not an option panel


func test_focus_starts_on_the_first_panel_and_walks_in_order() -> void:
	_load(VALID_DIR)
	var screen: RunPromptScreen = await _open(_options(["test_assassin", "test_cleric", "test_pyro"]))
	var tiles: Array[RunOptionCard] = _tiles(screen)
	assert_bool(tiles[0].has_focus()).is_true()
	assert_object(tiles[0].get_node(tiles[0].focus_neighbor_right)).is_same(tiles[1])
	assert_object(tiles[1].get_node(tiles[1].focus_neighbor_right)).is_same(tiles[2])
	assert_object(tiles[2].get_node(tiles[2].focus_neighbor_right)).is_same(tiles[2])
	assert_object(tiles[1].get_node(tiles[1].focus_neighbor_left)).is_same(tiles[0])


func test_focus_reaches_the_skip_below_and_comes_back() -> void:
	_load(VALID_DIR)
	var screen: RunPromptScreen = await _open(_options(["test_assassin"]))
	var tile: RunOptionCard = _tiles(screen)[0]
	var skip: RunOptionCard = screen.footer_box.get_child(0) as RunOptionCard
	assert_object(tile.get_node(tile.focus_neighbor_bottom)).is_same(skip)
	assert_object(skip.get_node(skip.focus_neighbor_top)).is_same(tile)


func test_hover_takes_focus_without_a_scroll_jump() -> void:
	_load(VALID_DIR)
	var screen: RunPromptScreen = await _open(_options(["test_assassin", "test_cleric", "test_pyro"]))
	var tiles: Array[RunOptionCard] = _tiles(screen)
	assert_bool(screen.scroll.follow_focus and screen._scrolls()).is_false()  # a pick never scrolls, so a hover has nothing to jump
	tiles[2].mouse_entered.emit()
	assert_bool(tiles[2].has_focus()).is_true()


func test_panels_fit_the_window_at_both_target_sizes() -> void:
	_load(VALID_DIR)
	var all: Array[Dictionary] = _four()
	for size: Vector2i in [Vector2i(1152, 648), Vector2i(1366, 768)]:
		for count in [2, 3, 4]:
			var options: Array[Dictionary] = all.slice(0, count)
			if count == 2:
				options = [all[0], all[2]]
			var screen: RunPromptScreen = await _open(options, size)
			var rect: Rect2 = Rect2(screen.panel.global_position, screen.panel.size * screen.panel.scale)
			var view: Rect2 = Rect2(Vector2.ZERO, Vector2(size))
			assert_bool(view.encloses(rect.grow(-1.0))).override_failure_message("%d options at %s: panel %s outside %s" % [count, size, rect, view]).is_true()
			for tile: RunOptionCard in _tiles(screen):
				var tile_rect: Rect2 = Rect2(tile.global_position, tile.size * tile.get_global_transform().get_scale())
				assert_bool(rect.encloses(tile_rect.grow(-1.0))).is_true()
			screen.get_parent().queue_free()


func test_the_peek_is_fixed_by_rarity_then_id_and_draws_no_rng() -> void:
	_load(VALID_DIR)
	var ids: Array[String] = SubclassPeek.peek_ids("test_rogue_assassin", 3)
	assert_array(ids).is_equal(["test_rogue_assassin_b", "test_rogue_assassin_c", "test_rogue_assassin_d"])  # commons by id first; the rare one (a) comes last
	assert_array(SubclassPeek.peek_ids("test_rogue_assassin", 3)).is_equal(ids)
	assert_array(SubclassPeek.peek_ids("test_rogue_assassin", 9)).has_size(4)
	assert_array(SubclassPeek.peek_ids("no_such_pool", 3)).is_empty()
	var deck: Array[String] = []
	var state: RunState = RunState.new_run(7, deck, 3, "rogue")
	var stream_before: int = state.stream_index()
	var ctx: Dictionary = RunChoices.shipped_context([])
	seed(12345)
	var next_expected: int = randi()
	seed(12345)
	var option: Dictionary = _options(["test_assassin"])[0]
	var enriched: Dictionary = SubclassPeek.enrich(option, 3, ctx)
	assert_int(randi()).is_equal(next_expected)  # the global generator did not move
	assert_int(state.stream_index()).is_equal(stream_before)
	assert_int((enriched["peek"] as Array).size()).is_equal(3)
	assert_str(String(enriched["concept"])).is_equal(String(option["concept"]))  # SC2d: read from the model, not looked up
	assert_str(String(enriched["concept"])).is_not_empty()
	assert_str(String(enriched["name"])).is_equal("Test Assassin")


func test_the_card_offer_names_the_new_subclass() -> void:
	_load(VALID_DIR)
	var texts: Dictionary = RunConfig.ui()["subclass"]
	var model: Dictionary = {"choice": "reward", "offer_rarity": "subclass", "options": [{"card_id": "test_rogue_assassin_a", "subclass_id": "test_assassin"}, {"card_id": ""}]}
	var named: Dictionary = SubclassPeek.named_offer_texts(model, texts)
	assert_str(String(named["title"])).contains("Test Assassin")
	assert_str(String(named["line"])).contains("Test Assassin")
	model["offer_rarity"] = "rare"
	assert_dict(SubclassPeek.named_offer_texts(model, texts)).is_empty()  # an ordinary reward keeps its words
	model["offer_rarity"] = "subclass"
	model["options"] = [{"card_id": "rogue_quick_slash", "subclass_id": ""}]
	assert_dict(SubclassPeek.named_offer_texts(model, texts)).is_empty()  # no subclass holds the card: the model's words stand


func test_the_wizard_single_option_model_has_a_skip() -> void:
	_load(WIZARD_DIR)
	var options: Array[Dictionary] = _options(["test_arcanist"], "wizard")
	assert_int(options.size()).is_equal(2)
	assert_str(String(options[1]["kind"])).is_equal("subclass_skip")


func test_a_click_picks_the_panel_and_the_skip_and_the_hint_mentions_the_arrows() -> void:
	_load(VALID_DIR)
	var screen: RunPromptScreen = await _open(_options(["test_assassin"]))
	var picked: Array[String] = []
	screen.option_chosen.connect(func(option_id: String) -> void: picked.append(option_id))
	assert_bool(screen.keys_label.visible).is_true()  # one panel plus the skip: the arrows have somewhere to go
	_tiles(screen)[0].pressed.emit()
	(screen.footer_box.get_child(0) as RunOptionCard).pressed.emit()
	assert_array(picked).is_equal(["subclass:test_assassin", "subclass_skip"])
	var screen_three: RunPromptScreen = await _open(_options(["test_assassin", "test_cleric", "test_pyro"]))
	assert_bool(screen_three.keys_label.visible).is_true()
