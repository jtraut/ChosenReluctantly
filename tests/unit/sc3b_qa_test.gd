class_name Sc3bQaTest
extends GdUnitTestSuite
## SC3b qa: the shipped Assassin through a real RunMain run (pick, skip, card offer, next room, resume, dropped row), crits on real card
## casts and never on the real light and heavy attacks, marks on a real crowd with a real boss, the relic on the production offer paths,
## and the bosses' phase floors against one huge hit.

const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const MAIN_PATH := "res://scenes/main/Main.tscn"
const PATH := "user://tests/sc3b_qa_run_save.json"
const POOL := "rogue_assassin"
const RELIC := "noted_thanks"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	RunSave.reset()
	RunSave.path = PATH
	RunSave.persist_override = true
	RunSave.delete_save()
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.acts_override = 0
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
	RunSession.start_subclasses = []
	SubclassDatabase.reset()
	CardDatabase.load_all()
	RunConfig.reset_cache()
	MapConfig.reset_cache()
	ClassPickScreen.reset()
	BodyFlag.reset()
	CombatEvents.reset()
	Juice.reset()
	GamePause.reset()
	Engine.time_scale = 1.0
	get_tree().paused = false


func _frames(count: int = 3) -> void:
	for i in range(count):
		await get_tree().process_frame


func _physics(count: int) -> void:
	for i in range(count):
		await get_tree().physics_frame


func _spawn_run() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await _frames()
	return main


func _reload_run() -> Main:
	RunSession.clear()
	RunSession.map_override = 1
	assert_bool(RunSave.load_save()).is_true()
	var main: Main = await _spawn_run()
	await _frames(5)
	return main


func _start_at_act_end(act: int) -> RunState:
	RunSession.map_override = 1
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.max_hp = 30.0
	state.hp = 30.0
	state.jump_to_room(9 + 10 * (act - 1))
	return state


func _win_room(main: Main) -> void:
	var table: Dictionary = WaveConfig.get_config().duplicate(true)
	table["stages"] = [{"delay": 0.0, "spawns": [{"enemy": "melee_chaser", "count": 1}]}]
	table["first_wave_delay"] = 0.0
	table["finite"] = true
	table["loop_from_stage"] = 0
	main.enemy_spawner.configure_room(table, 1)
	main.enemy_spawner._process(1.0)
	for child in main.get_children():
		if child is Enemy:
			(child as Enemy).health.take_damage(100000.0)
	await _frames(2)


func _to_pick(main: Main) -> void:
	await _win_room(main)
	var controller: RunController = main.run_controller
	assert_str(controller.state().pending).is_equal(RunState.PENDING_RELIC)
	controller.pick_relic(controller.state().offer[0])
	assert_str(controller.state().pending).is_equal(RunState.PENDING_REWARD)
	controller.choose("skip")


func _newest_main(not_id: int) -> Main:
	var found: Main = null
	for child in get_children():
		if child is Main and child.get_instance_id() != not_id and not child.is_queued_for_deletion():
			found = child as Main
	return found


func _assert_passive(main: Main, label: String) -> void:
	var mods: StatModifiers = main.player.stat_modifiers
	assert_float(StatCaps.final("crit_chance", mods, 0.0)).override_failure_message(label + " chance").is_equal_approx(0.15, 0.0001)
	assert_float(StatCaps.final("crit_mult", mods, float(StatCaps.entry("crit_mult")["base"]))).override_failure_message(label + " mult").is_equal_approx(2.0, 0.0001)
	assert_bool(mods.has_modifier("crit_chance.light") or mods.has_modifier("crit_chance.heavy")).is_false()
	assert_array(main.run_controller._ctx["pools"]).contains([POOL])


