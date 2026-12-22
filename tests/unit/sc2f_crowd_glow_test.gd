class_name Sc2fCrowdGlowTest
extends GdUnitTestSuite
## SC2f: the slot glow (SlotSynergy.is_live / condition_live) reads `enemies_within` through EnemyProximity, the cast-time check, so glow and cast agree.
## Also the CardSummary default wording for that condition (no `text` dict).

const CROWD_CARDS: Array[String] = ["battlemage_open_door_policy", "battlemage_mandatory_hug"]

var _positions: Array[Vector3] = []


func before_test() -> void:
	_positions = []
	EnemyProximity.positions_override = func() -> Array[Vector3]: return _positions


func after_test() -> void:
	EnemyProximity.positions_override = Callable()


func _view() -> Dictionary:
	return {"origin": Vector3(1.0, 0.0, 1.0)}


func _at(distance: float) -> Vector3:
	return Vector3(1.0 + distance, 0.0, 1.0)


func _condition(card: Dictionary) -> Dictionary:
	return SlotSynergy.conditional_effects(card)[0]["condition"]


func test_crowd_cards_glow_only_with_enough_enemies_inside_the_radius() -> void:
	for id: String in CROWD_CARDS:
		var card: Dictionary = CardDatabase.get_card(id)
		var condition: Dictionary = _condition(card)
		var radius: float = float(condition["radius"])
		var count: int = int(condition["count"])
		assert_bool(SlotSynergy.is_live(card, _view())).is_false()  # nobody near
		_positions = []
		for i: int in range(count):
			_positions.append(_at(radius + 0.5))  # all just outside
		assert_bool(SlotSynergy.is_live(card, _view())).is_false()
		_positions = []
		for i: int in range(count - 1):
			_positions.append(_at(radius - 0.5))
		assert_bool(SlotSynergy.is_live(card, _view())).is_false()  # one short
		_positions.append(_at(radius))  # edge counts, as at cast time
		assert_bool(SlotSynergy.is_live(card, _view())).is_true()
		assert_bool(SlotSynergy.is_live(card, _view())).is_equal(EnemyProximity.condition_met_at(condition, _view()["origin"]))
		_positions = []


func test_condition_met_at_matches_condition_met_for_a_caster() -> void:
	var body := Node3D.new()
	add_child(body)
	body.position = Vector3(1.0, 0.0, 1.0)
	_positions = [_at(1.0)]
	var condition: Dictionary = {"type": "enemies_within", "radius": 2.0, "count": 1}
	assert_bool(EnemyProximity.condition_met(condition, body)).is_true()
	assert_bool(EnemyProximity.condition_met_at(condition, body.global_position)).is_true()
	_positions = [_at(3.0)]
	assert_bool(EnemyProximity.condition_met(condition, body)).is_false()
	assert_bool(EnemyProximity.condition_met_at(condition, body.global_position)).is_false()
	body.free()


func test_effect_line_words_enemies_within_without_a_text_dict() -> void:
	var card: Dictionary = CardDatabase.get_card("battlemage_mandatory_hug")
	var line: String = CardSummary.effect_line(card)
	assert_str(line).contains("enemies within")
	assert_str(CardSummary.condition_text({"type": "enemies_within", "radius": 2.5, "count": 2})).is_equal("With at least 2 enemies within 2.5 m")
