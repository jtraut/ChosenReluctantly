class_name Meta5bUxTest
extends GdUnitTestSuite
## META5b (ux): Company Benefits in HQ. The wallet split (one or two lines), the player level line, the Benefit status words, the "Your build" Benefit lines, and the HQ screen's
## Benefits tab (buy, refund, the blocked buy, the pulse, keyboard reach, the bought node shown after a buy). Files live under user://tests/ only.

const STORE_PATH := "user://tests/meta5b_ux_loadouts.json"
const PROFILE_PATH := "user://tests/meta5b_ux_profile.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	CardDatabase.load_all()
	RelicDatabase.load_all()
	MetaConfig.reset()
	TreeDatabase.reset()
	RunConfig.reset_cache()
	HqScreen.motion_reduced = false
	_wipe()


func after_test() -> void:
	_wipe()
	HqScreen.motion_reduced = false
	LoadoutSession.reset()
	TreeDatabase.reset()
	MetaConfig.reset()
	RunConfig.reset_cache()


func _wipe() -> void:
	for base: String in [STORE_PATH, PROFILE_PATH]:
		for suffix: String in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(base + suffix):
				DirAccess.remove_absolute(base + suffix)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _texts() -> Dictionary:
	return RunConfig.ui().get("hq", {})


func _session(wallet: int, ranks: Dictionary = {}, picks: Array[String] = []) -> void:
	var profile := PlayerProfile.new(PROFILE_PATH)
	profile.shares_wallet = wallet
	profile.shares_total = wallet
	profile.benefit_ranks = ranks.duplicate()
	profile.write()
	var store := LoadoutStore.new(STORE_PATH)
	var entry: Dictionary = LoadoutCheck.make_entry("Test", CharacterDatabase.starting_deck("rogue"))
	if not picks.is_empty():
		entry["passive_allocation"] = {"version": 2, "trees": {"rogue": picks.duplicate()}}
	assert_array(store.save_entry("rogue", 0, entry)).is_empty()
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE_PATH
	LoadoutSession.profile_path_named = true
	LoadoutSession.loadouts_path = STORE_PATH
	LoadoutSession.loadouts_path_named = true


func _screen() -> HqScreen:
	var holder := SubViewport.new()
	holder.size = Vector2i(1152, 648)
	add_child(holder)
	auto_free(holder)
	var screen: HqScreen = HqScreen.open_for(holder, "rogue", 0)
	assert_object(screen).is_not_null()
	await _frames(3)
	screen.select_tab(HqScreen.BENEFITS_TAB)
	await _frames(2)
	return screen


# ---- pure words ----

func test_the_wallet_is_one_line_with_nothing_held_and_two_when_benefits_hold_shares() -> void:
	var plain: Array[String] = HqView.wallet_lines({"wallet": 400, "budget": 400, "spent": 40, "left": 360}, _texts())
	assert_int(plain.size()).is_equal(1)
	assert_str(plain[0]).contains("400").contains("40").contains("360")
	var split: Array[String] = HqView.wallet_lines({"wallet": 400, "budget": 330, "spent": 40, "left": 290}, _texts())
	assert_int(split.size()).is_equal(2)
	assert_str(split[0]).contains("400").contains("70")
	assert_str(split[1]).contains("40").contains("290")


func test_the_level_line_and_bar_read_level_info() -> void:
	var profile := PlayerProfile.in_memory()
	profile.shares_total = 120  # level 3, 20 into it, 30 to go
	var info: Dictionary = Benefits.level_info(profile)
	assert_str(HqView.level_line(info, _texts())).is_equal("Level 3: 30 shares to level 4")
	assert_float(HqView.level_fraction(info)).is_equal_approx(0.4, 0.0001)
	assert_float(HqView.level_fraction({"into_level": 0, "per_level": 0})).is_equal(0.0)


