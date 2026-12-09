class_name Ux3QaTest
extends GdUnitTestSuite
## UX3 qa: relic offers at the cap (reward and event) carry the cap note and keep their Cancel path; below the cap they do not claim the limit;
## the new slot-cooldown labels keep every HQ short label within 20 characters across every shipped tree and keep the key order of the input bindings.

const FREE: Array[String] = ["heavy_sigh", "lingering_embers", "pyre_insurance", "second_wind_unwillingly", "smoldering_grudge", "spite_knuckles"]


func before_test() -> void:
	RunSession.map_override = 0
	RunSession.clear()
	RelicDatabase.load_all()


func after_test() -> void:
	RunSession.map_override = -1
	RunSession.clear()
	RunConfig.reset_cache()


func _ctx(cap: int) -> Dictionary:
	var ctx: Dictionary = RunChoices.shipped_context(CharacterDatabase.pools("rogue"))
	(ctx["relics"] as Dictionary)["enabled"] = true
	(ctx["relics"] as Dictionary)["max_owned"] = cap
	var relics: Dictionary = ctx["relics"]
	relics["catalog"] = (relics["catalog"] as Array).filter(func(r: Variant) -> bool: return FREE.has(String((r as Dictionary)["id"])))
	var by_id: Dictionary = {}
	for relic: Variant in (relics["catalog"] as Array):
		by_id[String((relic as Dictionary)["id"])] = relic
	relics["by_id"] = by_id
	return ctx


func _offer_state(rarity: String) -> RunState:
	var state := RunState.new_run(5, CharacterDatabase.starting_deck("rogue"), 3)
	state.room_index = 3
	state.add_relic(FREE[0])
	state.add_relic(FREE[1])
	state.add_relic(FREE[2])
	state.pending = RunState.PENDING_RELIC
	state.offer = [FREE[3], FREE[4], FREE[5]]
	state.offer_rarity = rarity
	return state


func test_reward_and_event_relic_offers_show_the_cap_note_only_at_the_cap_and_keep_cancel() -> void:
	for rarity: String in ["", RunState.OFFER_EVENT, RunState.OFFER_EVENT_NOSKIP]:
		# below the cap (cap 4, three held): no option claims the limit
		var below: RunState = _offer_state(rarity)
		var ctx_below: Dictionary = _ctx(4)
		for option: Dictionary in RunRelics.options(below, ctx_below):
			if String(option["kind"]) == "relic":
				assert_bool(bool(option["needs_swap"])).override_failure_message("rarity '%s' below the cap" % rarity).is_false()
		# at the cap (three held, cap 3): every takeable relic offer carries the note
		var state: RunState = _offer_state(rarity)
		var ctx: Dictionary = _ctx(3)
		var relic_options: int = 0
		for option: Dictionary in RunRelics.options(state, ctx):
			if String(option["kind"]) == "relic":
				relic_options += 1
				assert_bool(bool(option["needs_swap"])).override_failure_message("rarity '%s' at the cap" % rarity).is_true()
		assert_int(relic_options).is_equal(3)
		# the note renders on the tile
		var shown: Dictionary = RunRelics.options(state, ctx)[0]
		var card := RunOptionCard.new()
		add_child(card)
		card.setup(shown, RunOptionCard.Look.RELIC, 268.0, UiConfig.run_ui(), 1.0, {"relic_texts": RunConfig.ui()["relic"], "texts": RunConfig.ui()["option"]})
		assert_object(card.cap_note_label).is_not_null()
		card.queue_free()
		# taking one opens the give-up step; Cancel returns to the offer with nothing held changed
		var held_before: Array = state.relics.duplicate()
		var opened: Dictionary = RunRelics.apply(state, "relic:" + FREE[3], ctx)
		assert_str(String(opened["kind"])).is_equal("relic_swap_open")
		assert_str(state.pending).is_equal(RunState.PENDING_RELIC_SWAP)
		var has_cancel: bool = false
		for option: Dictionary in RunRelics.options(state, ctx):
			if String(option["id"]) == RunRelics.OPTION_CANCEL:
				has_cancel = true
		assert_bool(has_cancel).is_true()
		var cancelled: Dictionary = RunRelics.apply(state, RunRelics.OPTION_CANCEL, ctx)
		assert_str(String(cancelled["kind"])).is_equal("relic_cancel")
		assert_str(state.pending).is_equal(RunState.PENDING_RELIC)
		assert_array(state.relics).is_equal(held_before)
		assert_array(state.offer).is_equal([FREE[3], FREE[4], FREE[5]])


