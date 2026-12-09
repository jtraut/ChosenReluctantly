class_name Sc1aQaTest
extends GdUnitTestSuite
## SC1a qa probes: pool leaks, a saved subclass run whose data later vanished, side mismatches, weight edges, the debug flag's save suppression, a hand-edited max_hp snapshot.

const VALID_DIR := "res://tests/fixtures/subclasses_valid"
const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"


func after_test() -> void:
	SubclassDatabase.reset()
	RunSession.clear()
	RunSession.start_subclasses = []
	RunSession.map_override = -1


func _pools() -> Dictionary:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table["test_rogue_assassin"] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Assassin", "frame_color": "#d9b48a"}
	table["test_fire_pyro"] = {"kind": "subclass", "parent": "fire", "display_name": "Test Pyro", "frame_color": "#ff6a1f"}
	return table


func _held_state() -> RunState:
	assert_array(SubclassDatabase.load_all(VALID_DIR, _pools())).is_empty()
	var state: RunState = RunState.new_run(5, ["a"] as Array[String], 3)
	SubclassStart.grant(state, "test_assassin")
	return state


func test_pools_for_does_not_mutate_owned_pools() -> void:
	var state: RunState = _held_state()
	var owned: Array[String] = ["rogue", "fire", "neutral"]
	var out: Array = SubclassStart.pools_for(state, owned)
	assert_array(owned).is_equal(["rogue", "fire", "neutral"])
	assert_int(out.size()).is_equal(4)
	assert_array(SubclassStart.pools_for(state, out)).is_equal(out)  # idempotent, no duplicate


func test_saved_run_resumes_after_its_subclass_data_is_removed() -> void:
	var state: RunState = _held_state()
	var json: String = state.to_json()
	SubclassDatabase.load_all("res://tests/fixtures/__none__", {})  # the data file is gone
	assert_bool(SubclassDatabase.has_subclass("test_assassin")).is_false()
	var back: RunState = RunState.from_json(json)
	assert_dict(back.subclasses).is_equal({"class": "test_assassin"})
	assert_int(back.subclass_passives.size()).is_equal(1)
	assert_bool(state.equals(back)).is_true()
	# The snapshot still opens its pool and still carries the passive.
	assert_array(SubclassStart.held_pools(back)).is_equal(["test_rogue_assassin"])
	assert_float(float((back.subclass_passives[0]["modifiers"] as Array)[0]["value"])).is_equal(0.1)
	# A removed subclass can't be granted again.
	assert_str(SubclassStart.grant(RunState.new_run(1, [] as Array[String], 3), "test_assassin")).contains("unknown subclass")


func test_side_mismatch_between_held_map_and_snapshot_uses_the_snapshot() -> void:
	var state: RunState = _held_state()
	var data: Dictionary = state.to_dict()
	data["subclasses"] = {"element": "test_assassin"}  # wrong side for the snapshot
	var back: RunState = RunState.from_dict(data)
	assert_dict(back.subclasses).is_equal({"class": "test_assassin"})
	data["subclasses"] = {"class": "someone_else"}
	assert_dict(RunState.from_dict(data).subclasses).is_equal({"class": "test_assassin"})


func test_saved_junk_shapes_never_crash() -> void:
	var state: RunState = _held_state()
	for junk: Variant in [5, "x", null, [], {}, [1, 2], [{"id": "x"}]]:
		var data: Dictionary = state.to_dict()
		data["subclass_passives"] = junk
		var back: RunState = RunState.from_dict(data)
		assert_array(back.subclass_passives).is_empty()
		assert_dict(back.subclasses).is_empty()
	for junk: Variant in [5, "x", null, [], {"class": 3}, {"moon": "a"}]:
		var data: Dictionary = state.to_dict()
		data["subclasses"] = junk
		var back: RunState = RunState.from_dict(data)
		assert_dict(back.subclasses).is_equal({"class": "test_assassin"})  # the snapshot wins


