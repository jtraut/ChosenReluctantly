class_name Meta2aApplyTest
extends GdUnitTestSuite
## META2a: a legal allocation applies once at run start (a small, a notable, a keystone, max HP), an illegal one applies nothing, notables are not relics (every relic count is
## unchanged), a saved run keeps the power it started with, and the --passives debug flag. Scratch files only (user://tests/); the real profile is never touched.

const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const PROFILE := "user://tests/meta2a_profile.json"
const TREE := "test_tree"
const TREES_DIR := "res://tests/fixtures/trees_valid"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	_wipe()
	LoadoutSession.reset()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = 0
	RunSession.start_passives = {}
	MetaConfig.reset()
	RunConfig.reset_cache()
	CardDatabase.load_all()
	RelicDatabase.load_all()
	TreeDatabase.load_all(TREES_DIR)


func after_test() -> void:
	_wipe()
	LoadoutSession.reset()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.start_passives = {}
	RunSession.trees_dir = ""
	RunConfig.reset_cache()
	MetaConfig.reset()
	TreeDatabase.reset()
	Juice.reset()
	GamePause.reset()
	get_tree().paused = false


func _wipe() -> void:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(PROFILE + suffix):
			DirAccess.remove_absolute(PROFILE + suffix)


func _alloc(nodes: Array) -> Dictionary:
	return PassiveAllocation.make({TREE: nodes})


func _spawn() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	return main


func _fresh(nodes: Array, budget: int = 500) -> RunState:
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	PassiveStart.apply(state, _alloc(nodes), budget, {"character_id": "rogue", "element": "fire"})
	return state


# ---- the snapshot ----

func test_no_allocation_leaves_the_state_untouched() -> void:
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	assert_array(PassiveStart.apply(state, PassiveAllocation.empty(), 0)).is_empty()
	assert_array(state.passives).is_empty()
	assert_float(state.passive_max_hp).is_equal(0.0)
	assert_bool(state.to_dict()["passives"] is Array and (state.to_dict()["passives"] as Array).is_empty()).is_true()


func test_a_legal_allocation_becomes_a_snapshot_in_tree_order() -> void:
	var state: RunState = _fresh(["notable_a", "dmg1", "fork_a", "hp1"])
	var ids: Array[String] = []
	for entry: Dictionary in state.passives:
		ids.append(String(entry["node"]))
	assert_array(ids).is_equal(["dmg1", "fork_a", "notable_a", "hp1"])
	assert_float(state.passive_max_hp).is_equal(4.0)
	assert_str(String(state.passives[2]["id"])).is_equal("passive_test_tree_notable_a")
	assert_array(state.relics).is_empty()


func test_an_illegal_allocation_applies_nothing() -> void:
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	var messages: Array[String] = PassiveStart.apply(state, _alloc(["fork_a"]), 500)  # not next to the start
	assert_int(messages.size()).is_equal(1)
	assert_str(messages[0]).starts_with("adjacency:")
	assert_array(state.passives).is_empty()
	assert_float(state.passive_max_hp).is_equal(0.0)
	var poor: RunState = RunSession.begin_new_run(32, "rogue")
	assert_str(PassiveStart.apply(poor, _alloc(["dmg1", "hp1"]), 15)[0]).starts_with("budget:")
	assert_array(poor.passives).is_empty()


# ---- a loadout starts with its allocation ----

func _loadout_entry(nodes: Array) -> Dictionary:
	return LoadoutCheck.make_entry("Passive", CharacterDatabase.starting_deck("rogue"), [], "", _alloc(nodes))


func test_a_loadout_applies_its_allocation_against_the_wallet() -> void:
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE
	var profile: PlayerProfile = LoadoutSession.profile()
	profile.bank_boss("mini_boss_act1", 30, "rogue", "fire")  # a wallet of 30
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	assert_array(LoadoutStart.apply(state, _loadout_entry(["dmg1", "fork_a", "notable_a"]))).is_empty()  # 50 shares: over the wallet
	assert_array(state.passives).is_empty()  # the passives are dropped, the loadout is not
	assert_array(state.deck).is_equal(CharacterDatabase.starting_deck("rogue"))
	profile.bank_boss("mini_boss_act2", 30, "rogue", "fire")  # now 60
	var funded: RunState = RunSession.begin_new_run(33, "rogue")
	assert_array(LoadoutStart.apply(funded, _loadout_entry(["dmg1", "fork_a", "notable_a"]))).is_empty()
	assert_int(funded.passives.size()).is_equal(3)
	assert_array(funded.relics).is_empty()


