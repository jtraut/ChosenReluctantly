class_name Sc2d3Test
extends GdUnitTestSuite
## SC2d3: the pick-time offer fills to offer_size, short-reach text, and --deck with a subclass pool.


func _offer_at_act(act: int, seed_value: int) -> Array[String]:
	var deck: Array[String] = []
	var state: RunState = RunState.new_run(seed_value, deck, 3, "wizard")
	state.act = act
	return SubclassPick.card_offer(state, "battlemage", RunChoices.shipped_context([]))


func test_battlemage_pick_offer_is_full_after_act_1_and_act_2() -> void:
	for act: int in [1, 2]:
		for s: int in range(1, 16):
			var offer: Array[String] = _offer_at_act(act, s)
			assert_int(offer.size()).override_failure_message("act %d seed %d" % [act, s]).is_equal(RunConfig.offer_size())
			var seen: Dictionary = {}
			for id: String in offer:
				assert_bool(seen.has(id)).is_false()
				seen[id] = true
				assert_str(CardDatabase.get_card(id).get("pool", "")).is_equal("wizard_battlemage")


func test_fill_up_off_keeps_the_old_short_offer() -> void:
	var cards: Array = [
		{"id": "a", "pool": "p", "rarity": "common"}, {"id": "b", "pool": "p", "rarity": "rare"}, {"id": "c", "pool": "p", "rarity": "legendary"}, {"id": "d", "pool": "p", "rarity": "common"}]
	var rewards: Dictionary = {"offer_size": 3, "unowned_weight": 1.0, "owned_weight": 1.0}
	var short: Array[String] = RewardOffer.generate(1, 1, [], cards, ["p"], {}, rewards)
	assert_int(short.size()).is_equal(2)  # no rarity table: everything rolls common, never rises
	assert_int(RewardOffer.generate(1, 1, [], cards, ["p"], {}, rewards, [], [], 1, "", {}, true).size()).is_equal(3)
	var two: Array = [cards[0], cards[1], cards[2]]
	rewards["offer_size"] = 3
	var filled: Array[String] = RewardOffer.generate(1, 1, [], two, ["p"], {}, rewards, [], [], 1, "", {}, true)
	assert_array(filled).has_size(3)
	assert_array(RewardOffer.generate(1, 1, [], two, ["p"], {}, rewards)).has_size(1)  # without fill: common only, one card
	assert_str(filled[0]).is_equal("a")  # lowest tier first, rare then legendary last


func test_short_reach_text() -> void:
	assert_str(CardSummary.effect_line(CardDatabase.get_card("battlemage_point_blank_review"))).contains("up to 2.5 m")
	assert_str(CardSummary.effect_line(CardDatabase.get_card("battlemage_personal_space_violated"))).contains("up to 2.5 m")
	for id: String in ["wizard_overqualified_bolt", "wizard_arcane_nova", "fire_fireball", "wizard_citation_needed", "rogue_bleed_slash"]:
		assert_str(CardSummary.effect_line(CardDatabase.get_card(id))).not_contains(", up to")


func test_deck_with_subclass_cards_needs_subclass_flag() -> void:
	var directory: Dictionary = DebugDecks.read_dir()
	assert_bool((directory["presets"] as Dictionary).has("wizard-battlemage")).override_failure_message(str(directory["problems"])).is_true()
	var refused: Dictionary = DebugDecks.resolve_launch(PackedStringArray(["--deck=wizard-battlemage"]), directory)
	assert_int(int(refused["exit"])).is_equal(DebugDecks.EXIT_REFUSED)
	var ok: Dictionary = DebugDecks.resolve_launch(PackedStringArray(["--deck=wizard-battlemage", "--subclass=battlemage"]), directory)
	assert_int(int(ok["exit"])).is_equal(DebugDecks.EXIT_CONTINUE)
	assert_str(String(ok["character"])).is_equal("wizard")
