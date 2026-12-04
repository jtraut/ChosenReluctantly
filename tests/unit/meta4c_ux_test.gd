class_name Meta4cUxTest
extends GdUnitTestSuite
## META4c (ux): HQ polish once the Wizard and Fire trees exist. The buy and refund pulse (node and wallet), the real trees on both tabs of both classes, the openable summary,
## penalty rows with a marker, the "how shares are earned" line read from data/meta.json, and the Fire notable's new name. Files live under user://tests/ only.

const STORE_PATH := "user://tests/meta4c_ux_loadouts.json"
const PROFILE_PATH := "user://tests/meta4c_ux_profile.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	LoadoutSession.reset()  # META5 qa D1: a run started by an earlier suite (RunSession.begin_new_run reads the profile since META5a) leaves an in-memory profile cached here
	CardDatabase.load_all()
	RelicDatabase.load_all()
	MetaConfig.reset()
	TreeDatabase.reset()
	RunConfig.reset_cache()
	HqScreen.motion_reduced = false
	_wipe()


func after_test() -> void:
	_wipe()
	HqScreen.motion_reduced = false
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


func _session(class_id: String, picks: Array[String] = []) -> void:
	var profile := PlayerProfile.new(PROFILE_PATH)
	profile.shares_wallet = 400
	profile.write()
	var store := LoadoutStore.new(STORE_PATH)
	var entry: Dictionary = LoadoutCheck.make_entry("Test", CharacterDatabase.starting_deck(class_id))
	if not picks.is_empty():
		entry["passive_allocation"] = {"version": 2, "trees": {class_id: picks.duplicate()}}
	assert_array(store.save_entry(class_id, 0, entry)).is_empty()
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE_PATH
	LoadoutSession.profile_path_named = true
	LoadoutSession.loadouts_path = STORE_PATH
	LoadoutSession.loadouts_path_named = true


func _screen(class_id: String, size: Vector2i = Vector2i(1152, 648)) -> HqScreen:
	var holder := SubViewport.new()
	holder.size = size
	add_child(holder)
	auto_free(holder)
	var screen: HqScreen = HqScreen.open_for(holder, class_id, 0)
	assert_object(screen).is_not_null()
	await _frames(3)
	return screen


func _texts() -> Dictionary:
	return RunConfig.ui().get("hq", {})


func _bleed_picks() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/hq/loadouts_bleed.json"))
	var picks: Array[String] = []
	picks.assign((((parsed["classes"]["rogue"]["slots"][0] as Dictionary)["passive_allocation"] as Dictionary)["trees"] as Dictionary)["rogue"])
	return picks


# ---- 1: the pulse ----

func test_a_buy_pulses_the_node_and_the_wallet_and_a_refund_pulses_the_other_way() -> void:
	_session("rogue")
	var screen: HqScreen = await _screen("rogue")
	var base: Color = Color.html(String(UiConfig.run_ui()["option_accent_color"]))
	assert_bool(bool(screen.press_node("sv1")["ok"])).is_true()
	var bought: HqScreen.NodeButton = screen.node_buttons()["sv1"]
	assert_float(bought.flash).is_greater(0.0)
	assert_bool(bought.flash_refund).is_false()
	assert_bool(screen._budget_label.get_theme_color("font_color") != base).is_true()  # the wallet is tinted
	await get_tree().create_timer(0.9).timeout  # the pulse is over: the node ring is gone and the wallet is back to its own colour
	assert_float(bought.flash).is_equal(0.0)
	assert_str(str(screen._budget_label.get_theme_color("font_color"))).is_equal(str(base))
	assert_bool(bool(screen.press_node("sv1")["ok"])).is_true()  # refund
	var refunded: HqScreen.NodeButton = screen.node_buttons()["sv1"]
	assert_bool(refunded.flash_refund).is_true()
	assert_float(refunded.flash).is_greater(0.0)


func test_a_refused_press_and_a_blocked_node_do_not_pulse() -> void:
	_session("rogue")
	var screen: HqScreen = await _screen("rogue")
	screen.press_node("sv3")  # blocked: not next to an owned node
	for id: Variant in screen.node_buttons():
		assert_float((screen.node_buttons()[id] as HqScreen.NodeButton).flash).is_equal(0.0)


func test_reduced_motion_makes_the_pulse_a_still_ring() -> void:
	HqScreen.motion_reduced = true
	_session("rogue")
	var screen: HqScreen = await _screen("rogue")
	screen.press_node("sv1")
	assert_bool((screen.node_buttons()["sv1"] as HqScreen.NodeButton).flash_still).is_true()


