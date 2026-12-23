class_name Sc1aSubclassTest
extends GdUnitTestSuite
## SC1a: subclass data and run plumbing. The loader and validator (fixture directories), RunState save and load (an older save has none), the passive in its own list (not a relic, not a
## passive), pool gating and the offer-weight multiplier, and the --subclass grant rules. No subclass ships, so a run with none is unchanged.

const VALID_DIR := "res://tests/fixtures/subclasses_valid"
const BAD_DIR := "res://tests/fixtures/subclasses_bad"


func after_test() -> void:
	SubclassDatabase.reset()
	RunSession.clear()
	RunSession.start_subclasses = []
	RunSession.map_override = -1


## The shipped pools plus the fixture subclass pools.
func _pools() -> Dictionary:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table["test_rogue_assassin"] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Assassin", "frame_color": "#d9b48a"}
	table["test_fire_pyro"] = {"kind": "subclass", "parent": "fire", "display_name": "Test Pyro", "frame_color": "#ff6a1f"}
	return table


func _load_valid() -> void:
	assert_array(SubclassDatabase.load_all(VALID_DIR, _pools())).is_empty()


func test_shipped_data_has_battlemage_assassin_and_thief_and_no_problems() -> void:
	# SC2c: this guard said "no subclass ships" until Battlemage (the first one). Changed on purpose; the other subclass guards load an empty directory instead of the shipped one.
	SubclassDatabase.reset()
	# SC3b: the Assassin ships too. SC3d: and the Thief.
	assert_array(SubclassDatabase.ids()).is_equal(["assassin", "battlemage", "thief"])
	assert_array(SubclassDatabase.problems()).is_empty()
	assert_array(PoolDatabase.validate_all()).is_empty()


func test_valid_fixture_loads() -> void:
	_load_valid()
	assert_array(SubclassDatabase.ids()).is_equal(["test_assassin", "test_cleric", "test_pyro"])
	assert_str(SubclassDatabase.side_of("test_pyro")).is_equal("element")
	assert_str(SubclassDatabase.pool_of("test_assassin")).is_equal("test_rogue_assassin")


func test_bad_file_fails_loudly_and_is_skipped() -> void:
	var problems: Array[String] = SubclassDatabase.load_all(BAD_DIR, _pools())
	assert_int(problems.size()).is_equal(1)
	assert_bool(SubclassDatabase.has_subclass("test_bad")).is_false()
	var text: String = problems[0]
	for expected: String in ["'side' must be one of", "modifier_type", "must have \"kind\": \"subclass\""]:
		assert_bool(text.contains(expected)).override_failure_message("missing '%s' in: %s" % [expected, text]).is_true()


func test_validate_rejects_each_rule() -> void:
	var pools: Dictionary = _pools()
	var good: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(VALID_DIR + "/test_assassin.json")) as Dictionary)
	assert_array(SubclassDatabase.validate(good, "test_assassin", pools)).is_empty()
	assert_array(SubclassDatabase.validate(good, "other_name", pools)).is_not_empty()  # id must equal the file name
	var cases: Dictionary = {
		"parent": "fire",  # a class-side subclass with an element parent
		"pool": "test_fire_pyro",  # a pool whose parent is another pool
		"concept": "",
		"extra": 1,
	}
	for key: String in cases.keys():
		var bad: Dictionary = good.duplicate(true)
		bad[key] = cases[key]
		assert_array(SubclassDatabase.validate(bad, "test_assassin", pools)).override_failure_message("'%s' should be refused" % key).is_not_empty()
	var no_effect: Dictionary = good.duplicate(true)
	no_effect["passive"] = {"rule_text": "x", "modifiers": [], "triggers": []}
	assert_array(SubclassDatabase.validate(no_effect, "test_assassin", pools)).is_not_empty()
	var hp: Dictionary = good.duplicate(true)
	hp["passive"] = {"rule_text": "x", "modifiers": [{"stat": "max_hp", "modifier_type": "additive", "value": 4}], "triggers": []}
	assert_array(SubclassDatabase.validate(hp, "test_assassin", pools)).is_not_empty()
	assert_array(SubclassDatabase.validate([], "x", pools)).is_not_empty()


func test_pool_kind_subclass_needs_a_parent() -> void:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table["sub_ok"] = {"kind": "subclass", "parent": "rogue", "display_name": "S", "frame_color": "#ffffff"}
	assert_array(PoolDatabase.validate_table(table)).is_empty()
	table["sub_ok"] = {"kind": "subclass", "display_name": "S", "frame_color": "#ffffff"}
	assert_array(PoolDatabase.validate_table(table)).is_not_empty()
	table["sub_ok"] = {"kind": "subclass", "parent": "neutral", "display_name": "S", "frame_color": "#ffffff"}
	assert_array(PoolDatabase.validate_table(table)).is_not_empty()
	table["sub_ok"] = {"kind": "subclass", "parent": "ghost", "display_name": "S", "frame_color": "#ffffff"}
	assert_array(PoolDatabase.validate_table(table)).is_not_empty()
	table["sub_ok"] = {"kind": "class", "parent": "rogue", "display_name": "S", "frame_color": "#ffffff"}
	assert_array(PoolDatabase.validate_table(table)).is_not_empty()


