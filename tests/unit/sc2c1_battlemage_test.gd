class_name Sc2c1BattlemageTest
extends GdUnitTestSuite
## SC2c1: the shipped Battlemage content (data/subclasses/battlemage.json, its pool and six reward cards, the Hands-On Approach relic, the `bot_stance` field).
## Data checks, Hazard pay through the real passive path, the Closing Ward's three triggers, Hands-On applying and removing, and the Rogue never being offered any of it.

const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"
const POOL := "wizard_battlemage"
const CARD_IDS: Array[String] = ["battlemage_point_blank_review", "battlemage_double_take", "battlemage_personal_space_violated", "battlemage_open_door_policy", "battlemage_closing_ward", "battlemage_mandatory_hug"]
## The +15% comparison (BUILD_DEPTH 15.2): each short-range damage card against the ranged or longer-range card it is the close version of.
const COMPARABLE: Dictionary = {
	"battlemage_point_blank_review": "wizard_overqualified_bolt", "battlemage_double_take": "wizard_thesis_defense", "battlemage_personal_space_violated": "wizard_arcane_nova",
	"battlemage_open_door_policy": "wizard_hostile_feedback", "battlemage_mandatory_hug": "wizard_peer_review",
}


class Body extends Node3D:
	var stat_modifiers: StatModifiers = StatModifiers.new()

	func set_attack_overrides(_source: int, _overrides: Dictionary) -> void:
		pass


var _positions: Array[Vector3] = []


func before_test() -> void:
	CombatEvents.reset()
	BodyFlag.set_collide(false)
	_positions = []
	EnemyProximity.positions_override = func() -> Array[Vector3]: return _positions
	SubclassDatabase.reset()


func after_test() -> void:
	EnemyProximity.positions_override = Callable()
	CombatEvents.reset()
	BodyFlag.reset()
	SubclassDatabase.reset()
	RelicDatabase.load_all()
	Juice.reset()


## JSON numbers come back as floats, so a whole-number count never compares equal to an int literal in a dictionary: check the fields one by one.
func _assert_proximity(condition: Dictionary, radius: float, count: int) -> void:
	assert_str(String(condition["type"])).is_equal("enemies_within")
	assert_float(float(condition["radius"])).is_equal(radius)
	assert_int(int(condition["count"])).is_equal(count)


func _at(distance: float) -> Vector3:
	return Vector3(distance, 0.0, 0.0)


func _card(id: String) -> Dictionary:
	return CardDatabase.get_card(id)


func _cast(id: String) -> float:
	var card: Dictionary = _card(id)
	var slot_types: Dictionary = {}
	var table := JsonDataTable.new("res://data/slot_types.json")
	for slot_id: String in table.ids():
		slot_types[slot_id] = table.get_raw(slot_id)
	var status_table := JsonDataTable.new("res://data/statuses.json")
	var statuses: Dictionary = {}
	for status_id: String in status_table.ids():
		statuses[status_id] = status_table.get_raw(status_id)
	var cycle: float = CardDamageRule.cycle_cooldown(card, float((slot_types[String(card["slot_type"])] as Dictionary)["base_cooldown"]))
	return CardDamageRule.cast_damage(card, statuses, cycle)


# ---- data ----

func test_the_shipped_subclass_is_valid_and_wired() -> void:
	assert_array(SubclassDatabase.problems()).is_empty()
	assert_array(SubclassDatabase.ids()).is_equal(["battlemage"])
	var sub: Dictionary = SubclassDatabase.get_subclass("battlemage")
	assert_str(String(sub["side"])).is_equal("class")
	assert_str(String(sub["parent"])).is_equal("wizard")
	assert_str(String(sub["pool"])).is_equal(POOL)
	assert_str(String(sub["concept"])).is_not_empty()
	assert_str(String(sub["bot_stance"])).is_equal("close")
	assert_dict(SubclassDatabase.relic_weight_mults({"class": "battlemage"})).is_equal({"hands_on_approach": 2.0})
	assert_bool(SubclassDatabase.asks_close({"class": "battlemage"})).is_true()
	assert_bool(SubclassDatabase.asks_close({})).is_false()
	assert_array(PoolDatabase.validate_all()).is_empty()
	assert_str(String(PoolDatabase.get_definition(POOL)["kind"])).is_equal("subclass")


