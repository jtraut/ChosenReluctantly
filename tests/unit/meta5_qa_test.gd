class_name Meta5QaTest
extends GdUnitTestSuite
## META5 qa: the over-budget refusal under awkward shapes (several loadouts, another class, exactly at budget, refund then buy, respec, a wallet below the held shares),
## max HP from Health plan next to a passive small and a relic (and through save and resume), Lumbar support on the five slots and the HQ lower-is-better rule,
## and benefits staying out of the relic bookkeeping. Scratch files under user://tests/ only; never the real profile or loadouts.

const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const PROFILE := "user://tests/meta5_qa_profile.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	_wipe()
	LoadoutSession.reset()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = 0
	RunSession.start_benefits = {}
	RunSession.start_passives = {}
	RunSession.start_relics = []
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
	RunSession.start_passives = {}
	RunSession.start_relics = []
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


func _save(store: LoadoutStore, class_id: String, slot: int, entry_name: String, nodes: Dictionary) -> void:
	var entry: Dictionary = LoadoutCheck.make_entry(entry_name, CharacterDatabase.starting_deck(class_id), [], "", PassiveAllocation.make(nodes))
	assert_array(store.save_entry(class_id, slot, entry)).is_empty()


## A store with Rogue "Alpha" (hr1, hr2, hr3 = 30 shares), Rogue "Beta" (hr1 = 10) and Wizard "Gamma" (th1, th2, th3, th_stack = 40).
func _store() -> LoadoutStore:
	var store: LoadoutStore = LoadoutStore.in_memory()
	_save(store, "rogue", 0, "Alpha", {"rogue": ["hr1", "hr2", "hr3"]})
	_save(store, "rogue", 1, "Beta", {"rogue": ["hr1"]})
	_save(store, "wizard", 0, "Gamma", {"wizard": ["th1", "th2", "th3", "th_stack"]})
	return store


# ---- the over-budget refusal ----

func test_every_loadout_of_every_class_counts_and_the_worst_one_is_named() -> void:
	var store: LoadoutStore = _store()
	var spends: Dictionary = {}
	for item: Dictionary in Benefits.loadout_spends(store):
		spends[String(item["name"])] = int(item["spend"])
	assert_dict(spends).is_equal({"Alpha": 30, "Beta": 10, "Gamma": 40})
	var profile: PlayerProfile = _profile(55)
	# 20 leaves 35: Gamma (40, a Wizard loadout) is over by 5, Alpha is fine.
	var verdict: Dictionary = Benefits.can_buy(profile, store, "health_plan")
	assert_str(verdict["reason"]).is_equal("loadout")
	assert_str(verdict["loadout"]).is_equal("Gamma")
	assert_str(verdict["class_id"]).is_equal("wizard")
	assert_int(verdict["shortfall"]).is_equal(5)
	# 60 leaves exactly 40: Gamma sits exactly at budget and the buy is allowed.
	profile.shares_wallet = 60
	assert_bool(Benefits.can_buy(profile, store, "health_plan")["ok"]).is_true()
	# One share short of that is refused.
	profile.shares_wallet = 59
	assert_str(Benefits.can_buy(profile, store, "health_plan")["reason"]).is_equal("loadout")
	assert_int(Benefits.can_buy(profile, store, "health_plan")["shortfall"]).is_equal(1)


func test_buying_up_to_exactly_the_budget_then_one_more_is_refused_and_the_loadouts_still_apply() -> void:
	var store: LoadoutStore = _store()
	var profile: PlayerProfile = _profile(60)
	assert_bool(Benefits.buy(profile, store, "health_plan")["ok"]).is_true()  # held 20, left 40 = Gamma's spend
	assert_int(PassiveAllocation.budget_for(profile)).is_equal(40)
	var refused: Dictionary = Benefits.buy(profile, store, "performance_bonus")  # would leave 20
	assert_bool(refused["ok"]).is_false()
	assert_int(refused["shortfall"]).is_equal(20)  # Gamma is the worst: 40 - 20
	assert_str(refused["loadout"]).is_equal("Gamma")
	assert_int(Benefits.held(profile.benefit_ranks)).is_equal(20)
	# Every saved loadout still passes the budget check a run start would make.
	for item: Dictionary in Benefits.loadout_spends(store):
		assert_bool(int(item["spend"]) <= PassiveAllocation.budget_for(profile)).is_true()