func test_grant_snapshots_the_passive_in_its_own_list() -> void:
	_load_valid()
	var state: RunState = RunState.new_run(1, [] as Array[String], 3)
	assert_str(SubclassStart.grant(state, "test_assassin")).is_empty()
	assert_str(SubclassStart.grant(state, "test_pyro")).is_empty()
	assert_dict(state.subclasses).is_equal({"class": "test_assassin", "element": "test_pyro"})
	assert_int(state.subclass_passives.size()).is_equal(2)
	assert_array(state.relics).is_empty()
	assert_array(state.passives).is_empty()
	assert_float(state.passive_max_hp).is_equal(0.0)
	assert_str(String(state.subclass_passives[0]["id"])).is_equal("subclass_test_assassin")
	assert_array(SubclassStart.held_pools(state)).is_equal(["test_rogue_assassin", "test_fire_pyro"])


func test_grant_refuses_unknown_and_same_side() -> void:
	_load_valid()
	var state: RunState = RunState.new_run(1, [] as Array[String], 3)
	assert_str(SubclassStart.grant(state, "nope")).contains("unknown subclass")
	assert_str(SubclassStart.grant(state, "test_assassin")).is_empty()
	assert_str(SubclassStart.grant(state, "test_cleric")).contains("one per side")
	assert_int(state.subclass_passives.size()).is_equal(1)
	assert_array(SubclassStart.list_problems(["test_assassin", "test_cleric"] as Array[String])).is_not_empty()
	assert_array(SubclassStart.list_problems(["test_assassin", "test_pyro"] as Array[String])).is_empty()
	assert_array(SubclassStart.list_problems(["ghost"] as Array[String])).is_not_empty()


func test_save_round_trip_and_old_save() -> void:
	_load_valid()
	var state: RunState = RunState.new_run(5, ["a"] as Array[String], 3)
	var plain: Dictionary = state.to_dict()
	assert_bool(plain.has("subclasses")).is_false()  # a run with none saves exactly as before
	assert_bool(plain.has("subclass_passives")).is_false()
	var old: RunState = RunState.from_dict(plain)
	assert_dict(old.subclasses).is_empty()
	assert_array(old.subclass_passives).is_empty()
	SubclassStart.grant(state, "test_assassin")
	var back: RunState = RunState.from_json(state.to_json())
	assert_dict(back.subclasses).is_equal({"class": "test_assassin"})
	assert_int(back.subclass_passives.size()).is_equal(1)
	assert_bool(state.equals(back)).is_true()
	assert_array(SubclassStart.held_pools(back)).is_equal(["test_rogue_assassin"])


func test_bad_saved_entries_are_dropped_loudly() -> void:
	_load_valid()
	var state: RunState = RunState.new_run(5, ["a"] as Array[String], 3)
	SubclassStart.grant(state, "test_assassin")
	var data: Dictionary = state.to_dict()
	(data["subclass_passives"] as Array)[0]["modifiers"] = [{"stat": "damage_mult", "modifier_type": "sideways", "value": 1}]
	var loaded: RunState = RunState.from_dict(data)
	assert_array(loaded.subclass_passives).is_empty()
	assert_dict(loaded.subclasses).is_empty()  # the snapshot wins: no passive, no held side


func _cards() -> Array:
	return [
		{"id": "rogue_a", "pool": "rogue", "slot_type": "attack_single", "rarity": "common"},
		{"id": "rogue_b", "pool": "rogue", "slot_type": "attack_single", "rarity": "common"},
		{"id": "sub_a", "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common"},
		{"id": "sub_b", "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common"},
	]