func test_the_act_one_pick_offers_the_assassin_beside_the_thief_then_its_cards_then_the_passive_in_the_next_room_and_after_a_resume() -> void:
	var state: RunState = _start_at_act_end(1)
	var main: Main = await _spawn_run()
	var controller: RunController = main.run_controller
	await _to_pick(main)
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_array(state.offer).is_equal(["assassin", "thief"])  # SC3d: two options, so no skip
	assert_bool(SubclassPick.skip_allowed(state)).is_false()
	var rejects: int = state.rejects_remaining
	assert_bool(bool(controller.choose("subclass:assassin")["ok"])).is_true()
	assert_str(state.offer_rarity).is_equal(RunState.OFFER_SUBCLASS)
	assert_int(state.offer.size()).is_equal(3)
	for card_id: String in state.offer:
		assert_str(String(CardDatabase.get_card(card_id)["pool"])).is_equal(POOL)
	var taken: String = state.offer[0]
	controller.choose("card:" + taken)
	assert_int(state.rejects_remaining).is_equal(rejects)
	assert_int(state.act).is_equal(2)
	assert_str(state.pending).is_equal(RunState.PENDING_NODE)
	var main_id: int = main.get_instance_id()
	controller.pick_node(controller.reachable_nodes()[0])
	await _frames()
	var room: Main = _newest_main(main_id)
	assert_object(room).is_not_null()
	_assert_passive(room, "next room")
	room.enemy_spawner.process_mode = Node.PROCESS_MODE_DISABLED
	await _measure_crits(room, "run room")
	if is_instance_valid(main):
		main.queue_free()
	room.queue_free()
	await _frames()
	var resumed: Main = await _reload_run()  # from the save file
	assert_dict(resumed.run_controller.state().subclasses).is_equal({"class": "assassin"})
	assert_bool(resumed.run_controller.state().deck.has(taken)).is_true()
	_assert_passive(resumed, "resumed")


