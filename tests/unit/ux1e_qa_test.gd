class_name Ux1eQaTest
extends GdUnitTestSuite
## UX1e qa: the room-9 merchant wording is in data, the legend no longer says "gold", and a removal the rules forbid greys its price (mode "blocked").
## MapNodeButton's merchant no-dim and outline are drawn in _draw (no pure hook, needs a renderer): checked by the captures in
## docs/playtests/img/ux1e/, not by a headless test.


func before_test() -> void:
	RunConfig.reset_cache()


func test_map_text_says_the_merchant_is_always_in_room_9() -> void:
	var map_texts: Dictionary = RunConfig.ui()["map"]
	assert_str(String(map_texts["spend_line"])).contains("room 9")
	assert_str(String((map_texts["hover"] as Dictionary)["merchant"])).contains("room 9")


func test_legend_uses_bright_ring_not_gold() -> void:
	var legend: String = String((RunConfig.ui()["map"] as Dictionary)["legend_states"])
	assert_str(legend).contains("Bright ring")
	assert_str(legend.to_lower()).not_contains("gold")


func test_a_removal_the_rules_forbid_greys_its_price_but_a_short_purse_does_not() -> void:
	var texts: Dictionary = RunConfig.ui()["merchant"]
	for code: String in ["none_removable", "removal_blocked"]:
		var opt: Dictionary = {"kind": "buy_removal", "price": 50, "sold": false, "enabled": false, "reason_code": code}
		assert_str(String(RunOptionCard.shop_price_state(opt, 500, texts)["mode"])).override_failure_message(code).is_equal("blocked")
	var short: Dictionary = {"kind": "buy_removal", "price": 50, "sold": false, "enabled": false, "reason_code": "too_expensive"}
	assert_str(String(RunOptionCard.shop_price_state(short, 10, texts)["mode"])).is_equal("short")
	var ok: Dictionary = {"kind": "buy_removal", "price": 50, "sold": false, "enabled": true, "reason_code": ""}
	assert_str(String(RunOptionCard.shop_price_state(ok, 500, texts)["mode"])).is_equal("price")
	var sold: Dictionary = {"kind": "buy_removal", "price": 50, "sold": true, "enabled": false, "reason_code": "none_removable"}
	assert_str(String(RunOptionCard.shop_price_state(sold, 500, texts)["mode"])).is_equal("sold")