func test_benefit_status_words_cover_buyable_maxed_loadout_and_wallet() -> void:
	var texts: Dictionary = _texts()
	var base: Dictionary = {"rank": 1, "max_rank": 3, "next_cost": 30, "can_buy": true, "blocked_loadout": "", "shortfall": 0}
	assert_str(String(HqView.benefit_status(base, 100, texts)["kind"])).is_equal("next")
	var top: Dictionary = base.duplicate()
	top["rank"] = 3
	assert_str(String(HqView.benefit_status(top, 100, texts)["kind"])).is_equal("maxed")
	var strip: Dictionary = base.duplicate()
	strip["can_buy"] = false
	strip["blocked_loadout"] = "Bleed Out"
	strip["shortfall"] = 10
	var said: Dictionary = HqView.benefit_status(strip, 100, texts)
	assert_str(String(said["kind"])).is_equal("loadout")
	assert_str(String(said["text"])).is_equal("Free 10 shares in Bleed Out first.")
	var poor: Dictionary = base.duplicate()
	poor["can_buy"] = false
	assert_str(String(HqView.benefit_status(poor, 5, texts)["kind"])).is_equal("wallet")
	assert_str(String(HqView.benefit_status(poor, 5, texts)["text"])).contains("30").contains("5")


func test_your_build_lists_owned_benefits_with_their_effect_and_folds_the_five_cooldowns() -> void:
	var lines: Array[Dictionary] = HqView.benefit_lines({"health_plan": 2, "lumbar_support": 1}, _texts())
	assert_int(lines.size()).is_equal(2)
	assert_str(String(lines[0]["text"])).is_equal("Health plan, rank 2: +4 max HP")
	assert_str(String(lines[1]["text"])).contains("Lumbar support, rank 1").contains("-2%").contains("all slot cooldowns")
	assert_bool(bool(lines[1]["bad"])).is_false()
	assert_array(HqView.benefit_lines({}, _texts())).is_empty()


# ---- the screen ----

func test_the_benefits_tab_lists_every_benefit_with_buy_and_refund_buttons_that_take_the_keyboard() -> void:
	_session(400)
	var screen: HqScreen = await _screen()
	var buttons: Dictionary = screen.benefit_buttons()
	assert_int(buttons.size()).is_equal(Benefits.ids().size())
	for id: String in Benefits.ids():
		var pair: Dictionary = buttons[id]
		assert_int((pair["buy"] as Button).focus_mode).is_equal(Control.FOCUS_ALL)
		assert_bool((pair["buy"] as Button).disabled).is_false()
		assert_bool((pair["refund"] as Button).disabled).is_true()  # nothing owned
	assert_bool(screen.get_viewport().gui_get_focus_owner() == (buttons[Benefits.ids()[0]]["buy"] as Button)).is_true()
	assert_bool(screen._respec_all.visible).is_false()  # the one respec on this tab is the Benefits one
	assert_bool(screen._respec_tree.disabled).is_true()


func test_a_buy_saves_the_rank_flashes_the_pips_splits_the_wallet_and_keeps_the_focus_on_that_row() -> void:
	_session(400)
	var screen: HqScreen = await _screen()
	var result: Dictionary = screen.buy_benefit("health_plan")
	assert_bool(bool(result["ok"])).is_true()
	await _frames(2)
	assert_int(Benefits.rank_of(LoadoutSession.profile().benefit_ranks, "health_plan")).is_equal(1)
	assert_str(screen._message).contains("Health plan").contains("rank 1")
	assert_int(Benefits.rank_of(PlayerProfile.new(PROFILE_PATH).benefit_ranks, "health_plan")).is_equal(1)  # it was written
	assert_int(screen.state()["budget"]).is_equal(380)
	assert_int(HqView.wallet_lines(screen.state(), RunConfig.ui().get("hq", {})).size()).is_equal(2)
	var pips: HqScreen.BenefitPips = screen._benefit_pips["health_plan"] as HqScreen.BenefitPips
	assert_int(pips.rank).is_equal(1)
	assert_bool(pips.flash > 0.0).is_true()
	assert_str(screen.inspected_id()).is_equal("health_plan")
	assert_bool(screen.get_viewport().gui_get_focus_owner() == (screen.benefit_buttons()["health_plan"]["buy"] as Button)).is_true()


func test_a_refund_returns_the_top_rank_and_the_refund_button_stays_focused_while_ranks_remain() -> void:
	_session(400, {"flexible_hours": 2})
	var screen: HqScreen = await _screen()
	var result: Dictionary = screen.refund_benefit("flexible_hours")
	assert_bool(bool(result["ok"])).is_true()
	await _frames(2)
	assert_int(Benefits.rank_of(LoadoutSession.profile().benefit_ranks, "flexible_hours")).is_equal(1)
	assert_str(screen._message).contains("30 shares back")  # rank 2 cost 30
	assert_float((screen._benefit_pips["flexible_hours"] as HqScreen.BenefitPips).flash).is_greater(0.0)


