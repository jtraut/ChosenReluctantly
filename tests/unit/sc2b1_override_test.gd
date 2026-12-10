class_name Sc2b1OverrideTest
extends GdUnitTestSuite
## SC2b1: the attack-override relic hook (a relic's `attack_override` swaps the class's light and/or heavy for a named data/attacks.json "attack_overrides" entry) and the subclass
## `relic_weights` offer multiplier. Fixtures only: no shipped relic or subclass uses either yet.

const RELIC_DIR := "res://tests/fixtures/relics_override"
const SUB_DIR := "res://tests/fixtures/subclasses_relicw"
const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"


func before_test() -> void:
	BodyFlag.set_collide(false)


func after_test() -> void:
	BodyFlag.reset()
	SubclassDatabase.reset()
	RelicDatabase.load_all()
	Juice.reset()


func _relic(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(RELIC_DIR + "/" + file + ".json")) as Dictionary


func _catalog() -> Dictionary:
	var catalog: Dictionary = {}
	for file: String in ["test_hands_on", "test_hands_on_light"]:
		catalog[file] = _relic(file)
	return catalog


func _main(character: String) -> Main:
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(main.get_node("Player") as Player).character_id = character
	add_child(main)
	auto_free(main)
	main.player.camera = null
	return main


func _manager(main: Main) -> RelicManager:
	var manager := RelicManager.new()
	main.add_child(manager)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	manager.configure(main.player, main, rng, CombatEvents, _catalog())
	return manager


func _pools() -> Dictionary:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table["test_rogue_assassin"] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Assassin", "frame_color": "#d9b48a"}
	table["test_fire_pyro"] = {"kind": "subclass", "parent": "fire", "display_name": "Test Pyro", "frame_color": "#ff6a1f"}
	return table


# ---- data and validation ----

func test_the_shipped_override_entries_are_valid_and_unread_by_class_data() -> void:
	assert_array(AttackDatabase.validate_table(JSON.parse_string(FileAccess.get_file_as_string("res://data/attacks.json")) as Dictionary)).is_empty()
	assert_array(AttackDatabase.override_ids()).contains_exactly_in_any_order(["hands_on_light", "hands_on_heavy"])
	var light: Dictionary = AttackDatabase.get_light("default")
	assert_float(float(light["damage"])).is_equal(3.0)  # the class attack is untouched
	assert_float(float((AttackDatabase.get_heavy("rogue"))["damage"])).is_equal(8.5)


func test_override_entry_validation_failures() -> void:
	var good: Dictionary = {"slot": "light", "shape": "arc", "damage": 1.8, "damage_type": "neutral", "range": 2.0, "half_angle_degrees": 60.0, "knockback": 2.0, "color": "#ffffff"}
	assert_array(AttackDatabase.validate_override(good)).is_empty()
	var bad_cases: Dictionary = {
		"slot": ["slot", "sideways"], "shape": ["shape", "blob"], "damage": ["damage", -1.0], "range": ["range", 0.0], "color": ["color", "nope"],
	}
	for label: String in bad_cases.keys():
		var broken: Dictionary = good.duplicate()
		broken[bad_cases[label][0]] = bad_cases[label][1]
		assert_array(AttackDatabase.validate_override(broken)).override_failure_message("case %s should fail" % label).is_not_empty()
	var missing: Dictionary = good.duplicate()
	missing.erase("knockback")
	assert_array(AttackDatabase.validate_override(missing)).is_not_empty()
	var light_aoe: Dictionary = {"slot": "light", "shape": "targeted_aoe", "damage": 1.0, "damage_type": "neutral", "radius": 2.0, "max_range": 0.1, "knockback": 1.0, "color": "#ffffff"}
	assert_array(AttackDatabase.validate_override(light_aoe)).is_not_empty()  # a light cannot be a burst
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/attacks.json")) as Dictionary
	var bad_entry: Dictionary = good.duplicate()
	bad_entry["shape"] = "blob"
	(table["attack_overrides"] as Dictionary)["bad_entry"] = bad_entry
	assert_array(AttackDatabase.validate_table(table)).is_not_empty()


