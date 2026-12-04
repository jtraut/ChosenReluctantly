class_name Meta5aBenefitsTest
extends GdUnitTestSuite
## META5a: Company Benefits (data/meta.json `benefits`), buy and refund with the over-budget refusal, the player level, ranks applied once at run start (one test per stat kind, through
## --benefits= and a named scratch profile), a save and resume keeping them, isolation from the real account, and "not relics or passives". Scratch files under user://tests/ only.

const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const PROFILE := "user://tests/meta5a_profile.json"
const STORE := "user://tests/meta5a_loadouts.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	_wipe()
	LoadoutSession.reset()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = 0
	RunSession.start_benefits = {}
	MetaConfig.reset()
	RunConfig.reset_cache()
	CardDatabase.load_all()
	RelicDatabase.load_all()
	TreeDatabase.reset()


func after_test() -> void:
	_wipe()
	LoadoutSession.reset()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.start_benefits = {}
	RunConfig.reset_cache()
	MetaConfig.reset()
	TreeDatabase.reset()
	Juice.reset()
	GamePause.reset()
	get_tree().paused = false


func _wipe() -> void:
	for base: String in [PROFILE, STORE]:
		for suffix: String in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(base + suffix):
				DirAccess.remove_absolute(base + suffix)


func _spawn() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	return main


func _profile(wallet: int, ranks: Dictionary = {}) -> PlayerProfile:
	var profile := PlayerProfile.new(PROFILE)
	profile.shares_wallet = wallet
	profile.shares_total = wallet
	profile.benefit_ranks = ranks
	return profile


## A scratch store with one Rogue loadout named "Test" that owns hr1, hr2 and hr3 (30 shares).
func _store_with_picks() -> LoadoutStore:
	var store := LoadoutStore.new(STORE)
	var entry: Dictionary = LoadoutCheck.make_entry("Test", CharacterDatabase.starting_deck("rogue"), [], "", PassiveAllocation.make({"rogue": ["hr1", "hr2", "hr3"]}))
	assert_array(store.save_entry("rogue", 0, entry)).is_empty()
	return store


# ---- data ----

func test_the_shipped_benefits_are_valid_and_match_the_defaults() -> void:
	assert_bool(MetaConfig.is_valid()).is_true()
	assert_array(Benefits.ids()).is_equal(["health_plan", "performance_bonus", "flexible_hours", "lumbar_support"])
	assert_int(Benefits.max_rank("health_plan")).is_equal(5)
	assert_int(Benefits.max_rank("flexible_hours")).is_equal(3)
	var total: int = 0
	for id: String in Benefits.ids():
		for i in range(Benefits.max_rank(id)):
			total += Benefits.next_cost(id, i)
	assert_int(total).is_equal(580)
	assert_int(Benefits.get_def("lumbar_support")["modifiers"].size()).is_equal(5)


func test_validation_names_each_kind_of_bad_data() -> void:
	var good: Dictionary = {"id": "x", "name": "X", "rule_text": "r", "ranks": [10], "modifiers": [{"stat": "max_hp", "modifier_type": "additive", "value": 1}]}
	assert_array(Benefits.problems([good])).is_empty()
	var cases: Array = [
		["stat", {"modifiers": [{"stat": "armor", "modifier_type": "additive", "value": 1}]}],
		["stat", {"modifiers": [{"stat": "slot_cooldown.nope", "modifier_type": "multiplicative", "value": -0.1}]}],
		["modifier_type", {"modifiers": [{"stat": "max_hp", "modifier_type": "x", "value": 1}]}],
		["rank cost", {"ranks": [10, 0]}],
		["ranks", {"ranks": []}],
		["name", {"name": ""}],
		["id", {"id": "Bad Id"}],
		["unknown key", {"extra": 1}],
	]
	for pair: Array in cases:
		var bad: Dictionary = good.duplicate(true)
		bad.merge(pair[1], true)
		var found: Array[String] = Benefits.problems([bad])
		assert_bool(found.any(func(p: String) -> bool: return p.contains(String(pair[0])))).override_failure_message("no problem naming '%s': %s" % [pair[0], found]).is_true()
	assert_array(Benefits.problems([good, good])).is_not_empty()  # a duplicate id
	var config: Dictionary = MetaConfig.get_config().duplicate(true)
	config["benefits"] = [{"id": "x"}]
	assert_array(MetaConfig.validate(config)).is_not_empty()  # MetaConfig runs it


