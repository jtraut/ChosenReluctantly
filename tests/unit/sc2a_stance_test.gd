class_name Sc2aStanceTest
extends GdUnitTestSuite
## SC2a: the wave sim bot's stance function (BotStance), the subclass pick tally (SubclassTally), and the two model fields SC1c asked for (`concept` on a pick option, `subclass_id` on a subclass card offer).
## Pure logic over the SC1a fixtures; no scene.

const VALID_DIR := "res://tests/fixtures/subclasses_valid"


func after_test() -> void:
	SubclassDatabase.reset()
	RunSession.clear()
	RunSession.map_override = -1
	RunConfig.reset_cache()


# ---- the stance ----

func test_the_rogue_always_closes_under_auto() -> void:
	assert_str(BotStance.stance(false, false, "auto", false)).is_equal(BotStance.CLOSE)
	assert_str(BotStance.stance(false, true, "auto", false)).is_equal(BotStance.CLOSE)


func test_the_wizard_kites_under_auto_as_today() -> void:
	assert_str(BotStance.stance(true, false, "auto", false)).is_equal(BotStance.KITE)


func test_stance_close_closes_and_stance_kite_kites() -> void:
	assert_str(BotStance.stance(true, false, "close", false)).is_equal(BotStance.CLOSE)
	assert_str(BotStance.stance(true, true, "kite", true)).is_equal(BotStance.KITE)  # an explicit flag beats the alias and the hook
	assert_str(BotStance.stance(false, false, "kite", false)).is_equal(BotStance.KITE)  # a melee light kites only when told to (SC2c's forced-kite rows)


func test_a_melee_light_closes() -> void:
	assert_str(BotStance.stance(false, false, "auto", false)).is_equal(BotStance.CLOSE)


func test_wizard_no_kite_still_works_and_keeps_the_legacy_numbers() -> void:
	assert_str(BotStance.stance(true, true, "auto", false)).is_equal(BotStance.CLOSE)
	assert_bool(BotStance.tight("auto", false)).is_false()  # the alias walks in at 2.3 / 4.5 exactly as before
	assert_bool(BotStance.tight("close", false)).is_true()


func test_the_subclass_hook_closes_under_auto_only() -> void:
	assert_str(BotStance.stance(true, false, "auto", true)).is_equal(BotStance.CLOSE)
	assert_bool(BotStance.tight("auto", true)).is_true()
	assert_bool(BotStance.tight("kite", true)).is_false()
	assert_str(BotStance.stance(true, false, "kite", true)).is_equal(BotStance.KITE)


func test_flag_names_and_close_numbers() -> void:
	for flag: String in ["auto", "close", "kite"]:
		assert_bool(BotStance.is_valid_flag(flag)).is_true()
	assert_bool(BotStance.is_valid_flag("Close")).is_false()
	assert_bool(BotStance.is_valid_flag("")).is_false()
	assert_float(BotStance.CLOSE_IN).is_equal(2.0)
	assert_bool(BotStance.CLOSE_BACK_OFF < BotStance.CLOSE_IN).is_true()


# ---- the pick tally ----

func test_the_tally_counts_picks_and_skips() -> void:
	var tally: Dictionary = {}
	assert_str(SubclassTally.line(tally)).is_equal("none")
	for option_id: String in ["subclass:test_pyro", "subclass:test_assassin", "subclass:test_pyro", SubclassPick.SKIP_ID, "node:3", "card:x"]:
		SubclassTally.record(tally, option_id)
	assert_int(int(tally["test_pyro"])).is_equal(2)
	assert_int(int(tally["test_assassin"])).is_equal(1)
	assert_int(int(tally[SubclassTally.SKIP_KEY])).is_equal(1)
	assert_int(tally.size()).is_equal(3)  # other choices are ignored
	assert_str(SubclassTally.line(tally)).is_equal("(skip) 1, test_assassin 1, test_pyro 2")


# ---- the two model fields ----

func _pools() -> Dictionary:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table["test_rogue_assassin"] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Assassin", "frame_color": "#d9b48a"}
	table["test_fire_pyro"] = {"kind": "subclass", "parent": "fire", "display_name": "Test Pyro", "frame_color": "#ff6a1f"}
	return table


func _ctx() -> Dictionary:
	var ctx: Dictionary = RunChoices.shipped_context(["rogue", "fire", "neutral"])
	var cards: Array = [
		{"id": "rogue_a", "pool": "rogue", "slot_type": "attack_single", "rarity": "common", "display_name": "Rogue A"},
		{"id": "sub_a", "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common", "display_name": "Sub A"},
		{"id": "sub_b", "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common", "display_name": "Sub B"},
	]
	var defs: Dictionary = (ctx["pool_defs"] as Dictionary).duplicate()
	defs["test_rogue_assassin"] = _pools()["test_rogue_assassin"]
	ctx["cards"] = cards
	ctx["pool_defs"] = defs
	ctx["by_id"] = {}
	for card: Dictionary in cards:
		(ctx["by_id"] as Dictionary)[String(card["id"])] = card
	return ctx


func _at_act_end(character: String) -> RunState:
	RunSession.map_override = 1
	var state: RunState = RunSession.begin_new_run(21, character)
	var ctx: Dictionary = RunChoices.shipped_context(CharacterDatabase.pools(character))
	while RunNodes.reachable_ids(state).size() > 0:
		var next: Array[int] = RunNodes.reachable_ids(state)
		RunNodes.apply(state, "node:%d" % next[0], ctx)
		state.hp = 20.0
		state.max_hp = 30.0
	return state


func test_a_pick_option_carries_the_concept_from_data() -> void:
	assert_array(SubclassDatabase.load_all(VALID_DIR, _pools())).is_empty()
	var state: RunState = _at_act_end("rogue")
	assert_bool(SubclassPick.open_at_act_end(state)).is_true()
	var options: Array[Dictionary] = SubclassPick.options(state, _ctx())
	assert_bool(options.size() >= 2).is_true()
	for option: Dictionary in options:
		assert_bool(option.has("concept")).is_true()
		assert_str(String(option["concept"])).is_equal(String(SubclassDatabase.get_subclass(String(option["subclass_id"])).get("concept", "")))
		assert_str(String(option["concept"])).is_not_empty()


func test_a_subclass_card_offer_names_its_subclass_and_a_normal_offer_does_not() -> void:
	assert_array(SubclassDatabase.load_all(VALID_DIR, _pools())).is_empty()
	var state: RunState = _at_act_end("rogue")
	state.deck = ["rogue_a"] as Array[String]
	SubclassPick.open_at_act_end(state)
	SubclassPick.apply(state, "subclass:test_assassin", _ctx())
	assert_str(state.offer_rarity).is_equal(RunState.OFFER_SUBCLASS)
	var cards: Array[Dictionary] = []
	for option: Dictionary in RunChoices.options(state, _ctx()):
		if String(option["kind"]) == "card":
			cards.append(option)
	assert_int(cards.size()).is_equal(2)
	for option: Dictionary in cards:
		assert_str(String(option["subclass_id"])).is_equal("test_assassin")
	# An ordinary reward (no subclass offer) gains no key: the model is unchanged for everything else.
	state.offer_rarity = ""
	for option: Dictionary in RunChoices.options(state, _ctx()):
		assert_bool(option.has("subclass_id")).is_false()
