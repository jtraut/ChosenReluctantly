class_name Meta3cUxTest
extends GdUnitTestSuite
## META3c (ux): the HQ polish. The build summary and its totals, the explainer and the stat labels, the one wallet line, the focus that follows the layout, the dimmed
## "coming later" tab, and the start screen's focus return after HQ. Files live under user://tests/ only; the real profile and loadouts are never touched.

const STORE_PATH := "user://tests/meta3c_ux_loadouts.json"
const PROFILE_PATH := "user://tests/meta3c_ux_profile.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	CardDatabase.load_all()
	RelicDatabase.load_all()
	MetaConfig.reset()
	TreeDatabase.reset()
	RunConfig.reset_cache()
	_wipe()


func after_test() -> void:
	_wipe()
	LoadoutSession.reset()
	TreeDatabase.reset()
	MetaConfig.reset()
	RunConfig.reset_cache()


func _wipe() -> void:
	for base: String in [STORE_PATH, PROFILE_PATH]:
		for suffix: String in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(base + suffix):
				DirAccess.remove_absolute(base + suffix)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _session(picks: Array[String] = [], class_id: String = "rogue") -> void:
	var profile := PlayerProfile.new(PROFILE_PATH)
	profile.shares_wallet = 400
	profile.write()
	var store := LoadoutStore.new(STORE_PATH)
	var entry: Dictionary = LoadoutCheck.make_entry("Bleed Out", CharacterDatabase.starting_deck(class_id))
	if not picks.is_empty():
		entry["passive_allocation"] = {"version": 2, "trees": {class_id: picks.duplicate()}}
	assert_array(store.save_entry(class_id, 0, entry)).is_empty()
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE_PATH
	LoadoutSession.profile_path_named = true
	LoadoutSession.loadouts_path = STORE_PATH
	LoadoutSession.loadouts_path_named = true


func _screen(size: Vector2i = Vector2i(1152, 648)) -> HqScreen:
	var holder := SubViewport.new()
	holder.size = size
	add_child(holder)
	auto_free(holder)
	var screen: HqScreen = HqScreen.open_for(holder, "rogue", 0)
	assert_object(screen).is_not_null()
	await _frames(3)
	return screen


func _texts() -> Dictionary:
	return RunConfig.ui().get("hq", {})


func _rogue_state(picks: Array[String]) -> Dictionary:
	var allocation: Dictionary = {} if picks.is_empty() else {"version": 2, "trees": {"rogue": picks.duplicate()}}
	return HqModel.new("rogue", "fire", allocation, 400).state()


func _pairs(state: Dictionary) -> Array:
	return [{"state": state["trees"][0], "data": TreeDatabase.get_tree("rogue")}]


func _name_of(id: String) -> String:
	return String(PassiveTree.nodes_by_id(TreeDatabase.get_tree("rogue"))[id]["name"])


# ---- the build summary ----

func test_the_summary_adds_up_the_owned_modifiers_and_names_the_notables() -> void:
	var picks: Array[String] = ["sv1", "sv2", "sv3", "sv_hp", "bl1", "bl2", "bl3", "bl_deep", "bl_n_deep"]
	var made: Dictionary = HqView.build_summary(_pairs(_rogue_state(picks)), _texts())
	var stats: Array = made["stats"]
	assert_array(stats).contains(["+4 max HP"])  # sv1 (+2) and sv_hp (+2) sum into one line
	assert_array(stats).contains(["+3 armor"])
	assert_array(stats).contains(["+3 Bleed max stacks"])  # bl_deep (+1) and bl_n_deep (+2)
	assert_array(stats).contains(["+4% card damage vs Bleed"])
	assert_array(stats).contains(["+5% Bleed damage"])
	assert_array(made["notables"]).contains_exactly([_name_of("bl_n_deep")])
	assert_array(made["keystones"]).is_empty()


func test_the_summary_is_empty_for_no_picks_and_the_free_start_node_adds_nothing() -> void:
	var made: Dictionary = HqView.build_summary(_pairs(_rogue_state([])), _texts())
	assert_array(made["stats"]).is_empty()
	assert_array(made["notables"]).is_empty()
	assert_array(made["keystones"]).is_empty()


