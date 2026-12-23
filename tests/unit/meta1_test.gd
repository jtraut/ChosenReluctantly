class_name Meta1Test
extends GdUnitTestSuite
## META1: shares are earned and saved. Profile v2 (migration, bad files), the data, banking at each boss tier, no double pay across save and resume, elites counted,
## and a gated launch earning nothing and writing nothing. Every path is under user://tests/, so the real profile and run save are never touched.

const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const PROFILE := "user://tests/meta1_profile.json"
const SAVE := "user://tests/meta1_run_save.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	_wipe()
	LoadoutSession.reset()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = 0
	MetaConfig.reset()
	RunConfig.reset_cache()
	CardDatabase.load_all()
	RelicDatabase.load_all()


func after_test() -> void:
	_wipe()
	LoadoutSession.reset()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = -1
	RunConfig.reset_cache()
	MetaConfig.reset()
	Juice.reset()
	GamePause.reset()
	get_tree().paused = false


func _wipe() -> void:
	for base: String in [PROFILE, SAVE]:
		for suffix: String in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(base + suffix):
				DirAccess.remove_absolute(base + suffix)


func _put(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _earning() -> void:
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE


func _state(act: int = 1) -> RunState:
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.act = act
	return state


# ---- data ----

func test_the_shipped_data_is_valid_and_has_the_brief_values() -> void:
	assert_array(MetaConfig.validate(MetaConfig.get_config())).is_empty()
	assert_bool(MetaConfig.is_valid()).is_true()
	assert_int(MetaConfig.shares_for("mini_boss_act1")).is_equal(10)
	assert_int(MetaConfig.shares_for("mini_boss_act2")).is_equal(20)
	assert_int(MetaConfig.shares_for("final_boss")).is_equal(40)
	assert_int(MetaConfig.shares_for("nobody")).is_equal(0)
	assert_int(MetaConfig.shares_per_elite()).is_equal(3)


func test_bad_meta_data_is_named() -> void:
	for bad: Dictionary in [{}, {"shares_per_boss": 3}, {"shares_per_elite": -1, "shares_per_boss": {"mini_boss_act1": 10, "mini_boss_act2": 20, "final_boss": 40}},
			{"shares_per_elite": 2.5, "shares_per_boss": {"mini_boss_act1": 10, "mini_boss_act2": 20, "final_boss": 40}}, {"shares_per_boss": {"mini_boss_act1": 10, "mini_boss_act2": 20}},
			{"shares_per_boss": {"mini_boss_act1": -1, "mini_boss_act2": 20, "final_boss": 40}},
			{"shares_per_boss": {"mini_boss_act1": 1.5, "mini_boss_act2": 20, "final_boss": 40}},
			{"shares_per_boss": {"mini_boss_act1": 10, "mini_boss_act2": 20, "final_boss": 40, "extra": 1}},
			{"shares_per_elite": 3, "shares_per_boss": {"mini_boss_act1": 10, "mini_boss_act2": 20, "final_boss": 40}, "surprise": 1}]:
		assert_array(MetaConfig.validate(bad)).override_failure_message(str(bad)).is_not_empty()


# ---- profile v2 ----

func test_a_missing_file_reads_zero_shares() -> void:
	var profile := PlayerProfile.new(PROFILE)
	assert_int(profile.shares_wallet).is_equal(0)
	assert_int(profile.shares_total).is_equal(0)
	assert_int(int(profile.bosses_defeated["final_boss"])).is_equal(0)
	assert_str(profile.problem).is_empty()


func test_a_v1_file_migrates_with_zeros_keeps_runs_and_is_backed_up_on_write() -> void:
	var old_text: String = "{\"version\": 1, \"runs_finished\": 7}"
	_put(PROFILE, old_text)
	var profile := PlayerProfile.new(PROFILE)
	assert_str(profile.problem).is_empty()
	assert_int(profile.runs_finished).is_equal(7)
	assert_int(profile.shares_wallet).is_equal(0)
	assert_bool(profile.bank_boss("mini_boss_act1", 10, "rogue", "fire")).is_true()
	var again := PlayerProfile.new(PROFILE)
	assert_int(again.runs_finished).is_equal(7)
	assert_int(again.shares_wallet).is_equal(10)
	assert_str(FileAccess.get_file_as_string(PROFILE + ".bak")).is_equal(old_text)
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PROFILE))
	assert_int(int(parsed["version"])).is_equal(2)


