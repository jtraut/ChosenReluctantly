class_name Sc2e2WaveSimGateTest
extends GdUnitTestSuite
## SC2e2 (qa carry-over from SC2e1): the wave sim's `_tight_close()` drafting gate, not only BotStance. The sim drafts the held subclass's pool and backs off a pack only
## on the tight close path: a close-asking subclass (or `-Stance close`) and not forced to kite. The Rogue under `auto` and any `-Stance kite` run never take it.

const WAVE_SIM_PATH := "res://tools/wave_sim.gd"

var _saved_run: RunState = null


func before_test() -> void:
	_saved_run = RunSession.current
	SubclassDatabase.reset()


func after_test() -> void:
	RunSession.current = _saved_run
	SubclassDatabase.reset()


func _sim(flag: String, held: Dictionary) -> Node:
	var sim: Node = (load(WAVE_SIM_PATH) as GDScript).new()
	auto_free(sim)
	sim._stance_flag = flag
	var state := RunState.new()
	state.subclasses = held
	RunSession.current = state
	return sim


func test_a_close_asking_subclass_under_auto_takes_the_tight_close_path() -> void:
	var sim: Node = _sim(BotStance.AUTO, {"class": "battlemage"})
	assert_bool(sim._tight_close()).is_true()
	assert_array(sim._held_pool_ids()).is_equal(["wizard_battlemage"])


func test_no_subclass_under_auto_is_not_the_tight_close_path() -> void:
	var sim: Node = _sim(BotStance.AUTO, {})
	assert_bool(sim._tight_close()).is_false()  # the Rogue's case: it stays on the old draw
	assert_array(sim._held_pool_ids()).is_empty()


func test_stance_kite_overrides_a_close_asking_subclass() -> void:
	var sim: Node = _sim(BotStance.KITE, {"class": "battlemage"})
	assert_bool(sim._tight_close()).is_false()


func test_stance_close_is_tight_even_without_a_subclass() -> void:
	var sim: Node = _sim(BotStance.CLOSE, {})
	assert_bool(sim._tight_close()).is_true()


func test_outside_a_run_the_gate_is_closed_and_no_pool_is_held() -> void:
	var sim: Node = _sim(BotStance.AUTO, {})
	RunSession.current = null
	assert_bool(sim._tight_close()).is_false()
	assert_array(sim._held_pool_ids()).is_empty()
