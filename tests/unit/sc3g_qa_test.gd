class_name Sc3gQaTest
extends GdUnitTestSuite
## SC3g qa: every "+N ... damage if/while ..." card text is measured with real casts (condition off against condition on), Fan the Flames' Burn length,
## and the held subclass on the HUD and pause screen after a real save and Continue.

const MAIN_PATH := "res://scenes/main/Main.tscn"
const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const PATH := "user://tests/sc3g_qa_run_save.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	RunSave.reset()
	RunSave.path = PATH
	RunSave.persist_override = true
	RunSave.delete_save()
	RunSession.clear()
	RunSession.map_override = 1
	RunSession.acts_override = 0
	BodyFlag.set_collide(false)
	RelicDatabase.load_all()
	CombatEvents.reset()


func after() -> void:
	LoadoutSession.reset()


func after_test() -> void:
	RunSave.delete_save()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.acts_override = 0
	SubclassDatabase.reset()
	RunConfig.reset_cache()
	MapConfig.reset_cache()
	EnemyProximity.positions_override = Callable()
	BodyFlag.reset()
	CombatEvents.reset()
	Juice.reset()
	GamePause.reset()
	Engine.time_scale = 1.0
	get_tree().paused = false


func _frames(count: int = 3) -> void:
	for i in range(count):
		await get_tree().process_frame