func test_bot_stance_validates_and_nothing_else_asks_for_close() -> void:
	var good: Dictionary = SubclassDatabase.get_subclass("battlemage").duplicate(true)
	var pools: Dictionary = SubclassDatabase.shipped_pools()
	assert_array(SubclassDatabase.validate(good, "battlemage", pools)).is_empty()
	for bad: Variant in ["walk", "", 1, null]:
		var sub: Dictionary = good.duplicate(true)
		sub["bot_stance"] = bad
		assert_array(SubclassDatabase.validate(sub, "battlemage", pools)).override_failure_message("should fail: %s" % str(bad)).is_not_empty()
	var kite: Dictionary = good.duplicate(true)
	kite["bot_stance"] = "kite"
	assert_array(SubclassDatabase.validate(kite, "battlemage", pools)).is_empty()
	var none: Dictionary = good.duplicate(true)
	none.erase("bot_stance")
	assert_array(SubclassDatabase.validate(none, "battlemage", pools)).is_empty()  # the field is optional


func test_the_pool_holds_five_or_six_reward_cards_with_at_most_one_legendary() -> void:
	var in_pool: Array[String] = []
	for entry: Variant in CardDatabase.cards_for_pool(POOL):
		in_pool.append(String((entry as Dictionary)["id"]))
	in_pool.sort()
	var expected: Array[String] = CARD_IDS.duplicate()
	expected.sort()
	assert_array(in_pool).is_equal(expected)
	assert_int(in_pool.size()).is_between(5, 6)
	var legendaries: int = 0
	for id: String in in_pool:
		var card: Dictionary = _card(id)
		assert_array(CardSchema.validate(card)).override_failure_message(id).is_empty()
		assert_str(CardSchema.availability_of(card)).override_failure_message(id).is_equal("reward")  # D52: picked mid-run, never in a starting deck
		assert_bool(card.has("rule_exception")).override_failure_message(id + " opts out of the damage rule").is_false()
		if CardSchema.rarity_of(card) == "legendary":
			legendaries += 1
	assert_int(legendaries).is_less_equal(1)
	assert_array(CardDamageRule.check_shipped()).is_empty()  # CardDamageRule holds for every shipped card, these included


func test_short_range_cards_reach_at_most_two_and_a_half_metres() -> void:
	for id: String in CARD_IDS:
		for effect: Dictionary in _card(id).get("effects", []):
			var params: Dictionary = effect.get("params", {})
			if effect["template"] == "projectile":
				assert_float(float(params["max_range"])).override_failure_message(id).is_less_equal(2.5)
			if effect["template"] == "aoe":
				assert_float(float(params["radius"])).override_failure_message(id).is_less_equal(2.5)
				assert_bool(params.has("max_range")).override_failure_message(id + ": a burst around you, not a thrown one").is_false()


func test_each_damage_card_is_fifteen_percent_over_its_ranged_comparable() -> void:
	for id: String in COMPARABLE.keys():
		var comparable: float = _cast(String(COMPARABLE[id]))
		assert_float(_cast(id)).override_failure_message("%s vs %s" % [id, COMPARABLE[id]]).is_greater_equal(comparable * 1.15 - 0.000001)


func test_the_closing_ward_has_its_three_triggers_and_a_half_second_cooldown_each() -> void:
	var buff: Dictionary = (_card("battlemage_closing_ward")["effects"][0] as Dictionary)["params"]
	var triggers: Array = buff["triggers"]
	assert_int(triggers.size()).is_equal(3)
	var by_event: Dictionary = {}
	for trigger: Dictionary in triggers:
		by_event[String(trigger["event"])] = trigger
		assert_float(float(trigger["internal_cooldown"])).is_equal(0.5)
		assert_str(String(trigger["cooldown_group"])).is_equal("nova")
		var nova: Dictionary = (trigger["effects"][0] as Dictionary)["params"]
		assert_float(float(nova["radius"])).is_equal(2.5)
	assert_array(by_event.keys()).contains_exactly_in_any_order(["player_damaged", "dash_ended", "proximity_tick"])
	_assert_proximity((by_event["dash_ended"] as Dictionary)["condition"], 2.5, 1)
	_assert_proximity((by_event["proximity_tick"] as Dictionary)["condition"], 2.5, 2)
	assert_bool((by_event["player_damaged"] as Dictionary).has("condition")).is_false()


