class_name Meta1bTest
extends GdUnitTestSuite
## META1b: elite severance. Banked at the elite kill with the data value, once per run and elite (across save and resume), elite-tier event fights pay and
## normal ones don't, a gated launch earns nothing. Every path is under user://tests/, so the real profile and run save are never touched.

const PROFILE := "user://tests/meta1b_profile.json"
const SAVE := "user://tests/meta1b_run_save.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	_wipe()
	LoadoutSession.reset()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = 0
	MetaConfig.reset()


func after_test() -> void:
	_wipe()
	LoadoutSession.reset()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = -1
	MetaConfig.reset()


func _wipe() -> void:
	for base: String in [PROFILE, SAVE]:
		for suffix: String in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(base + suffix):
				DirAccess.remove_absolute(base + suffix)


func _earning() -> void:
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE


func _state() -> RunState:
	return RunSession.begin_new_run(31, "rogue")


func test_an_elite_kill_banks_the_data_value_into_every_tally() -> void:
	_earning()
	var state: RunState = _state()
	state.room_index = 3
	MetaShares.on_room_cleared(state, "elite")
	var profile := PlayerProfile.new(PROFILE)
	var want: int = MetaConfig.shares_per_elite()
	assert_int(want).is_equal(3)
	assert_int(profile.shares_wallet).is_equal(want)
	assert_int(profile.shares_total).is_equal(want)
	assert_int(int(profile.shares_by_class["rogue"])).is_equal(want)
	assert_int(int(profile.shares_by_element["fire"])).is_equal(want)
	assert_int(int(profile.elites_by_class["rogue"])).is_equal(1)
	assert_dict(MetaShares.elite_summary(state)).is_equal({"count": 1, "per_elite": 3, "total": 3})


func test_a_double_signal_and_a_resume_pay_the_elite_once() -> void:
	_earning()
	RunSave.persist_override = true
	RunSave.path = SAVE
	var state: RunState = _state()
	state.room_index = 3
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify({"save_version": RunSave.SAVE_VERSION, "run": state.to_dict()}))
	file.close()
	MetaShares.on_room_cleared(state, "elite")
	MetaShares.on_room_cleared(state, "elite")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var resumed: RunState = RunState.from_dict(saved["run"] as Dictionary)
	assert_array(resumed.kills_counted).is_equal(["a1_r3"])  # the marker was patched into the save before the profile paid
	MetaShares.on_room_cleared(resumed, "elite")
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(3)
	resumed.room_index = 5  # a different elite pays again
	MetaShares.on_room_cleared(resumed, "elite")
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(6)


func test_an_elite_event_fight_pays_and_a_normal_one_does_not() -> void:
	_earning()
	var state: RunState = _state()
	state.room_index = 4
	MetaShares.on_event_fight_won(state, "normal")
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(0)
	MetaShares.on_event_fight_won(state, "elite")
	MetaShares.on_event_fight_won(state, "elite")
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(3)
	assert_array(state.kills_counted).is_equal(["a1_r4_event"])


func test_non_elite_rooms_pay_no_severance() -> void:
	_earning()
	var state: RunState = _state()
	for room_type: String in ["combat", "rest", "merchant", "event", "relic_room"]:
		MetaShares.on_room_cleared(state, room_type)
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(0)
	assert_int(int(MetaShares.elite_summary(state)["count"])).is_equal(0)


func test_a_gated_launch_earns_no_severance() -> void:
	LoadoutSession.profile_path = PROFILE  # no persist override: gated
	var state: RunState = _state()
	MetaShares.on_room_cleared(state, "elite")
	MetaShares.on_event_fight_won(state, "elite")
	assert_array(state.kills_counted).is_empty()
	assert_int(int(MetaShares.elite_summary(state)["total"])).is_equal(0)
	assert_bool(FileAccess.file_exists(PROFILE)).is_false()
	LoadoutSession.reset()
	LoadoutSession.apply_args(PackedStringArray(["--sim-run", "--deck=x"]))
	var gated: RunState = _state()
	MetaShares.on_room_cleared(gated, "elite")
	assert_array(gated.kills_counted).is_empty()
	assert_bool(LoadoutSession.profile().can_earn()).is_false()