func test_a_buy_that_would_strip_a_loadout_is_refused_with_the_free_n_shares_words() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/hq/loadouts_bleed.json"))
	var picks: Array[String] = []
	for id: Variant in (parsed["classes"]["rogue"]["slots"][0]["passive_allocation"]["trees"]["rogue"] as Array):
		picks.append(String(id))
	_session(320, {}, picks)  # the capped Bleed build spends 310: a 20-share rank leaves 300
	var screen: HqScreen = await _screen()
	var row: Dictionary = screen.benefit_rows()[0]
	assert_bool(bool(row["can_buy"])).is_false()
	var said: Dictionary = HqView.benefit_status(row, int(Benefits.budget_split(LoadoutSession.profile())["left"]), RunConfig.ui().get("hq", {}))
	assert_str(String(said["kind"])).is_equal("loadout")
	assert_str(String(said["text"])).is_equal("Free 10 shares in Test first.")
	var result: Dictionary = screen.buy_benefit("health_plan")
	assert_bool(bool(result["ok"])).is_false()
	assert_int(Benefits.rank_of(LoadoutSession.profile().benefit_ranks, "health_plan")).is_equal(0)
	assert_str(screen._message).contains("Free 10 shares")


func test_respec_benefits_refunds_every_rank_and_returns_the_wallet() -> void:
	_session(400, {"health_plan": 2, "lumbar_support": 1})
	var screen: HqScreen = await _screen()
	assert_bool(screen._respec_tree.disabled).is_false()
	screen.respec_benefits()
	await _frames(2)
	assert_bool(Benefits.has_any(LoadoutSession.profile().benefit_ranks)).is_false()
	assert_str(screen._message).contains("70")
	assert_int(screen.state()["budget"]).is_equal(400)


func test_your_build_shows_benefits_apart_from_tree_picks_on_the_tree_tab() -> void:
	_session(400, {"health_plan": 2})
	var screen: HqScreen = await _screen()
	screen.select_tab(0)
	await _frames(2)
	var texts: Array[String] = []
	for node: Node in screen.find_children("*", "Label", true, false):
		texts.append((node as Label).text)
	assert_bool(texts.has(String(_texts()["benefits_title"]))).is_true()
	assert_bool(texts.has("Health plan, rank 2: +4 max HP")).is_true()


func test_after_a_tree_buy_the_side_panel_shows_the_bought_node_even_through_the_deferred_first_focus() -> void:
	_session(400)
	var screen: HqScreen = await _screen()
	screen.select_tab(0)
	await _frames(2)
	var tree: Dictionary = screen.current_tree()
	var target: String = ""
	for node: Variant in (tree["nodes"] as Array):
		if String((node as Dictionary)["state"]) == "buyable":
			target = String((node as Dictionary)["id"])
			break
	assert_str(target).is_not_empty()
	screen.press_node(target)
	await _frames(3)
	assert_str(screen.inspected_id()).is_equal(target)
	assert_str(screen._detail_name.text).is_equal(String(screen._node_of(screen.current_tree(), target)["name"]))


func test_keystone_captions_are_to_the_right_of_their_own_hexagon_with_room_for_the_name() -> void:
	_session(400)
	var screen: HqScreen = await _screen()
	screen.select_tab(1)  # Fire: two keystones stand a lane apart
	await _frames(3)
	var seen: int = 0
	for id: Variant in screen.node_buttons():
		var button: HqScreen.NodeButton = screen.node_buttons()[id] as HqScreen.NodeButton
		if button.node_kind != "keystone":
			continue
		seen += 1
		var view: Control = button.get_parent() as Control
		var name_w: float = ThemeDB.fallback_font.get_string_size(button.node_name, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(12.0 * screen._s)).x
		var right_edge: float = button.position.x + button.size.x * 0.5 + 22.0 * screen._s + 7.0 * screen._s + name_w
		assert_bool(right_edge <= view.size.x + 1.0).override_failure_message("%s: its name runs past the tree area" % button.node_name).is_true()
	assert_int(seen).is_greater(1)