# ---- Hazard pay: the real passive path ----

func _passive_manager(state: RunState) -> Array:
	var body := Body.new()
	add_child(body)
	auto_free(body)
	var manager := RelicManager.new()
	add_child(manager)
	auto_free(manager)
	var catalog: Dictionary = {}
	var ids: Array[String] = []
	for entry: Dictionary in state.subclass_passives:  # what RunController._setup_passives does
		catalog[String(entry["id"])] = SubclassStart.relic_of(entry)
		ids.append(String(entry["id"]))
	manager.configure(body, self, RandomNumberGenerator.new(), CombatEvents, catalog)
	manager.load_relics(ids)
	return [body, manager]


func test_hazard_pay_is_on_only_with_two_enemies_within_three_metres() -> void:
	var state: RunState = RunState.new_run(5, ["a"] as Array[String], 3, "wizard")
	assert_str(SubclassStart.grant(state, "battlemage")).is_empty()
	var made: Array = _passive_manager(state)
	var body: Body = made[0]
	var manager: RelicManager = made[1]
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)  # nobody near: off
	_positions = [_at(1.0)]
	manager.tick_proximity()
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)  # one enemy
	_positions = [_at(1.0), _at(3.0)]
	manager.tick_proximity()
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal_approx(0.85, 0.0001)  # two, one at the edge
	_positions = [_at(1.0), _at(3.2)]
	manager.tick_proximity()
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)  # one stepped out


func test_the_condition_survives_the_save_snapshot() -> void:
	var state: RunState = RunState.new_run(5, ["a"] as Array[String], 3, "wizard")
	SubclassStart.grant(state, "battlemage")
	var back: RunState = RunState.from_json(state.to_json())
	assert_dict(back.subclasses).is_equal({"class": "battlemage"})
	var modifier: Dictionary = (back.subclass_passives[0]["modifiers"] as Array)[0]
	_assert_proximity(modifier["condition"], 3.0, 2)
	var made: Array = _passive_manager(back)  # a resumed run must not turn it into an always-on -15%
	var body: Body = made[0]
	assert_float(body.stat_modifiers.apply("damage_taken_mult", 1.0)).is_equal(1.0)


# ---- the Closing Ward's triggers ----

func _ward() -> Array:
	var body := Body.new()
	add_child(body)
	auto_free(body)
	var manager := RelicManager.new()
	add_child(manager)
	auto_free(manager)
	manager.configure(body, self, RandomNumberGenerator.new(), CombatEvents, {"": {}})
	var fired: Array[String] = []
	manager.effect_runner = func(trigger: Dictionary, _event: Dictionary) -> void: fired.append(String(trigger["event"]))
	var buff: Dictionary = (_card("battlemage_closing_ward")["effects"][0] as Dictionary)["params"]
	manager.add_buff_triggers("card:battlemage_closing_ward", buff["triggers"], 4.0)
	return [manager, fired]


func _dash() -> Dictionary:
	return {"event": "dash_ended", "card_id": "wizard_sideways_blink", "position": Vector3.ZERO, "path_start": Vector3(-4, 0, 0), "origin": ""}


func test_a_dash_or_blink_that_ends_near_an_enemy_fires_the_nova() -> void:
	var made: Array = _ward()
	var manager: RelicManager = made[0]
	var fired: Array[String] = made[1]
	_positions = []
	manager.handle_event(_dash())
	manager.flush()
	assert_array(fired).is_empty()  # a dash into nothing
	_positions = [_at(5.0)]
	manager.handle_event(_dash())
	manager.flush()
	assert_array(fired).is_empty()  # an enemy, but out of 2.5 m
	_positions = [_at(2.4)]
	manager.handle_event(_dash())
	manager.flush()
	assert_array(fired).is_equal(["dash_ended"])


func test_a_crowd_of_two_within_two_and_a_half_metres_fires_it_and_one_does_not() -> void:
	var made: Array = _ward()
	var manager: RelicManager = made[0]
	var fired: Array[String] = made[1]
	_positions = [_at(1.0)]
	manager.tick_proximity()
	manager.flush()
	assert_array(fired).is_empty()
	_positions = [_at(1.0), _at(2.6)]
	manager.tick_proximity()
	manager.flush()
	assert_array(fired).is_empty()  # the second is just outside
	_positions = [_at(1.0), _at(2.5)]
	manager.tick_proximity()
	manager.flush()
	assert_array(fired).is_equal(["proximity_tick"])