func test_every_hq_short_label_in_every_tree_stays_within_twenty_characters() -> void:
	var texts: Dictionary = RunConfig.ui().get("hq", {})
	var checked: int = 0
	for tree_id: String in TreeDatabase.ids():
		var data: Dictionary = PassiveTree.nodes_by_id(TreeDatabase.get_tree(tree_id))
		for id: Variant in data:
			if String((data[id] as Dictionary)["kind"]) == "small":
				var label: String = HqView.short_label(data[id], texts)
				checked += 1
				assert_bool(label.length() <= 20).override_failure_message("%s/%s: '%s' is %d chars" % [tree_id, id, label, label.length()]).is_true()
	assert_int(checked).is_greater(10)


func test_the_slot_keys_in_the_labels_match_the_input_bindings() -> void:
	var slot_keys: Dictionary = {"attack_single": "Q", "attack_aoe": "E", "utility": "F", "movement": "Ctrl", "recovery": "R"}
	var texts: Dictionary = RunConfig.ui().get("hq", {})
	var bindings: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/input_bindings.json"))
	var slots: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/slot_types.json"))
	for slot: String in slot_keys:
		var action: String = String((slots as Dictionary)[slot]["input_action"])
		assert_str(String((bindings as Dictionary)[action][0]["keycode"])).is_equal(String(slot_keys[slot]))
		assert_str(HqView.stat_name("slot_cooldown." + slot, texts, false)).contains("(" + String(slot_keys[slot]) + ")")
		assert_str(HqView.stat_name("slot_cooldown." + slot, texts, true)).contains("(" + String(slot_keys[slot]) + ")")
		# the stat name, with a typical largest value, fits the 20-character short label
		assert_bool((HqView.value_text(-0.125, "multiplicative") + " " + HqView.stat_name("slot_cooldown." + slot, texts, true)).length() <= 22).is_true()


## Guards the conditional in ux3_run_screens' two-row test: if the test viewport ever grows past 720 high that test would pass vacuously.
func test_the_test_viewport_is_small_enough_that_the_two_row_check_is_not_vacuous() -> void:
	assert_float(get_viewport().get_visible_rect().size.y).is_less_equal(720.0)


## The display half of the merchant fix: a below-cap sacrifice-cost relic tile shows its cost line and no limit note, through the real shop tile (Look.SHOP).
func test_a_below_cap_sacrifice_relic_tile_shows_its_cost_and_no_limit_note() -> void:
	var cfg: Dictionary = UiConfig.run_ui()
	var texts: Dictionary = RunConfig.ui().get("option", {})
	var base: Dictionary = {"id": "buy_relic:x", "kind": "buy_relic", "relic_id": "x", "label": "X - 120", "detail": "Rule.", "enabled": true, "sacrifice_cost": 2, "pool": "neutral", "tier_name": "Tier 1", "price": 120, "base_price": 120}
	var extra: Dictionary = {"index": -1, "texts": texts, "relic_texts": RunConfig.ui().get("relic", {}), "shop_texts": RunConfig.ui().get("merchant", {}), "gold": 400, "shop_name": "X", "shop_only": false, "event_texts": {}}
	var below := RunOptionCard.new()
	add_child(below)
	var opt_below: Dictionary = base.duplicate()
	opt_below["needs_swap"] = false
	below.setup(opt_below, RunOptionCard.Look.SHOP, 540.0, cfg, 1.0, extra)
	assert_object(below.cap_note_label).is_null()
	assert_object(below.sacrifice_label if below.sacrifice_label != null else below.cost_label).is_not_null()  # the cost is stated
	var capped := RunOptionCard.new()
	add_child(capped)
	var opt_cap: Dictionary = base.duplicate()
	opt_cap["needs_swap"] = true
	capped.setup(opt_cap, RunOptionCard.Look.SHOP, 540.0, cfg, 1.0, extra)
	assert_object(capped.cap_note_label).is_not_null()  # positive control: the same tile at the cap does show the note
	below.queue_free()
	capped.queue_free()
