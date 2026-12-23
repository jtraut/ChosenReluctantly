class_name Meta1bQaTest
extends GdUnitTestSuite
## META1b qa: the act screen in a real run reads the severance through RunController.elite_severance() (act_summary() carries no "severance" key, so the
## ux test's injected key is not the production path). Scratch profile only; the real user://profile.json is never touched.

const PROFILE := "user://tests/meta1b_qa_profile.json"
const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	_wipe()
	LoadoutSession.reset()
	RunSave.reset()
	RunSession.clear()
	MetaConfig.reset()


func after_test() -> void:
	_wipe()
	LoadoutSession.reset()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = -1
	MetaConfig.reset()


func _wipe() -> void:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(PROFILE + suffix):
			DirAccess.remove_absolute(PROFILE + suffix)


func test_act_summary_has_no_severance_key_and_the_getter_is_the_source() -> void:
	RunSave.persist_override = false  # never the real run save
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE
	RunSession.map_override = 1
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.room_index = 3
	MetaShares.on_room_cleared(state, "elite")
	state.room_index = 5
	MetaShares.on_room_cleared(state, "elite")
	state.jump_to_room(9)
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var controller: RunController = main.run_controller
	assert_bool(controller.act_summary().has("severance")).is_false()
	assert_dict(controller.elite_severance()).is_equal({"count": 2, "per_elite": 3, "total": 6})
	var screen: ActScreen = main.get_node("ActScreen") as ActScreen
	controller._finish_room(0.0)
	controller.pick_relic(state.offer[0])
	controller.choose("skip")
	controller.choose(SubclassPick.OPTION_PREFIX + "assassin")  # SC3d: the Rogue has two options now, so the act-end pick cannot be skipped
	controller.choose("skip")  # and its pick-time card offer is rejected
	assert_int(state.act).is_equal(2)
	assert_str(screen.severance_label.text).is_equal("Severance: 2 elites, +6 shares")
	assert_bool(screen.severance_label.visible).is_true()
	# A resume (any show_act that is not the act_started signal) shows no severance line, though the run still holds the markers.
	screen.disarm()
	screen.dismiss()
	screen.show_act(controller.act_summary())
	assert_bool(screen.severance_label.visible).is_false()
	assert_int(PlayerProfile.new(PROFILE).shares_wallet).is_equal(6 + 10)