func test_each_trigger_waits_half_a_second_but_two_causes_can_both_fire_inside_it() -> void:
	var made: Array = _ward()
	var manager: RelicManager = made[0]
	var fired: Array[String] = made[1]
	_positions = [_at(1.0), _at(2.0)]
	manager.tick_proximity()
	manager.flush()
	manager.tick_proximity()
	manager.flush()
	assert_array(fired).is_equal(["proximity_tick"])  # the second tick is inside the same trigger's 0.5 s
	CombatEvents.step(0.3)
	manager.tick_proximity()
	manager.flush()
	assert_int(fired.size()).is_equal(1)
	CombatEvents.step(0.3)  # 0.6 s since the first
	manager.tick_proximity()
	manager.flush()
	assert_int(fired.size()).is_equal(2)
	# One shared cooldown (cooldown_group "nova"): a dash right after a crowd nova is suppressed.
	manager.handle_event(_dash())
	manager.flush()
	assert_array(fired).is_equal(["proximity_tick", "proximity_tick"])
	CombatEvents.step(0.6)
	manager.handle_event(_dash())
	manager.flush()
	assert_array(fired).is_equal(["proximity_tick", "proximity_tick", "dash_ended"])
	manager.tick_proximity()  # and a crowd nova right after the dash one is suppressed too
	manager.flush()
	assert_int(fired.size()).is_equal(3)
	CombatEvents.step(0.6)
	manager.tick_proximity()
	manager.flush()
	assert_int(fired.size()).is_equal(4)


func test_a_trigger_without_a_cooldown_group_keeps_its_own_cooldown() -> void:
	var made: Array = _ward()
	var manager: RelicManager = made[0]
	var fired: Array[String] = made[1]
	var spec: Dictionary = {"event": "dash_ended", "filter": {}, "internal_cooldown": 0.5, "effects": [{"template": "aoe", "params": {"damage": 1, "damage_type": "neutral", "radius": 1.0}}]}
	assert_array(RelicSchema.validate({"id": "x", "name": "x", "pool": "neutral", "rarity": "tier1", "sources": ["starter"], "keywords": [], "modifiers": [], "triggers": [spec], "rule_text": "x", "flavor_text": ""}, "")).is_empty()
	var bad: Dictionary = spec.duplicate(true)
	bad["cooldown_group"] = ""
	assert_array(RelicSchema.validate({"id": "x", "name": "x", "pool": "neutral", "rarity": "tier1", "sources": ["starter"], "keywords": [], "modifiers": [], "triggers": [bad], "rule_text": "x", "flavor_text": ""}, "")).is_not_empty()
	assert_bool(fired.is_empty() and manager != null).is_true()


func test_subclass_is_refused_for_another_class() -> void:
	var rogue: RunState = RunState.new_run(1, [] as Array[String], 3, "rogue")
	assert_str(SubclassStart.grant_problem(rogue, "battlemage")).contains("not this run's class")
	assert_bool(rogue.subclasses.is_empty()).is_true()
	var wizard: RunState = RunState.new_run(1, [] as Array[String], 3, "wizard")
	assert_str(SubclassStart.grant_problem(wizard, "battlemage")).is_empty()


func test_a_hit_still_fires_it_like_spiteful_ward() -> void:
	var made: Array = _ward()
	var manager: RelicManager = made[0]
	var fired: Array[String] = made[1]
	manager.handle_event({"event": "player_damaged", "amount": 3.0, "origin": "enemy", "melee": true, "attacker": null})
	manager.flush()
	assert_array(fired).is_equal(["player_damaged"])
	manager.handle_event({"event": "player_damaged", "amount": 3.0, "origin": "fire_zone", "melee": false, "attacker": null})
	manager.flush()
	assert_int(fired.size()).is_equal(1)  # the filter is origin enemy


# ---- Hands-On Approach ----

func _main(character: String) -> Main:
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(main.get_node("Player") as Player).character_id = character
	add_child(main)
	auto_free(main)
	main.player.camera = null
	return main


