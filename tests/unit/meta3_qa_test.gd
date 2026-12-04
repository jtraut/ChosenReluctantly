class_name Meta3QaTest
extends GdUnitTestSuite
## META3 qa: the round trip through the real HQ screen on scratch files (buy, refund allowed and refused, respec, a new run gets the picks), the cap and the
## choice groups pressed through the UI until nothing more can be bought, a hand-edited stale allocation, and the launch-flag isolation rule.
## Files live under user://tests/ only; the real profile and loadouts are never touched.

const STORE_PATH := "user://tests/meta3qa_loadouts.json"
const PROFILE_PATH := "user://tests/meta3qa_profile.json"
const BLEED_PATH: Array[String] = ["bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "bl_k"]
const GRIEVANCE_PATH: Array[String] = ["gb1", "gb2", "gb3", "gb_heavy", "gb_n_heavy", "gb_k"]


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


func _session(picks: Array[String], wallet: int = 400) -> void:
	var profile := PlayerProfile.new(PROFILE_PATH)
	profile.shares_wallet = wallet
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


func _screen() -> HqScreen:
	var holder := SubViewport.new()
	holder.size = Vector2i(1152, 648)
	add_child(holder)
	auto_free(holder)
	var screen: HqScreen = HqScreen.open_for(holder, "rogue", 0)
	assert_object(screen).is_not_null()
	for i in 3:
		await get_tree().process_frame
	return screen


func _saved_picks() -> Array:
	var allocation: Dictionary = LoadoutStore.new(STORE_PATH).entry("rogue", 0)["passive_allocation"]
	return (allocation["trees"] as Dictionary).get("rogue", [])


func test_round_trip_buy_refund_refused_respec_and_a_new_run_gets_the_picks() -> void:
	_session([])
	var screen: HqScreen = await _screen()
	for id: String in BLEED_PATH:
		assert_bool(bool(screen.press_node(id).get("ok", false))).override_failure_message("buy " + id).is_true()
	assert_array(_saved_picks()).contains_exactly(BLEED_PATH)
	# Refused: bl2 sits under bl3 and the rest of the branch.
	assert_bool(bool(screen.press_node("bl2").get("ok", false))).is_false()
	assert_array(_saved_picks()).contains_exactly(BLEED_PATH)
	# Allowed: the keystone is a leaf.
	assert_bool(bool(screen.press_node("bl_k").get("ok", false))).is_true()
	assert_array(_saved_picks()).contains_exactly(["bl1", "bl2", "bl3", "bl_deep", "bl_n_deep"])
	# The start node is free and is never refunded.
	screen.press_node("start")
	assert_int(int(screen.state()["spent"])).is_greater(0)
	# A new run started from that loadout carries the saved picks.
	var state: RunState = RunState.new_run(1, CharacterDatabase.starting_deck("rogue"), 3, "rogue")
	assert_array(LoadoutStart.apply(state, LoadoutStore.new(STORE_PATH).entry("rogue", 0))).is_empty()
	assert_int(state.passives.size()).is_equal(5)
	# Respec is free and empties the file, and a run from it has no passives.
	assert_bool(bool(screen.respec_all().get("ok", false))).is_true()
	assert_array(_saved_picks()).is_empty()
	var state2: RunState = RunState.new_run(1, CharacterDatabase.starting_deck("rogue"), 3, "rogue")
	assert_array(LoadoutStart.apply(state2, LoadoutStore.new(STORE_PATH).entry("rogue", 0))).is_empty()
	assert_int(state2.passives.size()).is_equal(0)
	# The wallet itself was never spent down: it is the budget that moves.
	assert_int(PlayerProfile.new(PROFILE_PATH).shares_wallet).is_equal(400)


func test_pressing_every_node_over_and_over_cannot_break_the_cap_or_the_choice_groups() -> void:
	_session([], 1000)  # a wallet big enough that only the cap and the groups can say no
	var screen: HqScreen = await _screen()
	for node: Dictionary in (screen.current_tree()["nodes"] as Array):
		screen.press_node(String(node["id"]))  # one pass in file order: buys while allowed (a second pass would refund)
	var tree: Dictionary = screen.current_tree()
	assert_int(int(tree["spend"])).is_greater(0)
	assert_bool(int(tree["spend"]) <= int(tree["cap"])).override_failure_message("spend %s over cap %s" % [tree["spend"], tree["cap"]]).is_true()
	var picks: Array = _saved_picks()
	var allocation: Dictionary = {"version": 2, "trees": {"rogue": picks}}
	assert_bool(PassiveAllocation.is_empty(allocation)).is_false()
	assert_bool(bool(screen.state()["stale"])).is_false()  # a UI-built allocation always passes `check`
	var refused_for_cap: int = 0
	for node: Dictionary in (tree["nodes"] as Array):
		if String(node.get("reason", "")) == "cap":
			refused_for_cap += 1
	assert_int(refused_for_cap).override_failure_message("a 1000 wallet and one pass in file order should leave some node blocked by the cap").is_greater(0)
	var keystones: int = 0
	for id: String in ["bl_k", "gb_k"]:
		if picks.has(id):
			keystones += 1
	assert_int(keystones).is_less_equal(1)
	assert_bool(picks.has("hr_hit") and picks.has("hr_run")).is_false()
	assert_bool(picks.has("bl_deep") and picks.has("bl_fast")).is_false()


func test_a_hand_edited_allocation_with_both_keystones_shows_the_notice_and_reset_fixes_it() -> void:
	var both: Array[String] = []
	both.append_array(BLEED_PATH)
	both.append_array(GRIEVANCE_PATH)
	_session(both, 1000)
	var screen: HqScreen = await _screen()
	assert_bool(bool(screen.state()["stale"])).is_true()
	assert_object(screen._reset_button).is_not_null()
	# A stale tree refuses a buy through the UI rather than adding to the mess.
	assert_dict(screen.press_node("sv1")).is_empty()
	assert_array(_saved_picks()).contains_exactly(both)
	assert_bool(bool(screen.reset_stale().get("ok", false))).is_true()
	assert_bool(bool(screen.state()["stale"])).is_false()
	assert_array(_saved_picks()).is_empty()
	# Run start keeps META2a's rule for the same stale file: drop the passives and start.
	_session(both, 1000)
	var state: RunState = RunState.new_run(1, CharacterDatabase.starting_deck("rogue"), 3, "rogue")
	LoadoutStart.apply(state, LoadoutStore.new(STORE_PATH).entry("rogue", 0))
	assert_int(state.passives.size()).is_equal(0)


## D1 regression (qa 2026-12-03): `--open-hq=` opens HQ for the REAL loadouts when it is the only flag, so a hand-launched `--open-hq=1` could buy into
## (and a run from it could earn shares into) the real user:// files. Every other flag that picks a screen or a file is a debug flag. Fails until the prefix is added.
func test_open_hq_alone_is_a_debug_launch_so_it_cannot_touch_the_real_files(do_skip: bool = true, skip_reason: String = "D1 open (docs/reviews/2026-12-03-meta3-qa.md): remove do_skip when --open-hq is added to RunSave.DEBUG_FLAG_PREFIXES") -> void:
	assert_bool(RunSave.args_suppress(PackedStringArray(["--open-hq=1"]))).override_failure_message("--open-hq= is not in RunSave.DEBUG_FLAG_PREFIXES").is_true()


const BLEED_BUILD: Array[String] = ["bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "bl_k", "sv1", "sv2", "sv3", "sv_hp", "sv_n_hp", "hr1", "hr2", "hr3", "hr_hit", "hr_n_hit", "gb1", "gb2", "gb3", "gb_light"]


## The brief's "capped Bleed build" through the UI: 20 picks reach 310 of 336, the next notable is refused for the cap, and a new run gets all 20.
func test_a_capped_bleed_build_bought_through_the_ui_refuses_the_next_notable_and_reaches_a_new_run() -> void:
	_session([], 400)
	var screen: HqScreen = await _screen()
	for id: String in BLEED_BUILD:
		assert_bool(bool(screen.press_node(id).get("ok", false))).override_failure_message("buy " + id).is_true()
	assert_int(int(screen.current_tree()["spend"])).is_equal(310)
	assert_dict(screen.press_node("gb_n_light")).is_empty()  # 30 more would pass the 336 cap
	assert_str(screen._message).contains("cap")
	assert_int(int(screen.current_tree()["spend"])).is_equal(310)
	var state: RunState = RunState.new_run(1, CharacterDatabase.starting_deck("rogue"), 3, "rogue")
	assert_array(LoadoutStart.apply(state, LoadoutStore.new(STORE_PATH).entry("rogue", 0))).is_empty()
	assert_int(state.passives.size()).is_equal(20)