func test_a_benefit_name_never_clashes_with_a_relic_card_or_tree_node() -> void:
	var taken: Dictionary = {}
	for id: String in RelicDatabase.ids():
		taken[String(RelicDatabase.get_relic(id).get("name", "")).to_lower()] = "relic " + id
	for card: Variant in CardDatabase.all_cards():
		taken[String((card as Dictionary).get("name", "")).to_lower()] = "card"
	for tree_id: String in TreeDatabase.ids():
		for node: Variant in (TreeDatabase.get_tree(tree_id)["nodes"] as Array):
			taken[String((node as Dictionary)["name"]).to_lower()] = "node " + tree_id
	assert_bool(taken.is_empty()).is_false()
	var seen: Dictionary = {}
	for def: Dictionary in Benefits.all():
		var name: String = String(def["name"]).to_lower()
		assert_bool(taken.has(name)).override_failure_message("benefit '%s' shares a name with a %s" % [name, taken.get(name, "")]).is_false()
		assert_bool(seen.has(name)).is_false()
		seen[name] = true
	assert_bool(Benefits.get_def("lumbar_support").is_empty()).is_false()


# ---- budget, buy, refund ----

func test_benefits_held_is_the_shares_of_the_owned_ranks() -> void:
	var profile: PlayerProfile = _profile(200, {"health_plan": 2, "lumbar_support": 1})
	assert_int(PassiveAllocation.benefits_held(profile)).is_equal(20 + 30 + 20)
	assert_int(PassiveAllocation.budget_for(profile)).is_equal(130)
	assert_int(Benefits.held({"health_plan": 99, "nope": 4, "flexible_hours": -2})).is_equal(20 + 30 + 40 + 50 + 60)  # clamped, unknown ignored
	assert_int(Benefits.budget_split(profile)["left"]).is_equal(130)


func test_buy_takes_the_next_rank_and_writes() -> void:
	var profile: PlayerProfile = _profile(100)
	var store := LoadoutStore.new(STORE)
	var first: Dictionary = Benefits.buy(profile, store, "health_plan")
	assert_bool(first["ok"]).is_true()
	assert_bool(first["written"]).is_true()
	assert_int(first["cost"]).is_equal(20)
	assert_bool(Benefits.buy(profile, store, "health_plan")["ok"]).is_true()
	assert_int(profile.benefit_ranks["health_plan"]).is_equal(2)
	assert_int(PassiveAllocation.budget_for(profile)).is_equal(50)
	var reread := PlayerProfile.new(PROFILE)
	assert_int(reread.benefit_ranks["health_plan"]).is_equal(2)


func test_buy_refuses_a_wallet_that_cannot_cover_it_a_top_rank_and_an_unknown_id() -> void:
	var profile: PlayerProfile = _profile(25)
	var store := LoadoutStore.new(STORE)
	assert_bool(Benefits.buy(profile, store, "health_plan")["ok"]).is_true()  # 20 of 25
	var short: Dictionary = Benefits.buy(profile, store, "health_plan")  # 30, 5 left
	assert_str(short["reason"]).is_equal("wallet")
	assert_int(short["shortfall"]).is_equal(25)
	assert_int(profile.benefit_ranks["health_plan"]).is_equal(1)
	profile.benefit_ranks["flexible_hours"] = 3
	assert_str(Benefits.can_buy(profile, store, "flexible_hours")["reason"]).is_equal("maxed")
	assert_str(Benefits.can_buy(profile, store, "nope")["reason"]).is_equal("unknown")


func test_refund_takes_the_top_rank_and_respec_takes_all() -> void:
	var profile: PlayerProfile = _profile(300, {"health_plan": 2, "performance_bonus": 1})
	assert_bool(Benefits.refund(profile, "health_plan")["ok"]).is_true()
	assert_int(profile.benefit_ranks["health_plan"]).is_equal(1)
	assert_bool(Benefits.refund(profile, "health_plan")["ok"]).is_true()
	assert_bool(profile.benefit_ranks.has("health_plan")).is_false()
	assert_bool(Benefits.refund(profile, "health_plan")["ok"]).is_false()
	Benefits.respec_all(profile)
	assert_bool(profile.benefit_ranks.is_empty()).is_true()
	assert_int(PassiveAllocation.budget_for(profile)).is_equal(300)