func test_a_relic_naming_a_missing_or_mismatched_entry_fails_validation() -> void:
	assert_array(RelicSchema.validate(_relic("test_hands_on"), "test_hands_on")).is_empty()
	assert_array(RelicSchema.validate(_relic("test_hands_on_light"), "test_hands_on_light")).is_empty()
	var ghost: Dictionary = _relic("test_hands_on")
	ghost["attack_override"] = {"light": "no_such_entry"}
	var problems: Array[String] = RelicSchema.validate(ghost, "test_hands_on")
	assert_bool("; ".join(problems).contains("no_such_entry")).is_true()
	var swapped: Dictionary = _relic("test_hands_on")
	swapped["attack_override"] = {"light": "hands_on_heavy"}  # a heavy entry in the light slot
	assert_array(RelicSchema.validate(swapped, "test_hands_on")).is_not_empty()
	for broken: Variant in [{}, "hands_on_light", {"middle": "hands_on_light"}]:
		var relic: Dictionary = _relic("test_hands_on")
		relic["attack_override"] = broken
		assert_array(RelicSchema.validate(relic, "test_hands_on")).is_not_empty()


func test_apply_override_keeps_class_stats_and_refuses_bad_names() -> void:
	var rogue_heavy: Dictionary = AttackDatabase.get_heavy("rogue")
	var burst: Dictionary = AttackDatabase.apply_override(rogue_heavy, "hands_on_heavy", "heavy")
	assert_str(String(burst["shape"])).is_equal("targeted_aoe")
	assert_float(float(burst["radius"])).is_equal(2.5)
	assert_float(float(burst["damage"])).is_equal(6.5)
	assert_str(String(burst["damage_type"])).is_equal("neutral")
	assert_float(float(burst["wind_up"])).is_equal(float(rogue_heavy["wind_up"]))  # the class's wind-up and cooldown stay
	assert_float(float(burst["interval"])).is_equal(float(rogue_heavy["interval"]))
	assert_str(String(burst["stat"])).is_equal(String(rogue_heavy["stat"]))
	assert_bool(burst.has("half_angle_degrees")).is_false()  # the arc's shape fields don't leak
	assert_bool(burst.has("on_hit_statuses")).is_false()
	assert_dict(AttackDatabase.apply_override(rogue_heavy, "missing", "heavy")).is_empty()
	assert_dict(AttackDatabase.apply_override(rogue_heavy, "hands_on_light", "heavy")).is_empty()  # wrong slot
	assert_dict(rogue_heavy).is_equal(AttackDatabase.get_heavy("rogue"))  # the base is never edited


func test_load_valid_with_no_overrides_is_unchanged() -> void:
	assert_dict(AttackDatabase.load_valid("wizard", "wizard", {})).is_equal(AttackDatabase.load_valid("wizard", "wizard"))


# ---- applied and removed on the player ----

func test_override_is_applied_and_removed_on_the_rogue() -> void:
	var main: Main = _main("rogue")
	var manager: RelicManager = _manager(main)
	var player: Player = main.player
	assert_float(float(player.attacks.get_def(&"light")["range"])).is_equal(1.8)
	var class_heavy: Dictionary = player.attacks.get_def(&"heavy")
	assert_bool(manager.add_relic("test_hands_on")).is_true()
	assert_dict(manager.attack_overrides()).is_equal({"light": "hands_on_light", "heavy": "hands_on_heavy"})
	assert_float(float(player.attacks.get_def(&"light")["range"])).is_equal(2.0)
	assert_float(float(player.attacks.get_def(&"light")["damage"])).is_equal(1.8)
	assert_str(String(player.attacks.get_def(&"heavy")["shape"])).is_equal("targeted_aoe")
	assert_float(float(player.attacks.get_def(&"heavy")["wind_up"])).is_equal(float(class_heavy["wind_up"]))
	assert_float(player.attacks.get_interval(&"heavy")).is_equal_approx(1.8, 0.001)
	assert_bool(manager.remove_relic("test_hands_on")).is_true()
	assert_dict(manager.attack_overrides()).is_empty()
	assert_float(float(player.attacks.get_def(&"light")["range"])).is_equal(1.8)
	assert_dict(player.attacks.get_def(&"heavy")).is_equal(class_heavy)