func test_refund_then_buy_and_respec_restore_the_budget() -> void:
	var store: LoadoutStore = _store()
	var profile: PlayerProfile = _profile(100)
	assert_bool(Benefits.buy(profile, store, "health_plan")["ok"]).is_true()  # 20, left 80
	assert_bool(Benefits.buy(profile, store, "health_plan")["ok"]).is_true()  # 30 more, held 50, left 50
	assert_bool(Benefits.can_buy(profile, store, "health_plan")["ok"]).is_false()  # rank 3 costs 40, leaves 10 for Gamma's 40
	assert_bool(Benefits.refund(profile, "health_plan")["ok"]).is_true()
	assert_int(Benefits.held(profile.benefit_ranks)).is_equal(20)  # rank 1's price, not rank 2's
	assert_bool(Benefits.buy(profile, store, "health_plan")["ok"]).is_true()  # the same rank 2 again, 30
	assert_int(Benefits.held(profile.benefit_ranks)).is_equal(50)
	assert_bool(Benefits.respec_all(profile)["ok"]).is_true()
	assert_int(PassiveAllocation.budget_for(profile)).is_equal(100)
	assert_bool(Benefits.refund(profile, "health_plan")["ok"]).is_false()  # nothing left to refund
	# Reloading from disk gives the same ranks the last write saved.
	assert_bool(Benefits.buy(profile, store, "lumbar_support")["ok"]).is_true()
	assert_dict(PlayerProfile.new(PROFILE).benefit_ranks).is_equal({"lumbar_support": 1})


func test_buying_with_an_empty_or_null_store_is_not_blocked() -> void:
	var profile: PlayerProfile = _profile(20)
	assert_bool(Benefits.can_buy(profile, LoadoutStore.in_memory(), "health_plan")["ok"]).is_true()
	assert_bool(Benefits.can_buy(profile, null, "health_plan")["ok"]).is_true()


func test_an_already_over_budget_loadout_blocks_every_buy_and_is_named() -> void:
	# Not reachable by a buy, but by a hand-edited profile or a data cost raise: the wallet is below a loadout's spend.
	var store: LoadoutStore = _store()
	var profile: PlayerProfile = _profile(35)  # Gamma spends 40
	var verdict: Dictionary = Benefits.can_buy(profile, store, "health_plan")
	assert_bool(verdict["ok"]).is_false()
	assert_str(verdict["loadout"]).is_equal("Gamma")
	assert_int(verdict["shortfall"]).is_equal(25)  # 40 - (35 - 20)


func test_a_wallet_below_the_held_shares_gives_a_zero_budget_not_a_negative_one() -> void:
	# A profile edited by hand: ranks worth 20 + 30 with a wallet of 30.
	var profile: PlayerProfile = _profile(30, {"health_plan": 2})
	assert_int(Benefits.held(profile.benefit_ranks)).is_equal(50)
	assert_int(PassiveAllocation.budget_for(profile)).is_equal(0)
	assert_int(Benefits.budget_split(profile)["left"]).is_equal(0)
	assert_bool(Benefits.can_buy(profile, LoadoutStore.in_memory(), "health_plan")["ok"]).is_false()
	# Refunding is always allowed and brings the budget back.
	assert_bool(Benefits.refund(profile, "health_plan")["ok"]).is_true()
	assert_int(PassiveAllocation.budget_for(profile)).is_equal(10)


func test_saved_ranks_are_clamped_so_a_forged_rank_never_holds_more_than_the_top() -> void:
	var profile: PlayerProfile = _profile(1000, {"health_plan": 99, "nonexistent": 3, "lumbar_support": -2})
	assert_int(Benefits.rank_of(profile.benefit_ranks, "health_plan")).is_equal(5)
	assert_int(Benefits.held(profile.benefit_ranks)).is_equal(200)  # 20+30+40+50+60
	assert_int(Benefits.snapshot(profile.benefit_ranks).size()).is_equal(1)


func test_a_loadout_that_loses_its_budget_to_a_data_change_starts_without_passives_and_says_so() -> void:
	# What the player would see if a loadout's spend exceeded the budget at run start: only a warning, the passives are dropped (the HQ shows the spend against the left).
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	var allocation: Dictionary = PassiveAllocation.make({"rogue": ["hr1", "hr2", "hr3"]})
	var messages: Array[String] = PassiveStart.apply(state, allocation, 20, {"character_id": "rogue", "element": "fire"})
	assert_array(messages).is_not_empty()
	assert_array(state.passives).is_empty()


# ---- stats ----