func test_offer_gating_and_weight() -> void:
	var defs: Dictionary = _pools()
	var rewards: Dictionary = {"offer_size": 2, "unowned_weight": 4.0, "owned_weight": 1.0}
	for run_seed: int in range(1, 60):
		for offered: String in RewardOffer.generate(run_seed, 1, [], _cards(), ["rogue"], defs, rewards):
			assert_bool(offered.begins_with("sub_")).override_failure_message("a subclass card was offered without the subclass").is_false()
	# Held: the pool is in `pools`. The weight lifts the share of subclass cards, and the default of 1.0 changes nothing.
	var heavy: Dictionary = rewards.duplicate()
	heavy["subclass_weight"] = 1.5
	var plain_hits: int = 0
	var heavy_hits: int = 0
	var held: Array = ["rogue", "test_rogue_assassin"]
	for run_seed: int in range(1, 400):
		var plain: Array[String] = RewardOffer.generate(run_seed, 1, [], _cards(), held, defs, rewards)
		assert_array(plain).is_equal(RewardOffer.generate(run_seed, 1, [], _cards(), held, defs, {"offer_size": 2, "unowned_weight": 4.0, "owned_weight": 1.0, "subclass_weight": 1.0}))
		for id: String in plain:
			plain_hits += 1 if id.begins_with("sub_") else 0
		for id: String in RewardOffer.generate(run_seed, 1, [], _cards(), held, defs, heavy):
			heavy_hits += 1 if id.begins_with("sub_") else 0
	assert_int(heavy_hits).is_greater(plain_hits)
	# Stacks with the prune factor: a pruned status still multiplies on top (both factors are applied to the same weight).
	assert_bool(RewardOffer.is_subclass_pool("test_rogue_assassin", defs)).is_true()
	assert_bool(RewardOffer.is_subclass_pool("rogue", defs)).is_false()


func test_shipped_run_config_has_the_weight() -> void:
	assert_float(float(RunConfig.rewards().get("subclass_weight", 0.0))).is_equal(1.5)
	assert_bool(RunConfig.is_valid()).is_true()
	var shipped: Dictionary = RunConfig.rewards().duplicate()
	assert_bool(" ".join(RunConfig._validate_rewards(shipped)).contains("subclass_weight")).is_false()
	shipped["subclass_weight"] = 0.5
	assert_bool(" ".join(RunConfig._validate_rewards(shipped)).contains("subclass_weight")).is_true()


func test_pools_for_and_merchant_context() -> void:
	_load_valid()
	var state: RunState = RunState.new_run(1, [] as Array[String], 3)
	assert_array(SubclassStart.pools_for(state, ["rogue", "fire", "neutral"])).is_equal(["rogue", "fire", "neutral"])
	SubclassStart.grant(state, "test_assassin")
	assert_array(SubclassStart.pools_for(state, ["rogue", "fire", "neutral"])).is_equal(["rogue", "fire", "neutral", "test_rogue_assassin"])


# ---- the run: the --subclass grant and the live passive ----

const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"


func test_start_subclasses_grant_at_run_start_and_write_no_profile() -> void:
	_load_valid()
	RunSession.map_override = 0
	RunSession.start_subclasses = ["test_assassin", "test_pyro"] as Array[String]
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	assert_dict(state.subclasses).is_equal({"class": "test_assassin", "element": "test_pyro"})
	assert_array(state.relics).is_empty()
	assert_array(state.passives).is_empty()
	RunSession.start_subclasses = [] as Array[String]
	assert_dict(RunSession.begin_new_run(31, "rogue").subclasses).is_empty()
	assert_bool(RunSave.DEBUG_FLAG_PREFIXES.has("--subclass")).is_true()  # a debug flag: the run never touches the save


func test_subclass_passive_runs_live_in_its_own_manager() -> void:
	_load_valid()
	RunSession.map_override = 0
	RunSession.start_subclasses = ["test_assassin"] as Array[String]
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(main.player.stat_modifiers.apply("damage_mult", 1.0)).is_equal_approx(1.1, 0.0001)
	var rules: RelicManager = main.run_controller._passive_rules
	assert_object(rules).is_not_null()
	assert_array(rules.relic_ids()).contains(["subclass_test_assassin"])
	assert_array(state.relics).is_empty()
	assert_array(state.passives).is_empty()
	assert_array(main.run_controller._ctx["pools"]).contains(["test_rogue_assassin"])


func test_merchant_card_stock_is_gated_and_weighted_like_offers() -> void:
	_load_valid()
	var state: RunState = RunState.new_run(9, [] as Array[String], 3)
	var ctx: Dictionary = RunChoices.shipped_context(["rogue", "fire", "neutral"])
	ctx["cards"] = _cards()
	ctx["pool_defs"] = _pools()
	ctx["merchant"] = {"config": {"card_stock": 2}}
	ctx["relics"] = {"enabled": false}
	for node_id: int in range(1, 30):
		for card_id: String in (Merchant.draw_stock(state, node_id, 0, ctx, [] as Array[String], [] as Array[String])["cards"] as Array):
			assert_bool(card_id.begins_with("sub_")).override_failure_message("the shop sold a subclass card without the subclass").is_false()
	SubclassStart.grant(state, "test_assassin")
	ctx["pools"] = SubclassStart.pools_for(state, ["rogue", "fire", "neutral"])
	var seen: int = 0
	for node_id: int in range(1, 30):
		for card_id: String in (Merchant.draw_stock(state, node_id, 0, ctx, [] as Array[String], [] as Array[String])["cards"] as Array):
			seen += 1 if card_id.begins_with("sub_") else 0
	assert_int(seen).is_greater(0)
