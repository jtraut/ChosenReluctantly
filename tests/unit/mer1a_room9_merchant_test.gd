class_name Mer1aRoom9MerchantTest
extends GdUnitTestSuite
## MER1-A: every act places exactly one merchant, in room 9 (data/map.json `types.merchant.exactly`), none in rooms 1-8; it is reachable from room 1 and leads to the
## boss; a run saved before MER1 keeps the map it was saved with.

const SEEDS: int = 40
const SAVE_PATH := "user://tests/mer1a_run_save.json"


func after_test() -> void:
	RunSave.delete_save()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.acts_override = 0
	MapConfig.reset_cache()


func _merchants(map: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in (map["nodes"] as Array):
		if String(entry["type"]) == "merchant":
			out.append(entry)
	return out


func test_the_shipped_data_places_one_merchant_in_room_nine() -> void:
	var entry: Dictionary = MapConfig.get_config()["types"]["merchant"]
	assert_int(int(entry["exactly"])).is_equal(1)
	assert_array(entry["rooms"]).is_equal([9.0, 9.0])
	assert_array(MapConfig.placed_types(MapConfig.get_config()).keys()).contains_exactly(["merchant"])
	assert_array(MerchantSwitch.shipped_problems()).is_empty()  # merchant_on.json agrees with map.json


func test_every_act_of_a_seed_sweep_has_exactly_one_merchant_in_room_nine_and_none_before() -> void:
	for act in range(1, 4):
		for seed_value in range(1001, 1001 + SEEDS):
			var result: Dictionary = MapGenerator.build(seed_value, {}, {}, act, 3)
			assert_bool(bool(result["ok"])).is_true()
			var map: Dictionary = result["map"]
			var found: Array[Dictionary] = _merchants(map)
			assert_int(found.size()).is_equal(1)
			assert_int(int(found[0]["room"])).is_equal(9)
			assert_array(MapRules.check(map, MapConfig.for_act(MapConfig.get_config(), act, 3))).is_empty()
			for entry: Dictionary in (map["nodes"] as Array):
				if int(entry["room"]) <= 8:
					assert_str(String(entry["type"])).is_not_equal("merchant")


func test_the_one_act_map_has_it_too() -> void:
	for seed_value in range(1, 1 + SEEDS):
		var map: Dictionary = MapGenerator.generate(seed_value)
		assert_int(_merchants(map).size()).is_equal(1)
		assert_int(int(_merchants(map)[0]["room"])).is_equal(9)


func test_the_merchant_is_reachable_from_room_one_leads_to_the_boss_and_can_be_skipped() -> void:
	for act in range(1, 4):
		for seed_value in range(1001, 1001 + SEEDS):
			var map: Dictionary = MapGenerator.generate(seed_value, {}, {}, act, 3)
			var merchant: int = int(_merchants(map)[0]["id"])
			var through: int = 0
			var around: int = 0
			for path: Array in MapGraph.all_paths(map):
				if path.has(merchant):
					through += 1
					assert_int(int(MapGraph.node(map, int(path[0]))["room"])).is_equal(1)  # starts in room 1
				else:
					around += 1
			assert_int(through).is_greater(0)  # reachable from room 1, and its paths run on to the boss (all_paths ends at the boss)
			assert_int(around).is_greater(0)  # D42: a route may skip it
			assert_array(MapGraph.next_ids(map, merchant)).is_equal([MapGraph.boss_id(map)])


func test_an_exactly_rule_is_enforced_by_the_rules_and_the_validator() -> void:
	var cfg: Dictionary = MapConfig.get_config()
	var map: Dictionary = MapGenerator.generate(3)
	assert_array(MapRules.type_problems(map, cfg)).is_empty()
	var two: Dictionary = map.duplicate(true)
	for entry: Dictionary in (two["nodes"] as Array):
		if int(entry["room"]) == 9 and String(entry["type"]) != "merchant":
			entry["type"] = "merchant"
			break
	assert_array(MapRules.type_problems(two, cfg)).is_not_empty()
	var none: Dictionary = map.duplicate(true)
	for entry: Dictionary in (none["nodes"] as Array):
		if String(entry["type"]) == "merchant":
			entry["type"] = "combat"
	assert_array(MapRules.type_problems(none, cfg)).is_not_empty()
	var bad: Dictionary = cfg.duplicate(true)
	bad["types"]["merchant"]["rooms"] = [4, 9]
	assert_array(MapConfig.validate(bad)).is_not_empty()  # exactly needs a one-room window
	bad = cfg.duplicate(true)
	bad["types"]["merchant"]["exactly"] = 2
	assert_array(MapConfig.validate(bad)).is_not_empty()
	bad = cfg.duplicate(true)
	bad["types"]["merchant"]["weight"] = 0  # off: nothing is placed
	assert_array(MapConfig.validate(bad)).is_empty()
	assert_bool(MapConfig.placed_types(bad).is_empty()).is_true()


func test_a_run_saved_before_mer1_loads_its_map_as_saved() -> void:
	# The pre-MER1 rule: a weighted merchant anywhere in rooms 4-9.
	var old_cfg: Dictionary = MapConfig.get_config().duplicate(true)
	(old_cfg["types"]["merchant"] as Dictionary).erase("exactly")
	old_cfg["types"]["merchant"]["rooms"] = [4, 9]
	var old_map: Dictionary = {}
	for seed_value in range(1, 200):
		var candidate: Dictionary = MapGenerator.generate(seed_value, old_cfg, {}, 1, 1)
		var found: Array[Dictionary] = _merchants(candidate)
		if not found.is_empty() and int(found[0]["room"]) < 9:
			old_map = candidate
			break
	assert_bool(old_map.is_empty()).is_false()
	assert_array(MapRules.type_problems(old_map, MapConfig.get_config())).is_not_empty()  # it is not a MER1 map
	DirAccess.make_dir_recursive_absolute("user://tests")
	RunSave.reset()
	RunSave.path = SAVE_PATH
	RunSave.persist_override = true
	RunSave.delete_save()
	RunSession.clear()
	RunSession.map_override = 1
	RunSession.acts_override = 1
	RelicDatabase.load_all()
	var state: RunState = RunSession.begin_new_run(5)
	assert_object(state).is_not_null()
	state.map = old_map.duplicate(true)
	var ctx: Dictionary = RunChoices.shipped_context(CharacterDatabase.pools("rogue"))
	var next: Array[int] = RunNodes.reachable_ids(state)
	assert_bool(bool(RunNodes.apply(state, "node:%d" % next[0], ctx)["ok"])).is_true()
	state.hp = 20.0
	state.max_hp = 30.0
	state.record_room({"index": state.room_index, "type": "combat", "wave_id": "combat_intro"}, 20.0, 12.5)
	RunNodes.open(state)
	assert_bool(RunSave.write(state)).is_true()
	RunSession.clear()
	assert_bool(RunSave.load_save()).is_true()
	var resumed: RunState = RunSession.current
	assert_dict(resumed.map).is_equal(old_map)  # not regenerated, not re-validated against the new rule
	assert_array(RunNodes.reachable_ids(resumed)).is_equal(RunNodes.reachable_ids(state))
	assert_bool(state.equals(resumed)).is_true()
