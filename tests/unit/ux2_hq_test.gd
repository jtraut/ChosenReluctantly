class_name Ux2HqTest
extends GdUnitTestSuite
## UX2 (ux): HQ readability. The summary row order (penalties, notables and keystones, then gains), the over-budget flag, the run-start note lines, the level bar's colours,
## the per-tab legend and the fixed header height. Files live under user://tests/ only.

const STORE_PATH := "user://tests/ux2_loadouts.json"
const PROFILE_PATH := "user://tests/ux2_profile.json"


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


func _texts() -> Dictionary:
	return RunConfig.ui().get("hq", {})


func _session(wallet: int, ranks: Dictionary, picks: Array[String]) -> void:
	var profile := PlayerProfile.new(PROFILE_PATH)
	profile.shares_wallet = wallet
	profile.shares_total = wallet
	profile.benefit_ranks = ranks.duplicate()
	profile.write()
	var store := LoadoutStore.new(STORE_PATH)
	var entry: Dictionary = LoadoutCheck.make_entry("Test", CharacterDatabase.starting_deck("rogue"))
	entry["passive_allocation"] = {"version": 2, "trees": {"rogue": picks.duplicate()}}
	assert_array(store.save_entry("rogue", 0, entry)).is_empty()
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE_PATH
	LoadoutSession.profile_path_named = true
	LoadoutSession.loadouts_path = STORE_PATH
	LoadoutSession.loadouts_path_named = true


func _screen() -> HqScreen:
	var holder := SubViewport.new()
	holder.size = Vector2i(1152, 648)
	add_child(holder)
	auto_free(holder)
	var screen: HqScreen = HqScreen.open_for(holder, "rogue", 0)
	assert_object(screen).is_not_null()
	await _frames(3)
	return screen


func test_notables_and_keystones_sit_after_the_penalties_and_before_the_gains() -> void:
	var made: Dictionary = {"stats": ["-30% light attack damage", "+10 Bleed max stacks", "+4 max HP", "+3 armor", "+2% move speed", "+1% damage", "+1% a", "+1% b"], "negatives": 1, "notables": ["Combo Meal"], "keystones": ["Open Wound Policy"]}
	var rows: Array[Dictionary] = HqView.summary_rows(made, _texts(), false)
	var tones: Array[String] = []
	for row: Dictionary in rows:
		tones.append(String(row["tone"]))
	assert_array(tones.slice(0, 4)).contains_exactly(["bad", "info", "info", "good"])
	assert_str(tones[tones.size() - 1]).is_equal("more")
	var open_rows: Array[Dictionary] = HqView.summary_rows(made, _texts(), true)
	assert_int(open_rows.size()).is_equal(10)
	assert_str(String(open_rows[0]["tone"])).is_equal("bad")


func test_penalties_stay_first_even_when_there_are_more_than_the_fold_limit() -> void:
	var stats: Array = []
	for i in 9:
		stats.append("-%d%% thing %d" % [i + 1, i])
	stats.append("+4 max HP")
	var made: Dictionary = {"stats": stats, "negatives": 9, "notables": ["N"], "keystones": []}
	var rows: Array[Dictionary] = HqView.summary_rows(made, _texts(), false)
	for index in 9:
		assert_str(String(rows[index]["tone"])).is_equal("bad")
	assert_str(String(rows[9]["tone"])).is_equal("info")


func test_stale_kind_names_a_budget_only_failure() -> void:
	assert_str(HqView.stale_kind([])).is_equal("")
	assert_str(HqView.stale_kind([{"rule": "budget"}])).is_equal("budget")
	assert_str(HqView.stale_kind([{"rule": "budget"}, {"rule": "cap"}])).is_equal("rules")
	assert_str(HqView.stale_kind([{"rule": "adjacency"}])).is_equal("rules")