func test_a_buy_that_would_push_a_saved_loadout_over_budget_is_refused_with_its_name_and_shortfall() -> void:
	var store: LoadoutStore = _store_with_picks()
	assert_int(Benefits.loadout_spends(store)[0]["spend"]).is_equal(30)
	var profile: PlayerProfile = _profile(45)
	var verdict: Dictionary = Benefits.buy(profile, store, "health_plan")  # 20 leaves 25, the loadout spends 30
	assert_bool(verdict["ok"]).is_false()
	assert_str(verdict["reason"]).is_equal("loadout")
	assert_str(verdict["loadout"]).is_equal("Test")
	assert_int(verdict["shortfall"]).is_equal(5)
	assert_str(verdict["message"]).is_equal("Free 5 shares in Test first")
	assert_bool(profile.benefit_ranks.is_empty()).is_true()
	assert_bool(verdict["written"]).is_false()
	# One more share of wallet and it is fine (leaves exactly 30).
	profile.shares_wallet = 50
	assert_bool(Benefits.buy(profile, store, "health_plan")["ok"]).is_true()
	# The HQ rows carry the same reason.
	profile.shares_wallet = 60  # held 20, left 40; rank 2 costs 30 and would leave 10
	var row: Dictionary = Benefits.rows(profile, store)[0]
	assert_bool(row["can_buy"]).is_false()
	assert_str(row["blocked_reason"]).is_equal("Free 20 shares in Test first")
	assert_int(row["rank"]).is_equal(1)
	assert_int(row["max_rank"]).is_equal(5)
	assert_int(row["next_cost"]).is_equal(30)


func test_the_row_for_a_buyable_benefit_and_the_level() -> void:
	var profile: PlayerProfile = _profile(120)
	profile.shares_total = 120
	var rows: Array[Dictionary] = Benefits.rows(profile, LoadoutStore.new(STORE))
	assert_int(rows.size()).is_equal(4)
	assert_bool(rows[0]["can_buy"]).is_true()
	assert_str(rows[0]["blocked_reason"]).is_equal("")
	assert_str(rows[0]["name"]).is_equal("Health plan")
	assert_str(rows[0]["rule_text"]).is_not_empty()
	var split: Dictionary = Benefits.budget_split(profile)
	assert_int(split["wallet"]).is_equal(120)
	assert_int(split["held"]).is_equal(0)


func test_player_level_is_one_plus_total_earned_over_fifty() -> void:
	assert_int(Benefits.level_for(0)).is_equal(1)
	assert_int(Benefits.level_for(49)).is_equal(1)
	assert_int(Benefits.level_for(50)).is_equal(2)
	assert_int(Benefits.level_for(149)).is_equal(3)
	var profile: PlayerProfile = _profile(0)
	profile.shares_total = 120
	assert_int(profile.player_level()).is_equal(3)
	var info: Dictionary = Benefits.level_info(profile)
	assert_int(info["into_level"]).is_equal(20)
	assert_int(info["to_next"]).is_equal(30)
	profile.shares_wallet = 0  # spending never lowers the level: it reads the total earned
	assert_int(profile.player_level()).is_equal(3)


# ---- applied at run start (one per stat kind) ----

func test_max_hp_is_added_once_to_the_starting_hp() -> void:
	var plain: RunState = RunSession.begin_new_run(31, "rogue")
	var main_plain: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	var base: float = plain.max_hp
	main_plain.queue_free()
	await get_tree().process_frame
	RunSession.clear()
	RunSession.start_benefits = Benefits.parse_flag("health_plan:3")
	assert_array(Benefits.flag_problems(RunSession.start_benefits)).is_empty()
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	assert_float(state.benefit_max_hp).is_equal(6.0)
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(state.max_hp).is_equal(base + 6.0)
	assert_float(main.player.health.max_health).is_equal(base + 6.0)
	assert_float(main.player.health.current_health).is_equal(base + 6.0)


func test_damage_mult_applies_in_the_room() -> void:
	RunSession.start_benefits = Benefits.parse_flag("performance_bonus:2")
	RunSession.begin_new_run(31, "rogue")
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(main.player.stat_modifiers.apply("damage_mult", 1.0)).is_equal_approx(1.06, 0.0001)


func test_move_speed_applies_in_the_room() -> void:
	RunSession.start_benefits = Benefits.parse_flag("flexible_hours:3")
	RunSession.begin_new_run(31, "rogue")
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(main.player.stat_modifiers.apply("move_speed", 10.0)).is_equal_approx(10.6, 0.0001)


func test_slot_cooldowns_apply_to_all_five_slots() -> void:
	RunSession.start_benefits = Benefits.parse_flag("lumbar_support:2")
	RunSession.begin_new_run(31, "rogue")
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	for slot: String in Benefits.SLOT_TYPES:
		assert_float(main.player.stat_modifiers.apply("slot_cooldown." + slot, 10.0)).is_equal_approx(9.6, 0.0001)


