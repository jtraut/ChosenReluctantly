extends GdUnitTestSuite
## TL7: `--run-seed` repeats the starting hand (card shuffles) and status rolls, room by room.

var _saved_forced: int
var _saved_seeded: bool
var _saved_current: RunState
var _saved_char: String
var _saved_char_forced: bool
var _saved_default_seed: int


func before_test() -> void:
	_saved_forced = RunSession.forced_seed
	_saved_seeded = RunSession.seeded_launch
	_saved_current = RunSession.current
	_saved_char = RunSession.selected_character
	_saved_char_forced = RunSession.character_forced
	_saved_default_seed = Player.default_rng_seed
	Player.default_rng_seed = -1


func after_test() -> void:
	RunSession.forced_seed = _saved_forced
	RunSession.seeded_launch = _saved_seeded
	RunSession.current = _saved_current
	RunSession.selected_character = _saved_char
	RunSession.character_forced = _saved_char_forced
	Player.default_rng_seed = _saved_default_seed


## Starts a run the way `--run-seed=N` does, then deals the hand the way RunController.begin does. Returns every slot's revealed card.
func _first_hand(run_seed: int) -> Array[String]:
	RunSession.forced_seed = run_seed
	var state: RunState = RunSession.begin_new_run(-1, "wizard")
	assert_bool(RunSession.seeded_launch).is_true()
	var player: Player = auto_free((load("res://scenes/player/Player.tscn") as PackedScene).instantiate())
	add_child(player)
	player.reseed(RunController.room_rng_seed(state.seed_value, state.stream_index()))
	player.card_slots.set_deck(state.deck)
	var hand: Array[String] = []
	for slot_type: String in CardSlotController.SLOT_TYPE_ORDER:
		hand.append(player.card_slots.get_slot(slot_type).preview_card_id())
	return hand


func test_same_run_seed_gives_the_same_first_hand_every_time() -> void:
	for run_seed in [7, 12, 99]:
		var first: Array[String] = _first_hand(run_seed)
		assert_array(_first_hand(run_seed)).is_equal(first)
		assert_array(_first_hand(run_seed)).is_equal(first)


func test_each_room_gets_its_own_repeatable_seed() -> void:
	assert_int(RunController.room_rng_seed(7, 0)).is_equal(RunController.room_rng_seed(7, 0))
	assert_int(RunController.room_rng_seed(7, 1)).is_not_equal(RunController.room_rng_seed(7, 0))
	assert_int(RunController.room_rng_seed(8, 0)).is_not_equal(RunController.room_rng_seed(7, 0))


func test_a_random_run_is_not_marked_seeded() -> void:
	RunSession.forced_seed = -1
	RunSession.begin_new_run(-1, "wizard")
	assert_bool(RunSession.seeded_launch).is_false()