func test_two_snapshot_entries_on_one_side_keep_the_first() -> void:
	var state: RunState = _held_state()
	var data: Dictionary = state.to_dict()
	var dup: Dictionary = (data["subclass_passives"] as Array)[0].duplicate(true)
	dup["subclass"] = "test_cleric"
	dup["id"] = "subclass_test_cleric"
	(data["subclass_passives"] as Array).append(dup)
	var back: RunState = RunState.from_dict(data)
	assert_int(back.subclass_passives.size()).is_equal(1)
	assert_dict(back.subclasses).is_equal({"class": "test_assassin"})


func test_subclass_weight_validation_edges() -> void:
	var base: Dictionary = RunConfig.rewards().duplicate()
	for bad: Variant in [0, -1, 0.99, 100.5, "1.5", null, true]:
		base["subclass_weight"] = bad
		assert_bool(" ".join(RunConfig._validate_rewards(base)).contains("subclass_weight")).override_failure_message("accepted %s" % str(bad)).is_true()
	for good: Variant in [1, 1.0, 1.5, 100]:
		base["subclass_weight"] = good
		assert_bool(" ".join(RunConfig._validate_rewards(base)).contains("subclass_weight")).override_failure_message("refused %s" % str(good)).is_false()
	base.erase("subclass_weight")
	assert_array(RunConfig._validate_rewards(base)).is_empty()


func test_offer_weight_extremes_are_finite_and_deterministic() -> void:
	var defs: Dictionary = _pools()
	var cards: Array = [
		{"id": "rogue_a", "pool": "rogue", "slot_type": "attack_single", "rarity": "common"},
		{"id": "sub_a", "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common"},
		{"id": "sub_b", "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common"},
	]
	var rewards: Dictionary = {"offer_size": 2, "unowned_weight": 4.0, "owned_weight": 1.0, "subclass_weight": 100.0}
	var held: Array = ["rogue", "test_rogue_assassin"]
	for run_seed: int in range(1, 40):
		var a: Array[String] = RewardOffer.generate(run_seed, 2, [], cards, held, defs, rewards)
		assert_array(a).is_equal(RewardOffer.generate(run_seed, 2, [], cards, held, defs, rewards))
		assert_int(a.size()).is_greater(0)
	# A pool id missing from the pool table (data removed) is just not a subclass pool: no crash, weight 1.
	assert_bool(RewardOffer.is_subclass_pool("gone", defs)).is_false()
	assert_array(RewardOffer.generate(3, 2, [], cards, held, {}, rewards)).is_not_null()


func test_debug_flag_suppresses_the_save() -> void:
	assert_bool(RunSave.args_suppress(PackedStringArray(["--subclass=test_assassin"]))).is_true()
	assert_bool(RunSave.args_suppress(PackedStringArray(["--subclass=a+b", "--run-seed=5"]))).is_true()
	assert_bool(RunSave.args_suppress(PackedStringArray(["--run-seed=5"]))).is_false()


func test_flag_with_run_seed_is_reproducible() -> void:
	assert_bool(SubclassDatabase.load_all(VALID_DIR, _pools()).is_empty()).is_true()
	RunSession.map_override = 0
	RunSession.start_subclasses = ["test_assassin", "test_pyro"] as Array[String]
	var a: RunState = RunSession.begin_new_run(77, "rogue")
	var b: RunState = RunSession.begin_new_run(77, "rogue")
	assert_str(a.to_json()).is_equal(b.to_json())
	RunSession.start_subclasses = [] as Array[String]
	var plain: RunState = RunSession.begin_new_run(77, "rogue")
	assert_bool(plain.to_dict().has("subclasses")).is_false()
	assert_array(plain.deck).is_equal(a.deck)  # granting changes no deck or seed state