func test_a_v2_profile_round_trips_every_field() -> void:
	var profile := PlayerProfile.new(PROFILE)
	profile.bank_boss("mini_boss_act1", 10, "rogue", "fire")
	profile.bank_boss("final_boss", 40, "wizard", "fire")
	profile.count_elite("rogue", "fire")
	profile.count_elite("rogue", "fire")
	profile.record_run_finished()
	var again := PlayerProfile.new(PROFILE)
	assert_str(again.problem).is_empty()
	assert_int(again.runs_finished).is_equal(1)
	assert_int(again.shares_wallet).is_equal(50)
	assert_int(again.shares_total).is_equal(50)
	assert_int(int(again.shares_by_class["rogue"])).is_equal(10)
	assert_int(int(again.shares_by_class["wizard"])).is_equal(40)
	assert_int(int(again.shares_by_element["fire"])).is_equal(50)
	assert_int(int(again.bosses_defeated["mini_boss_act1"])).is_equal(1)
	assert_int(int(again.bosses_defeated["mini_boss_act2"])).is_equal(0)
	assert_int(int(again.bosses_defeated["final_boss"])).is_equal(1)
	assert_int(int(again.elites_by_class["rogue"])).is_equal(2)
	assert_int(int(again.elites_by_element["fire"])).is_equal(2)
	assert_dict(again.benefit_ranks).is_empty()


func test_a_bad_v2_file_is_ignored_and_kept_as_a_backup_on_write() -> void:
	var good: Dictionary = PlayerProfile.new(PROFILE).to_dict()
	var variants: Array[Dictionary] = []
	var missing: Dictionary = good.duplicate(true)
	missing.erase("shares_wallet")
	variants.append(missing)
	var negative: Dictionary = good.duplicate(true)
	negative["shares_wallet"] = -5
	variants.append(negative)
	var fraction: Dictionary = good.duplicate(true)
	(fraction["shares_earned"] as Dictionary)["total"] = 1.5
	variants.append(fraction)
	var extra: Dictionary = good.duplicate(true)
	extra["surprise"] = 1
	variants.append(extra)
	var bad_table: Dictionary = good.duplicate(true)
	bad_table["bosses_defeated"] = [1]
	variants.append(bad_table)
	var bad_elites: Dictionary = good.duplicate(true)
	bad_elites["elites_defeated"] = {"by_class": {}}
	variants.append(bad_elites)
	var future: Dictionary = good.duplicate(true)
	future["version"] = 3
	variants.append(future)
	for variant: Dictionary in variants:
		_put(PROFILE, JSON.stringify(variant))
		var profile := PlayerProfile.new(PROFILE)
		assert_str(profile.problem).override_failure_message(JSON.stringify(variant)).is_not_empty()
		assert_int(profile.shares_wallet).is_equal(0)
		assert_int(profile.runs_finished).is_equal(0)
	_put(PROFILE, "garbage")
	var broken := PlayerProfile.new(PROFILE)
	assert_bool(broken.bank_boss("final_boss", 40, "rogue", "fire")).is_true()
	assert_str(FileAccess.get_file_as_string(PROFILE + ".bak")).is_equal("garbage")
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(40)


# ---- banking ----

func test_each_boss_tier_pays_its_data_value_at_the_kill() -> void:
	_earning()
	var state: RunState = _state(1)
	var paid: Dictionary = MetaShares.on_room_cleared(state, "mini_boss")
	assert_str(String(paid["boss_key"])).is_equal("mini_boss_act1")
	assert_int(int(paid["amount"])).is_equal(10)
	state.act = 2
	assert_int(int(MetaShares.on_room_cleared(state, "mini_boss")["amount"])).is_equal(20)
	assert_int(int(MetaShares.on_room_cleared(state, "boss")["amount"])).is_equal(40)
	var profile := PlayerProfile.new(PROFILE)
	assert_int(profile.shares_wallet).is_equal(70)
	assert_int(profile.shares_total).is_equal(70)
	assert_int(int(profile.shares_by_class["rogue"])).is_equal(70)
	assert_int(int(profile.shares_by_element[MetaShares.DEFAULT_ELEMENT])).is_equal(70)
	assert_int(state.shares_this_run()).is_equal(70)
	assert_int(MetaShares.lines(state).size()).is_equal(3)
	assert_str(String(MetaShares.lines(state)[2]["boss_key"])).is_equal("final_boss")


