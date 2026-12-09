class_name Sc1cQaTest
extends GdUnitTestSuite
## SC1c qa: layout with real-length text (a 120-character passive and a 200+ character concept, long names), focus walking at 3 and 4 options (no skip) and with a skip, the controller mapping,
## no random number drawn by the screen, and the card offer's subclass inference (shared pool, mixed pools).

const LONG_DIR := "res://tests/fixtures/subclasses_sc1c_long"
const VALID_DIR := "res://tests/fixtures/subclasses_valid"
const LONG_POOLS: Array[String] = ["test_long_rogue_a", "test_long_rogue_b", "test_long_fire_a", "test_long_fire_b"]
const LONG_IDS: Array[String] = ["long_assassin", "long_cleric", "long_pyro", "long_smoulder"]


func before_test() -> void:
	RunConfig.reset_cache()


func after_test() -> void:
	SubclassDatabase.reset()
	CardDatabase.load_all()
	RunConfig.reset_cache()
	GamePause.reset()


func _pools() -> Dictionary:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	for pool: String in LONG_POOLS:
		table[pool] = {"kind": "subclass", "parent": "rogue" if pool.contains("rogue") else "fire", "display_name": pool, "frame_color": "#d9b48a"}
	table["test_rogue_assassin"] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Assassin", "frame_color": "#d9b48a"}
	table["test_fire_pyro"] = {"kind": "subclass", "parent": "fire", "display_name": "Test Pyro", "frame_color": "#ff6a1f"}
	return table


func _load_long() -> void:
	var template: Dictionary = CardDatabase.get_card("rogue_quick_slash").duplicate(true)
	for pool: String in LONG_POOLS:
		for suffix: String in ["a", "b", "c", "d"]:
			var card: Dictionary = template.duplicate(true)
			card["id"] = "%s_%s" % [pool, suffix]
			card["name"] = "Retroactively Approved Expense %s" % suffix.to_upper()  # a long real-style name
			card["pool"] = pool
			CardDatabase._cards[String(card["id"])] = card
	assert_array(SubclassDatabase.load_all(LONG_DIR, _pools())).is_empty()


func _long_options(count: int) -> Array[Dictionary]:
	var deck: Array[String] = []
	var state: RunState = RunState.new_run(1, deck, 3, "rogue")
	state.pending = RunState.PENDING_SUBCLASS
	var ids: Array[String] = []
	for i in range(count):
		ids.append(LONG_IDS[i])
	state.offer = ids
	return SubclassPick.options(state, RunChoices.shipped_context([]))


func _open(options: Array[Dictionary], size: Vector2i) -> RunPromptScreen:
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


## Every Label under `node`, recursively.
func _labels(node: Node, out: Array[Label]) -> void:
	for child: Node in node.get_children():
		if child is Label:
			out.append(child as Label)
		_labels(child, out)


func test_real_length_text_fits_at_2_3_4_options_and_both_sizes() -> void:
	_load_long()
	var one: Dictionary = SubclassDatabase.get_subclass("long_assassin")
	assert_int(String(one["concept"]).length()).is_greater(200)
	assert_int(String((one["passive"] as Dictionary)["rule_text"]).length()).is_between(100, 120)
	for size: Vector2i in [Vector2i(1152, 648), Vector2i(1366, 768)]:
		for count in [2, 3, 4]:
			var screen: RunPromptScreen = await _open(_long_options(count), size)
			var view: Rect2 = Rect2(Vector2.ZERO, Vector2(size))
			var panel_rect: Rect2 = Rect2(screen.panel.global_position, screen.panel.size * screen.panel.scale)
			var tag: String = "%d options at %s (fit scale %.2f)" % [count, size, screen.panel.scale.x]
			assert_bool(view.encloses(panel_rect.grow(-1.0))).override_failure_message("%s: panel %s outside %s" % [tag, panel_rect, view]).is_true()
			for tile: RunOptionCard in _tiles(screen):
				var tile_rect: Rect2 = Rect2(tile.global_position, tile.size * tile.get_global_transform().get_scale())
				assert_bool(panel_rect.encloses(tile_rect.grow(-1.0))).override_failure_message("%s: tile %s outside panel %s" % [tag, tile_rect, panel_rect]).is_true()
				# nothing inside the tile pokes out of it (a long name or a wide slot label would)
				var labels: Array[Label] = []
				_labels(tile, labels)
				for label: Label in labels:
					if not label.is_visible_in_tree() or label.text == "":
						continue
					var rect: Rect2 = Rect2(label.global_position, label.size * label.get_global_transform().get_scale())
					assert_bool(tile_rect.grow(1.5).encloses(rect)).override_failure_message("%s: label '%s' %s outside tile %s" % [tag, label.text.left(30), rect, tile_rect]).is_true()
					# the label shows all its text: no more wrapped lines than its height can hold
					assert_bool(label.get_line_count() <= label.get_visible_line_count() or label.size.y >= label.get_minimum_size().y - 1.0).override_failure_message("%s: label '%s' clipped" % [tag, label.text.left(30)]).is_true()
			screen.get_parent().queue_free()