func test_lumbar_support_is_minus_two_percent_per_rank_on_all_five_slot_cooldowns() -> void:
	for rank: int in [1, 2, 3]:
		var mods := StatModifiers.new()
		Benefits.apply_to_player(Benefits.snapshot({"lumbar_support": rank}), mods)
		for slot: String in Benefits.SLOT_TYPES:
			assert_float(mods.apply("slot_cooldown." + slot, 10.0)).is_equal_approx(10.0 * (1.0 - 0.02 * rank), 0.0001)
		assert_float(mods.apply("damage_mult", 1.0)).is_equal(1.0)
	assert_int(Benefits.SLOT_TYPES.size()).is_equal(5)


func test_the_hq_treats_a_cooldown_cut_as_good_and_a_cooldown_rise_as_the_penalty() -> void:
	var texts: Dictionary = RunConfig.ui().get("hq", {})
	assert_bool(HqView.is_lower_better("slot_cooldown.movement", texts)).is_true()
	for slot: String in Benefits.SLOT_TYPES:
		assert_bool(HqView.is_penalty("slot_cooldown." + slot, -0.06, texts)).is_false()
		assert_bool(HqView.is_penalty("slot_cooldown." + slot, 0.06, texts)).is_true()
	for line: Dictionary in HqView.benefit_lines({"health_plan": 5, "performance_bonus": 5, "flexible_hours": 3, "lumbar_support": 3}, texts):
		assert_bool(bool(line["bad"])).is_false()


func test_max_hp_stacks_with_a_passive_small_and_a_relic_and_resume_keeps_it() -> void:
	RunSession.start_relics = ["wellness_pack"] as Array[String]
	RunSession.start_passives = RelicArgs.parse_passives("rogue:sv1")
	var plain: RunState = RunSession.begin_new_run(31, "rogue")
	var plain_main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	var without: float = plain.max_hp
	assert_float(plain.passive_max_hp).is_greater(0.0)
	plain_main.queue_free()
	await get_tree().process_frame
	RunSession.clear()
	RunSession.start_benefits = Benefits.parse_flag("health_plan:5")
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(state.max_hp).is_equal(without + 10.0)
	assert_float(main.player.health.max_health).is_equal(without + 10.0)
	assert_float(state.relic_max_hp.get("wellness_pack", 0.0)).is_equal(4.0)  # the relic's own bookkeeping is untouched
	# Save, then resume with the account changed meanwhile: the same max HP, nothing added twice.
	var text: String = state.to_json()
	RunSession.start_benefits = {}
	main.queue_free()
	await get_tree().process_frame
	var resumed: RunState = RunState.from_dict(JSON.parse_string(text))
	assert_float(resumed.max_hp).is_equal(without + 10.0)
	RunSession.current = resumed
	var main2: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(main2.player.health.max_health).is_equal(without + 10.0)
	assert_float(RunMaxHp.pending_total(resumed)).is_equal(state.passive_max_hp + 4.0 + 10.0)


func test_a_resume_before_the_first_room_adds_the_benefit_hp_exactly_once() -> void:
	var plain: RunState = RunSession.begin_new_run(31, "rogue")
	var plain_main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	var base: float = plain.max_hp
	plain_main.queue_free()
	await get_tree().process_frame
	RunSession.clear()
	RunSession.start_benefits = Benefits.parse_flag("health_plan:2")
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	assert_bool(state.has_hp()).is_false()  # no HP yet: the room-1 spawn adds the pending boost
	var resumed: RunState = RunState.from_dict(JSON.parse_string(state.to_json()))
	assert_float(resumed.benefit_max_hp).is_equal(4.0)
	RunSession.start_benefits = {}
	RunSession.current = resumed
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(resumed.max_hp).is_equal(base + 4.0)
	assert_float(main.player.health.max_health).is_equal(base + 4.0)
	assert_float(main.player.health.current_health).is_equal(base + 4.0)


# ---- not relics ----

func test_the_relic_bookkeeping_never_sees_the_benefits() -> void:
	RunSession.start_benefits = Benefits.parse_flag("health_plan:5+performance_bonus:5+flexible_hours:3+lumbar_support:3")
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	assert_int(state.relics.size()).is_equal(0)
	assert_int(state.relic_max_hp.size()).is_equal(0)
	assert_int(state.passives.size()).is_equal(0)
	assert_bool(state.to_dict()["relics"].is_empty()).is_true()
	var main: Main = _spawn()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(main.run_controller.owned_relics().size()).is_equal(0)
	assert_int(int(main.run_controller.act_summary()["relic_count"])).is_equal(0)