func test_a_double_signal_pays_once() -> void:
	_earning()
	var state: RunState = _state(1)
	assert_int(int(MetaShares.on_room_cleared(state, "mini_boss")["amount"])).is_equal(10)
	assert_bool(MetaShares.on_room_cleared(state, "mini_boss").is_empty()).is_true()
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(10)


func test_other_rooms_pay_nothing() -> void:
	_earning()
	var state: RunState = _state(1)
	for room_type: String in ["combat", "rest", "relic_room", "merchant", "event"]:
		assert_bool(MetaShares.on_room_cleared(state, room_type).is_empty()).is_true()
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(0)


func test_the_marker_survives_a_run_state_round_trip() -> void:
	_earning()
	var state: RunState = _state(1)
	MetaShares.on_room_cleared(state, "mini_boss")
	var loaded: RunState = RunState.from_dict(JSON.parse_string(state.to_json()))
	assert_dict(loaded.shares_paid).is_equal({"mini_boss_act1": 10})
	assert_bool(MetaShares.on_room_cleared(loaded, "mini_boss").is_empty()).override_failure_message("a resumed run paid the boss twice").is_true()
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(10)


func test_a_quit_at_the_reward_screen_and_continue_cannot_pay_twice() -> void:
	# The save holds the boss room's start. Killing the boss patches the marker into that file, so the resumed room's second kill pays nothing.
	_earning()
	RunSave.persist_override = true
	RunSave.path = SAVE
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	_put(SAVE, JSON.stringify({"save_version": RunSave.SAVE_VERSION, "run": state.to_dict()}))
	assert_int(int(MetaShares.on_room_cleared(state, "boss")["amount"])).is_equal(40)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	assert_int(int(((saved["run"] as Dictionary)["shares_paid"] as Dictionary)["final_boss"])).is_equal(40)
	var resumed: RunState = RunState.from_dict((saved["run"] as Dictionary))
	assert_bool(MetaShares.on_room_cleared(resumed, "boss").is_empty()).is_true()
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(40)


func test_patching_markers_leaves_another_runs_save_alone() -> void:
	RunSave.persist_override = true
	RunSave.path = SAVE
	var other: RunState = RunSession.begin_new_run(77, "rogue")
	var text: String = JSON.stringify({"save_version": RunSave.SAVE_VERSION, "run": other.to_dict()})
	_put(SAVE, text)
	var mine: RunState = RunSession.begin_new_run(31, "rogue")
	mine.shares_paid["final_boss"] = 40
	assert_bool(RunSave.patch_markers(mine)).is_false()
	assert_str(FileAccess.get_file_as_string(SAVE)).is_equal(text)


func test_elites_are_counted_once_and_pay_severance() -> void:
	_earning()
	var state: RunState = _state(1)
	state.room_index = 3
	assert_bool(MetaShares.on_room_cleared(state, "elite").is_empty()).is_true()
	MetaShares.on_room_cleared(state, "elite")  # the same room again (a double signal)
	state.room_index = 6
	MetaShares.on_room_cleared(state, "elite")
	MetaShares.on_event_fight_won(state, "elite")
	MetaShares.on_event_fight_won(state, "elite")
	var profile := PlayerProfile.new(PROFILE)
	assert_int(int(profile.elites_by_class["rogue"])).is_equal(3)
	assert_int(int(profile.elites_by_element["fire"])).is_equal(3)
	assert_int(profile.shares_wallet).is_equal(9)  # META1b: 3 elites at shares_per_elite 3
	assert_int(state.kills_counted.size()).is_equal(3)
	var loaded: RunState = RunState.from_dict(JSON.parse_string(state.to_json()))
	assert_array(loaded.kills_counted).is_equal(state.kills_counted)


# ---- gated launches ----

func test_a_gated_launch_earns_nothing_and_writes_nothing() -> void:
	# No override: this headless suite is gated. A stand-in path proves not even that is written.
	LoadoutSession.profile_path = PROFILE
	var state: RunState = _state(1)
	assert_bool(LoadoutSession.profile().can_earn()).is_false()
	assert_bool(MetaShares.on_room_cleared(state, "mini_boss").is_empty()).is_true()
	assert_bool(MetaShares.on_room_cleared(state, "boss").is_empty()).is_true()
	MetaShares.on_room_cleared(state, "elite")
	assert_dict(state.shares_paid).is_empty()
	assert_array(state.kills_counted).is_empty()
	assert_int(LoadoutSession.profile().shares_wallet).is_equal(0)
	assert_int(LoadoutSession.profile().shares_total).is_equal(0)
	assert_bool(FileAccess.file_exists(PROFILE)).is_false()


