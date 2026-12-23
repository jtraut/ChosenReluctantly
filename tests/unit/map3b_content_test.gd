class_name Map3bContentTest
extends GdUnitTestSuite
## MAP3b sitting B (BUILD_DEPTH 12.6): the shipped rare and legendary cards, the tier 1-3 relics and the boss relics meet the
## counting rule for each class's eligible set, validate, and never leak into a starting or pool-filled deck.

const CLASSES: Array[String] = ["rogue", "wizard"]


func before_test() -> void:
	RelicDatabase.load_all()


func _pools(character_id: String) -> Array[String]:
	return CharacterDatabase.pools(character_id)


func _cards(character_id: String, rarity: String) -> Array[String]:
	var found: Array[String] = []
	for entry: Variant in CardDatabase.all_cards():
		var card: Dictionary = entry
		if _pools(character_id).has(String(card.get("pool", ""))) and CardSchema.rarity_of(card) == rarity:
			found.append(String(card["id"]))
	return found


func _relics(character_id: String, rarity: String, source: String) -> Array[String]:
	var found: Array[String] = []
	for relic: Dictionary in RelicDatabase.all_relics():
		if _pools(character_id).has(String(relic["pool"])) and String(relic["rarity"]) == rarity and (relic["sources"] as Array).has(source):
			found.append(String(relic["id"]))
	return found


func test_every_relic_and_card_loads_clean() -> void:
	assert_array(RelicDatabase.problems()).is_empty()
	assert_int(CardDatabase.all_cards().size()).is_greater(60)


func test_each_class_sees_enough_top_tier_cards() -> void:
	for character_id: String in CLASSES:
		assert_int(_cards(character_id, "rare").size()).is_greater_equal(5)
		assert_int(_cards(character_id, "legendary").size()).is_greater_equal(4)


func test_class_pool_supplies_at_least_half_of_the_top_tier() -> void:
	for character_id: String in CLASSES:
		var class_pool: String = CharacterDatabase.class_pool(character_id)
		for rarity: String in ["rare", "legendary"]:
			var all: Array[String] = _cards(character_id, rarity)
			var own: int = 0
			for id: String in all:
				if String(CardDatabase.get_card(id)["pool"]) == class_pool:
					own += 1
			assert_bool(own * 2 >= all.size()).is_true()


func test_shipped_card_counts_by_rarity() -> void:
	var counts: Dictionary = {"common": 0, "rare": 0, "legendary": 0}
	for entry: Variant in CardDatabase.all_cards():
		counts[CardSchema.rarity_of(entry as Dictionary)] += 1
	assert_int(int(counts["rare"])).is_equal(16)  # SC3d: + Expense Fraud, Inventory Shrinkage; SC3b: + Overprepared, Group Critique; SC2c: + Double Take, Open Door Policy, Closing Ward (was 9)
	assert_int(int(counts["legendary"])).is_equal(11)  # SC3d: + Hostile Acquisition; SC3b: + Effective Immediately; SC2c: + Mandatory Team Hug (was 8)


func test_each_class_sees_six_boss_relics_and_about_22_standard_relics() -> void:
	for character_id: String in CLASSES:
		assert_int(_relics(character_id, "boss", "mini_boss").size()).is_greater_equal(6)
		var standard: int = 0
		for rarity: String in ["tier1", "tier2", "tier3"]:
			standard += _relics(character_id, rarity, "elite").size()
		assert_int(standard).is_between(21, 32)  # BD3b C2: five more relics for the Wizard, three for the Rogue (upper bound was 26);  # MAP4-D: + the 3 sacrifice relics each class can see
		assert_int(_relics(character_id, "tier3", "elite").size()).is_greater_equal(5)


func test_boss_relics_are_mini_boss_only_and_rule_text_fits() -> void:
	for relic: Dictionary in RelicDatabase.all_relics():
		assert_int(String(relic["rule_text"]).length()).is_less_equal(120)
		if String(relic["rarity"]) == "boss":
			assert_array(relic["sources"] as Array).is_equal(["mini_boss"])


func test_a_non_boss_relic_is_never_a_boss_relic_or_in_a_boss_offer() -> void:
	var all_pools: Array[String] = []
	for relic: Dictionary in RelicDatabase.all_relics():
		if not all_pools.has(String(relic["pool"])):
			all_pools.append(String(relic["pool"]))
		if String(relic["rarity"]) != "boss":
			assert_bool((relic["sources"] as Array).has("mini_boss")).override_failure_message("%s is not a boss relic but lists mini_boss" % relic["id"]).is_false()
	var boss_rarities: Array[String] = ["boss"]
	var drawn: Array[String] = RelicOffer.offer("mini_boss", 50, RandomNumberGenerator.new(), {}, [] as Array[String], [] as Array[String], all_pools, RelicDatabase.all_relics(), boss_rarities)
	assert_int(drawn.size()).is_greater_equal(8)
	for id: String in drawn:
		assert_str(String(RelicDatabase.get_relic(id)["rarity"])).is_equal("boss")
	var by_source: Array[Dictionary] = RelicOffer.eligible("mini_boss", {}, [] as Array[String], [] as Array[String], all_pools, RelicDatabase.all_relics())
	assert_int(by_source.size()).is_equal(0)  # default (non-boss) rarities: nothing is offered from the boss source


func test_card_trigger_relics_use_the_player() -> void:
	for relic: Dictionary in RelicDatabase.all_relics():
		for trigger: Dictionary in (relic["triggers"] as Array):
			if ["card_cast", "player_damaged"].has(String(trigger["event"])):
				# BD3b C2: a player_damaged trigger may also aim at the attacker (Thorned Boundary).
				var allowed: Array = ["player", "attacker"] if String(trigger["event"]) == "player_damaged" else ["player"]
				assert_bool(allowed.has(String(trigger.get("at", "player")))).is_true()


func test_no_rare_or_legendary_card_in_any_starting_deck() -> void:
	for character_id: String in CLASSES:
		for id: String in CharacterDatabase.starting_deck(character_id):
			assert_str(CardSchema.rarity_of(CardDatabase.get_card(id))).is_equal("common")
	var dir := DirAccess.open("res://data/debug_decks")
	for file_name: String in dir.get_files():
		if not file_name.ends_with(".json"):
			continue
		var preset: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/debug_decks/" + file_name))
		for id: Variant in ((preset as Dictionary)["starter"] as Array):
			assert_str(CardSchema.rarity_of(CardDatabase.get_card(String(id)))).is_equal("common")


func test_card_prices_sit_below_the_matching_relic_tier() -> void:
	var cards: Dictionary = (MerchantConfig.block() as Dictionary).get("card_prices", {})
	var relics: Dictionary = (RelicConfig.block() as Dictionary).get("prices", {})
	assert_bool(float(cards["common"]) < float(relics["tier1"])).is_true()
	assert_bool(float(cards["rare"]) < float(relics["tier2"])).is_true()
	assert_bool(float(cards["legendary"]) < float(relics["tier3"])).is_true()



func test_a_pool_filled_deck_of_the_shipped_data_holds_only_common_cards() -> void:
	for character_id: String in CLASSES:
		var caster := Node3D.new()
		add_child(caster)
		auto_free(caster)
		var controller := CardSlotController.new(caster, caster, "player", StatModifiers.new(), _pools(character_id))
		var ids: Array[String] = controller.owned_card_ids()
		assert_int(ids.size()).is_greater(20)
		for id: String in ids:
			assert_str(CardSchema.rarity_of(CardDatabase.get_card(id))).is_equal("common")
