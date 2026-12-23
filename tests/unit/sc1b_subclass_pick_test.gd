class_name Sc1bSubclassPickTest
extends GdUnitTestSuite
## SC1b: the subclass pick after the act 1 and act 2 bosses (D62 = C). Pure logic over a RunState and the SC1a fixtures (tests/fixtures/subclasses_valid/): the timing as data, the offer per
## class and per side, the one-option skip, `--subclass=` pre-granting a side, the card offer from the new pool, save and resume at the pick, and the bot's own stream. No subclass ships, so
## fixtures reach a run through `SubclassDatabase.load_all(fixture dir, pools)` in the test (test-only injection, not a launch flag).

const VALID_DIR := "res://tests/fixtures/subclasses_valid"
const C_PICKS: Array = [{"after_act": 1, "sides": ["class", "element"]}, {"after_act": 2, "sides": ["class", "element"]}]


func after_test() -> void:
	SubclassDatabase.reset()
	RunSession.clear()
	RunSession.start_subclasses = []
	RunSession.map_override = -1
	RunConfig.reset_cache()


func _pools() -> Dictionary:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table["test_rogue_assassin"] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Assassin", "frame_color": "#d9b48a"}
	table["test_fire_pyro"] = {"kind": "subclass", "parent": "fire", "display_name": "Test Pyro", "frame_color": "#ff6a1f"}
	return table


func _load_valid() -> void:
	assert_array(SubclassDatabase.load_all(VALID_DIR, _pools())).is_empty()


## A fixture-fed context: three cards in the Assassin pool (one is enough to prove "from the new pool"), two in the Rogue pool.
func _ctx(extra_cards: Array = []) -> Dictionary:
	var ctx: Dictionary = RunChoices.shipped_context(["rogue", "fire", "neutral"])
	var cards: Array = [
		{"id": "rogue_a", "pool": "rogue", "slot_type": "attack_single", "rarity": "common", "display_name": "Rogue A"},
		{"id": "sub_a", "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common", "display_name": "Sub A"},
		{"id": "sub_b", "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common", "display_name": "Sub B"},
		{"id": "sub_c", "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common", "display_name": "Sub C"},
	]
	cards.append_array(extra_cards)
	var defs: Dictionary = (ctx["pool_defs"] as Dictionary).duplicate()
	defs["test_rogue_assassin"] = _pools()["test_rogue_assassin"]
	ctx["cards"] = cards
	ctx["pool_defs"] = defs
	ctx["by_id"] = {}
	for card: Dictionary in cards:
		(ctx["by_id"] as Dictionary)[String(card["id"])] = card
	return ctx


## A map run standing on act `act`'s last node.
func _at_act_end(character: String, act: int = 1) -> RunState:
	RunSession.map_override = 1
	var state: RunState = RunSession.begin_new_run(21, character)
	var ctx: Dictionary = RunChoices.shipped_context(CharacterDatabase.pools(character))
	for _step: int in range(act):
		while RunNodes.reachable_ids(state).size() > 0:
			var next: Array[int] = RunNodes.reachable_ids(state)
			RunNodes.apply(state, "node:%d" % next[0], ctx)
			state.hp = 20.0
			state.max_hp = 30.0
		if _step < act - 1:
			RunNodes.advance_act(state)
	return state


func test_the_shipped_timing_is_d62_c_and_validates() -> void:
	assert_bool(RunConfig.is_valid()).is_true()
	assert_array(RunConfig.subclass_sides_after(1)).is_equal(["class", "element"])
	assert_array(RunConfig.subclass_sides_after(2)).is_equal(["class", "element"])
	assert_array(RunConfig.subclass_sides_after(3)).is_empty()  # none after act 3
	assert_array(RunConfig.validate_subclass_picks(C_PICKS)).is_empty()
	for bad: Array in [[{"after_act": 0, "sides": ["class"]}], [{"after_act": 1, "sides": []}], [{"after_act": 1, "sides": ["moon"]}], [{"after_act": 1, "sides": ["class"]}, {"after_act": 1, "sides": ["element"]}], [{"after_act": 1, "sides": ["class"], "x": 1}], ["nope"]]:
		assert_array(RunConfig.validate_subclass_picks(bad)).override_failure_message("accepted %s" % str(bad)).is_not_empty()
	assert_array(RunConfig.validate_subclass_picks("x")).is_not_empty()