func test_the_capture_flags_are_read_from_the_launch_args() -> void:
	var args := PackedStringArray(["--open-hq=1", "--hq-tab=2", "--hq-flash=sv1"])
	assert_str(HqScreen.launch_flag(args, "--hq-tab=")).is_equal("2")
	assert_str(HqScreen.launch_flag(args, "--hq-flash=")).is_equal("sv1")
	assert_str(HqScreen.launch_flag(PackedStringArray(["--open-hq=1"]), "--hq-tab=")).is_empty()


# ---- 2: both tabs show real trees, and the no-tree words appear only where true ----

func _both_tabs_are_real(class_id: String) -> void:
	_session(class_id)
	var screen: HqScreen = await _screen(class_id)
	var trees: Array = screen.state()["trees"]
	assert_bool(bool((trees[0] as Dictionary)["has_tree"])).is_true()
	assert_bool(bool((trees[1] as Dictionary)["has_tree"])).is_true()
	assert_str(String((trees[0] as Dictionary)["tree_id"])).is_equal(class_id)
	assert_str(String((trees[1] as Dictionary)["tree_id"])).is_equal("fire")
	for tab: int in 2:
		screen.select_tab(tab)
		assert_float(screen._tab_buttons[tab].modulate.a).is_equal(1.0)
		assert_str(screen._tab_buttons[tab].text).not_contains("no tree yet")
		assert_bool(screen.node_buttons().is_empty()).is_false()


func test_rogue_shows_its_tree_and_the_fire_tree_with_no_coming_later_note() -> void:
	await _both_tabs_are_real("rogue")


func test_wizard_shows_its_tree_and_the_fire_tree_with_no_coming_later_note() -> void:
	await _both_tabs_are_real("wizard")


func test_a_scope_without_a_tree_says_so_instead_of_click_to_buy() -> void:
	_session("rogue")
	TreeDatabase.load_all()
	TreeDatabase._trees.erase("fire")
	var screen: HqScreen = await _screen("rogue")
	screen.select_tab(1)
	assert_str(screen._detail_rule.text).is_equal(String(_texts()["hint_no_tree"]))
	assert_str(screen._detail_rule.text).not_contains("Click")


# ---- 3 and 4: the open summary, and penalties with a marker ----

func test_the_folded_stats_open_and_the_open_list_has_them_all() -> void:
	_session("rogue", _bleed_picks())
	var screen: HqScreen = await _screen("rogue")
	assert_bool(screen.summary_foldable()).is_true()
	assert_bool(screen._more_button != null).is_true()
	var made: Dictionary = HqView.build_summary(screen._tree_pairs(), _texts())
	var all_stats: int = (made["stats"] as Array).size()
	var closed: int = screen.summary_lines().size()
	screen.toggle_summary()
	await _frames(2)
	var open_lines: Array[String] = screen.summary_lines()
	for stat: Variant in (made["stats"] as Array):
		assert_array(open_lines).contains([String(stat)])
	assert_int(open_lines.size()).is_greater(closed - 1)
	assert_int(open_lines.size()).is_greater_equal(all_stats)
	assert_str(screen._more_button.text).is_equal(String(_texts()["more_close"]))
	screen.toggle_summary()
	await _frames(2)
	assert_int(screen.summary_lines().size()).is_equal(closed)


func test_a_small_summary_has_no_open_button() -> void:
	_session("rogue")
	var screen: HqScreen = await _screen("rogue")
	screen.press_node("sv1")
	assert_bool(screen.summary_foldable()).is_false()
	assert_bool(screen._more_button == null).is_true()


func test_penalty_rows_are_tagged_bad_gains_good_and_the_screen_marks_penalties() -> void:
	_session("rogue", _bleed_picks())
	var screen: HqScreen = await _screen("rogue")
	var made: Dictionary = HqView.build_summary(screen._tree_pairs(), _texts())
	var rows: Array[Dictionary] = HqView.summary_rows(made, _texts(), true)
	var bad: int = 0
	for row: Dictionary in rows:
		if String(row["tone"]) == "bad":
			bad += 1
			assert_bool(String(row["text"]).begins_with("-") or String(row["text"]).contains("cooldown") or String(row["text"]).contains("delay")).is_true()
	assert_int(bad).is_equal(int(made["negatives"]))
	assert_int(bad).is_greater_equal(2)
	var marks: int = 0
	for node: Node in screen.find_children("*", "Label", true, false):
		if (node as Label).text == String(_texts()["penalty_marker"]):
			marks += 1
	assert_int(marks).is_equal(bad)
	assert_str(String(_texts()["legend"])).contains(String(_texts()["penalty_marker"]))
	assert_bool(String(_texts()["penalty_color"]) != String(_texts()["gain_color"])).is_true()


