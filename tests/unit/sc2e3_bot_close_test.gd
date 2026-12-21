class_name Sc2e3BotCloseTest
extends GdUnitTestSuite
## SC2e3: the close bot's ward, dash-in and crowd-card rules (BotClose). Pure logic: the cards are found from data, a fixture card works like the shipped one,
## and the sim reaches all of it only through `_tight_close()`.

const WAVE_SIM_PATH := "res://tools/wave_sim.gd"
const FIXTURE_WARD_ID := "test_close_ward"


func after_test() -> void:
	CardDatabase._cards.erase(FIXTURE_WARD_ID)
	SubclassDatabase.reset()


func _ward_card(radius: float) -> Dictionary:
	return {
		"id": FIXTURE_WARD_ID, "slot_type": "utility", "pool": "wizard_battlemage",
		"effects": [{"template": "buff", "params": {"stat": "armor", "modifier_type": "additive", "value": 10.0, "duration": 3.0, "triggers": [
			{"event": "player_damaged", "effects": []},
			{"event": "dash_ended", "condition": {"type": "enemies_within", "radius": radius, "count": 1}, "effects": []}]}}]}


func test_the_shipped_ward_and_crowd_cards_are_found_from_data_without_ids() -> void:
	var wards: Array[String] = []
	var crowd: Array[String] = []
	for card_value: Variant in CardDatabase.cards_for_pool("wizard_battlemage"):
		var card: Dictionary = card_value
		if BotClose.is_ward(card):
			wards.append(String(card["id"]))
		if BotClose.is_crowd_card(card):
			crowd.append(String(card["id"]))
	assert_int(wards.size()).is_equal(1)
	assert_int(crowd.size()).is_greater_equal(2)  # Open Door Policy and Mandatory Hug at SC2e2; at least those two
	assert_bool(crowd.has(wards[0])).is_false()  # the ward is a buff, never a crowd card


func test_a_fixture_ward_is_recognised_and_its_nova_radius_read() -> void:
	var card: Dictionary = _ward_card(3.5)
	assert_bool(BotClose.is_ward(card)).is_true()
	assert_bool(BotClose.is_crowd_card(card)).is_false()
	assert_float(BotClose.nova_radius(card)).is_equal(3.5)
	assert_float(BotClose.nova_radius({"effects": []})).is_equal(BotClose.DEFAULT_NOVA_RADIUS)


func test_a_fixture_ward_in_a_slot_deck_is_found() -> void:
	CardDatabase.get_card("neutral_backward_leap")  # make sure the database is loaded before the fixture goes in
	CardDatabase._cards[FIXTURE_WARD_ID] = _ward_card(2.5)
	var owned: Array[String] = [FIXTURE_WARD_ID]
	var slots: Dictionary = {"utility": CardSlot.new("utility", 5.0, owned)}
	assert_str(BotClose.ward_slot_type(slots)).is_equal("utility")
	assert_str(BotClose.ward_card_id(slots)).is_equal(FIXTURE_WARD_ID)
	var none_owned: Array[String] = []
	assert_str(BotClose.ward_slot_type({"utility": CardSlot.new("utility", 5.0, none_owned)})).is_equal("")


func test_a_crowd_card_is_any_card_with_an_enemies_within_condition() -> void:
	var crowd: Dictionary = {"effects": [{"template": "aoe", "params": {}}, {"template": "aoe", "params": {}, "condition": {"type": "enemies_within", "radius": 2.5, "count": 2}}]}
	var plain: Dictionary = {"effects": [{"template": "aoe", "params": {}}]}
	var other: Dictionary = {"effects": [{"template": "aoe", "params": {}, "condition": {"type": "status_on_target", "status_id": "burn"}}]}
	assert_bool(BotClose.is_crowd_card(crowd)).is_true()
	assert_bool(BotClose.is_crowd_card(plain)).is_false()
	assert_bool(BotClose.is_crowd_card(other)).is_false()


