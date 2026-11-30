class_name Meta1QaTest
extends GdUnitTestSuite
## META1 qa: coverage added in review. A populated v2 profile on disk is not read, changed or written by a gated launch (so the sim hashes cannot move),
## the wallet accumulates over separate runs, and malformed meta data is rejected by name.
## Every path is under user://tests/; the real user://profile.json is never touched.

const PROFILE := "user://tests/meta1_qa_profile.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	_wipe()
	LoadoutSession.reset()
	RunSession.clear()
	MetaConfig.reset()
	CardDatabase.load_all()


func after_test() -> void:
	_wipe()
	LoadoutSession.reset()
	RunSession.clear()
	MetaConfig.reset()


func _wipe() -> void:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(PROFILE + suffix):
			DirAccess.remove_absolute(PROFILE + suffix)


func _populated_text() -> String:
	var seeded := PlayerProfile.new(PROFILE)
	seeded.runs_finished = 4
	seeded.bank_boss("mini_boss_act1", 10, "rogue", "fire")
	seeded.bank_boss("final_boss", 40, "rogue", "fire")
	seeded.count_elite("rogue", "fire")
	return FileAccess.get_file_as_string(PROFILE)


func test_a_gated_launch_neither_reads_nor_writes_a_populated_profile() -> void:
	var text: String = _populated_text()
	assert_bool(FileAccess.file_exists(PROFILE)).is_true()
	LoadoutSession.reset()
	LoadoutSession.profile_path = PROFILE  # pointed at the populated file but not named, and no persist override: this headless launch is gated
	var profile: PlayerProfile = LoadoutSession.profile()
	assert_bool(profile.can_earn()).is_false()
	assert_int(profile.shares_wallet).is_equal(0)
	assert_int(profile.runs_finished).is_equal(0)
	var state: RunState = RunSession.begin_new_run(5, "rogue")
	for room_type: String in ["mini_boss", "boss", "elite"]:
		assert_bool(MetaShares.on_room_cleared(state, room_type).is_empty()).is_true()
	profile.record_run_finished()
	assert_str(FileAccess.get_file_as_string(PROFILE)).override_failure_message("a gated launch changed the populated profile").is_equal(text)
	assert_bool(FileAccess.file_exists(PROFILE + ".bak")).is_false()


func test_the_wallet_accumulates_over_separate_runs_and_keeps_the_lifetime_tallies() -> void:
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE
	for seed_value: int in [11, 12]:
		var state: RunState = RunSession.begin_new_run(seed_value, "rogue")
		MetaShares.on_room_cleared(state, "mini_boss")
		state.act = 3
		MetaShares.on_room_cleared(state, "boss")
	var profile := PlayerProfile.new(PROFILE)
	assert_int(profile.shares_wallet).is_equal(100)
	assert_int(profile.shares_total).is_equal(100)
	assert_int(int(profile.bosses_defeated["mini_boss_act1"])).is_equal(2)
	assert_int(int(profile.bosses_defeated["final_boss"])).is_equal(2)
	assert_int(int(profile.bosses_defeated["mini_boss_act2"])).is_equal(0)


func test_malformed_meta_data_is_rejected_by_validate() -> void:
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE
	for bad: Dictionary in [{}, {"shares_per_boss": {"mini_boss_act1": -5, "mini_boss_act2": 20, "final_boss": 40}}, {"shares_per_boss": {"mini_boss_act1": 10.5, "mini_boss_act2": 20, "final_boss": 40}}, {"shares_per_boss": {"mini_boss_act1": 10}}]:
		assert_array(MetaConfig.validate(bad)).is_not_empty()
	assert_array(MetaConfig.validate({"shares_per_boss": {"mini_boss_act1": 10, "mini_boss_act2": 20, "final_boss": 40}, "extra": 1})).is_not_empty()
	assert_int(MetaConfig.shares_for("not_a_boss")).is_equal(0)
