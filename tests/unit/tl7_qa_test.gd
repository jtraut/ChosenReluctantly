extends GdUnitTestSuite
## TL7 qa: a `--run-seed` launch must stay seeded when the run is re-begun with its own seed
## (RunController.confirm_class_pick and confirm_start_choice call `begin_new_run(_state.seed_value, ...)`).
## Found by qa 2026-12-07: pick-screen class change under `--run-seed=7` drew a different hand on each launch.

var _saved_forced: int
var _saved_seeded: bool
var _saved_current: RunState
var _saved_char: String
var _saved_char_forced: bool


func before_test() -> void:
	_saved_forced = RunSession.forced_seed
	_saved_seeded = RunSession.seeded_launch
	_saved_current = RunSession.current
	_saved_char = RunSession.selected_character
	_saved_char_forced = RunSession.character_forced


func after_test() -> void:
	RunSession.forced_seed = _saved_forced
	RunSession.seeded_launch = _saved_seeded
	RunSession.current = _saved_current
	RunSession.selected_character = _saved_char
	RunSession.character_forced = _saved_char_forced


func test_a_class_pick_re_begin_keeps_the_launch_seeded() -> void:
	RunSession.forced_seed = 7
	var first: RunState = RunSession.begin_new_run(-1, "wizard")
	assert_bool(RunSession.seeded_launch).is_true()
	RunSession.begin_new_run(first.seed_value, "rogue")  # exactly what confirm_class_pick does
	assert_bool(RunSession.seeded_launch).is_true()


func test_try_again_after_a_seeded_run_is_random_again() -> void:
	RunSession.forced_seed = 7
	RunSession.begin_new_run(-1, "wizard")
	RunSession.begin_new_run(-1, "wizard")  # what Main does on Try again
	assert_bool(RunSession.seeded_launch).is_false()
	assert_int(RunSession.forced_seed).is_equal(-1)