func test_a_debug_flag_launch_and_a_faked_count_earn_nothing() -> void:
	for arg: String in ["--run-room=29", "--scenario=x", "--sim-run", "--deck=x", "--class=rogue --run-room=3"]:
		LoadoutSession.reset()
		LoadoutSession.apply_args(PackedStringArray(arg.split(" ")))
		assert_bool(LoadoutSession.profile().can_earn()).override_failure_message(arg).is_false()
		assert_bool(MetaShares.on_room_cleared(_state(1), "boss").is_empty()).override_failure_message(arg).is_true()
	LoadoutSession.reset()
	LoadoutSession.apply_args(PackedStringArray(["--runs-finished=3", "--profile-path=" + PROFILE]))
	assert_bool(LoadoutSession.profile().can_earn()).is_false()
	assert_bool(MetaShares.on_room_cleared(_state(1), "boss").is_empty()).is_true()
	assert_bool(FileAccess.file_exists(PROFILE)).is_false()


func test_a_named_scratch_profile_earns_into_that_file_only() -> void:
	# Never reads the real user://profile.json: the profile in use is the scratch file, so that is the only file that can have been written.
	LoadoutSession.apply_args(PackedStringArray(["--profile-path=" + PROFILE, "--run-room=3"]))
	assert_str(LoadoutSession.profile().path).is_equal(PROFILE)
	assert_str(LoadoutSession.profile().path).is_not_equal(PlayerProfile.DEFAULT_PATH)
	assert_int(int(MetaShares.on_room_cleared(_state(1), "boss")["amount"])).is_equal(40)
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(40)


# ---- the controller hook and the UI getters ----

func _spawn() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	return main


func test_the_run_controller_banks_at_the_final_boss_and_exposes_the_lines() -> void:
	_earning()
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.jump_to_room(state.rooms_per_act() - 1 if not state.map.is_empty() else 9)
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	var controller: RunController = main.run_controller
	assert_str(controller.room_type()).is_equal("boss")
	assert_bool(controller.shares_enabled()).is_true()
	assert_int(controller.shares_wallet()).is_equal(0)
	controller._finish_room(0.0)
	assert_int(int(controller.last_summary()["shares"])).is_equal(40)
	assert_int(controller.shares_this_run()).is_equal(40)
	assert_int(controller.shares_lines().size()).is_equal(1)
	assert_int(controller.shares_wallet()).is_equal(40)
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(40)
	assert_int(PlayerProfile.new(PROFILE).runs_finished).is_equal(1)


func test_the_act_transition_summary_reads_the_mini_boss_shares_and_the_wallet() -> void:
	_earning()
	RunSession.map_override = 1
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.jump_to_room(9)  # the act 1 mini-boss
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	var controller: RunController = main.run_controller
	assert_str(controller.room_type()).is_equal("mini_boss")
	var seen: Array[Dictionary] = []
	controller.act_started.connect(func(_act: int, summary: Dictionary) -> void: seen.append(summary))
	controller._finish_room(0.0)
	assert_int(int(controller.last_summary()["shares"])).is_equal(10)
	assert_int(state.shares_this_run()).is_equal(10)
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(10)
	assert_int(PlayerProfile.new(PROFILE).runs_finished).is_equal(0)  # a mini-boss does not end the run
	controller.pick_relic(state.offer[0])
	controller.choose("skip")
	controller.choose(SubclassPick.OPTION_PREFIX + "assassin")  # SC3d: the Rogue has two options now, so the act-end pick cannot be skipped
	controller.choose("skip")  # and its pick-time card offer is rejected
	assert_int(state.act).is_equal(2)
	assert_int(seen.size()).is_equal(1)
	assert_int(int(seen[0]["shares_last_boss"])).is_equal(10)
	assert_int(int(seen[0]["shares_run_total"])).is_equal(10)
	assert_int(int(seen[0]["shares_wallet"])).is_equal(10)
	assert_int(int(controller.act_summary()["shares_last_boss"])).is_equal(10)
	assert_int(controller.shares_lines().size()).is_equal(1)