func test_the_dash_in_uses_only_a_movement_dash_that_moves_toward_the_aim() -> void:
	var toward: Dictionary = {"slot_type": "movement", "effects": [{"template": "dash", "params": {"distance": 5.0}}]}
	var away: Dictionary = {"slot_type": "movement", "effects": [{"template": "dash", "params": {"distance": 6.5, "direction_mode": "away_from_aim"}}]}
	var heal: Dictionary = {"slot_type": "movement", "effects": [{"template": "heal", "params": {}}]}
	assert_float(float(BotClose.dash_in_params(toward)["distance"])).is_equal(5.0)
	assert_bool(BotClose.dash_in_params(away).is_empty()).is_true()
	assert_bool(BotClose.dash_in_params(heal).is_empty()).is_true()


func test_ward_cast_gate() -> void:
	assert_bool(BotClose.should_cast_ward(3.9, 0)).is_true()
	assert_bool(BotClose.should_cast_ward(12.0, BotClose.WARD_PACK_COUNT)).is_true()  # a pack ahead
	assert_bool(BotClose.should_cast_ward(12.0, BotClose.WARD_PACK_COUNT - 1)).is_false()  # nothing near: hold it
	assert_bool(BotClose.should_cast_ward(INF, 0)).is_false()


func test_crowd_cards_wait_up_to_the_cap_then_fire() -> void:
	assert_bool(BotClose.crowd_should_fire(true, 0.0)).is_true()
	assert_bool(BotClose.crowd_should_fire(false, 0.0)).is_false()
	assert_bool(BotClose.crowd_should_fire(false, BotClose.CROWD_WAIT_MAX_S - 0.01)).is_false()
	assert_bool(BotClose.crowd_should_fire(false, BotClose.CROWD_WAIT_MAX_S)).is_true()


func test_dash_in_aims_at_the_densest_landing() -> void:
	var from := Vector3.ZERO
	var pack: Array[Vector3] = [Vector3(5, 0, 0), Vector3(5.5, 0, 1), Vector3(5, 0, -1), Vector3(0, 0, 9)]
	var hit: Dictionary = BotClose.dash_in_target(from, pack, 5.0, 2.5)
	assert_bool(bool(hit["ok"])).is_true()
	assert_int(int(hit["count"])).is_equal(3)
	assert_float((hit["aim"] as Vector3).z).is_less(2.0)  # toward the pack, not the lone enemy at z 9
	var lone: Array[Vector3] = [Vector3(0, 0, 20)]
	assert_bool(bool(BotClose.dash_in_target(from, lone, 5.0, 2.5)["ok"])).is_false()  # out of reach: no dash-in
	var none: Array[Vector3] = []
	assert_bool(bool(BotClose.dash_in_target(from, none, 5.0, 2.5)["ok"])).is_false()


func test_the_sim_reaches_the_close_rules_only_behind_the_tight_close_gate() -> void:
	var source: String = FileAccess.get_file_as_string(WAVE_SIM_PATH)
	var calls: int = 0
	var lines: PackedStringArray = source.split("\n")
	for i in lines.size():
		if lines[i].contains("_close_cards(enemies, me, nearest_d)") and not lines[i].begins_with("func"):
			calls += 1
			assert_bool(lines[i - 1].contains("_tight_close()")).is_true()
	assert_int(calls).is_equal(1)


func test_the_close_line_is_empty_when_the_bot_never_ran_it() -> void:
	var sim: Node = (load(WAVE_SIM_PATH) as GDScript).new()
	auto_free(sim)
	assert_str(sim._close_text(sim._close_blank(), {}, 1)).is_empty()


func test_crowd_live_reads_the_games_own_proximity_check_and_is_false_with_nobody_near() -> void:
	var crowd: Dictionary = {"effects": [{"template": "aoe", "params": {}, "condition": {"type": "enemies_within", "radius": 2.5, "count": 2}}]}
	var caster := Node3D.new()
	add_child(caster)
	auto_free(caster)
	assert_bool(BotClose.crowd_live(crowd, caster)).is_false()
	assert_bool(BotClose.crowd_live({"effects": [{"template": "aoe", "params": {}}]}, caster)).is_false()
