class_name Sc3fCarryoverTest
extends GdUnitTestSuite
## SC3f2 qa: "Try again" after a run that holds a subclass, a relic and live buffs starts with the same player state as a fresh launch,
## and the old run's buff timers never touch the new player. (The sim's run-to-run difference is hit order in the physics query,
## not state: docs/reviews/2026-12-29-sc3f-qa.md.)

const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const BUFF_DECK: Array[String] = ["thief_hostile_acquisition", "thief_sticky_fingers"]


func before_test() -> void:
	RunSave.reset()
	RunSave.persist_override = false
	RunSession.clear()
	RunSession.selected_character = "rogue"


func after_test() -> void:
	RunSession.clear()
	RunSession.selected_character = ""
	RunSave.reset()


func after() -> void:
	LoadoutSession.reset()


func _frames(count: int = 3) -> void:
	for i in range(count):
		await get_tree().process_frame


func _newest_main() -> Main:
	var found: Main = null
	for child in get_children():
		if child is Main and not child.is_queued_for_deletion():
			found = child as Main
	return found


func _spawn() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	await _frames()
	return main


## Everything a run can leave on the player or in RunState that does not depend on the seed.
func _snapshot(main: Main) -> Dictionary:
	var state: RunState = RunSession.current
	var deck: Array[String] = state.deck.duplicate()
	deck.sort()
	var modifiers: Array[String] = []
	var by_stat: Dictionary = main.player.stat_modifiers._modifiers_by_stat
	for stat: Variant in by_stat.keys():
		for modifier: Variant in by_stat[stat]:
			modifiers.append("%s %s %.4f" % [stat, modifier.modifier_type, modifier.value])
	modifiers.sort()
	var slots: Array[String] = []
	for slot_type: String in CardSlotController.SLOT_TYPE_ORDER:
		var slot: CardSlot = main.player.card_slots.get_slot(slot_type)
		var owned: Array[String] = slot.owned_card_ids.duplicate()
		owned.sort()
		slots.append("%s %.3f %s" % [slot_type, slot.cooldown_remaining, ",".join(owned)])
	return {"deck": deck, "relics": state.relics.duplicate(), "subclasses": state.subclasses.duplicate(),
		"subclass_passives": state.subclass_passives.size(), "passives": state.passives.size(), "gold": state.gold,
		"max_hp": state.max_hp, "hp": main.player.health.current_health, "modifiers": modifiers, "slots": slots,
		"damage_immune": main.player.health.damage_immune}


func test_try_again_after_a_thief_run_with_live_buffs_matches_a_fresh_launch() -> void:
	RunSession.begin_new_run(11, "rogue")
	var fresh: Main = await _spawn()
	var baseline: Dictionary = _snapshot(fresh)
	fresh.free()
	RunSession.clear()

	var state: RunState = RunSession.begin_new_run(12, "rogue")
	assert_str(SubclassStart.grant(state, "thief")).is_empty()
	state.add_relic("noted_thanks")
	state.deck.append_array(BUFF_DECK)
	state.gold = 500
	var used: Main = await _spawn()
	used.player.card_slots.set_deck(BUFF_DECK.duplicate())
	for card_id: String in BUFF_DECK:
		var slot_type: String = String(CardDatabase.get_card(card_id)["slot_type"])
		used.player.card_slots.get_slot(slot_type).cooldown_remaining = 0.0  # both cards are Utility
		assert_bool(used.player.card_slots.reveal_first(card_id)).is_true()
		assert_bool(used.player.card_slots.try_use(slot_type)).is_true()
	var dirty: Dictionary = _snapshot(used)
	assert_array(dirty["modifiers"] as Array).override_failure_message("sanity: the first run holds passive and buff modifiers").is_not_equal(baseline["modifiers"])
	assert_dict(dirty["subclasses"] as Dictionary).is_not_empty()

	used.restart_arena()  # the Game Over screen's "Try again" and the win screen's "New run"
	await _frames(6)
	var again: Main = _newest_main()
	assert_object(again).is_not_null()
	assert_bool(again == used).is_false()
	assert_dict(_snapshot(again)).is_equal(baseline)
	# The first run's buff timers are still pending on the tree. They must not move the new player.
	await get_tree().create_timer(6.0).timeout
	assert_dict(_snapshot(again)).is_equal(baseline)
	again.free()