func test_a_keystone_is_named_and_its_negative_modifiers_show_with_a_minus() -> void:
	var picks: Array[String] = ["bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "bl_k"]
	var made: Dictionary = HqView.build_summary(_pairs(_rogue_state(picks)), _texts())
	assert_array(made["keystones"]).contains_exactly([_name_of("bl_k")])
	assert_array(made["stats"]).contains(["-35% light attack damage", "-35% heavy attack damage"])


func test_the_screen_summary_updates_on_buy_refund_and_respec() -> void:
	_session()
	var screen: HqScreen = await _screen()
	assert_array(screen.summary_lines()).contains_exactly([String(_texts()["summary_empty"])])
	assert_bool(bool(screen.press_node("sv1")["ok"])).is_true()
	assert_array(screen.summary_lines()).contains_exactly(["+2 max HP"])
	assert_str(String(screen.summary_rows()[0]["text"])).is_equal("+2 max HP")
	assert_bool(bool(screen.press_node("sv2")["ok"])).is_true()
	assert_array(screen.summary_lines()).contains_exactly(["+3 armor", "+2 max HP"])  # largest first
	assert_bool(bool(screen.press_node("sv2")["ok"])).is_true()  # an owned node refunds
	assert_array(screen.summary_lines()).contains_exactly(["+2 max HP"])
	screen.respec_tree()
	assert_array(screen.summary_lines()).contains_exactly([String(_texts()["summary_empty"])])


func _fixture_picks() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/hq/loadouts_bleed.json"))
	var picks: Array[String] = []
	picks.assign((((parsed["classes"]["rogue"]["slots"][0] as Dictionary)["passive_allocation"] as Dictionary)["trees"] as Dictionary)["rogue"])
	return picks


func _is_bad_line(line: String) -> bool:
	# a penalty line: "-N% ..." on a higher-is-better stat, or "+N% ... cooldown/delay" on a lower-is-better one
	var cut: bool = line.contains("cooldown") or line.contains("delay")
	return line.begins_with("+") if cut else line.begins_with("-")


func test_the_capped_bleed_summary_shows_both_keystone_penalties_first_and_folds_only_gains() -> void:
	_session(_fixture_picks())
	var screen: HqScreen = await _screen()
	var lines: Array[String] = screen.summary_lines()
	assert_array(lines.slice(0, 2)).contains_exactly_in_any_order(["-31% light attack damage", "-31% heavy attack damage"])
	# the cooldown and delay cuts are gains, so they are not in the penalty block
	for line: String in lines.slice(0, 2):
		assert_bool(line.contains("cooldown") or line.contains("delay")).is_false()
	var made: Dictionary = HqView.build_summary(screen._tree_pairs(), _texts())
	assert_int(int(made["negatives"])).is_equal(2)
	# UX2: the notables and the keystone come right after the penalties, then the largest gain is visible, not folded
	assert_str(lines[2]).starts_with("Notables:")
	assert_str(lines[3]).starts_with("Keystone:")
	assert_str(lines[4]).is_equal(String((made["stats"] as Array)[2]))
	assert_array(lines).contains(["+30% Bleed damage"])
	var more: String = String(_texts()["summary_more"]) % ((made["stats"] as Array).size() - int(_texts()["summary_limit"]))
	assert_array(lines).contains([more])
	assert_int(lines.find(more)).is_greater(lines.find("+30% Bleed damage"))
	for folded: String in (made["stats"] as Array).slice(int(_texts()["summary_limit"])):
		assert_bool(_is_bad_line(folded)).is_false()


func test_a_positive_cooldown_or_delay_is_a_penalty_and_a_cut_is_a_gain() -> void:
	var texts: Dictionary = _texts()
	assert_bool(HqView.is_penalty("slot_cooldown.movement", 0.05, texts)).is_true()
	assert_bool(HqView.is_penalty("slot_cooldown.movement", -0.03, texts)).is_false()
	assert_bool(HqView.is_penalty("attack_interval.light", 0.07, texts)).is_true()
	assert_bool(HqView.is_penalty("attack_interval.light", -0.07, texts)).is_false()
	assert_bool(HqView.is_penalty("damage_mult", -0.1, texts)).is_true()
	assert_bool(HqView.is_penalty("damage_mult", 0.1, texts)).is_false()
	assert_bool(HqView.is_penalty("status_tick_rate.bleed", 0.1, texts)).is_false()


func test_more_penalties_than_the_limit_are_all_shown() -> void:
	_session(_fixture_picks())
	var screen: HqScreen = await _screen()
	var made: Dictionary = HqView.build_summary(screen._tree_pairs(), _texts())
	var negatives: int = int(made["negatives"])
	assert_int(negatives).is_greater_equal(2)
	screen._texts["summary_limit"] = 1  # fewer than the penalties
	var lines: Array[String] = screen.summary_lines()
	var shown: int = 0
	for line: String in lines:
		if line.begins_with("-"):
			shown += 1
	assert_int(shown).is_equal(negatives)
	assert_bool(lines.has(String(_texts()["summary_more"]) % ((made["stats"] as Array).size() - negatives))).is_true()


# ---- the explainer, the labels and the wallet line ----

func test_the_explainer_names_the_cap_in_shares_and_percent_and_has_no_cap_for_no_tree() -> void:
	var tree: Dictionary = (_rogue_state([])["trees"] as Array)[0]
	var line: String = HqView.explainer(tree, _texts())
	assert_str(line).contains(str(int(tree["cap"])))
	assert_str(line).contains(str(int(tree["full_cost"])))
	assert_str(line).contains("%d%%" % roundi(100.0 * float(int(tree["cap"])) / float(int(tree["full_cost"]))))
	var none: Dictionary = (HqModel.new("rogue", "water", {}, 400).state()["trees"] as Array)[1]  # META4b: Fire ships; Water has no tree yet
	assert_str(HqView.explainer(none, _texts())).is_equal(String(_texts()["explainer_none"]))


func test_a_small_node_label_is_its_modifier_in_a_few_characters_and_a_notable_has_none() -> void:
	var data: Dictionary = PassiveTree.nodes_by_id(TreeDatabase.get_tree("rogue"))
	assert_str(HqView.short_label(data["hr_hit"], _texts())).is_equal("+4% dmg")
	assert_str(HqView.short_label(data["sv1"], _texts())).is_equal("+2 HP")
	assert_str(HqView.short_label(data["hr1"], _texts())).is_equal("-3% Move (Ctrl) CD")
	assert_str(HqView.short_label(data["hr_n_hit"], _texts())).is_empty()  # triggers only
	for id: Variant in data:
		if String((data[id] as Dictionary)["kind"]) == "small":
			assert_bool(HqView.short_label(data[id], _texts()).length() <= 20).override_failure_message("%s: %s" % [id, HqView.short_label(data[id], _texts())]).is_true()


func test_an_unknown_stat_shows_its_raw_id_and_values_round_to_one_decimal() -> void:
	assert_str(HqView.stat_name("made_up.thing", _texts(), true)).is_equal("made_up.thing")
	assert_str(HqView.value_text(0.025, "multiplicative")).is_equal("+2.5%")
	assert_str(HqView.value_text(-0.3, "multiplicative")).is_equal("-30%")
	assert_str(HqView.value_text(2.0, "additive")).is_equal("+2")


func test_the_wallet_is_one_line_with_the_wallet_what_is_used_and_what_is_left() -> void:
	var picks: Array[String] = ["sv1", "sv2"]
	var state: Dictionary = _rogue_state(picks)
	var line: String = HqView.wallet_line(state, _texts())
	assert_str(line).contains("400").contains("20").contains("380")
	_session(picks)
	var screen: HqScreen = await _screen()
	assert_str(screen._budget_label.text).is_equal("\n".join(PackedStringArray(HqView.wallet_lines(state, _texts()))))  # META5b: the wallet readout is wallet_lines (one line, or two when Benefits hold shares)


func test_small_nodes_draw_their_labels_at_1152_by_648_and_the_notables_do_not() -> void:
	_session()
	var screen: HqScreen = await _screen()
	var sv1: HqScreen.NodeButton = screen.node_buttons()["sv1"]
	assert_str(sv1.stat_label).is_equal("+2 HP")
	assert_str((screen.node_buttons()["bl_n_deep"] as HqScreen.NodeButton).stat_label).is_empty()


# ---- the tab that is not built yet ----

func test_a_scope_with_no_tree_is_a_dimmed_tab_with_a_coming_later_note() -> void:
	_session()
	TreeDatabase.load_all()
	TreeDatabase._trees.erase("fire")  # META4b: Fire ships, so hide it to get a tree-less scope (Water has none yet)
	var screen: HqScreen = await _screen()
	assert_float(screen._tab_buttons[1].modulate.a).is_less(1.0)
	assert_float(screen._tab_buttons[0].modulate.a).is_equal(1.0)
	assert_str(screen._tab_buttons[1].text).contains("no tree yet")
	assert_str(String(_texts()["tab_none_note"])).contains("Coming later")


# ---- focus by layout ----

func _placed(tree: Dictionary, area: Vector2) -> Dictionary:
	var centres: Dictionary = {}
	var fractions: Dictionary = HqView.layout(tree["nodes"])
	for id: Variant in fractions:
		centres[id] = (fractions[id] as Vector2) * area
	return centres


func _links(tree: Dictionary) -> Dictionary:
	var links: Dictionary = {}
	for node: Dictionary in (tree["nodes"] as Array):
		links[String(node["id"])] = node["links"]
	return links


func test_focus_neighbours_follow_the_branches_and_lanes_with_no_jumps() -> void:
	var tree: Dictionary = (_rogue_state([])["trees"] as Array)[0]
	var reach: Dictionary = HqView.neighbours(_placed(tree, Vector2(700.0, 420.0)), _links(tree))
	assert_str(String(reach["hr1"]["right"])).is_equal("hr2")  # along a branch
	assert_str(String(reach["hr2"]["left"])).is_equal("hr1")
	assert_str(String(reach["hr1"]["left"])).is_equal("start")
	assert_array(["hr_hit", "hr_run"]).contains([String(reach["hr3"]["right"])])  # a fork's parent reaches one of its two lanes
	assert_str(String(reach["hr_hit"]["down"])).is_equal("hr_run")  # between the two lanes of a fork
	assert_str(String(reach["hr_run"]["up"])).is_equal("hr_hit")
	assert_str(String(reach["hr_n_hit"]["right"])).is_empty()  # the end of a lane stays the end: no hop to another branch
	assert_str(String(reach["hr_hit"]["right"])).is_equal("hr_n_hit")
	assert_str(String(reach["hr_hit"]["left"])).is_equal("hr3")
	assert_str(String(reach["hr1"]["up"])).is_empty()  # the first lane has nothing above
	var centres: Dictionary = _placed(tree, Vector2(700.0, 420.0))
	for id: Variant in reach:
		var here: Vector2 = centres[id]
		var ways: Dictionary = reach[id]
		if String(ways["right"]) != "":
			assert_bool((centres[String(ways["right"])] as Vector2).x > here.x).is_true()
		if String(ways["left"]) != "":
			assert_bool((centres[String(ways["left"])] as Vector2).x < here.x).is_true()
		if String(ways["down"]) != "":
			assert_bool((centres[String(ways["down"])] as Vector2).y > here.y).is_true()
		if String(ways["up"]) != "":
			assert_bool((centres[String(ways["up"])] as Vector2).y < here.y).is_true()


func test_the_same_layout_always_gives_the_same_neighbours() -> void:
	var tree: Dictionary = (_rogue_state([])["trees"] as Array)[0]
	var first: Dictionary = HqView.neighbours(_placed(tree, Vector2(700.0, 420.0)), _links(tree))
	assert_dict(HqView.neighbours(_placed(tree, Vector2(700.0, 420.0)), _links(tree))).is_equal(first)


func test_the_screens_node_buttons_use_the_layout_neighbours_and_the_tree_edges_lead_to_the_tabs() -> void:
	_session()
	var screen: HqScreen = await _screen()
	var buttons: Dictionary = screen.node_buttons()
	var hr1: HqScreen.NodeButton = buttons["hr1"]
	assert_object(hr1.get_node(hr1.focus_neighbor_right)).is_same(buttons["hr2"])
	assert_object(hr1.get_node(hr1.focus_neighbor_left)).is_same(buttons["start"])
	assert_object(hr1.get_node(hr1.focus_neighbor_top)).is_same(screen._tab_buttons[0])  # the top lane's Up is the tab
	var end: HqScreen.NodeButton = buttons["hr_n_hit"]
	assert_object(end.get_node(end.focus_neighbor_right)).is_same(screen._back_button)  # nothing to the right and no picks to respec: on to the side panel's Back
	var hit: HqScreen.NodeButton = buttons["hr_hit"]
	assert_object(hit.get_node(hit.focus_neighbor_bottom)).is_same(buttons["hr_run"])
	assert_object(screen._tab_buttons[0].get_node(screen._tab_buttons[0].focus_neighbor_bottom)).is_same(buttons["start"])


# ---- start screen: focus returns to the row that opened HQ ----

class FakeController extends RunController:
	func character_id() -> String:
		return "rogue"


func test_leaving_hq_returns_the_focus_to_the_loadout_row_that_opened_it() -> void:
	_session()
	var host := Node.new()
	add_child(host)
	auto_free(host)
	var screen := StartScreen.new()
	host.add_child(screen)
	screen._controller = FakeController.new()
	host.add_child(screen._controller)
	screen.open()
	screen.disarm()
	assert_bool(screen.open_hq()).is_true()
	assert_object(screen._hq).is_not_null()
	screen._hq.close()
	assert_int(screen.focused_slot()).is_equal(0)
	assert_bool(screen.hq_button().has_focus()).is_false()
	GamePause.resume()


func test_the_start_screens_hq_button_is_as_tall_as_a_row_and_outlined_in_the_accent() -> void:
	_session()
	var host := Node.new()
	add_child(host)
	auto_free(host)
	var screen := StartScreen.new()
	host.add_child(screen)
	screen._controller = FakeController.new()
	host.add_child(screen._controller)
	screen.open()
	var button: Button = screen.hq_button()
	assert_float(button.custom_minimum_size.y).is_greater_equal(36.0 * screen._scale)
	var look: StyleBoxFlat = button.get_theme_stylebox("normal") as StyleBoxFlat
	assert_str(look.border_color.to_html(false)).is_equal(String(UiConfig.run_ui()["option_accent_color"]).trim_prefix("#").to_lower())
	GamePause.resume()