func test_the_run_note_lists_benefits_and_passive_counts_and_is_empty_on_an_empty_account() -> void:
	assert_array(HqView.run_note_lines([], [], _texts())).is_empty()
	var lines: Array[String] = HqView.run_note_lines(Benefits.snapshot({"health_plan": 2, "lumbar_support": 1}), [{"tree": "rogue", "node": "bl1"}, {"tree": "rogue", "node": "bl2"}], _texts())
	assert_int(lines.size()).is_equal(2)
	assert_str(lines[0]).contains("Health plan 2").contains("Lumbar support 1")
	assert_str(lines[1]).contains("2")
	assert_int(HqView.run_note_lines([], [{"tree": "rogue", "node": "bl1"}], _texts()).size()).is_equal(1)


func test_the_level_bar_track_contrasts_with_the_backdrop_and_the_fill() -> void:
	var cfg: Dictionary = UiConfig.run_ui()
	var bar: HqScreen.SpendBar = HqScreen.level_bar({"into_level": 45, "per_level": 50}, cfg, 1.0)
	auto_free(bar)
	assert_float(bar.fraction).is_equal_approx(0.9, 0.0001)
	var backdrop: Color = Color.html("#140e13")
	assert_float(absf(bar.back_color.get_luminance() - backdrop.get_luminance())).is_greater(0.04)
	assert_float(absf(bar.fill_color.get_luminance() - bar.back_color.get_luminance())).is_greater(0.3)
	assert_float(bar.custom_minimum_size.y).is_greater_equal(10.0)


func test_the_level_line_promises_only_what_is_built() -> void:
	var line: String = String(_texts()["level_purpose"])
	assert_str(line).contains("coming later")
	assert_str(line.to_lower()).not_contains("reward")


func test_each_tab_has_its_own_legend() -> void:
	assert_str(String(_texts()["legend_benefits"])).is_not_equal(String(_texts()["legend"]))
	assert_str(String(_texts()["legend_benefits"])).contains("!").contains("ring")
	_session(400, {}, [])
	var screen: HqScreen = await _screen()
	assert_str(_legend_of(screen)).is_equal(String(_texts()["legend"]))
	screen.select_tab(HqScreen.BENEFITS_TAB)
	await _frames(2)
	assert_str(_legend_of(screen)).is_equal(String(_texts()["legend_benefits"]))


func _legend_of(screen: HqScreen) -> String:
	for node: Node in screen.find_children("*", "Label", true, false):
		var text: String = (node as Label).text
		if text.begins_with("Filled"):
			return text
	return ""


func test_a_loadout_over_its_budget_is_flagged_not_just_zero_left() -> void:
	var picks: Array[String] = ["bl1", "bl2", "bl3"]
	_session(10, {}, picks)  # three picks cost more than 10 shares
	var screen: HqScreen = await _screen()
	assert_bool(bool(screen.state()["stale"])).is_true()
	assert_str(HqView.stale_kind(screen.state()["problems"])).is_equal("budget")
	var found: bool = false
	for node: Node in screen.find_children("*", "Label", true, false):
		if (node as Label).text == String(_texts()["over_budget_title"]):
			found = true
	assert_bool(found).is_true()


func test_a_loadout_inside_its_budget_has_no_over_budget_flag() -> void:
	var picks: Array[String] = ["bl1"]
	_session(400, {}, picks)
	var screen: HqScreen = await _screen()
	assert_bool(bool(screen.state()["stale"])).is_false()
	for node: Node in screen.find_children("*", "Label", true, false):
		assert_str((node as Label).text).is_not_equal(String(_texts()["over_budget_title"]))


func test_the_header_is_the_same_height_with_and_without_benefits() -> void:
	var picks: Array[String] = []
	_session(400, {}, picks)
	var plain: HqScreen = await _screen()
	var plain_h: float = _header_height(plain)
	LoadoutSession.reset()
	_session(400, {"health_plan": 2}, picks)
	var held: HqScreen = await _screen()
	assert_float(_header_height(held)).is_equal_approx(plain_h, 0.5)
	assert_float(plain_h).is_greater(0.0)


func _header_height(screen: HqScreen) -> float:
	for node: Node in screen.find_children("*", "Label", true, false):
		if (node as Label).text == String(_texts()["title"]):
			return (node.get_parent() as Control).size.y
	return 0.0