func _spawn_main() -> Main:
	var main: Main = (load(MAIN_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.camera = null
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	main.player.health.damage_immune = true
	return main


## Casts `card_id` the way CardSlotController._cast_card does: each effect in order, its condition handed to EffectTemplates.
func _cast(main: Main, card_id: String, aim: Vector3) -> void:
	var context := EffectContext.new(main.player, main, "player")
	context.origin = "card:" + card_id
	context.cast_history = CombatEvents.history
	context.now = CombatEvents.now()
	context.aim_point = aim
	context.arena = main.player.get_arena_rect()
	for effect: Dictionary in CardDatabase.get_card(card_id)["effects"]:
		EffectTemplates.execute(String(effect["template"]), effect["params"], context, effect.get("condition", {}), effect.get("scale", {}))


## {lost, burn_left} of a fresh target 1.2 m ahead after one cast with the card's condition on or off.
func _measure(card_id: String, condition: Dictionary, on: bool, burn_left_before: float = 1.0) -> Dictionary:
	CombatEvents.reset()
	EnemyProximity.positions_override = Callable()
	var main: Main = _spawn_main()
	var forward: Vector3 = -main.player.global_transform.basis.z
	var at: Vector3 = main.player.global_position + forward * 1.2
	var target := RelayTarget.new("enemy", 1000.0)
	main.add_child(target)
	target.global_position = at
	await get_tree().physics_frame
	await get_tree().physics_frame
	match String(condition.get("type", "")):
		"target_has_status":
			if on:
				var id: String = String(condition["status_id"])
				target.status_manager.apply_status(id, StatusDatabase.get_status(id), burn_left_before)
		"cast_within":
			if on:
				CombatEvents.notify_card_cast(String(condition["slot_type"]), "neutral_deep_sigh")
		"zone_active":
			if on:
				var context := EffectContext.new(main.player, main, "player")
				context.rng = RandomNumberGenerator.new()
				context.aim_point = main.player.global_position - forward * 6.0
				context.arena = main.player.get_arena_rect()
				for effect: Dictionary in CardDatabase.get_card("fire_wall")["effects"]:
					if String(effect["template"]) == "zone":
						EffectTemplates.execute("zone", effect["params"], context)
		"hp_below":
			if on:
				main.player.health.current_health = main.player.health.get_max_health() * float(condition["fraction"]) * 0.5
		"enemies_within":
			var centre: Vector3 = main.player.global_position
			var count: int = int(condition["count"]) if on else 0
			EnemyProximity.positions_override = func() -> Array[Vector3]:
				var out: Array[Vector3] = []
				for i: int in range(count):
					out.append(centre)
				return out
	var before: float = target.health.current_health
	_cast(main, card_id, at)
	var delayed: bool = (CardDatabase.get_card(card_id)["effects"] as Array).any(func(e: Dictionary) -> bool: return float((e["params"] as Dictionary).get("delay", 0.0)) > 0.0)
	if delayed:
		await get_tree().create_timer(0.8, true, false, true).timeout  # delayed discs (Peer Review)
	var result: Dictionary = {"lost": before - target.health.current_health, "burn_left": target.status_manager.status_time_left("burn"), "burn_stacks": target.status_manager.stacks_of("burn")}
	if card_id == "fire_fan_the_flames":
		var after_hit: float = target.health.current_health
		target.status_manager._process(1.0)
		result["tick_1s"] = after_hit - target.health.current_health
	main.queue_free()
	await _frames()
	return result


func test_every_plus_bonus_is_the_damage_dealt_on_top() -> void:
	var checked: int = 0
	for card: Variant in CardDatabase.all_cards():
		var data: Dictionary = card
		var id: String = String(data["id"])
		var line: String = CardSummary.effect_line(data, 1.0, SlotSynergy.default_text())
		if not line.contains("\n+"):
			continue
		var bonus_line: String = line.get_slice("\n+", 1)
		var stated: float = bonus_line.get_slice(" ", 0).to_float()
		var condition: Dictionary = SlotSynergy.conditional_effects(data)[0]["condition"]
		var off: Dictionary = await _measure(id, condition, false)
		var on: Dictionary = await _measure(id, condition, true)
		# A status used as the condition may itself raise damage taken (Marked), which scales both hits alike.
		var scale: float = 1.0
		if String(condition.get("type", "")) == "target_has_status":
			scale += float(StatusDatabase.get_status(String(condition["status_id"])).get("bonus", 0.0))
		print("SC3g qa bonus | %s | plain %.2f | met %.2f | text +%.2f x%.2f | %s" % [id, off["lost"], on["lost"], stated, scale, line.replace("\n", " // ")])
		assert_float(float(off["lost"])).override_failure_message(id + " plain hit").is_greater(0.0)
		assert_float(float(on["lost"]) - float(off["lost"]) * scale).override_failure_message("%s: off %s on %s stated %s" % [id, off["lost"], on["lost"], stated]).is_equal_approx(stated * scale, 0.05)
		checked += 1
	assert_int(checked).is_equal(14)


func test_fan_the_flames_burn_is_five_seconds_on_a_burning_target_and_four_otherwise() -> void:
	var condition: Dictionary = {"type": "target_has_status", "status_id": "burn"}
	var off: Dictionary = await _measure("fire_fan_the_flames", condition, false)
	var on: Dictionary = await _measure("fire_fan_the_flames", condition, true, 1.0)
	print("SC3g qa fan | plain %s | burning %s" % [off, on])
	assert_float(float(off["burn_left"])).is_equal_approx(4.0, 0.05)
	assert_float(float(on["burn_left"])).is_equal_approx(5.0, 0.05)
	assert_int(int(on["burn_stacks"])).is_equal(1)
	assert_float(float(on["tick_1s"])).is_equal_approx(float(off["tick_1s"]), 0.01)
	assert_float(float(on["tick_1s"])).is_equal_approx(2.0, 0.01)


## Report figure, not an assertion on the design: what the crowd cards do when the plain hit kills one of the two enemies that met the condition.
func test_report_crowd_bonus_when_the_plain_hit_kills_one_of_two() -> void:
	for id: String in ["battlemage_mandatory_hug", "battlemage_open_door_policy"]:
		var losses: Array[float] = []
		for weak_hp: float in [1000.0, 1.0]:
			var main: Main = _spawn_main()
			var enemies: Array[Enemy] = []
			for side: float in [-0.8, 0.8]:
				var enemy: Enemy = (load("res://scenes/enemies/MeleeChaser.tscn") as PackedScene).instantiate()
				main.add_child(enemy)
				enemy.set_physics_process(false)
				enemy.global_position = main.player.global_position + Vector3(side, 0.0, -1.0)
				enemies.append(enemy)
			await get_tree().physics_frame
			await get_tree().physics_frame
			enemies[0].health.max_health = 1000.0
			enemies[0].health.current_health = weak_hp
			enemies[1].health.max_health = 1000.0
			enemies[1].health.current_health = 1000.0
			_cast(main, id, enemies[1].global_position)
			losses.append(1000.0 - enemies[1].health.current_health)
			main.queue_free()
			await _frames()
		print("SC3g qa crowd | %s | survivor lost %.2f when both live, %.2f when the other dies to the plain hit" % [id, losses[0], losses[1]])
		assert_float(losses[0]).is_greater(0.0)


func test_print_every_card_with_a_conditional_or_scaled_part() -> void:
	for card: Variant in CardDatabase.all_cards():
		var data: Dictionary = card
		var show: bool = not SlotSynergy.conditional_effects(data).is_empty() or not SlotSynergy.detonate_status_of(data).is_empty()
		for effect: Dictionary in data.get("effects", []):
			show = show or effect.has("scale")
		if show:
			print("SC3g qa text | %s | %s" % [data["id"], CardSummary.effect_line(data, 1.0, SlotSynergy.default_text()).replace("\n", " // ")])


func _spawn_run() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await _frames()
	return main


func _continue_run() -> Main:
	for child in get_children():
		if child is Main:
			child.queue_free()
	await _frames()
	RunSession.clear()
	RunSession.map_override = 1
	CombatEvents.reset()
	assert_bool(RunSave.load_save()).override_failure_message(RunSave.last_problem).is_true()
	var main: Main = await _spawn_run()
	await _frames(5)
	return main


func _assert_shown(main: Main, subclass_id: String, label: String) -> void:
	await _frames(3)
	var chip: SubclassChip = (main.find_children("SubclassChip", "", true, false)[0]) as SubclassChip
	var screen: SettingsScreen = (main.find_children("*", "SettingsScreen", true, false)[0]) as SettingsScreen
	assert_bool(screen.open()).is_true()
	await _frames(3)
	var texts: Array[String] = []
	for node: Node in screen.subclass_box.get_children():
		texts.append((node as Label).text)
	if subclass_id == "":
		assert_bool(chip.visible).override_failure_message(label).is_false()
		assert_bool(screen.subclass_box.visible).override_failure_message(label).is_false()
		assert_array(texts).is_empty()
		assert_bool(screen.line_label.visible).override_failure_message(label + " joke line").is_true()
	else:
		var data: Dictionary = SubclassDatabase.get_subclass(subclass_id)
		assert_bool(chip.is_visible_in_tree()).override_failure_message(label).is_true()
		assert_str(String(chip.entries()[0]["name"])).is_equal(String(data["display_name"]))
		assert_bool(screen.subclass_box.is_visible_in_tree()).override_failure_message(label).is_true()
		assert_array(texts).contains_exactly(["%s  (Class subclass)" % data["display_name"], String((data["passive"] as Dictionary)["rule_text"])])
		var relics: RelicRow = (main.find_children("*", "RelicRow", true, false)[0]) as RelicRow
		assert_float(relics.position.y).override_failure_message(label + " relic row under the chip").is_greater_equal(chip.position.y + chip.row_height())
	screen.close()
	await _frames(2)


func test_the_chip_and_pause_block_after_a_real_save_and_continue() -> void:
	for row: Array in [["wizard", "battlemage"], ["rogue", "assassin"], ["rogue", "thief"], ["rogue", ""], ["wizard", ""]]:
		var id: String = String(row[1])
		var state: RunState = RunSession.begin_new_run(31, String(row[0]))
		if id != "":
			assert_str(SubclassStart.grant(state, id)).is_empty()
		state.path = MapGraph.first_route(state.map).slice(0, 2)
		state.room_index = 1
		state.pending = RunState.PENDING_NONE
		state.offer = []
		var first: Main = await _spawn_run()
		await _assert_shown(first, id, "%s %s fresh" % [row[0], id])
		assert_bool(RunSave.write(state)).is_true()
		var resumed: Main = await _continue_run()
		assert_object(RunSession.current).is_not_same(state)
		await _assert_shown(resumed, id, "%s %s continued" % [row[0], id])
		resumed.queue_free()
		await _frames()
		RunSave.delete_save()
		RunSession.clear()
		RunSession.map_override = 1
		CombatEvents.reset()


## The slot reason through the real SlotSynergyView: no mark, only Noted, a marked enemy far off, a marked enemy in reach.
func test_out_of_reach_through_the_real_view() -> void:
	var main: Main = _spawn_main()
	await _frames(3)
	var forward: Vector3 = -main.player.global_transform.basis.z
	var enemy: Enemy = (load("res://scenes/enemies/MeleeChaser.tscn") as PackedScene).instantiate()
	main.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = main.player.global_position + forward * 1.2
	await get_tree().physics_frame
	await get_tree().physics_frame
	var card: Dictionary = CardDatabase.get_card("assassin_pointed_feedback")
	var read := func() -> Array:
		var view: Dictionary = SlotSynergyView.view_for(main.player)
		return [SlotSynergy.is_live(card, view), SlotSynergy.out_of_reach(card, view)]
	assert_array(read.call()).override_failure_message("no mark").is_equal([false, false])
	enemy.status_manager.apply_status("noted", StatusDatabase.get_status("noted"), 9.0)
	assert_array(read.call()).override_failure_message("noted only").is_equal([false, false])
	enemy.status_manager.apply_status("marked", StatusDatabase.get_status("marked"), 9.0)
	assert_array(read.call()).override_failure_message("marked in reach").is_equal([true, false])
	enemy.global_position = main.player.global_position + forward * 25.0
	await get_tree().physics_frame
	assert_array(read.call()).override_failure_message("marked 25 m away").is_equal([false, true])
	enemy.global_position = main.player.global_position - forward * 1.2
	await get_tree().physics_frame
	assert_array(read.call()).override_failure_message("marked behind, outside the cone").is_equal([false, true])
	enemy.health.take_damage(100000.0)
	assert_array(read.call()).override_failure_message("the marked enemy is dead").is_equal([false, false])