func test_a_light_only_override_leaves_the_heavy_and_first_held_wins_a_slot() -> void:
	var main: Main = _main("rogue")
	var manager: RelicManager = _manager(main)
	var heavy_before: Dictionary = main.player.attacks.get_def(&"heavy")
	manager.add_relic("test_hands_on_light")
	assert_dict(manager.attack_overrides()).is_equal({"light": "hands_on_light"})
	assert_dict(main.player.attacks.get_def(&"heavy")).is_equal(heavy_before)
	manager.add_relic("test_hands_on")  # the light slot is already taken by the first-held relic; the heavy is new
	assert_dict(manager.attack_overrides()).is_equal({"light": "hands_on_light", "heavy": "hands_on_heavy"})


func test_an_unrelated_relic_does_not_rebuild_the_attacks() -> void:
	var main: Main = _main("rogue")
	var manager := RelicManager.new()
	main.add_child(manager)
	var rng := RandomNumberGenerator.new()
	manager.configure(main.player, main, rng, CombatEvents, {"plain": {"id": "plain", "name": "p", "pool": "neutral", "rarity": "tier1", "sources": ["elite"], "flavor_text": "",
			"modifiers": [{"stat": "move_speed", "modifier_type": "multiplicative", "value": 0.1}]}})
	var before: AttackController = main.player.attacks
	manager.add_relic("plain")
	assert_object(main.player.attacks).is_same(before)


func test_a_melee_light_override_flips_the_wizard_off_the_ranged_stance() -> void:
	var main: Main = _main("wizard")
	var manager: RelicManager = _manager(main)
	assert_bool(BotStance.is_ranged_light(main.player.attacks.get_def(&"light"))).is_true()
	assert_str(BotStance.stance(BotStance.is_ranged_light(main.player.attacks.get_def(&"light")), false, "auto", false)).is_equal(BotStance.KITE)
	manager.add_relic("test_hands_on")
	var light: Dictionary = main.player.attacks.get_def(&"light")
	assert_str(String(light["shape"])).is_equal("arc")
	assert_bool(bool(light["auto"])).is_true()  # the Wizard's light stays automatic
	assert_bool(BotStance.is_ranged_light(light)).is_false()
	assert_str(BotStance.stance(BotStance.is_ranged_light(light), false, "auto", false)).is_equal(BotStance.CLOSE)
	manager.remove_relic("test_hands_on")
	assert_bool(BotStance.is_ranged_light(main.player.attacks.get_def(&"light"))).is_true()


func test_save_and_resume_keep_the_override_and_the_weights() -> void:
	SubclassDatabase.load_all(SUB_DIR, _pools())
	RelicDatabase.load_all(RELIC_DIR)  # the saved ids must be known to the loaded data, or a load drops them
	var state: RunState = RunState.new_run(5, ["a"] as Array[String], 3)
	SubclassStart.grant(state, "test_weighted")
	state.relics = ["test_hands_on"] as Array[String]
	var back: RunState = RunState.from_json(state.to_json())
	assert_array(back.relics).is_equal(["test_hands_on"])
	assert_dict(SubclassDatabase.relic_weight_mults(back.subclasses)).is_equal(SubclassDatabase.relic_weight_mults(state.subclasses))
	var main: Main = _main("rogue")
	var manager: RelicManager = _manager(main)
	manager.load_relics(back.relics)  # what a resumed room does with the saved ids
	assert_dict(manager.attack_overrides()).is_equal({"light": "hands_on_light", "heavy": "hands_on_heavy"})
	assert_float(float(main.player.attacks.get_def(&"light")["range"])).is_equal(2.0)


# ---- the subclass relic weight ----

func test_relic_weights_validate_and_load() -> void:
	assert_array(SubclassDatabase.load_all(SUB_DIR, _pools())).is_empty()
	assert_array(SubclassDatabase.ids()).is_equal(["test_weighted", "test_weighted_el"])
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SUB_DIR + "/test_weighted.json")) as Dictionary
	var pools: Dictionary = _pools()
	assert_array(SubclassDatabase.validate(good, "test_weighted", pools)).is_empty()
	for broken: Variant in [{"no_such_relic": 2.0}, {"action_item": 0}, {"action_item": -1.0}, {"action_item": "2"}, {"action_item": 1000.0}, {}, [1]]:
		var sub: Dictionary = good.duplicate(true)
		sub["relic_weights"] = broken
		assert_array(SubclassDatabase.validate(sub, "test_weighted", pools)).override_failure_message("should fail: %s" % str(broken)).is_not_empty()


