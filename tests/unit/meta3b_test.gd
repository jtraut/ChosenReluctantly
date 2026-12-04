class_name Meta3bTest
extends GdUnitTestSuite
## META3b: the HQ screen. Pure view logic (HqView: layout, looks, lost forks, plain-words lines), the screen itself (fit at 1152x648, buy, refund, respec, reset, focus, Esc),
## the start-screen and end-screen entry points, and the act screen's per-act severance. Files live under user://tests/ only; the real profile and loadouts are never touched.

const STORE_PATH := "user://tests/meta3b_loadouts.json"
const PROFILE_PATH := "user://tests/meta3b_profile.json"
const BLEED: Array[String] = ["bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "bl_k", "sv1", "sv2", "sv3", "sv_hp", "sv_n_hp", "hr1", "hr2", "hr3", "hr_hit", "hr_n_hit", "gb1", "gb2", "gb3", "gb_light"]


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


## A scratch profile (400 shares) and loadouts file (Rogue slot 1, "Bleed Out" or empty picks), wired as the session's files.
func _session(picks: Array[String] = []) -> void:
	var profile := PlayerProfile.new(PROFILE_PATH)
	profile.shares_wallet = 400
	profile.write()
	var store := LoadoutStore.new(STORE_PATH)
	var entry: Dictionary = LoadoutCheck.make_entry("Bleed Out", CharacterDatabase.starting_deck("rogue"))
	if not picks.is_empty():
		entry["passive_allocation"] = {"version": 2, "trees": {"rogue": picks.duplicate()}}
	assert_array(store.save_entry("rogue", 0, entry)).is_empty()
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE_PATH
	LoadoutSession.profile_path_named = true
	LoadoutSession.loadouts_path = STORE_PATH
	LoadoutSession.loadouts_path_named = true


func _model(picks: Array[String] = []) -> HqModel:
	var allocation: Dictionary = {} if picks.is_empty() else {"version": 2, "trees": {"rogue": picks.duplicate()}}
	return HqModel.new("rogue", "fire", allocation, 400)


func _node(tree: Dictionary, id: String) -> Dictionary:
	for node: Dictionary in (tree["nodes"] as Array):
		if String(node["id"]) == id:
			return node
	return {}


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## An HqScreen for the session's Rogue slot 1, in a SubViewport of the given size (so the layout is judged at that resolution).
func _screen(size: Vector2i = Vector2i(1152, 648)) -> HqScreen:
	var holder := SubViewport.new()
	holder.size = size
	add_child(holder)
	auto_free(holder)
	var screen: HqScreen = HqScreen.open_for(holder, "rogue", 0)
	assert_object(screen).is_not_null()
	await _frames(3)
	return screen


# ---- layout ----

func test_the_layout_places_every_node_inside_the_unit_square_without_two_on_one_spot() -> void:
	var tree: Dictionary = _model().state()["trees"][0]
	var fractions: Dictionary = HqView.layout(tree["nodes"])
	assert_int(fractions.size()).is_equal(31)
	var seen: Dictionary = {}
	for id: Variant in fractions:
		var at: Vector2 = fractions[id]
		assert_bool(at.x >= 0.0 and at.x <= 1.0 and at.y >= 0.0 and at.y <= 1.0).override_failure_message("%s at %s" % [id, at]).is_true()
		assert_bool(seen.has(at)).override_failure_message("%s shares a spot" % id).is_false()
		seen[at] = true
	assert_that(fractions["start"]).is_equal(Vector2(0.0, 0.5))
	assert_float((fractions["bl_k"] as Vector2).x).is_equal(1.0)  # the deepest node is in the last column


func test_a_fork_parent_sits_between_its_two_lanes() -> void:
	var fractions: Dictionary = HqView.layout((_model().state()["trees"][0] as Dictionary)["nodes"])
	var low: float = minf((fractions["hr_hit"] as Vector2).y, (fractions["hr_run"] as Vector2).y)
	var high: float = maxf((fractions["hr_hit"] as Vector2).y, (fractions["hr_run"] as Vector2).y)
	assert_float((fractions["hr3"] as Vector2).y).is_between(low, high)


func test_the_layout_uses_ui_pos_only_when_every_node_has_one() -> void:
	var nodes: Array = [
		{"id": "a", "kind": "start", "links": ["b"], "ui_pos": [10, 5]},
		{"id": "b", "kind": "small", "links": ["a"], "ui_pos": [30, 25]},
	]
	var hinted: Dictionary = HqView.layout(nodes)
	assert_that(hinted["a"]).is_equal(Vector2(0.0, 0.0))
	assert_that(hinted["b"]).is_equal(Vector2(1.0, 1.0))
	nodes[1].erase("ui_pos")
	var auto: Dictionary = HqView.layout(nodes)  # one node lacks a hint: the whole tree falls back to the automatic layout
	assert_that(auto["a"]).is_equal(Vector2(0.0, 0.5))


func test_nodes_the_start_cannot_reach_still_get_a_spot() -> void:
	var nodes: Array = [
		{"id": "s", "kind": "start", "links": ["a"]},
		{"id": "a", "kind": "small", "links": ["s"]},
		{"id": "lost", "kind": "small", "links": []},
	]
	var fractions: Dictionary = HqView.layout(nodes)
	assert_int(fractions.size()).is_equal(3)
	assert_bool(fractions["lost"] != fractions["a"]).is_true()


func test_thirty_nodes_fit_at_1152x648_and_1366x768_with_no_two_overlapping() -> void:
	_session()
	for size: Vector2i in [Vector2i(1152, 648), Vector2i(1366, 768)]:
		var screen: HqScreen = await _screen(size)
		var area: Rect2 = Rect2(Vector2.ZERO, screen._tree_view.size)
		assert_float(area.size.x).is_greater(500.0)
		var buttons: Dictionary = screen.node_buttons()
		assert_int(buttons.size()).is_equal(31)
		var rects: Array[Rect2] = []
		for id: Variant in buttons:
			var button: Control = buttons[id]
			var rect := Rect2(button.position, button.size)
			assert_bool(area.encloses(rect)).override_failure_message("%s at %s is outside %s (%s)" % [id, rect, area, size]).is_true()
			rects.append(rect)
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				assert_bool(rects[i].intersects(rects[j])).override_failure_message("two node buttons overlap at %s" % size).is_false()


# ---- looks and words ----

func test_owned_buyable_and_blocked_differ_by_fill_and_glyph_not_only_colour() -> void:
	var tree: Dictionary = _model(["bl1"]).state()["trees"][0]
	var owned: Dictionary = HqView.look(_node(tree, "bl1"), false)
	var buyable: Dictionary = HqView.look(_node(tree, "bl2"), false)
	var blocked: Dictionary = HqView.look(_node(tree, "bl3"), false)
	assert_str(String(owned["fill"])).is_equal(HqView.FILL_SOLID)
	assert_str(String(owned["glyph"])).is_equal(HqView.GLYPH_CHECK)
	assert_str(String(buyable["fill"])).is_equal(HqView.FILL_RING)
	assert_str(String(buyable["glyph"])).is_equal(HqView.GLYPH_PLUS)
	assert_str(String(blocked["fill"])).is_equal(HqView.FILL_DIM)
	assert_str(String(blocked["glyph"])).is_equal(HqView.GLYPH_LOCK)
	var glyphs: Dictionary = {}
	for look: Dictionary in [owned, buyable, blocked, HqView.look(_node(tree, "bl3"), true)]:
		glyphs[String(look["glyph"])] = true
	assert_int(glyphs.size()).is_equal(4)  # tick, plus, padlock and cross are all different shapes


func test_the_node_kind_sets_the_shape_and_the_size() -> void:
	var tree: Dictionary = _model().state()["trees"][0]
	var shapes: Dictionary = {}
	var radii: Array[float] = []
	for id: String in ["start", "bl1", "bl_n_deep", "bl_k"]:
		var look: Dictionary = HqView.look(_node(tree, id), false)
		shapes[String(look["shape"])] = true
		radii.append(float(look["radius"]))
	assert_int(shapes.size()).is_equal(4)
	assert_float(radii[3]).is_greater(radii[2])
	assert_float(radii[2]).is_greater(radii[1])


func test_the_cost_shows_under_unowned_nodes_only() -> void:
	var tree: Dictionary = _model(["bl1"]).state()["trees"][0]
	assert_int(int(HqView.look(_node(tree, "bl1"), false)["cost_label"])).is_equal(0)
	assert_int(int(HqView.look(_node(tree, "bl2"), false)["cost_label"])).is_equal(10)
	assert_int(int(HqView.look(_node(tree, "bl_k"), false)["cost_label"])).is_equal(60)


func test_a_capped_bleed_build_loses_the_other_forks_and_the_other_keystone() -> void:
	var tree: Dictionary = _model(BLEED).state()["trees"][0]
	var lost: Dictionary = HqView.lost_ids(tree["nodes"])
	for id: String in ["bl_fast", "bl_n_fast", "gb_heavy", "gb_n_heavy", "gb_k", "hr_run", "hr_n_run", "sv_armor", "sv_n_armor"]:
		assert_bool(lost.has(id)).override_failure_message("%s should be lost" % id).is_true()
	assert_bool(lost.has("gb_n_light")).override_failure_message("capped is not lost: a refund frees it").is_false()
	assert_str(String(_node(tree, "gb_n_light")["reason"])).is_equal("cap")
	assert_bool(lost.has("bl1")).is_false()
	assert_bool(lost.has("gb_light")).is_false()


func test_lost_is_empty_for_a_fresh_tree_and_for_a_stale_one() -> void:
	assert_dict(HqView.lost_ids((_model().state()["trees"][0] as Dictionary)["nodes"])).is_empty()
	var stale: HqModel = HqModel.new("rogue", "fire", {"version": 2, "trees": {"rogue": ["bl3"]}}, 400)  # bl3 without its path
	assert_bool(bool(stale.state()["stale"])).is_true()
	assert_dict(HqView.lost_ids((stale.state()["trees"][0] as Dictionary)["nodes"])).is_empty()


func test_the_status_line_says_it_in_plain_words_and_never_quotes_a_node_id() -> void:
	var texts: Dictionary = RunConfig.ui()["hq"]
	var state: Dictionary = _model(BLEED).state()
	var tree: Dictionary = state["trees"][0]
	var lost: Dictionary = HqView.lost_ids(tree["nodes"])
	var left: int = int(state["left"])
	var fork: String = HqView.status_line(_node(tree, "bl_fast"), tree, left, true, texts)
	assert_str(fork).contains("Compounding")  # the fork the player took, by its display name
	assert_str(HqView.status_line(_node(tree, "bl_n_fast"), tree, left, lost.has("bl_n_fast"), texts)).contains("fork you didn't take")
	assert_str(HqView.status_line(_node(tree, "gb_n_light"), tree, left, false, texts)).contains("cap")
	assert_str(HqView.status_line(_node(tree, "bl1"), tree, left, false, texts)).contains("refund")
	assert_str(HqView.status_line(_node(tree, "start"), tree, left, false, texts)).contains("Free")
	var fresh: Dictionary = (_model().state()["trees"][0] as Dictionary)
	assert_str(HqView.status_line(_node(fresh, "bl2"), fresh, 400, false, texts)).contains("linked")
	assert_str(HqView.status_line(_node(fresh, "bl1"), fresh, 400, false, texts)).contains("buy for 10")
	var all: String = fork + HqView.status_line(_node(tree, "gb_k"), tree, left, true, texts) + HqView.status_line(_node(fresh, "bl2"), fresh, 400, false, texts)
	for id: String in ["choice_group", "fork_bleed_out", "adjacency", "bl_deep"]:
		assert_str(all).override_failure_message("raw '%s' leaked into the words" % id).not_contains(id)


func test_an_owned_node_other_picks_depend_on_says_why_it_cannot_be_refunded() -> void:
	var texts: Dictionary = RunConfig.ui()["hq"]
	var tree: Dictionary = _model(["bl1", "bl2"]).state()["trees"][0]
	assert_str(HqView.status_line(_node(tree, "bl1"), tree, 380, false, texts)).contains("depend")
	assert_str(HqView.status_line(_node(tree, "bl2"), tree, 380, false, texts)).contains("refund")


func test_the_bar_shows_spend_against_the_cap_and_a_missing_tree_says_so() -> void:
	var texts: Dictionary = RunConfig.ui()["hq"]
	var state: Dictionary = _model(BLEED).state()
	var tree: Dictionary = state["trees"][0]
	assert_int(int(tree["spend"])).is_equal(310)
	assert_int(int(tree["cap"])).is_equal(336)
	assert_float(HqView.bar_fraction(tree)).is_equal_approx(310.0 / 336.0, 0.001)
	assert_str(HqView.bar_label(tree, texts)).contains("310 of 336")
	assert_bool(bool(state["legal"])).is_true()
	var none: Dictionary = HqModel.new("rogue", "water", {}, 400).state()["trees"][1]  # META4b: Fire ships, Water has no tree yet
	assert_bool(bool(none["has_tree"])).is_false()
	assert_str(HqView.bar_label(none, texts)).contains("no tree yet")
	assert_float(HqView.bar_fraction(none)).is_equal(0.0)


func test_the_bleed_fixture_is_a_legal_build_with_a_lost_fork_and_a_lost_keystone() -> void:
	var store := LoadoutStore.new("res://tests/fixtures/hq/loadouts_bleed.json")
	var picks: Array = store.entry("rogue", 0)["passive_allocation"]["trees"]["rogue"]
	assert_array(picks).contains_exactly(BLEED)
	var state: Dictionary = HqModel.new("rogue", "fire", store.entry("rogue", 0)["passive_allocation"], 400).state()
	assert_bool(bool(state["legal"])).is_true()
	assert_str(String(_node(state["trees"][0], "gb_k")["reason"])).is_equal("choice_group")


# ---- start screen helpers ----

func _choices(slots: Array[int], last: int) -> Dictionary:
	var loadouts: Array = []
	for slot: int in slots:
		loadouts.append({"slot": slot, "name": "Build %d" % (slot + 1)})
	return {"loadouts": loadouts, "last_used": last}


func test_the_hq_button_opens_the_focused_loadout_then_the_last_used_then_the_first() -> void:
	var choices: Dictionary = _choices([1, 3], 3)
	assert_int(StartScreen.hq_target(choices, 1)).is_equal(1)
	assert_int(StartScreen.hq_target(choices, 2)).is_equal(3)  # slot 2 isn't usable: the last used
	assert_int(StartScreen.hq_target(choices, LoadoutArgs.NO_SLOT)).is_equal(3)
	assert_int(StartScreen.hq_target(_choices([1, 3], LoadoutStore.PRESET), LoadoutArgs.NO_SLOT)).is_equal(1)
	assert_int(StartScreen.hq_target(_choices([], LoadoutStore.PRESET), LoadoutArgs.NO_SLOT)).is_equal(LoadoutArgs.NO_SLOT)


func test_the_hq_button_names_the_loadout_or_says_why_there_is_none() -> void:
	var texts: Dictionary = RunConfig.ui()["hq"]
	assert_str(StartScreen.hq_button_text(_choices([0], 0), 0, texts)).is_equal("HQ: Build 1")
	assert_str(StartScreen.hq_button_text(_choices([], -1), LoadoutArgs.NO_SLOT, texts)).contains("save a loadout")


func test_the_open_hq_flag_is_one_based_and_ignores_nonsense() -> void:
	assert_int(StartScreen.open_hq_flag(PackedStringArray(["--open-hq=1"]))).is_equal(0)
	assert_int(StartScreen.open_hq_flag(PackedStringArray(["--x", "--open-hq=3"]))).is_equal(2)
	assert_int(StartScreen.open_hq_flag(PackedStringArray(["--open-hq=0"]))).is_equal(LoadoutArgs.NO_SLOT)
	assert_int(StartScreen.open_hq_flag(PackedStringArray(["--open-hq=abc"]))).is_equal(LoadoutArgs.NO_SLOT)
	assert_int(StartScreen.open_hq_flag(PackedStringArray())).is_equal(LoadoutArgs.NO_SLOT)


# ---- the end-screen entry ----

## A Main stand-in for the end screens: the signal and the two methods GameOverScreen.bind needs, counting restarts.
class FakeMain extends Node:
	signal game_over_ready()
	var over: bool = false
	var restarts: int = 0

	func is_game_over() -> bool:
		return over

	func restart_arena() -> void:
		restarts += 1


class FakeRunController extends Node:
	func shares_enabled() -> bool:
		return true

	func character_id() -> String:
		return "rogue"

	func room_number() -> int:
		return 11

	func room_total() -> int:
		return 30

	func shares_lines() -> Array:
		return []

	func shares_this_run() -> int:
		return 0

	func shares_wallet() -> int:
		return 400

	func elite_severance() -> Dictionary:
		return {"count": 0, "per_elite": 3, "total": 0}


class FakeController extends RefCounted:
	var earns: bool = true
	var klass: String = "rogue"

	func shares_enabled() -> bool:
		return earns

	func character_id() -> String:
		return klass


func test_the_end_screens_open_hq_for_the_loadout_just_played_and_only_when_shares_can_be_earned() -> void:
	_session()
	var controller := FakeController.new()
	LoadoutSession.store().set_last_used("rogue", 0)
	assert_int(HqScreen.end_slot(controller)).is_equal(0)
	controller.earns = false
	assert_int(HqScreen.end_slot(controller)).is_equal(LoadoutArgs.NO_SLOT)  # an arena, a sim or a faked launch
	controller.earns = true
	LoadoutSession.store().set_last_used("rogue", LoadoutStore.PRESET)
	assert_int(HqScreen.end_slot(controller)).is_equal(LoadoutArgs.NO_SLOT)  # the preset deck has no passives
	LoadoutSession.forced_slot = 0
	assert_int(HqScreen.end_slot(controller)).is_equal(0)  # `--loadout=1` is the loadout played
	LoadoutSession.forced_slot = 3
	assert_int(HqScreen.end_slot(controller)).is_equal(LoadoutArgs.NO_SLOT)  # an empty slot
	assert_int(HqScreen.end_slot(null)).is_equal(LoadoutArgs.NO_SLOT)


func test_the_game_over_screen_has_an_hq_button_only_when_there_is_a_loadout_to_open() -> void:
	_session()
	LoadoutSession.store().set_last_used("rogue", 0)
	var screen: GameOverScreen = (load("res://scenes/ui/GameOverScreen.tscn") as PackedScene).instantiate()
	add_child(screen)
	auto_free(screen)
	await _frames(1)
	assert_object(screen.hq_button).is_not_null()
	assert_bool(screen.hq_button.visible).is_false()  # no run controller: the arena
	assert_str(screen.hq_button.text).is_equal(String(RunConfig.ui()["hq"]["end_button"]))


func test_leaving_hq_from_game_over_goes_on_to_the_next_run() -> void:
	_session()
	LoadoutSession.store().set_last_used("rogue", 0)
	var fake := FakeMain.new()
	var controller := FakeRunController.new()
	controller.name = "RunController"
	fake.add_child(controller)
	add_child(fake)
	auto_free(fake)
	var screen: GameOverScreen = (load("res://scenes/ui/GameOverScreen.tscn") as PackedScene).instantiate()
	screen.bind(fake)
	fake.add_child(screen)
	await _frames(1)
	fake.over = true
	screen.show_screen()
	assert_bool(screen.hq_button.visible).is_true()
	screen.disarm()
	screen._on_hq_pressed()
	await _frames(2)
	assert_int(fake.restarts).is_equal(0)  # HQ is open: nothing restarts yet
	var hq: HqScreen = screen._hq
	assert_object(hq).is_not_null()
	hq.close()
	assert_int(fake.restarts).is_equal(1)  # leaving HQ goes on, as Try again does (the start screen opens on the new run)


func test_the_victory_screen_has_an_hq_button_only_with_an_hq_slot() -> void:
	var win: RunPromptScreen = (load("res://scenes/ui/RunPromptScreen.tscn") as PackedScene).instantiate()
	win.kind = "win"
	add_child(win)
	auto_free(win)
	await _frames(1)
	assert_object(win.hq_button).is_not_null()
	win.show_content({"title": "Won", "button": "New run"})
	assert_bool(win.hq_button.visible).is_false()
	win.show_content({"title": "Won", "button": "New run", "hq_slot": 0})
	assert_bool(win.hq_button.visible).is_true()
	assert_bool(win._dimmables().has(win.hq_button)).is_true()
	var cleared: RunPromptScreen = (load("res://scenes/ui/RunPromptScreen.tscn") as PackedScene).instantiate()
	add_child(cleared)
	auto_free(cleared)
	await _frames(1)
	assert_object(cleared.hq_button).is_null()


func test_a_shares_hint_no_longer_says_hq_is_under_construction() -> void:
	assert_str(String(RunConfig.ui()["shares"]["hint"])).not_contains("construction")
	var rows: Array[Dictionary] = ShareText.controller_rows(null)
	assert_array(rows).is_empty()


func test_end_rows_can_drop_the_hint_row_for_the_hq_button() -> void:
	_session()
	var controller := RunController.new()
	add_child(controller)
	auto_free(controller)
	var with_hint: Array[Dictionary] = ShareText.controller_rows(controller)
	var without: Array[Dictionary] = ShareText.controller_rows(controller, false)
	assert_int(with_hint.size()).is_equal(without.size() + 1)
	assert_str(String(with_hint[with_hint.size() - 1]["label"])).is_equal(ShareText.hint(true))


# ---- the act screen's severance (this act only) ----

func test_the_act_screen_shows_this_acts_elites_not_the_run_total() -> void:
	_session()
	var host := Node.new()
	add_child(host)
	auto_free(host)
	var controller := RunController.new()
	controller.name = "RunController"
	host.add_child(controller)
	var state := RunState.new()
	state.act = 3  # the screen opens with the act already advanced: act 2 just ended
	state.kills_counted = ["a1_e3", "a1_e5", "a2_e13"]
	controller._state = state
	var screen := ActScreen.new()
	screen.name = "ActScreen"
	host.add_child(screen)
	await _frames(1)
	assert_dict(controller.elite_severance_last_act()).is_equal({"count": 1, "per_elite": 3, "total": 3})
	screen.show_act({"act": 3, "acts_total": 3, "title": "Act 3", "line": "", "shares_last_boss": 20, "shares_wallet": 50}, true)
	assert_str(screen.severance_label.text).is_equal("Severance: 1 elite, +3 shares")
	assert_dict(controller.elite_severance()).is_equal({"count": 3, "per_elite": 3, "total": 9})  # the run total stays for the end screens


# ---- the screen ----

func test_the_screen_opens_on_the_class_tree_with_the_start_node_focused_and_the_wallet_shown() -> void:
	_session()
	var screen: HqScreen = await _screen()
	assert_int(screen.selected_tab()).is_equal(0)
	assert_str(String(screen.current_tree()["tree_id"])).is_equal("rogue")
	assert_int(int(screen.state()["left"])).is_equal(400)
	assert_str(screen.inspected_id()).is_equal("start")
	assert_bool((screen.node_buttons()["start"] as Button).has_focus()).is_true()
	assert_str(screen._budget_label.text).contains("400")


func test_clicking_a_buyable_node_buys_it_and_saves_and_the_focus_stays_on_it() -> void:
	_session()
	var screen: HqScreen = await _screen()
	var result: Dictionary = screen.press_node("bl1")
	assert_bool(bool(result["ok"])).is_true()
	await _frames(2)
	assert_int(int(screen.state()["spent"])).is_equal(10)
	assert_int(int(screen.state()["left"])).is_equal(390)
	assert_str(screen.inspected_id()).is_equal("bl1")
	assert_bool((screen.node_buttons()["bl1"] as Button).has_focus()).is_true()
	assert_array(LoadoutStore.new(STORE_PATH).entry("rogue", 0)["passive_allocation"]["trees"]["rogue"]).contains_exactly(["bl1"])


func test_clicking_an_owned_node_refunds_it_unless_other_picks_depend_on_it() -> void:
	_session(["bl1", "bl2"])
	var screen: HqScreen = await _screen()
	assert_bool(bool(screen.press_node("bl1")["ok"])).is_false()  # bl2 hangs off it: nothing changes, the panel says why
	assert_str(screen._message).contains("depend")
	assert_bool(bool(screen.press_node("bl2")["ok"])).is_true()
	assert_bool(bool(screen.press_node("bl1")["ok"])).is_true()
	assert_int(int(screen.state()["spent"])).is_equal(0)


func test_clicking_a_blocked_node_changes_nothing_and_says_why() -> void:
	_session()
	var screen: HqScreen = await _screen()
	assert_dict(screen.press_node("bl3")).is_empty()
	assert_int(int(screen.state()["spent"])).is_equal(0)
	assert_str(screen._message).contains("linked")


func test_respec_tree_and_respec_all_are_free_with_no_confirm_step() -> void:
	_session(BLEED)
	var screen: HqScreen = await _screen()
	assert_bool(screen._respec_tree.disabled).is_false()
	assert_bool(bool(screen.respec_tree()["ok"])).is_true()
	assert_int(int(screen.state()["spent"])).is_equal(0)
	assert_str(screen._message).contains("HR has approved")
	assert_bool(screen._respec_tree.disabled).is_true()  # nothing left to respec
	assert_bool(screen._respec_all.disabled).is_true()
	screen.press_node("bl1")
	assert_bool(screen._respec_all.disabled).is_false()
	assert_bool(bool(screen.respec_all()["ok"])).is_true()
	assert_array(LoadoutStore.new(STORE_PATH).entry("rogue", 0)["passive_allocation"]["trees"].keys()).is_empty()


func test_a_stale_allocation_shows_its_notice_and_the_reset_button_clears_it() -> void:
	_session(["bl3"])  # a pick whose path isn't owned: the tree breaks a rule
	var screen: HqScreen = await _screen()
	assert_bool(bool(screen.state()["stale"])).is_true()
	assert_object(screen._reset_button).is_not_null()
	assert_dict(screen.press_node("bl1")).is_empty()  # a blocked (stale) node only explains itself
	assert_str(screen._message).contains("rules")
	assert_bool(bool(screen.reset_stale()["ok"])).is_true()
	assert_bool(bool(screen.state()["stale"])).is_false()
	assert_object(screen._reset_button).is_null()
	assert_bool(bool(screen.press_node("bl1")["ok"])).is_true()


func test_a_wizard_loadouts_fire_tab_shows_the_real_fire_tree() -> void:
	var profile := PlayerProfile.new(PROFILE_PATH)
	profile.shares_wallet = 400
	profile.write()
	var store := LoadoutStore.new(STORE_PATH)
	assert_array(store.save_entry("wizard", 0, LoadoutCheck.make_entry("Mages Anonymous", CharacterDatabase.starting_deck("wizard")))).is_empty()
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE_PATH
	LoadoutSession.profile_path_named = true
	LoadoutSession.loadouts_path = STORE_PATH
	LoadoutSession.loadouts_path_named = true
	var holder := SubViewport.new()
	holder.size = Vector2i(1152, 648)
	add_child(holder)
	auto_free(holder)
	var screen: HqScreen = HqScreen.open_for(holder, "wizard", 0)
	await _frames(3)
	assert_bool(bool(screen.current_tree()["has_tree"])).is_true()  # META4a: the Wizard class tree now ships
	screen.select_tab(1)  # META4b: the Fire tree ships too, so there is no tree-less tab for a Wizard or a Rogue loadout
	assert_bool(bool(screen.current_tree()["has_tree"])).is_true()
	assert_str(String(screen.current_tree()["tree_id"])).is_equal("fire")
	assert_bool(screen.node_buttons().has("kn1")).is_true()
	assert_dict(screen.press_node("bl1")).is_empty()  # a Rogue node id means nothing on the Fire tab


func test_the_tabs_switch_between_the_class_and_the_element_tree() -> void:
	_session()
	var screen: HqScreen = await _screen()
	screen.select_tab(1)
	assert_int(screen.selected_tab()).is_equal(1)
	assert_str(String(screen.current_tree()["scope"])).is_equal("element")
	screen.select_tab(0)
	assert_str(String(screen.current_tree()["scope"])).is_equal("class")


func test_escape_goes_back_and_space_never_buys() -> void:
	_session()
	var screen: HqScreen = await _screen()
	var closed: Array[bool] = [false]
	screen.closed.connect(func() -> void: closed[0] = true)
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	screen._input(space)
	assert_int(int(screen.state()["spent"])).is_equal(0)
	assert_bool(closed[0]).is_false()
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	screen._input(escape)
	assert_bool(closed[0]).is_true()


func test_arrow_keys_and_a_controller_can_walk_the_tree_from_the_start_node() -> void:
	_session()
	var screen: HqScreen = await _screen()
	var walked: Dictionary = {}
	var here: Control = screen.node_buttons()["start"]
	for step in 7:
		var next: Control = here.find_valid_focus_neighbor(SIDE_RIGHT)
		if next == null or not (next is HqScreen.NodeButton):
			break
		walked[(next as HqScreen.NodeButton).node_id] = true
		here = next
	assert_bool(walked.size() >= 4).override_failure_message("Right from the start reached %s" % [walked.keys()]).is_true()
	assert_object((screen.node_buttons()["start"] as Control).find_valid_focus_neighbor(SIDE_TOP)).is_not_null()  # Up reaches the tabs
	assert_object((screen.node_buttons()["start"] as Control).find_valid_focus_neighbor(SIDE_BOTTOM)).is_not_null()  # Down reaches the buttons


func test_open_for_an_empty_slot_returns_nothing() -> void:
	_session()
	var host := Node.new()
	add_child(host)
	auto_free(host)
	assert_object(HqScreen.open_for(host, "rogue", 4)).is_null()
	assert_int(host.get_child_count()).is_equal(0)