# ---- applied in the room ----

func test_a_small_a_notable_and_a_keystone_apply_in_the_room() -> void:
	var state: RunState = _fresh(["dmg1", "fork_a", "notable_a", "keystone_a", "hp1"], 500)
	var base_hp: float = RunSession.current.max_hp
	assert_float(base_hp).is_less(0.0)  # no HP yet: the room sets it
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	var controller: RunController = main.run_controller
	var mods: StatModifiers = main.player.stat_modifiers
	# damage_mult: dmg1 +4% and keystone_a +20%, one stack each
	assert_float(mods.apply("damage_mult", 1.0)).is_equal_approx(1.24, 0.0001)
	assert_float(mods.apply("slot_cooldown.attack_single", 10.0)).is_equal_approx(9.5, 0.0001)  # fork_a -5%
	assert_float(main.player.health.max_health).is_equal(state.max_hp)
	# The notable's trigger is live in the passive manager only.
	var rules: RelicManager = controller._passive_rules
	assert_object(rules).is_not_null()
	assert_array(rules.relic_ids()).contains(["passive_test_tree_notable_a", "passive_test_tree_dmg1"])
	assert_int(rules.listening_count()).is_greater(0)


func test_max_hp_is_added_once_and_not_again_each_room() -> void:
	var plain: RunState = RunSession.begin_new_run(31, "rogue")
	var main_plain: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	var base: float = plain.max_hp
	main_plain.queue_free()
	await get_tree().process_frame
	RunSession.clear()
	var state: RunState = _fresh(["hp1"])
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(state.max_hp).is_equal(base + 4.0)
	# A resumed run (the HP is already set) keeps it and does not add it again.
	var resumed: RunState = RunState.from_dict(JSON.parse_string(state.to_json()))
	assert_float(resumed.max_hp).is_equal(base + 4.0)
	assert_float(RunMaxHp.pending_total(resumed)).is_equal(4.0)  # only read while the run has no HP
	assert_bool(resumed.has_hp()).is_true()
	main.queue_free()


func test_no_passives_creates_no_manager() -> void:
	RunSession.begin_new_run(31, "rogue")
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_object(main.run_controller._passive_rules).is_null()
	assert_object(main.run_controller.find_child("PassiveRules", false, false)).is_null()


# ---- notables are not relics ----

func test_a_notable_fires_and_its_chip_signal_never_reaches_the_hud() -> void:
	_fresh(["dmg1", "fork_a", "notable_a"])
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	var controller: RunController = main.run_controller
	var rules: RelicManager = controller._passive_rules
	var fired: Array[String] = []
	rules.effect_runner = func(trigger: Dictionary, _event: Dictionary) -> void: fired.append(String(trigger["origin"]))
	var chip_signals: Array[String] = []
	controller.relic_triggered.connect(func(relic_id: String, _index: int, _event_id: String) -> void: chip_signals.append(relic_id))
	rules.handle_event({"event": "card_cast", "slot_type": "movement", "card_id": "x", "tags": [] as Array[String], "origin": ""})  # a different slot: no match
	rules.flush()
	assert_array(fired).is_empty()
	rules.handle_event({"event": "card_cast", "slot_type": "utility", "card_id": "x", "tags": [] as Array[String], "origin": ""})
	rules.flush()
	assert_array(fired).is_equal(["relic:passive_test_tree_notable_a"])
	assert_array(chip_signals).is_empty()
	assert_object(controller.relic_manager()).is_null()