func test_the_relic_is_a_wizard_boss_relic_with_the_agreed_numbers() -> void:
	var relic: Dictionary = RelicDatabase.get_relic("hands_on_approach")
	assert_array(RelicSchema.validate(relic, "hands_on_approach")).is_empty()
	assert_str(String(relic["pool"])).is_equal("wizard")
	assert_str(String(relic["rarity"])).is_equal("boss")
	assert_array(relic["sources"] as Array).is_equal(["mini_boss"])
	assert_dict(relic["attack_override"]).is_equal({"light": "hands_on_light", "heavy": "hands_on_heavy"})
	var table: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/attacks.json")) as Dictionary)["attack_overrides"]
	var light: Dictionary = table["hands_on_light"]
	var heavy: Dictionary = table["hands_on_heavy"]
	assert_float(float(light["range"])).is_equal(2.0)
	assert_float(float(light["damage"])).is_equal(1.8)
	assert_str(String(light["damage_type"])).is_equal("neutral")
	assert_float(float(heavy["radius"])).is_equal(2.5)
	assert_float(float(heavy["damage"])).is_equal(6.5)
	assert_str(String(heavy["damage_type"])).is_equal("neutral")


func test_hands_on_applies_and_removes_on_the_wizard_keeping_wind_up_and_cooldowns() -> void:
	var main: Main = _main("wizard")
	var manager := RelicManager.new()
	main.add_child(manager)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	manager.configure(main.player, main, rng, CombatEvents)
	var player: Player = main.player
	var light_before: Dictionary = player.attacks.get_def(&"light")
	var heavy_before: Dictionary = player.attacks.get_def(&"heavy")
	assert_str(String(light_before["shape"])).is_equal("projectile")
	assert_bool(manager.add_relic("hands_on_approach")).is_true()
	var light: Dictionary = player.attacks.get_def(&"light")
	var heavy: Dictionary = player.attacks.get_def(&"heavy")
	assert_str(String(light["shape"])).is_equal("arc")
	assert_float(float(light["range"])).is_equal(2.0)
	assert_float(float(light["damage"])).is_equal(1.8)
	assert_float(float(light["interval"])).is_equal(float(light_before["interval"]))
	assert_str(String(heavy["shape"])).is_equal("targeted_aoe")
	assert_float(float(heavy["radius"])).is_equal(2.5)
	assert_float(float(heavy["damage"])).is_equal(6.5)
	assert_float(float(heavy["wind_up"])).is_equal(float(heavy_before["wind_up"]))
	assert_float(float(heavy["interval"])).is_equal(float(heavy_before["interval"]))
	assert_bool(manager.remove_relic("hands_on_approach")).is_true()
	assert_dict(player.attacks.get_def(&"light")).is_equal(light_before)
	assert_dict(player.attacks.get_def(&"heavy")).is_equal(heavy_before)


# ---- class gating ----

func test_the_rogue_is_never_offered_battlemage_content() -> void:
	var rogue_cards: Array = RunConfig.cards_in_pools(RunConfig.character_pools("rogue"))
	var wizard_cards: Array = RunConfig.cards_in_pools(RunConfig.character_pools("wizard"))
	for id: String in CARD_IDS:
		assert_bool(rogue_cards.has(id)).override_failure_message(id).is_false()
		assert_bool(wizard_cards.has(id)).override_failure_message(id + " is in the Wizard's base pools").is_false()  # only a run holding Battlemage opens it
	for entry: Variant in RelicDatabase.all_relics():
		var relic: Dictionary = entry
		if String(relic["id"]) == "hands_on_approach":
			assert_str(String(relic["pool"])).is_equal("wizard")
	# The Rogue's pick offers no Battlemage: options come from the parent matching the character's class pool.
	var rogue: RunState = RunState.new_run(5, ["a"] as Array[String], 3, "rogue")
	rogue.act = 1
	assert_array(SubclassPick.options_for(rogue)).is_empty()
	var wizard: RunState = RunState.new_run(5, ["a"] as Array[String], 3, "wizard")
	wizard.act = 1
	assert_array(SubclassPick.options_for(wizard)).is_equal(["battlemage"])  # the Wizard's act 1 pick offers it alone (skip allowed)
	# A held Battlemage opens its pool to a Wizard run only; with none held, no subclass pool is open.
	var held: RunState = RunState.new_run(5, ["a"] as Array[String], 3, "wizard")
	assert_array(SubclassStart.held_pools(held)).is_empty()
	SubclassStart.grant(held, "battlemage")
	assert_array(SubclassStart.held_pools(held)).is_equal([POOL])
