class_name Sc2e1BotDraftTest
extends GdUnitTestSuite
## SC2e1: the wave sim bot's subclass drafting and pack back-off (BotDraft). Pure logic: the held pool comes from data (a fixture subclass works like Battlemage), no id is named in the code,
## and the Rogue path (no held subclass, or the kite stance) is untouched.

const VALID_DIR := "res://tests/fixtures/subclasses_valid"


func after_test() -> void:
	SubclassDatabase.reset()


func _pools() -> Dictionary:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table["test_rogue_assassin"] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Assassin", "frame_color": "#d9b48a"}
	table["test_fire_pyro"] = {"kind": "subclass", "parent": "fire", "display_name": "Test Pyro", "frame_color": "#ff6a1f"}
	return table


func test_held_pool_comes_from_data_for_the_shipped_and_a_fixture_subclass() -> void:
	SubclassDatabase.reset()
	assert_array(BotDraft.held_pool_ids({"class": "battlemage"})).is_equal(["wizard_battlemage"])
	assert_array(BotDraft.held_pool_ids({})).is_empty()
	assert_array(BotDraft.held_pool_ids({"class": "no_such_subclass"})).is_empty()
	assert_array(SubclassDatabase.load_all(VALID_DIR, _pools())).is_empty()
	assert_array(BotDraft.held_pool_ids({"class": "test_assassin"})).is_equal(["test_rogue_assassin"])


func test_in_held_pool_reads_the_card_pool_field() -> void:
	SubclassDatabase.reset()
	var pools: Array[String] = BotDraft.held_pool_ids({"class": "battlemage"})
	var in_pool: String = String((CardDatabase.cards_for_pool("wizard_battlemage")[0] as Dictionary)["id"])
	var out_pool: String = String((CardDatabase.cards_for_pool("fire")[0] as Dictionary)["id"])
	assert_str(in_pool).is_not_empty()
	assert_bool(BotDraft.in_held_pool(in_pool, pools)).is_true()
	assert_bool(BotDraft.in_held_pool(out_pool, pools)).is_false()
	assert_bool(BotDraft.in_held_pool(in_pool, [] as Array[String])).is_false()  # nothing held: no preference (the Rogue path)
	assert_bool(BotDraft.has_preferred([out_pool] as Array[String], pools)).is_false()


func test_weighted_pick_prefers_the_pool_and_is_uniform_without_one() -> void:
	SubclassDatabase.reset()
	var pools: Array[String] = BotDraft.held_pool_ids({"class": "battlemage"})
	var in_pool: String = String((CardDatabase.cards_for_pool("wizard_battlemage")[0] as Dictionary)["id"])
	var others: Array[String] = [String((CardDatabase.cards_for_pool("fire")[0] as Dictionary)["id"]), String((CardDatabase.cards_for_pool("fire")[1] as Dictionary)["id"])]
	var offer: Array[String] = [others[0], in_pool, others[1]]
	var hits: int = 0
	for i: int in 1000:
		if BotDraft.pick_index(offer, pools, (float(i) + 0.5) / 1000.0) == 1:
			hits += 1
	assert_float(float(hits)).is_equal_approx(1000.0 * BotDraft.POOL_DRAFT_WEIGHT / (BotDraft.POOL_DRAFT_WEIGHT + 2.0), 1.0)
	var uniform: Array[int] = [0, 0, 0]
	for i: int in 900:
		uniform[BotDraft.pick_index(offer, [] as Array[String], (float(i) + 0.5) / 900.0)] += 1
	assert_array(uniform).is_equal([300, 300, 300])
	assert_int(BotDraft.pick_index([] as Array[String], pools, 0.5)).is_equal(-1)
	assert_int(BotDraft.pick_index(offer, pools, 1.0)).is_less(3)  # a roll of exactly 1 stays in range


func test_back_off_rule() -> void:
	assert_bool(BotDraft.should_back_off(3, 0.49)).is_true()
	assert_bool(BotDraft.should_back_off(2, 0.2)).is_false()
	assert_bool(BotDraft.should_back_off(5, 0.5)).is_false()
	assert_float(BotDraft.BACK_OFF_DISTANCE).is_equal(4.0)


func test_burst_ready_needs_a_ready_slot_showing_a_held_pool_card() -> void:
	SubclassDatabase.reset()
	var pools: Array[String] = BotDraft.held_pool_ids({"class": "battlemage"})
	var card_id: String = String((CardDatabase.cards_for_pool("wizard_battlemage")[0] as Dictionary)["id"])
	var slot := CardSlot.new("attack_aoe", 1.0, [card_id] as Array[String])
	assert_bool(BotDraft.burst_ready({"attack_aoe": slot}, pools)).is_true()
	slot.cooldown_remaining = 1.0
	assert_bool(BotDraft.burst_ready({"attack_aoe": slot}, pools)).is_false()
	slot.cooldown_remaining = 0.0
	assert_bool(BotDraft.burst_ready({"attack_aoe": slot}, [] as Array[String])).is_false()


func test_the_gates_keep_the_rogue_and_the_kite_stance_out() -> void:
	# The sim runs the drafting and the back-off only when BotStance.tight holds. The Rogue (auto, no subclass) and any kite stance are not tight.
	assert_bool(BotStance.tight("auto", false)).is_false()
	assert_bool(BotStance.tight("kite", true)).is_false()
	assert_bool(BotStance.tight("auto", true)).is_true()


func test_any_pool_is_preferred_not_just_the_battlemage_one() -> void:
	# The weighted pick takes pool ids, so a fixture or element pool works the same way.
	var fire_ids: Array[String] = [String((CardDatabase.cards_for_pool("fire")[0] as Dictionary)["id"])]
	var wiz_id: String = String((CardDatabase.cards_for_pool("wizard_battlemage")[0] as Dictionary)["id"])
	var offer: Array[String] = [wiz_id, fire_ids[0]]
	var fire_pool: Array[String] = ["fire"]
	var hits: int = 0
	for i: int in 1000:
		if BotDraft.pick_index(offer, fire_pool, (float(i) + 0.5) / 1000.0) == 1:
			hits += 1
	assert_float(float(hits)).is_equal_approx(1000.0 * BotDraft.POOL_DRAFT_WEIGHT / (BotDraft.POOL_DRAFT_WEIGHT + 1.0), 1.0)