func test_notables_and_keystones_are_not_relics() -> void:
	var state: RunState = _fresh(["dmg1", "fork_a", "notable_a", "keystone_a"])
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	var controller: RunController = main.run_controller
	assert_int(state.relics.size()).is_equal(0)
	assert_int(controller.owned_relics().size()).is_equal(0)
	assert_int(int(controller.act_summary()["relic_count"])).is_equal(0)
	assert_int((controller.act_summary()["relics"] as Array).size()).is_equal(0)
	assert_bool(RelicOffer.needs_swap(state.relics.size(), RunRelics.max_owned(controller._ctx))).is_false()
	assert_object(controller._relics).is_null()  # no relic manager at all
	# A real relic taken on top counts 1, and the passives still do not.
	state.add_relic("heavy_sigh")
	controller._sync_relics()
	assert_int(int(controller.act_summary()["relic_count"])).is_equal(1)
	assert_array(controller._relics.relic_ids()).is_equal(["heavy_sigh"])
	assert_bool(controller._passive_rules.has_relic("heavy_sigh")).is_false()
	assert_int(state.relics.size()).is_equal(1)


# ---- save and resume ----

func test_a_resumed_run_keeps_the_power_it_started_with() -> void:
	var state: RunState = _fresh(["dmg1", "fork_a", "notable_a", "hp1"])
	var text: String = state.to_json()
	# The tree changes and the wallet is empty afterwards: the saved run does not care.
	var changed: Dictionary = TreeDatabase.get_tree(TREE).duplicate(true)
	TreeDatabase.reset()
	var resumed: RunState = RunState.from_dict(JSON.parse_string(text))
	assert_int(resumed.passives.size()).is_equal(4)
	assert_float(resumed.passive_max_hp).is_equal(4.0)
	assert_array(resumed.passives).is_equal(state.passives)
	assert_int(changed["nodes"].size()).is_greater(0)
	assert_str(resumed.to_json()).is_equal(text)
	# An older save with no key loads as none.
	var old: Dictionary = JSON.parse_string(text)
	old.erase("passives")
	old.erase("passive_max_hp")
	assert_array(RunState.from_dict(old).passives).is_empty()


func test_a_resumed_room_runs_the_saved_snapshot() -> void:
	var state: RunState = _fresh(["dmg1"])
	RunSession.current = RunState.from_dict(JSON.parse_string(state.to_json()))
	TreeDatabase.reset()  # nothing to read the trees from any more
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(main.player.stat_modifiers.apply("damage_mult", 1.0)).is_equal_approx(1.04, 0.0001)


func test_a_bad_saved_entry_is_dropped_not_half_applied() -> void:
	var state: RunState = _fresh(["dmg1", "hp1"])
	var data: Dictionary = JSON.parse_string(state.to_json())
	(data["passives"] as Array)[0]["modifiers"] = [{"stat": "move_speed", "modifier_type": "sideways", "value": 1}]
	var loaded: RunState = RunState.from_dict(data)
	assert_int(loaded.passives.size()).is_equal(1)
	assert_float(loaded.passive_max_hp).is_equal(4.0)


# ---- the debug flag ----

func test_the_passives_flag_parses_checks_and_counts_as_a_debug_launch() -> void:
	var allocation: Dictionary = RelicArgs.parse_passives("test_tree:dmg1+fork_a")
	assert_array(((allocation["trees"] as Dictionary)[TREE] as Array)).is_equal(["dmg1", "fork_a"])
	assert_array(RelicArgs.passive_problems(allocation)).is_empty()
	assert_bool(RelicArgs.passive_problems(RelicArgs.parse_passives("test_tree:fork_b+fork_a+dmg1")).any(func(p: String) -> bool: return p.contains("choice_group"))).is_true()
	assert_bool(RelicArgs.passive_problems(RelicArgs.parse_passives("nope:dmg1")).any(func(p: String) -> bool: return p.contains("unknown_tree"))).is_true()
	assert_array(RelicArgs.passive_problems(RelicArgs.parse_passives("garbage"))).is_not_empty()
	assert_bool(RunSave.args_suppress(PackedStringArray(["--passives=test_tree:dmg1"]))).is_true()
	assert_bool(RunSave.args_suppress(PackedStringArray(["--passives-dir=res://x"]))).is_true()
	RunSession.start_passives = allocation
	var state: RunState = RunSession.begin_new_run(31, "rogue")  # an empty wallet, and the budget rule is skipped
	assert_int(state.passives.size()).is_equal(2)
	assert_bool(LoadoutSession.profile().can_earn()).is_false()