func test_hand_edited_max_hp_snapshot_does_not_raise_max_hp() -> void:
	# The validator refuses max_hp on a subclass file, but a saved snapshot is only schema-checked (RelicSchema allows max_hp 1..20). It must not give free max HP.
	assert_bool(SubclassDatabase.load_all(VALID_DIR, _pools()).is_empty()).is_true()
	RunSession.map_override = 0
	var plain: RunState = RunSession.begin_new_run(31, "rogue")
	RunSession.current = plain
	var control: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(control)
	auto_free(control)
	await get_tree().process_frame
	await get_tree().process_frame
	var base_max: float = control.player.health.max_health
	control.queue_free()
	await get_tree().process_frame
	RunSession.start_subclasses = ["test_assassin"] as Array[String]
	var held: RunState = RunSession.begin_new_run(31, "rogue")
	var data: Dictionary = held.to_dict()
	(data["subclass_passives"] as Array)[0]["modifiers"] = [{"stat": "max_hp", "modifier_type": "additive", "value": 20}]
	var loaded: RunState = RunState.from_dict(data)
	assert_int(loaded.subclass_passives.size()).is_equal(1)
	RunSession.start_subclasses = [] as Array[String]
	RunSession.current = loaded
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(main.player.health.max_health).override_failure_message("a hand-edited subclass snapshot changed max HP: %s -> %s" % [base_max, main.player.health.max_health]).is_equal(base_max)


const SAVE_PATH := "user://tests/sc1a_qa_save.json"


func test_real_save_file_round_trip_survives_removed_subclass_data() -> void:
	assert_bool(SubclassDatabase.load_all(VALID_DIR, _pools()).is_empty()).is_true()
	DirAccess.make_dir_recursive_absolute("user://tests")
	RunSave.reset()
	RunSave.path = SAVE_PATH
	RunSave.persist_override = true
	RunSave.delete_save()
	RunSession.acts_override = 1
	RunSession.map_override = -1
	RunSession.start_subclasses = ["test_assassin"] as Array[String]
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	RunNodes.open(state)
	var ctx: Dictionary = RunChoices.shipped_context(CharacterDatabase.pools("rogue"))
	var next: Array[int] = RunNodes.reachable_ids(state)
	assert_bool(bool(RunNodes.apply(state, "node:%d" % next[0], ctx)["ok"])).is_true()
	state.hp = 20.0
	state.max_hp = 30.0
	state.record_room({"index": state.room_index, "type": "combat", "wave_id": "combat_intro"}, 20.0, 12.5)
	RunNodes.open(state)
	assert_bool(RunSave.is_boundary(state)).override_failure_message("fixture state is not a save boundary").is_true()
	assert_bool(RunSave.write(state)).is_true()
	assert_bool(FileAccess.get_file_as_string(SAVE_PATH).contains("subclass_passives")).is_true()
	SubclassDatabase.load_all("res://tests/fixtures/__none__", {})  # the data is gone before the resume
	var back: RunState = RunSave.read_state()
	assert_object(back).is_not_null()
	assert_str(RunSave.last_problem).is_empty()
	assert_dict(back.subclasses).is_equal({"class": "test_assassin"})
	assert_array(SubclassStart.held_pools(back)).is_equal(["test_rogue_assassin"])
	assert_bool(RunSave.has_save()).is_true()
	assert_dict(RunSave.summary()).is_not_empty()
	RunSave.delete_save()
	RunSave.reset()
	RunSession.acts_override = 0


func test_subclass_weight_scales_the_share_monotonically() -> void:
	# A higher subclass_weight raises a held subclass card's share. Stacking with D43/D49 is by code reading only (one product on the same weight line in RewardOffer.generate).
	var defs: Dictionary = _pools()
	var cards: Array = [
		{"id": "rogue_a", "pool": "rogue", "slot_type": "attack_single", "rarity": "common"},
		{"id": "rogue_b", "pool": "rogue", "slot_type": "attack_single", "rarity": "common"},
		{"id": "sub_a", "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common"},
	]
	var held: Array = ["rogue", "test_rogue_assassin"]
	var low: Dictionary = {"offer_size": 1, "unowned_weight": 4.0, "owned_weight": 1.0}
	var high: Dictionary = low.duplicate()
	high["subclass_weight"] = 4.0
	var low_hits: int = 0
	var high_hits: int = 0
	for run_seed: int in range(1, 500):
		low_hits += 1 if RewardOffer.generate(run_seed, 1, [], cards, held, defs, low).has("sub_a") else 0
		high_hits += 1 if RewardOffer.generate(run_seed, 1, [], cards, held, defs, high).has("sub_a") else 0
	assert_int(high_hits).is_greater(low_hits)
	assert_int(low_hits).is_greater(0)
