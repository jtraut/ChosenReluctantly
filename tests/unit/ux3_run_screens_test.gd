class_name Ux3RunScreensTest
extends GdUnitTestSuite
## UX3: the give-up relic modal keeps its scroll position through a hover (and a refill), shows at least two whole rows, and the slot-cooldown names say the slot and its key.

var _screen: RunPromptScreen


func before_test() -> void:
	RunConfig.reset_cache()


func _content(count: int, picked: Array[String] = []) -> Dictionary:
	var options: Array[Dictionary] = []
	for i in range(count):
		var id: String = "r%d" % i
		options.append({"id": "giveup:" + id, "kind": "giveup", "label": "Relic %d" % i, "detail": "Does a thing that takes a couple of lines to say, for sure.", "selected": picked.has(id),
				"enabled": true, "pool": "neutral", "tier_name": "Tier 1"})
	options.append({"id": "giveup_confirm", "kind": "giveup_confirm", "label": "Give these up", "enabled": picked.size() == 1, "reason": ""})
	options.append({"id": "giveup_cancel", "kind": "back", "label": "Cancel", "enabled": true})
	return {"title": "Too many relics", "line": "You hold more than you can carry.", "options": options, "relic": {"choice": "giveup", "incoming": {"name": "Hostile Takeover", "rule_text": "Rule."}}}


func _open(count: int) -> void:
	_screen = (load("res://scenes/ui/RunPromptScreen.tscn") as PackedScene).instantiate() as RunPromptScreen
	add_child(_screen)
	auto_free(_screen)
	await get_tree().process_frame
	_screen.show_content(_content(count))
	_screen.disarm()
	await get_tree().process_frame
	await get_tree().process_frame


func _cards() -> Array[RunOptionCard]:
	var out: Array[RunOptionCard] = []
	for child: Node in _screen.options_box.get_children():
		var card := child as RunOptionCard
		if card != null:
			out.append(card)
	return out


func test_hovering_a_relic_does_not_move_the_scroll() -> void:
	await _open(12)
	var scroll: ScrollContainer = _screen.scroll
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	assert_float(bar.max_value - bar.page).is_greater(50.0)  # the list does scroll
	scroll.scroll_vertical = 40
	await get_tree().process_frame
	var before: int = scroll.scroll_vertical
	var cards: Array[RunOptionCard] = _cards()
	# A card cut off at the bottom edge: hovering it used to scroll it fully into view (follow_focus on the hover's grab_focus).
	var cut: RunOptionCard = null
	for card: RunOptionCard in cards:
		var top: float = card.global_position.y
		var bottom: float = top + card.size.y * card.get_global_transform().get_scale().y
		var view_bottom: float = scroll.global_position.y + scroll.size.y * scroll.get_global_transform().get_scale().y
		if top < view_bottom and bottom > view_bottom + 4.0:
			cut = card
			break
	assert_object(cut).is_not_null()
	cut._on_hover()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(scroll.scroll_vertical).is_equal(before)
	assert_bool(cut.has_focus()).is_true()
	assert_bool(scroll.follow_focus).is_true()  # keyboard and controller focus still follow


func test_keyboard_focus_still_scrolls_the_focused_relic_into_view() -> void:
	await _open(12)
	var scroll: ScrollContainer = _screen.scroll
	scroll.scroll_vertical = 0
	await get_tree().process_frame
	var cards: Array[RunOptionCard] = _cards()
	cards[cards.size() - 3].grab_focus()  # a relic in the last row (the card list ends with Confirm and Cancel only if they are in the grid; they sit in the footer)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(scroll.scroll_vertical).is_greater(0)


func test_a_refill_keeps_the_scroll_position() -> void:
	await _open(12)
	var scroll: ScrollContainer = _screen.scroll
	scroll.scroll_vertical = 60
	await get_tree().process_frame
	var picked: Array[String] = ["r0"]
	_screen.show_content(_content(12, picked))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(scroll.scroll_vertical).is_equal(60)


func test_at_least_two_whole_relic_rows_show_at_1152x648() -> void:
	await _open(12)
	var cards: Array[RunOptionCard] = _cards()
	var view: Rect2 = Rect2(_screen.scroll.global_position, _screen.scroll.size * _screen.scroll.get_global_transform().get_scale())
	var whole_rows: int = 0
	for i in range(0, cards.size(), 3):
		var rect: Rect2 = Rect2(cards[i].global_position, cards[i].size * cards[i].get_global_transform().get_scale())
		if rect.position.y >= view.position.y - 1.0 and rect.end.y <= view.end.y + 1.0:
			whole_rows += 1
	if get_viewport().get_visible_rect().size.y <= 720.0:
		assert_int(whole_rows).is_greater_equal(2)


func test_every_slot_cooldown_name_says_the_slot_and_its_key() -> void:
	var keys: Dictionary = {"attack_single": "(Q)", "attack_aoe": "(E)", "utility": "(F)", "movement": "(Ctrl)", "recovery": "(R)"}
	var names: Dictionary = RunConfig.ui()["event"]["stat_names"]
	var hq: Dictionary = RunConfig.ui()["hq"]
	for slot: String in keys:
		var stat: String = "slot_cooldown." + slot
		assert_str(String(names[stat])).contains("slot " + String(keys[slot]))
		assert_str(HqView.stat_name(stat, hq, false)).contains("slot " + String(keys[slot]))
		assert_str(HqView.stat_name(stat, hq, true)).contains(String(keys[slot]))