func test_a_lower_is_better_stat_that_rises_is_a_penalty_row() -> void:
	var made: Dictionary = {"stats": ["+5% Movement cooldown", "+4% damage"], "negatives": 1, "notables": [], "keystones": []}
	var rows: Array[Dictionary] = HqView.summary_rows(made, _texts(), false)
	assert_str(String(rows[0]["tone"])).is_equal("bad")
	assert_str(String(rows[1]["tone"])).is_equal("good")


# ---- 5: how shares are earned, from data ----

func test_the_explainer_says_how_shares_are_earned_from_data() -> void:
	var line: String = HqView.earn_line(_texts())
	assert_str(line).contains(str(MetaConfig.shares_for("mini_boss_act1"))).contains(str(MetaConfig.shares_for("mini_boss_act2")))
	assert_str(line).contains(str(MetaConfig.shares_for("final_boss"))).contains(str(MetaConfig.shares_per_elite()))
	assert_int(MetaConfig.shares_for("final_boss")).is_equal(40)
	_session("wizard")
	var screen: HqScreen = await _screen("wizard")
	var found: bool = false
	for node: Node in screen.find_children("*", "Label", true, false):
		if (node as Label).text.contains(line):
			found = true
	assert_bool(found).is_true()


# ---- 6: the Fire notable's name ----

func test_no_tree_node_shares_a_name_with_a_relic() -> void:
	var names: Dictionary = {}
	for id: String in RelicDatabase.ids():
		names[String(RelicDatabase.get_relic(id).get("name", "")).to_lower()] = id
	for tree_id: String in ["rogue", "wizard", "fire"]:
		for node: Variant in (TreeDatabase.get_tree(tree_id)["nodes"] as Array):
			var name: String = String((node as Dictionary)["name"]).to_lower()
			if String((node as Dictionary)["kind"]) in ["notable", "keystone"]:
				assert_bool(names.has(name)).override_failure_message("%s/%s shares the relic name %s" % [tree_id, (node as Dictionary)["id"], name]).is_false()
	assert_str(String(PassiveTree.nodes_by_id(TreeDatabase.get_tree("fire"))["of_n_dmg"]["name"])).is_equal("Burn Rate")


func test_no_tree_node_of_any_kind_shares_a_name_with_a_card() -> void:
	var card_names: Dictionary = {}
	for card: Variant in CardDatabase.all_cards():
		card_names[String((card as Dictionary).get("name", "")).to_lower()] = String((card as Dictionary).get("id", ""))
	assert_bool(card_names.is_empty()).is_false()
	for tree_id: String in ["rogue", "wizard", "fire"]:
		for node: Variant in (TreeDatabase.get_tree(tree_id)["nodes"] as Array):
			var name: String = String((node as Dictionary)["name"]).to_lower()
			assert_bool(card_names.has(name)).override_failure_message("%s/%s shares the card name %s" % [tree_id, (node as Dictionary)["id"], name]).is_false()


func test_node_names_are_unique_across_all_trees() -> void:
	var seen: Dictionary = {}
	for tree_id: String in ["rogue", "wizard", "fire"]:
		for node: Variant in (TreeDatabase.get_tree(tree_id)["nodes"] as Array):
			var name: String = String((node as Dictionary)["name"]).to_lower()
			var where: String = "%s/%s" % [tree_id, (node as Dictionary)["id"]]
			assert_bool(seen.has(name)).override_failure_message("%s shares the name %s with %s" % [where, name, seen.get(name, "")]).is_false()
			seen[name] = where


func test_every_modifier_stat_in_the_three_trees_has_a_label_and_a_chance_reads_as_a_percent() -> void:
	for tree_id: String in ["rogue", "wizard", "fire"]:
		for node: Variant in (TreeDatabase.get_tree(tree_id)["nodes"] as Array):
			for mod: Variant in HqView.node_modifiers(node):
				var stat: String = String((mod as Dictionary)["stat"])
				var table: Dictionary = _texts()["stats"]
				var known: bool = table.has(stat) or (stat.contains(".") and table.has(stat.substr(0, stat.find(".") + 1)))
				assert_bool(known).override_failure_message("%s has no label in ui.hq.stats" % stat).is_true()
	assert_str(HqView.value_text(0.05, "additive", true)).is_equal("+5%")
	assert_bool(HqView.is_percent_stat("zone_status_chance", _texts())).is_true()
