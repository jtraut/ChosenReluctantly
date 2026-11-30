class_name Meta1UxTest
extends GdUnitTestSuite
## META1 ux: the share lines on the act transition, the game-over screen and the victory rows (ShareText), hidden when the launch can't earn, and the
## rule that a resumed run never shows "+10 shares" again on Continue. Paths are under user://tests/, never the real profile.

const PROFILE := "user://tests/meta1_ux_profile.json"
const LINES: Array[Dictionary] = [{"boss_key": "mini_boss_act1", "amount": 10}, {"boss_key": "mini_boss_act2", "amount": 20}]


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	_wipe()
	LoadoutSession.reset()
	RunConfig.reset_cache()


func after_test() -> void:
	_wipe()
	LoadoutSession.reset()
	RunConfig.reset_cache()
	Juice.reset()


func _wipe() -> void:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(PROFILE + suffix):
			DirAccess.remove_absolute(PROFILE + suffix)


func _earning() -> void:
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE


func _summary(act: int, last_boss: int, wallet: int) -> Dictionary:
	return {"act": act, "acts_total": 3, "title": "Act %d" % act, "line": "HP 30 of 30, $0, relics: 0", "shares_last_boss": last_boss, "shares_run_total": last_boss, "shares_wallet": wallet}


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


# ---- the labels are data ----

func test_every_boss_key_in_meta_data_has_a_label() -> void:
	for key: String in ["mini_boss_act1", "mini_boss_act2", "final_boss"]:
		assert_str(ShareText.boss_label(key)).override_failure_message("no label for " + key).is_not_equal(key)


func test_an_unknown_boss_key_shows_the_key_not_nothing() -> void:
	assert_str(ShareText.boss_label("mini_boss_act9")).is_equal("mini_boss_act9")


# ---- act transition lines ----

func test_the_act_lines_show_the_amount_who_paid_and_the_wallet() -> void:
	var lines: Array[String] = ShareText.act_lines(_summary(2, 10, 30), true, true)
	assert_int(lines.size()).is_equal(3)
	assert_str(lines[0]).is_equal("+10 shares")
	assert_str(lines[1]).contains(ShareText.boss_label("mini_boss_act1"))
	assert_str(lines[2]).is_equal("Wallet: 30 shares")
	assert_str(ShareText.act_lines(_summary(3, 20, 50), true, true)[1]).contains(ShareText.boss_label("mini_boss_act2"))


func test_the_act_lines_are_empty_when_gated_nothing_paid_or_not_fresh() -> void:
	assert_array(ShareText.act_lines(_summary(2, 10, 10), true, false)).is_empty()
	assert_array(ShareText.act_lines(_summary(2, 0, 10), true, true)).is_empty()
	assert_array(ShareText.act_lines(_summary(2, 10, 10), false, true)).is_empty()


func test_the_act_screen_shows_shares_after_the_kill_but_not_on_a_resume() -> void:
	_earning()
	var host := Node.new()
	add_child(host)
	auto_free(host)
	var controller := RunController.new()
	controller.name = "RunController"
	host.add_child(controller)
	var screen := ActScreen.new()
	screen.name = "ActScreen"
	host.add_child(screen)
	await _frames(1)
	assert_bool(controller.shares_enabled()).is_true()
	# The transition right after the kill: act_started carries the summary.
	controller.act_started.emit(2, _summary(2, 10, 10))
	assert_bool(screen.is_open()).is_true()
	assert_str(screen.share_label.text).is_equal("+10 shares")
	assert_bool(screen.share_label.visible).is_true()
	assert_str(screen.wallet_label.text).is_equal("Wallet: 10 shares")
	screen.disarm()
	assert_bool(screen.dismiss()).is_true()
	# A resume at the act-2 map: the same summary (the paid marker persists) opened any other way shows no share line.
	screen.show_act(_summary(2, 10, 10))
	assert_bool(screen.is_open()).is_true()
	assert_str(screen.share_label.text).is_empty()
	assert_bool(screen.share_label.visible).is_false()
	assert_bool(screen.wallet_label.visible).is_false()