func test_weight_tables_multiply_across_held_subclasses() -> void:
	SubclassDatabase.load_all(SUB_DIR, _pools())
	assert_dict(SubclassDatabase.relic_weight_mults({})).is_empty()
	assert_dict(SubclassDatabase.relic_weight_mults({"class": "test_weighted"})).is_equal({"action_item": 2.0, "adrenaline_vial": 3.0})
	var both: Dictionary = SubclassDatabase.relic_weight_mults({"class": "test_weighted", "element": "test_weighted_el"})
	assert_float(float(both["action_item"])).is_equal_approx(3.0, 0.0001)
	assert_float(float(both["adrenaline_vial"])).is_equal_approx(3.0, 0.0001)


func _catalog_of_tiers() -> Array:
	var rows: Array = []
	for spec: Array in [["a", "tier1"], ["b", "tier1"], ["c", "tier2"]]:
		rows.append({"id": spec[0], "name": spec[0], "pool": "neutral", "rarity": spec[1], "sources": ["elite"]})
	return rows


## How often each id comes first over many seeded one-relic offers.
func _first_counts(mult: Dictionary, weights: Dictionary, trials: int = 3000) -> Dictionary:
	var counts: Dictionary = {"a": 0, "b": 0, "c": 0}
	var none: Array[String] = []
	var pools: Array[String] = ["neutral"]
	for seed_value in range(trials):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value + 1
		var picked: Array[String] = RelicOffer.offer("elite", 1, rng, weights, none, none, pools, _catalog_of_tiers(), RelicOffer.DEFAULT_RARITIES, -1, mult)
		counts[picked[0]] = int(counts[picked[0]]) + 1
	return counts


func test_the_multiplier_stacks_with_the_tier_weights() -> void:
	var weights: Dictionary = {"tier1": 2.0, "tier2": 1.0, "tier3": 0.0}
	var plain: Dictionary = _first_counts({}, weights)  # a:b:c = 2:2:1
	assert_float(float(plain["a"]) / 3000.0).is_equal_approx(0.4, 0.04)
	assert_float(float(plain["c"]) / 3000.0).is_equal_approx(0.2, 0.04)
	var boosted: Dictionary = _first_counts({"c": 2.0}, weights)  # a:b:c = 2:2:2
	assert_float(float(boosted["c"]) / 3000.0).is_equal_approx(1.0 / 3.0, 0.04)
	var stacked: Dictionary = _first_counts({"a": 2.0, "c": 3.0}, weights)  # 4:2:3
	assert_float(float(stacked["a"]) / 3000.0).is_equal_approx(4.0 / 9.0, 0.04)
	assert_float(float(stacked["c"]) / 3000.0).is_equal_approx(3.0 / 9.0, 0.04)


func test_an_empty_table_draws_exactly_as_before_and_an_unknown_id_is_ignored() -> void:
	var weights: Dictionary = {"tier1": 2.0, "tier2": 1.0, "tier3": 0.0}
	assert_dict(_first_counts({}, weights, 400)).is_equal(_first_counts({"not_in_catalog": 5.0}, weights, 400))


func test_every_offer_path_passes_the_held_subclasses_table() -> void:
	# The five call sites (reward and relic-room offers, boss relics, the merchant, events) and RelicOffer.for_run: each RelicOffer.offer( call in these files carries the table.
	var paths: Array[String] = ["res://src/run/RunRelics.gd", "res://src/run/RunChoices.gd", "res://src/run/Merchant.gd", "res://src/events/EventEngine.gd"]
	var calls: int = 0
	for path: String in paths:
		var text: String = FileAccess.get_file_as_string(path)
		var from: int = text.find("RelicOffer.offer(")
		while from >= 0:
			var end: int = text.find("\n\n", from)
			var chunk: String = text.substr(from, end - from if end > from else text.length() - from)
			var line_start: int = text.rfind("
", from) + 1
			if not text.substr(line_start, from - line_start).strip_edges().begins_with("#"):  # skip doc comments that name the call
				assert_bool(chunk.contains("relic_weight_mults")).override_failure_message("%s: an offer call without the subclass table" % path).is_true()
				calls += 1
			from = text.find("RelicOffer.offer(", from + 10)
	assert_int(calls).is_greater_equal(6)