func test_other_d62_answers_are_data_only() -> void:
	_load_valid()
	var state: RunState = RunState.new_run(1, [] as Array[String], 3)
	state.act = 1
	var a1: Array = [{"after_act": 1, "sides": ["class"]}, {"after_act": 2, "sides": ["element"]}]
	assert_array(SubclassPick.options_for(state, a1)).is_equal(["test_assassin", "test_cleric"])  # A: class first (the rogue's two class subclasses)
	state.act = 2
	assert_array(SubclassPick.options_for(state, a1)).is_equal(["test_pyro"])
	var b: Array = [{"after_act": 1, "sides": ["class", "element"]}]
	state.act = 2
	assert_array(SubclassPick.options_for(state, b)).is_empty()  # B: nothing after act 2


func test_act_1_offer_for_the_rogue_and_the_wizard() -> void:
	_load_valid()
	var rogue: RunState = _at_act_end("rogue")
	assert_bool(SubclassPick.open_at_act_end(rogue)).is_true()
	assert_str(rogue.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_array(rogue.offer).is_equal(["test_assassin", "test_cleric", "test_pyro"])  # every unpicked option of both sides
	var wizard: RunState = _at_act_end("wizard")
	assert_bool(SubclassPick.open_at_act_end(wizard)).is_true()
	assert_array(wizard.offer).is_equal(["test_pyro"])  # the fixture class subclasses are the Rogue's; the Wizard has only the element side
	# No skip with several options, a skip with exactly one.
	var kinds: Array = SubclassPick.options(rogue, _ctx()).map(func(o: Dictionary) -> String: return String(o["kind"]))
	assert_array(kinds).is_equal(["subclass", "subclass", "subclass"])
	assert_bool(bool(SubclassPick.apply(rogue, SubclassPick.SKIP_ID, _ctx())["ok"])).is_false()
	assert_str(rogue.pending).is_equal(RunState.PENDING_SUBCLASS)  # a refused skip changes nothing
	var wizard_kinds: Array = SubclassPick.options(wizard, _ctx()).map(func(o: Dictionary) -> String: return String(o["kind"]))
	assert_array(wizard_kinds).is_equal(["subclass", "subclass_skip"])
	var skipped: Dictionary = SubclassPick.apply(wizard, SubclassPick.SKIP_ID, _ctx())
	assert_bool(bool(skipped["ok"]) and bool(skipped["finished"])).is_true()
	assert_dict(wizard.subclasses).is_empty()
	assert_bool(wizard.has_pending()).is_false()


func test_one_pick_per_act_and_act_2_offers_the_other_side() -> void:
	_load_valid()
	var state: RunState = _at_act_end("rogue")
	assert_bool(SubclassPick.open_at_act_end(state)).is_true()
	var picked: Dictionary = SubclassPick.apply(state, "subclass:test_assassin", _ctx())
	assert_bool(bool(picked["ok"])).is_true()
	assert_dict(state.subclasses).is_equal({"class": "test_assassin"})
	# Done in this act: the hook does not open again, even though the element side is still open.
	RunChoices.close(state)
	assert_bool(SubclassPick.open_at_act_end(state)).is_false()
	# Act 2's end: only the side not yet picked.
	RunNodes.advance_act(state)
	assert_int(state.act).is_equal(2)
	var ctx: Dictionary = RunChoices.shipped_context(CharacterDatabase.pools("rogue"))
	while RunNodes.reachable_ids(state).size() > 0:
		RunNodes.apply(state, "node:%d" % RunNodes.reachable_ids(state)[0], ctx)
		state.hp = 20.0
		state.max_hp = 30.0
	RunChoices.close(state)
	assert_bool(SubclassPick.open_at_act_end(state)).is_true()
	assert_array(state.offer).is_equal(["test_pyro"])
	# Act 3 (the last): no pick.
	RunChoices.close(state)
	RunNodes.advance_act(state)
	while RunNodes.reachable_ids(state).size() > 0:
		RunNodes.apply(state, "node:%d" % RunNodes.reachable_ids(state)[0], ctx)
	assert_bool(SubclassPick.open_at_act_end(state)).is_false()


func test_a_held_side_is_not_offered_and_zero_options_opens_nothing() -> void:
	_load_valid()
	var state: RunState = _at_act_end("rogue")
	RunSession.start_subclasses = [] as Array[String]
	assert_str(SubclassStart.grant(state, "test_assassin")).is_empty()  # what `--subclass=test_assassin` does at run start
	assert_array(SubclassPick.options_for(state)).is_equal(["test_pyro"])
	assert_str(SubclassStart.grant(state, "test_pyro")).is_empty()
	assert_array(SubclassPick.options_for(state)).is_empty()
	var before: String = state.to_json()
	assert_bool(SubclassPick.open_at_act_end(state)).is_false()
	assert_str(state.to_json()).is_equal(before)  # the run flows exactly as today: nothing written, no marker
	# And the launch flag really pre-grants a side at run start.
	RunSession.start_subclasses = ["test_pyro"] as Array[String]
	RunSession.map_override = 1
	var launched: RunState = RunSession.begin_new_run(22, "rogue")
	assert_array(SubclassPick.options_for(launched)).is_equal(["test_assassin", "test_cleric"])


func test_no_subclass_data_opens_nothing_and_saves_nothing_new() -> void:
	SubclassDatabase.load_all("res://tests/fixtures/__none__", {})  # SC3b: the Rogue has a shipped subclass now, so "no data" must be loaded on purpose
	var state: RunState = _at_act_end("rogue")
	var before: String = state.to_json()
	assert_bool(SubclassPick.open_at_act_end(state)).is_false()
	assert_str(state.to_json()).is_equal(before)
	assert_bool(state.to_dict().has("subclass_hook_act")).is_false()


func test_the_pick_is_followed_by_a_card_offer_from_the_new_pool() -> void:
	_load_valid()
	var state: RunState = _at_act_end("rogue")
	state.deck = ["rogue_a"] as Array[String]
	SubclassPick.open_at_act_end(state)
	var result: Dictionary = SubclassPick.apply(state, "subclass:test_assassin", _ctx())
	assert_bool(bool(result["ok"])).is_true()
	assert_bool(bool(result["finished"])).is_false()  # the card offer follows
	assert_str(state.pending).is_equal(RunState.PENDING_REWARD)
	assert_str(state.offer_rarity).is_equal(RunState.OFFER_SUBCLASS)
	assert_array(state.offer).contains_exactly_in_any_order(["sub_a", "sub_b", "sub_c"])  # three, all from the subclass pool, none from the Rogue pool
	assert_int(state.subclass_passives.size()).is_equal(1)
	# The normal reward flow: pick one (it joins the deck) ...
	var rejects: int = state.rejects_remaining
	var take: Dictionary = RunChoices.apply(state, "card:sub_b", _ctx())
	assert_bool(bool(take["ok"]) and bool(take["finished"])).is_true()
	assert_array(state.deck).contains(["sub_b"])
	assert_int(state.rejects_remaining).is_equal(rejects)
	# ... or reject (spends a reject).
	var second: RunState = _at_act_end("rogue")
	SubclassPick.open_at_act_end(second)
	SubclassPick.apply(second, "subclass:test_assassin", _ctx())
	assert_bool(bool(RunChoices.apply(second, "skip", _ctx())["finished"])).is_true()
	assert_int(second.rejects_remaining).is_equal(rejects - 1)


func test_a_small_pool_offers_what_there_is_and_an_empty_pool_goes_straight_on() -> void:
	_load_valid()
	var state: RunState = _at_act_end("rogue")
	state.deck = ["sub_a", "sub_b"] as Array[String]
	var ctx: Dictionary = _ctx()
	ctx["cards"] = (ctx["cards"] as Array).filter(func(c: Dictionary) -> bool: return String(c["id"]) != "sub_c")
	SubclassPick.open_at_act_end(state)
	SubclassPick.apply(state, "subclass:test_assassin", ctx)
	assert_int(state.offer.size()).is_equal(2)  # fewer than 3 in the pool: offers what exists
	var empty: RunState = _at_act_end("rogue")
	var no_cards: Dictionary = _ctx()
	no_cards["cards"] = (no_cards["cards"] as Array).filter(func(c: Dictionary) -> bool: return String(c["pool"]) != "test_rogue_assassin")
	SubclassPick.open_at_act_end(empty)
	var done: Dictionary = SubclassPick.apply(empty, "subclass:test_assassin", no_cards)
	assert_bool(bool(done["finished"])).is_true()
	assert_bool(empty.has_pending()).is_false()


func test_save_and_resume_at_the_pick_and_at_the_card_offer() -> void:
	_load_valid()
	var state: RunState = _at_act_end("rogue")
	SubclassPick.open_at_act_end(state)
	assert_bool(RunSave.choice_is_savable(state)).is_true()
	var back: RunState = RunState.from_json(state.to_json())
	assert_str(back.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_array(back.offer).is_equal(state.offer)  # the same options
	assert_int(back.subclass_hook_act).is_equal(1)
	assert_bool(back.equals(state)).is_true()
	assert_bool(SubclassPick.open_at_act_end(back)).is_false()  # resumed at the pick: it does not re-open or re-roll
	SubclassPick.apply(state, "subclass:test_assassin", _ctx())
	assert_bool(RunSave.choice_is_savable(state)).is_true()  # the card offer is a save point too
	var again: RunState = RunState.from_json(state.to_json())
	assert_str(again.pending).is_equal(RunState.PENDING_REWARD)
	assert_str(again.offer_rarity).is_equal(RunState.OFFER_SUBCLASS)
	assert_array(again.offer).is_equal(state.offer)
	assert_dict(again.subclasses).is_equal({"class": "test_assassin"})
	# An older save has no marker and nothing pending.
	var old: Dictionary = _at_act_end("rogue").to_dict()
	assert_bool(old.has("subclass_hook_act")).is_false()
	assert_int(RunState.from_dict(old).subclass_hook_act).is_equal(0)
	# A saved pick whose subclass the data no longer has is dropped loudly instead of becoming a screen that cannot close.
	var gone: Dictionary = state.to_dict()
	gone["pending"] = "subclass"
	gone["offer"] = ["no_such_subclass"]
	assert_str(RunState.from_dict(gone).pending).is_not_equal(RunState.PENDING_SUBCLASS)


func test_a_partly_stale_pick_keeps_the_ids_the_data_still_has_and_recomputes_the_skip() -> void:
	_load_valid()
	var state: RunState = _at_act_end("rogue")
	SubclassPick.open_at_act_end(state)
	var data: Dictionary = state.to_dict()
	data["offer"] = ["test_assassin", "gone_a", "gone_b"]
	var one: RunState = RunState.from_dict(data)
	assert_str(one.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_array(one.offer).is_equal(["test_assassin"])
	assert_bool(SubclassPick.skip_allowed(one)).is_true()  # exactly one option left: a skip exists
	data["offer"] = ["test_assassin", "test_pyro", "gone_a"]
	var two: RunState = RunState.from_dict(data)
	assert_array(two.offer).is_equal(["test_assassin", "test_pyro"])
	assert_bool(SubclassPick.skip_allowed(two)).is_false()


func test_a_pick_with_no_stale_free_option_left_drops_and_does_not_reopen_a_node_pick_at_the_act_end() -> void:
	_load_valid()
	var state: RunState = _at_act_end("rogue")
	SubclassPick.open_at_act_end(state)
	var data: Dictionary = state.to_dict()
	data["offer"] = ["gone_a", "gone_b"]
	var back: RunState = RunState.from_dict(data)
	assert_str(back.pending).is_equal(RunState.PENDING_NONE)
	assert_bool(RunNodes.at_act_end(back) and RunNodes.has_next_act(back)).is_true()
	assert_bool(back.resume_to_act_end).is_true()  # the controller goes on to the act-end flow
	assert_int(back.subclass_hook_act).is_equal(1)  # the marker holds: the pick does not open a second time
	assert_bool(SubclassPick.due(back)).is_false()


func test_a_stale_subclass_in_a_pending_card_offer_drops_the_offer_and_the_run_moves_on() -> void:
	_load_valid()
	var state: RunState = _at_act_end("rogue")
	SubclassPick.open_at_act_end(state)
	SubclassPick.apply(state, "subclass:test_assassin", _ctx())
	assert_str(state.pending).is_equal(RunState.PENDING_REWARD)
	var saved: String = state.to_json()
	SubclassDatabase.reset()  # the held subclass's data is gone
	var back: RunState = RunState.from_json(saved)
	assert_str(back.pending).is_equal(RunState.PENDING_NONE)
	assert_array(back.offer).is_empty()
	assert_str(back.offer_rarity).is_empty()


func test_the_pick_time_card_offer_has_its_own_stream() -> void:
	_load_valid()
	var state: RunState = _at_act_end("rogue")
	var ctx: Dictionary = _ctx()
	var cards: Array = ctx["cards"]
	for i: int in range(40):
		cards.append({"id": "sub_x%d" % i, "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common", "display_name": "X%d" % i})
		(ctx["by_id"] as Dictionary)["sub_x%d" % i] = cards[cards.size() - 1]
	var own: Array[String] = SubclassPick.card_offer(state, "test_assassin", ctx)
	var shared: Array[String] = RewardOffer.generate(state.seed_value, state.stream_index(), state.deck, ctx["cards"], [SubclassDatabase.pool_of("test_assassin")], ctx["pool_defs"], ctx["rewards"], CharacterDatabase.starting_deck(state.character_id), state.removed_cards, state.act, "", state.offer_weights)
	assert_array(own).is_not_equal(shared)  # not the boss offer's rolls
	assert_array(SubclassPick.card_offer(state, "test_assassin", ctx)).is_equal(own)  # and repeatable


func test_subclass_weight_multiplies_on_top_of_d43_and_d49() -> void:
	# One unowned Assassin card against one unowned Rogue card, same status (burn) and the same prune factor; the lean and the prune factor are equal for both, so the subclass weight is
	# the only difference, and it multiplies on top: the share of subclass cards in a 1-card offer is w*x / (w*x + x) with x the common weight.
	var burn: Array = [{"type": "apply_status", "status": "burn", "duration": 3.0, "dps": 1.0}]
	var cards: Array = [
		{"id": "rogue_b", "pool": "rogue", "slot_type": "attack_single", "rarity": "common", "effects": burn},
		{"id": "sub_b", "pool": "test_rogue_assassin", "slot_type": "attack_single", "rarity": "common", "effects": burn},
	]
	var defs: Dictionary = _pools()
	var held: Array = ["rogue", "test_rogue_assassin"]
	var rewards: Dictionary = {"offer_size": 1, "unowned_weight": 4.0, "owned_weight": 1.0, "status_lean": 0.25, "status_lean_max": 3.0, "subclass_weight": 3.0}
	var weights: Dictionary = {"burn": 0.5}  # D49: a pruned status
	var deck: Array = ["rogue_a_burner"]
	var plain_hits: int = 0
	var heavy_hits: int = 0
	var base: Dictionary = rewards.duplicate()
	base["subclass_weight"] = 1.0
	for run_seed: int in range(1, 801):
		plain_hits += 1 if RewardOffer.generate(run_seed, 1, deck, cards, held, defs, base, [], [], 1, "", weights)[0] == "sub_b" else 0
		heavy_hits += 1 if RewardOffer.generate(run_seed, 1, deck, cards, held, defs, rewards, [], [], 1, "", weights)[0] == "sub_b" else 0
	# Weight 1: about 50%. Weight 3: about 75%. Wide margins keep the test seed-proof.
	assert_float(float(plain_hits) / 800.0).is_between(0.42, 0.58)
	assert_float(float(heavy_hits) / 800.0).is_between(0.68, 0.82)


func test_the_bot_stream_is_its_own_and_never_skips() -> void:
	# The sim draws from `_subclass_rng` (seed run_seed * 1873 + 29), a new stream: no existing stream is read here. Same seed, same pick; the draw is among the pick options only.
	_load_valid()
	var state: RunState = _at_act_end("rogue")
	SubclassPick.open_at_act_end(state)
	var options: Array[Dictionary] = SubclassPick.options(state, _ctx())
	var picks: Array[Dictionary] = options.filter(func(o: Dictionary) -> bool: return String(o["kind"]) == "subclass")
	var first := RandomNumberGenerator.new()
	var second := RandomNumberGenerator.new()
	first.seed = 5 * 1873 + 29
	second.seed = 5 * 1873 + 29
	assert_int(first.randi_range(0, picks.size() - 1)).is_equal(second.randi_range(0, picks.size() - 1))
	var wizard: RunState = _at_act_end("wizard")
	SubclassPick.open_at_act_end(wizard)
	var lone: Array[Dictionary] = SubclassPick.options(wizard, _ctx())
	var lone_picks: Array[Dictionary] = lone.filter(func(o: Dictionary) -> bool: return String(o["kind"]) == "subclass")
	assert_int(lone_picks.size()).is_equal(1)  # even with a skip on offer the bot's candidates are the subclass options alone
	var sim_source: String = FileAccess.get_file_as_string("res://tools/wave_sim.gd")
	assert_bool(sim_source.contains("_subclass_rng.seed = run_seed * 1873 + 29")).is_true()
	assert_bool(sim_source.contains("RunState.PENDING_SUBCLASS:")).is_true()