func test_the_act_screen_hides_shares_in_a_gated_launch() -> void:
	var host := Node.new()
	add_child(host)
	auto_free(host)
	var controller := RunController.new()
	controller.name = "RunController"
	host.add_child(controller)
	var screen := ActScreen.new()
	screen.name = "ActScreen"
	host.add_child(screen)
	await _frames(1)
	assert_bool(controller.shares_enabled()).is_false()
	controller.act_started.emit(2, _summary(2, 10, 10))
	assert_bool(screen.share_label.visible).is_false()
	assert_bool(screen.wallet_label.visible).is_false()


# ---- end screen rows ----

func test_end_rows_list_one_row_per_paying_boss_then_total_and_wallet() -> void:
	var rows: Array[Dictionary] = ShareText.end_rows(LINES, 30, 80, true)
	assert_int(rows.size()).is_equal(4)
	assert_str(String(rows[0]["label"])).contains(ShareText.boss_label("mini_boss_act1"))
	assert_str(String(rows[0]["value"])).is_equal("+10")
	assert_str(String(rows[1]["value"])).is_equal("+20")
	assert_str(String(rows[2]["value"])).is_equal("30")
	assert_str(String(rows[3]["value"])).is_equal("80")


func test_end_rows_with_nothing_paid_say_so_in_words_and_still_show_the_wallet() -> void:
	var rows: Array[Dictionary] = ShareText.end_rows([], 0, 12, true)
	assert_int(rows.size()).is_equal(2)
	assert_str(String(rows[0]["label"])).is_not_empty()
	assert_str(String(rows[0]["value"])).is_empty()
	assert_str(String(rows[1]["value"])).is_equal("12")


func test_end_rows_are_empty_when_gated() -> void:
	assert_array(ShareText.end_rows(LINES, 30, 80, false)).is_empty()
	assert_array(ShareText.end_rows([], 0, 0, false)).is_empty()
	assert_array(ShareText.controller_rows(null)).is_empty()


func test_rows_as_text_joins_label_and_value_and_keeps_a_value_less_row_whole() -> void:
	var rows: Array[Dictionary] = [{"label": "Wallet", "value": "5"}, {"label": "Nothing", "value": ""}]
	assert_array(ShareText.rows_as_text(rows)).contains_exactly(["Wallet: 5", "Nothing"])


func test_a_gated_run_controller_gives_no_end_rows() -> void:
	var controller := RunController.new()
	auto_free(controller)
	assert_bool(controller.shares_enabled()).is_false()
	assert_array(ShareText.controller_rows(controller)).is_empty()


# ---- the "what shares are for" hint ----

func test_the_hint_comes_from_data_and_is_hidden_when_gated() -> void:
	var text: String = String(RunConfig.ui()["shares"]["hint"])
	assert_str(text).is_not_empty()
	assert_str(ShareText.hint(true)).is_equal(text)
	assert_str(ShareText.hint(false)).is_empty()


func test_the_hint_is_the_last_end_row_even_at_a_wallet_of_zero() -> void:
	_earning()
	var controller := RunController.new()
	auto_free(controller)
	assert_int(controller.shares_wallet()).is_equal(0)
	var rows: Array[Dictionary] = ShareText.controller_rows(controller)
	assert_str(String(rows[rows.size() - 1]["label"])).is_equal(ShareText.hint(true))
	assert_str(String(rows[rows.size() - 1]["value"])).is_empty()


func test_the_gated_end_rows_carry_no_hint() -> void:
	var controller := RunController.new()
	auto_free(controller)
	assert_array(ShareText.controller_rows(controller)).is_empty()


func test_the_act_screen_shows_the_hint_with_the_share_lines_only() -> void:
	_earning()
	var host := Node.new()
	add_child(host)
	auto_free(host)
	var controller := RunController.new()
	controller.name = "RunController"
	host.add_child(controller)
	var screen := ActScreen.new()
	screen.name = "ActScreen"
	host.add_child(screen)
	await _frames(1)
	controller.act_started.emit(2, _summary(2, 10, 10))
	assert_str(screen.share_hint_label.text).is_equal(ShareText.hint(true))
	assert_bool(screen.share_hint_label.visible).is_true()
	screen.disarm()
	screen.dismiss()
	screen.show_act(_summary(2, 10, 10))
	assert_bool(screen.share_hint_label.visible).is_false()