func test_down_with_no_skip_stays_on_the_panel_at_3_and_4_options() -> void:
	_load_long()
	for count in [3, 4]:
		var screen: RunPromptScreen = await _open(_long_options(count), Vector2i(1152, 648))
		var tiles: Array[RunOptionCard] = _tiles(screen)
		for i in range(tiles.size()):
			var below: Control = tiles[i].find_valid_focus_neighbor(SIDE_BOTTOM)  # null = nothing there, the focus stays
			assert_bool(below == null or below == tiles[i]).override_failure_message("%d options: Down from panel %d goes to panel %d" % [count, i, tiles.find(below)]).is_true()
			var above: Control = tiles[i].find_valid_focus_neighbor(SIDE_TOP)
			assert_bool(above == null or above == tiles[i]).override_failure_message("%d options: Up from panel %d goes to panel %d" % [count, i, tiles.find(above)]).is_true()
		screen.get_parent().queue_free()


func test_left_and_right_do_not_wrap_at_either_end() -> void:
	_load_long()
	var screen: RunPromptScreen = await _open(_long_options(4), Vector2i(1152, 648))
	var tiles: Array[RunOptionCard] = _tiles(screen)
	assert_object(tiles[0].find_valid_focus_neighbor(SIDE_LEFT)).is_same(tiles[0])
	assert_object(tiles[3].find_valid_focus_neighbor(SIDE_RIGHT)).is_same(tiles[3])
	for i in range(3):
		assert_object(tiles[i].find_valid_focus_neighbor(SIDE_RIGHT)).is_same(tiles[i + 1])
		assert_object(tiles[i + 1].find_valid_focus_neighbor(SIDE_LEFT)).is_same(tiles[i])


func test_the_skip_is_reached_by_down_from_every_panel_and_up_returns_to_the_first() -> void:
	_load_long()
	var options: Array[Dictionary] = _long_options(1)
	assert_str(String(options[options.size() - 1]["id"])).is_equal("subclass_skip")
	var screen: RunPromptScreen = await _open(options, Vector2i(1152, 648))
	var tile: RunOptionCard = _tiles(screen)[0]
	var skip: RunOptionCard = screen.footer_box.get_child(0) as RunOptionCard
	assert_object(tile.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(skip)
	assert_object(skip.find_valid_focus_neighbor(SIDE_TOP)).is_same(tile)
	for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
		assert_object(skip.find_valid_focus_neighbor(side)).is_same(skip)  # nothing beside or below the skip


func test_the_ui_actions_the_screen_relies_on_have_keyboard_and_pad_events() -> void:
	# The screen uses Godot's ui_left/right/up/down/accept through focus neighbours; the pad is mapped only if those actions carry joypad events.
	# ui_accept is checked for a key only: Godot 4.7's default ui_accept is Enter, Kp Enter and Space, with NO pad button (project-wide, see the review), so "A picks" is not true on a pad for any menu.
	for action: String in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept"]:
		assert_bool(InputMap.has_action(action)).is_true()
		var has_key: bool = false
		var has_pad: bool = false
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				has_key = true
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				has_pad = true
		assert_bool(has_key).override_failure_message("%s has no key event" % action).is_true()
		if action != "ui_accept":
			assert_bool(has_pad).override_failure_message("%s has no pad event" % action).is_true()


func test_showing_the_pick_and_the_named_offer_draws_no_global_random_number() -> void:
	_load_long()
	seed(2024)
	var expected: Array[int] = [randi(), randi(), randi()]
	seed(2024)
	var screen: RunPromptScreen = await _open(_long_options(4), Vector2i(1152, 648))
	screen.get_parent().queue_free()
	var model: Dictionary = {"choice": "reward", "offer_rarity": "subclass", "title": "x", "line": "y", "options": [], "rejects_remaining": 3, "rejects_max": 3}
	var card_options: Array = []
	for suffix: String in ["a", "b", "c"]:
		card_options.append(RunChoices.card_option("card:test_long_rogue_a_%s" % suffix, "card", "test_long_rogue_a_%s" % suffix, RunChoices.shipped_context([])))
	model["options"] = card_options
	var named: Dictionary = SubclassPeek.named_offer_texts(model, RunConfig.ui()["subclass"])
	assert_bool(named.is_empty()).is_false()
	var actual: Array[int] = [randi(), randi(), randi()]
	assert_array(actual).is_equal(expected)


func test_the_card_offer_name_inference_in_ambiguous_cases() -> void:
	# Characterisation (not a defect on shipped data, which has no subclass): the name comes from the FIRST offered card's pool, matched to the FIRST subclass id owning that pool.
	# VALID_DIR has test_assassin and test_cleric on one pool, so a pick of the cleric would be named "Test Assassin". And a first card from a pool no subclass owns ends the search with no name.
	var template: Dictionary = CardDatabase.get_card("rogue_quick_slash").duplicate(true)
	template["id"] = "test_rogue_assassin_a"
	template["pool"] = "test_rogue_assassin"
	CardDatabase._cards["test_rogue_assassin_a"] = template
	assert_array(SubclassDatabase.load_all(VALID_DIR, _pools())).is_empty()
	assert_str(SubclassDatabase.pool_of("test_cleric")).is_equal(SubclassDatabase.pool_of("test_assassin"))
	assert_str(SubclassPeek.subclass_of_card("test_rogue_assassin_a")).is_equal("test_assassin")  # also what a cleric pick's offer would resolve to
	var model: Dictionary = {"choice": "reward", "offer_rarity": "subclass", "options": [{"card_id": "rogue_quick_slash"}, {"card_id": "test_rogue_assassin_a"}]}
	assert_dict(SubclassPeek.named_offer_texts(model, RunConfig.ui()["subclass"])).is_empty()  # first card unowned by any subclass: later cards are not tried