func test_the_log_line_names_the_ranks_and_no_ranks_log_nothing() -> void:
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	assert_array(state.benefits).is_empty()
	assert_str(Benefits.applied_line(state.benefits)).is_equal("")
	assert_float(state.benefit_max_hp).is_equal(0.0)
	var ranks: Dictionary = {"lumbar_support": 1, "health_plan": 2}
	assert_str(Benefits.applied_line(Benefits.snapshot(ranks))).is_equal("Benefits applied: health_plan r2, lumbar_support r1")


func test_a_named_profile_with_ranks_applies_at_run_start() -> void:
	_profile(200, {"performance_bonus": 1}).write()
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE
	LoadoutSession.profile_path_named = true
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	assert_int(state.benefits.size()).is_equal(1)
	assert_int(state.benefits[0]["rank"]).is_equal(1)


# ---- save and resume ----

func test_a_saved_run_keeps_the_ranks_it_started_with() -> void:
	RunSession.start_benefits = Benefits.parse_flag("health_plan:2+flexible_hours:1")
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	var text: String = state.to_json()
	RunSession.start_benefits = {}
	LoadoutSession.profile().benefit_ranks = {"health_plan": 5}  # the account changed meanwhile
	var resumed: RunState = RunState.from_dict(JSON.parse_string(text))
	assert_array(resumed.benefits).is_equal(state.benefits)
	assert_float(resumed.benefit_max_hp).is_equal(4.0)
	assert_str(resumed.to_json()).is_equal(text)
	RunSession.current = resumed
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(main.player.stat_modifiers.apply("move_speed", 10.0)).is_equal_approx(10.2, 0.0001)
	# An older save with no key loads as none; a bad entry is dropped, not half-applied.
	var old: Dictionary = JSON.parse_string(text)
	old.erase("benefits")
	assert_array(RunState.from_dict(old).benefits).is_empty()
	var bad: Dictionary = JSON.parse_string(text)
	(bad["benefits"] as Array)[0]["modifiers"] = [{"stat": "armor", "modifier_type": "additive", "value": 1}]
	assert_int(RunState.from_dict(bad).benefits.size()).is_equal(1)


# ---- isolation ----

func test_a_populated_profile_on_disk_is_never_read_by_a_gated_launch() -> void:
	_profile(500, {"health_plan": 5, "performance_bonus": 5, "flexible_hours": 3, "lumbar_support": 3}).write()
	LoadoutSession.profile_path = PROFILE  # a path, but not named and not persisting: the headless suite is gated
	assert_bool(LoadoutSession.default_files_allowed()).is_false()
	assert_bool(LoadoutSession.profile().benefit_ranks.is_empty()).is_true()
	var with_file: RunState = RunSession.begin_new_run(31, "rogue")
	assert_array(with_file.benefits).is_empty()
	assert_float(with_file.benefit_max_hp).is_equal(0.0)
	RunSession.clear()
	LoadoutSession.reset()
	var empty_account: RunState = RunSession.begin_new_run(31, "rogue")
	assert_str(with_file.to_json()).is_equal(empty_account.to_json())
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(main.player.stat_modifiers.apply("damage_mult", 1.0)).is_equal(1.0)
	assert_bool(RunSave.args_suppress(PackedStringArray(["--benefits=health_plan:1"]))).is_true()


func test_the_flag_parses_and_checks() -> void:
	assert_dict(Benefits.parse_flag("health_plan:2+lumbar_support:1")).is_equal({"health_plan": 2, "lumbar_support": 1})
	assert_array(Benefits.flag_problems(Benefits.parse_flag("health_plan:6"))).is_not_empty()
	assert_array(Benefits.flag_problems(Benefits.parse_flag("nope:1"))).is_not_empty()
	assert_array(Benefits.flag_problems(Benefits.parse_flag("garbage"))).is_not_empty()
	assert_array(Benefits.flag_problems(Benefits.parse_flag("health_plan:0"))).is_not_empty()


# ---- not relics, not passives ----

func test_benefits_are_not_relics_or_passives() -> void:
	RunSession.start_benefits = Benefits.parse_flag("health_plan:5+performance_bonus:5+flexible_hours:3+lumbar_support:3")
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	var controller: RunController = main.run_controller
	assert_int(state.benefits.size()).is_equal(4)
	assert_int(state.relics.size()).is_equal(0)
	assert_int(state.passives.size()).is_equal(0)
	assert_int(controller.owned_relics().size()).is_equal(0)
	assert_int(int(controller.act_summary()["relic_count"])).is_equal(0)
	assert_object(controller._relics).is_null()
	assert_object(controller._passive_rules).is_null()