## SC3d: with two Rogue subclasses the lone-option skip is gone (the Wizard keeps it, sc3d_thief_test), so this pins the refusal across a resume instead of the old skip and re-offer.
func test_a_resume_on_the_rogue_pick_reopens_both_options_and_refuses_a_skip() -> void:
	var state: RunState = _start_at_act_end(1)
	var main: Main = await _spawn_run()
	await _to_pick(main)
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	main.queue_free()
	await _frames()
	var resumed: Main = await _reload_run()
	var loaded: RunState = RunSession.current
	assert_str(loaded.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_array(loaded.offer).is_equal(["assassin", "thief"])
	assert_bool(bool(resumed.run_controller.choose(SubclassPick.SKIP_ID)["ok"])).is_false()
	assert_str(loaded.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_int(loaded.act).is_equal(1)
	assert_dict(loaded.subclasses).is_empty()


## The shipped-data counterpart of the two sc1b_qa dropped-row tests that now load an empty subclass directory.
func test_a_dropped_relic_row_at_the_act_one_boss_resumes_to_the_assassin_pick() -> void:
	var state: RunState = _start_at_act_end(1)
	var main: Main = await _spawn_run()
	await _win_room(main)
	assert_str(state.pending).is_equal(RunState.PENDING_RELIC)
	state.offer = []
	assert_bool(RunSave.write(state)).is_true()
	main.queue_free()
	await _frames()
	await _reload_run()
	assert_int(RunSession.current.act).is_equal(1)
	assert_str(RunSession.current.pending).is_equal(RunState.PENDING_SUBCLASS)
	assert_array(RunSession.current.offer).is_equal(["assassin", "thief"])  # SC3d


func _arena() -> Main:
	BodyFlag.set_collide(false)
	var main: Main = (load(MAIN_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.camera = null
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	main.player.health.damage_immune = true
	return main


func _relay(main: Main, at: Vector3, hp: float) -> RelayTarget:
	var target := RelayTarget.new("enemy", hp)
	main.add_child(target)
	target.global_position = at
	return target


func _grant_passive(main: Main) -> void:
	var passive: Dictionary = SubclassDatabase.get_subclass("assassin")["passive"]
	for mod: Dictionary in passive["modifiers"]:
		main.player.stat_modifiers.add_modifier(String(mod["stat"]), "qa_passive", String(mod["modifier_type"]), float(mod["value"]))


## Real casts through the card slot controller and the real auto attacks, on the player's own crit stream. Lucky Guess is recast all through the
## attack phase, so every light and heavy hit is collected with the card chance at 0.30.
func _measure_crits(main: Main, label: String) -> void:
	main.player.crit_rng.seed = 20261223
	main.player.health.damage_immune = true
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	main.player.camera = null
	main.player.global_position = Vector3.ZERO
	main.player.global_rotation = Vector3.ZERO  # face -Z: the run room leaves the player turned towards its own aim
	var target := _relay(main, Vector3(0, 0, -1.2), 1000000000.0)
	var seen: Dictionary = {}  # origin -> [hits, crits]
	target.health.damaged.connect(func(_a: float, _t: String, _k: Vector3) -> void:
		var row: Array = seen.get(target.health.last_origin, [0, 0])
		seen[target.health.last_origin] = [int(row[0]) + 1, int(row[1]) + int(target.health.last_crit)])
	await _physics(3)
	var card: Dictionary = CardDatabase.get_card("assassin_overprepared")
	for i in range(600):
		main.player.card_slots._cast_card(card)
		target.health.current_health = target.health.max_health
	var cards: Array = seen.get("card:assassin_overprepared", [0, 0])
	assert_int(int(cards[0])).is_equal(600)
	var rate: float = float(cards[1]) / 600.0
	print("SC3b qa | %s | card crit rate %d/600 = %.3f" % [label, cards[1], rate])
	assert_float(rate).is_between(0.10, 0.20)
	var guess: Dictionary = CardDatabase.get_card("assassin_lucky_guess")
	Engine.time_scale = 8.0
	main.player.attacks.set_auto(&"light", true)
	main.player.attacks.set_auto(&"heavy", true)
	var waited: int = 0
	while waited < 4000 and (int((seen.get("light", [0, 0]) as Array)[0]) < 60 or int((seen.get("heavy", [0, 0]) as Array)[0]) < 20):
		if waited % 30 == 0:
			main.player.card_slots._cast_card(guess)  # refreshes; 30 frames at 8x is 4 s of its 6 s
		target.health.current_health = target.health.max_health
		target.global_position = Vector3(0, 0, -1.2)
		main.player.global_position = Vector3.ZERO
		await get_tree().physics_frame
		assert_float(StatCaps.final("crit_chance", main.player.stat_modifiers, 0.0)).is_equal_approx(0.30, 0.0001)
		waited += 1
	Engine.time_scale = 1.0
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	var light: Array = seen.get("light", [0, 0])
	var heavy: Array = seen.get("heavy", [0, 0])
	print("SC3b qa | %s | light %s heavy %s [hits, crits] in %d frames" % [label, light, heavy, waited])
	assert_int(int(light[0])).is_greater_equal(60)
	assert_int(int(heavy[0])).is_greater_equal(20)
	assert_int(int(light[1])).is_equal(0)
	assert_int(int(heavy[1])).is_equal(0)
	target.queue_free()


func _enemy(main: Main, scene: String, at: Vector3) -> Enemy:
	var enemy: Enemy = (load("res://scenes/enemies/%s.tscn" % scene) as PackedScene).instantiate()
	enemy.position = at
	main.add_child(enemy)
	enemy.set_physics_process(false)  # stands still; status ticks and hurtboxes stay live
	enemy.health.max_health = 3000.0
	enemy.health.current_health = 3000.0
	enemy.health.hp_floor = 0.0
	return enemy


func test_one_dash_marks_and_notes_every_enemy_in_a_real_crowd_and_both_parts_of_group_critique_land_on_each() -> void:
	var main: Main = _arena()
	main.player.global_position = Vector3.ZERO
	var crowd: Array[Enemy] = [
		_enemy(main, "MeleeChaser", Vector3(0.4, 0, -0.9)),
		_enemy(main, "MeleeChaser", Vector3(-0.4, 0, -1.7)),
		_enemy(main, "MeleeChaser", Vector3(0.3, 0, -2.6)),
		_enemy(main, "BossBrute", Vector3(0, 0, -3.3)),
	]
	var outsider: Enemy = _enemy(main, "MeleeChaser", Vector3(4.0, 0, -2.0))
	var manager := RelicManager.new()
	main.add_child(manager)
	manager.configure(main.player, main, RandomNumberGenerator.new(), CombatEvents, {RELIC: RelicDatabase.get_relic(RELIC)})
	manager.load_relics([RELIC] as Array[String])
	await _physics(3)
	main.player.card_slots._cast_card(CardDatabase.get_card("assassin_right_behind_you"))
	await _physics(30)
	manager.flush()
	for i in range(crowd.size()):
		var label: String = "enemy %d" % i
		assert_bool(crowd[i].status_manager.has_status("marked")).override_failure_message(label + " marked").is_true()
		assert_bool(crowd[i].status_manager.has_status("noted")).override_failure_message(label + " noted").is_true()
		assert_float(crowd[i].health.current_health).override_failure_message(label).is_equal(3000.0)
	assert_bool(outsider.status_manager.has_status("marked") or outsider.status_manager.has_status("noted")).is_false()
	# stand in the middle of the crowd and hit it: 14 + 6, both x1.4, on every marked enemy (before its own armor)
	main.player.global_position = Vector3(0, 0, -2.0)
	var raw: Array = []
	for enemy: Enemy in crowd:
		var hits: Array[float] = []
		raw.append(hits)
		enemy.health.damaged.connect(func(_a: float, _t: String, _k: Vector3) -> void: hits.append(enemy.health.last_raw_amount))
	await _physics(2)
	main.player.card_slots._cast_card(CardDatabase.get_card("assassin_group_critique"))
	await _physics(2)
	for i in range(crowd.size()):
		var hits: Array[float] = raw[i]
		assert_int(hits.size()).override_failure_message("enemy %d %s" % [i, str(hits)]).is_equal(2)
		assert_float(hits[0]).is_equal_approx(14.0 * 1.4, 0.001)
		assert_float(hits[1]).is_equal_approx(6.0 * 1.4, 0.001)


## The relic through the real elite, relic room and merchant draws, over many seeds.
func test_noted_thanks_reaches_the_real_offer_paths_only_for_a_rogue_holding_the_assassin() -> void:
	for row: Array in [["rogue", true], ["rogue", false], ["wizard", false]]:
		var seen: Dictionary = {"elite": 0, "relic_room": 0, "merchant": 0}
		for seed_value in range(300):
			var state := RunState.new_run(seed_value, [] as Array[String], 3, String(row[0]))
			state.act = 2
			if bool(row[1]):
				assert_str(SubclassStart.grant(state, "assassin")).is_empty()
			var owned: Array = RunConfig.character_pools(String(row[0]))
			var ctx: Dictionary = RunChoices.shipped_context(SubclassStart.pools_for(state, owned))
			for room: String in ["elite", "relic_room"]:
				var copy: RunState = RunState.from_dict(state.to_dict())
				RunRelics.open_for_room(copy, room, false, ctx)
				if copy.offer.has(RELIC):
					seen[room] = int(seen[room]) + 1
			if (Merchant.draw_stock(state, 7, 0, ctx, [] as Array[String], [] as Array[String])["relics"] as Array).has(RELIC):
				seen["merchant"] = int(seen["merchant"]) + 1
		print("SC3b qa | %s holding=%s | offers with the relic out of 300: %s" % [row[0], row[1], seen])
		for path: String in seen:
			if bool(row[1]):
				assert_int(int(seen[path])).override_failure_message(path).is_greater(0)
			else:
				assert_int(int(seen[path])).override_failure_message("%s %s" % [row[0], path]).is_equal(0)


## One hit of any size stops at the next phase's floor (the report's "34-50% of a boss's HP").
func test_one_huge_card_hit_stops_at_a_bosss_phase_floor() -> void:
	var main: Main = _arena()
	for scene: String in ["BossGuardian", "BossBrute", "BossDuelist"]:
		var boss: Enemy = (load("res://scenes/enemies/%s.tscn" % scene) as PackedScene).instantiate()
		boss.position = Vector3(0, 0, -5.0)
		main.add_child(boss)
		boss.set_physics_process(false)
		await _physics(2)
		var floor_hp: float = boss.health.hp_floor
		var max_hp: float = boss.health.max_health
		assert_float(floor_hp).override_failure_message(scene).is_greater(0.0)
		boss.health.take_damage(1000000.0, "physical", Vector3.ZERO, main.player, Health.KIND_HIT, "card:assassin_effective_immediately")
		print("SC3b qa | %s | max %.0f | one hit removed %.1f (%.0f%%)" % [scene, max_hp, max_hp - boss.health.current_health, 100.0 * (max_hp - boss.health.current_health) / max_hp])
		assert_float(boss.health.current_health).override_failure_message(scene).is_equal_approx(floor_hp, 0.001)
		boss.queue_free()
		await _physics(2)
