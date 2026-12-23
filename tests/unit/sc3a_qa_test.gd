class_name Sc3aQaTest
extends GdUnitTestSuite
## SC3a qa: the mark on the real damage paths (a real zone, the real light and heavy attacks, a real relic hit, a real enemy hit on the player),
## subclass-pool relic gating through the real RunController (pick, next room, save and resume), and a pass-through dash that ends inside a boss.

const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"
const RUN_MAIN_PATH := "res://scenes/main/RunMain.tscn"
const VALID_DIR := "res://tests/fixtures/subclasses_valid"
const SAVE_PATH := "user://tests/sc3a_qa_run_save.json"
const POOL := "test_rogue_assassin"
const RELIC_ID := "qa_exit_interview"
const BOSS_PATHS: Array[String] = ["res://scenes/enemies/BossGuardian.tscn", "res://scenes/enemies/BossBrute.tscn", "res://scenes/enemies/BossDuelist.tscn"]
const MARK: Dictionary = {"display_name": "Marked", "effect_type": "damage_taken_up", "bonus": 0.25}


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	RunSave.reset()
	RunSave.path = SAVE_PATH
	RunSave.persist_override = true
	RunSave.delete_save()
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.acts_override = 0
	CombatEvents.reset()
	RelicDatabase.load_all()
	StatusDatabase.has_status("burn")
	StatusDatabase._table._cache["qa_marked"] = MARK.duplicate(true)


func after() -> void:
	LoadoutSession.reset()


func after_test() -> void:
	StatusDatabase._table._cache.erase("qa_marked")
	RunSave.delete_save()
	RunSave.reset()
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.acts_override = 0
	RunSession.start_subclasses = []
	SubclassDatabase.reset()
	CardDatabase.load_all()
	RelicDatabase.load_all()
	RunConfig.reset_cache()
	MapConfig.reset_cache()
	ClassPickScreen.reset()
	BodyFlag.reset()
	CombatEvents.reset()
	Juice.reset()
	GamePause.reset()
	Engine.time_scale = 1.0
	get_tree().paused = false


func _frames(count: int) -> void:
	for i in range(count):
		await get_tree().physics_frame


func _spawn_arena() -> Main:
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.camera = null
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	main.player.health.damage_immune = true
	main.player.global_position = Vector3.ZERO
	return main


func _target(main: Node, at: Vector3, marked: bool) -> RelayTarget:
	var target := RelayTarget.new("enemy", 1000.0)
	main.add_child(target)
	target.global_position = at
	if marked:
		target.status_manager.apply_status("qa_marked", StatusDatabase.get_status("qa_marked"), 30.0, main.player, "card:qa")
	return target


func _lost(target: RelayTarget) -> float:
	return 1000.0 - target.health.current_health


# --- the real damage paths ----------------------------------------------------------------------------

func test_a_real_zone_tick_is_not_raised_for_a_card_or_a_relic_origin() -> void:
	var params: Dictionary = {"shape": "circle", "radius": 3.0, "duration": 1.0, "tick_interval": 0.25, "damage": 4, "damage_type": "physical", "max_range": 8.0}
	assert_array(EffectTemplates.validate_params("zone", params)).is_empty()
	for origin: String in ["card:qa_zone", "relic:qa_zone"]:
		var main := _spawn_arena()
		var marked := _target(main, Vector3(-0.6, 0, -0.5), true)
		var plain := _target(main, Vector3(0.6, 0, -0.5), false)
		await _frames(3)
		var context := EffectContext.new(main.player, main, "player")
		context.origin = origin
		context.aim_point = Vector3(0, 0, -0.5)
		EffectTemplates.execute("zone", params, context)
		await _frames(100)
		assert_float(_lost(plain)).override_failure_message(origin + ": the zone never ticked").is_greater(7.0)
		assert_float(_lost(marked)).override_failure_message(origin + ": a zone tick was raised by the mark").is_equal_approx(_lost(plain), 0.001)
		assert_str(marked.health.last_origin).is_equal(origin)
		assert_str(String(marked.health.last_kind)).is_equal(String(Health.KIND_DOT))
		# control: the same target and origin, as a direct hit, is raised
		var before: float = marked.health.current_health
		marked.health.take_damage(10.0, "physical", Vector3.ZERO, main.player, Health.KIND_HIT, origin)
		assert_float(before - marked.health.current_health).is_equal_approx(12.5, 0.001)
		main.free()


func test_the_real_light_and_heavy_attacks_are_raised() -> void:
	for attack_id: StringName in [&"light", &"heavy"]:
		var main := _spawn_arena()
		var marked := _target(main, Vector3(-0.3, 0, -1.2), true)
		var plain := _target(main, Vector3(0.3, 0, -1.2), false)
		await _frames(3)
		main.player._on_attack_fired(attack_id)
		await _frames(30)  # a projectile needs to fly; an arc lands at once
		assert_float(_lost(plain)).override_failure_message(str(attack_id) + " missed").is_greater(0.0)
		assert_float(_lost(marked)).override_failure_message(str(attack_id)).is_equal_approx(_lost(plain) * 1.25, 0.001)
		assert_str(marked.health.last_origin).is_equal(String(attack_id))
		main.free()


func test_a_real_relic_hit_is_raised() -> void:
	var relic: Dictionary = {
		"id": "qa_boom", "name": "T", "pool": "neutral", "rarity": "tier2", "sources": ["elite"], "rule_text": "Boom.", "flavor_text": "",
		"triggers": [{"event": "dash_passed_enemy", "at": "event_position", "effects": [{"template": "aoe", "params": {"damage": 8, "damage_type": "physical", "radius": 3.0, "knockback_strength": 0.0}}]}],
	}
	assert_array(RelicSchema.validate(relic, "qa_boom")).is_empty()
	var main := _spawn_arena()
	var marked := _target(main, Vector3(-0.3, 0, -1.2), true)
	var plain := _target(main, Vector3(0.3, 0, -1.2), false)
	var manager := RelicManager.new()
	main.add_child(manager)
	manager.configure(main.player, main, RandomNumberGenerator.new(), CombatEvents, {"qa_boom": relic})
	manager.load_relics(["qa_boom"] as Array[String])
	await _frames(3)
	CombatEvents.notify_dash_passed_enemy("qa_card", plain)
	manager.flush()
	await _frames(3)
	assert_str(plain.health.last_origin).is_equal("relic:qa_boom")
	assert_float(_lost(plain)).is_greater(0.0)
	assert_float(_lost(marked)).is_equal_approx(_lost(plain) * 1.25, 0.001)


func test_an_enemy_hit_on_a_marked_player_is_not_raised() -> void:
	var main := _spawn_arena()
	var health: Health = main.player.health
	health.damage_immune = false
	await _frames(2)
	var before: float = health.current_health
	health.take_damage(5.0, "physical", Vector3.ZERO, null, Health.KIND_HIT, "enemy")
	var unmarked: float = before - health.current_health
	(main.player.get_node("StatusEffectManager") as StatusEffectManager).apply_status("qa_marked", StatusDatabase.get_status("qa_marked"), 30.0, null, "enemy")
	before = health.current_health
	health.take_damage(5.0, "physical", Vector3.ZERO, null, Health.KIND_HIT, "enemy")
	assert_float(unmarked).is_greater(0.0)
	assert_float(before - health.current_health).is_equal_approx(unmarked, 0.001)


# --- a dash that ends inside a boss -------------------------------------------------------------------

func test_a_pass_through_dash_ending_on_a_boss_never_puts_the_player_under_the_floor() -> void:
	BodyFlag.set_collide(true)
	for path: String in BOSS_PATHS:
		for boss_is_live: bool in [false, true]:
			Juice.reset()
			Engine.time_scale = 1.0
			CombatEvents.reset()
			var main := _spawn_arena()
			await _frames(5)
			var rest_y: float = main.player.global_position.y
			var boss: Node3D = (load(path) as PackedScene).instantiate()
			boss.position = Vector3(0, 0, -4.0)  # where the 4 m dash ends
			main.add_child(boss)
			boss.set("target", main.player if boss_is_live else null)
			await _frames(2)
			var context := EffectContext.new(main.player, main, "player")
			context.origin = "card:qa_ambush"
			EffectTemplates.execute("dash", {"distance": 4.0, "speed": 16.0, "pass_through": true}, context)
			var low: float = main.player.global_position.y
			var high: float = low
			var closest: float = INF
			for i in range(330):  # past the dash and the 3 s restore cap
				await get_tree().physics_frame
				low = minf(low, main.player.global_position.y)
				high = maxf(high, main.player.global_position.y)
				var gap: Vector3 = main.player.global_position - boss.global_position
				closest = minf(closest, Vector2(gap.x, gap.z).length())
			var label: String = "%s live=%s y %.3f..%.3f (rest %.3f)" % [path.get_file(), boss_is_live, low, high, rest_y]
			assert_float(low).override_failure_message(label).is_greater(rest_y - 0.1)
			assert_float(high).override_failure_message(label).is_less(rest_y + 0.5)
			# control: the bodies really overlapped, and the player is out of the body afterwards
			assert_float(closest).override_failure_message(label + " closest %.3f" % closest).is_less(Player.PLAYER_BODY_RADIUS + float(boss.get("body_radius")))
			assert_bool(Enemy.any_body_overlaps(main.player.global_position, Player.PLAYER_BODY_RADIUS - 0.1)).override_failure_message(label + " still inside the boss").is_false()
			main.free()


# --- relic gating through the real RunController ------------------------------------------------------

func _pools() -> Dictionary:
	var table: Dictionary = SubclassDatabase.shipped_pools()
	table[POOL] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Assassin", "frame_color": "#d9b48a"}
	table["test_fire_pyro"] = {"kind": "subclass", "parent": "fire", "display_name": "Test Pyro", "frame_color": "#ff6a1f"}
	table["test_wizard_arcanist"] = {"kind": "subclass", "parent": "wizard", "display_name": "Test Arcanist", "frame_color": "#8a9ad9"}
	return table


func _inject() -> void:
	var template: Dictionary = CardDatabase.get_card("rogue_quick_slash").duplicate(true)
	for suffix: String in ["a", "b", "c", "d"]:
		var card: Dictionary = template.duplicate(true)
		card["id"] = "%s_%s" % [POOL, suffix]
		card["pool"] = POOL
		card["rarity"] = "common"
		CardDatabase._cards[String(card["id"])] = card
	RelicDatabase._relics[RELIC_ID] = {"id": RELIC_ID, "name": "T", "pool": POOL, "rarity": "tier2", "sources": ["elite", "relic_room", "merchant"], "keywords": [],
			"modifiers": [{"stat": "damage_mult", "modifier_type": "additive", "value": 0.05}], "triggers": [], "rule_text": "x", "flavor_text": ""}


func _patch(controller: RunController) -> void:
	(controller._ctx["pool_defs"] as Dictionary)[POOL] = _pools()[POOL]


func _spawn_run() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	add_child(main)
	auto_free(main)
	await _process_frames(3)
	_patch(main.run_controller)
	return main


func _process_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _newest_main(not_these: Array) -> Main:
	var found: Main = null
	for child in get_children():
		if child is Main and not not_these.has(child) and not child.is_queued_for_deletion():
			found = child as Main
	return found


## The ids a live controller's context would let an elite offer.
func _eligible(controller: RunController) -> Array[String]:
	var relics: Dictionary = controller._ctx["relics"]
	var pools: Array[String] = []
	pools.assign(controller._ctx["pools"])
	var ids: Array[String] = []
	var weights: Dictionary = RelicConfig.tier_weights_for_act(2)
	for relic: Dictionary in RelicOffer.eligible("elite", weights, controller.state().relics, controller.state().relics_given_up, pools, relics["catalog"], RelicOffer.DEFAULT_RARITIES):
		ids.append(String(relic["id"]))
	return ids


func test_a_mid_run_pick_opens_the_subclass_relic_in_the_next_room_and_after_a_resume() -> void:
	assert_array(SubclassDatabase.load_all(VALID_DIR, _pools())).is_empty()
	_inject()
	RunSession.map_override = 1
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	state.max_hp = 30.0
	state.hp = 30.0
	state.jump_to_room(9)
	var main: Main = await _spawn_run()
	var controller: RunController = main.run_controller
	assert_array(_eligible(controller)).not_contains([RELIC_ID])
	# win the act-end room, take the relic, skip the cards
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
	await _process_frames(2)
	assert_str(state.pending).is_equal(RunState.PENDING_RELIC)
	assert_array(state.offer).not_contains([RELIC_ID])
	controller.pick_relic(state.offer[0])
	controller.choose("skip")
	assert_str(state.pending).is_equal(RunState.PENDING_SUBCLASS)
	controller.choose("subclass:test_assassin")
	# nothing after the pick on this screen draws a relic: the subclass cards, then the map
	assert_str(state.pending).is_equal(RunState.PENDING_REWARD)
	controller.choose("card:" + state.offer[0])
	assert_str(state.pending).is_equal(RunState.PENDING_NODE)
	var saved: String = state.to_json()
	controller.pick_node(controller.reachable_nodes()[0])
	await _process_frames(3)
	var room: Main = _newest_main([main])
	assert_object(room).is_not_null()
	assert_array(room.run_controller._ctx["pools"]).contains([POOL])
	assert_array(_eligible(room.run_controller)).contains([RELIC_ID])
	# save and resume: a fresh session from the JSON taken on the map screen
	if is_instance_valid(main):
		main.queue_free()
	room.queue_free()
	await _process_frames(3)
	RunSession.clear()
	RunSession.map_override = 1
	RunSession.current = RunState.from_dict(JSON.parse_string(saved) as Dictionary)
	var resumed: Main = await _spawn_run()
	assert_array(resumed.run_controller.state().subclasses.values()).contains(["test_assassin"])
	assert_array(resumed.run_controller._ctx["pools"]).contains([POOL])
	assert_array(_eligible(resumed.run_controller)).contains([RELIC_ID])


func test_a_relic_in_a_subclass_pool_passes_validation() -> void:
	var relic: Dictionary = {"id": "qa_pool", "name": "T", "pool": "wizard_battlemage", "rarity": "tier2", "sources": ["elite"], "rule_text": "x", "flavor_text": "",
			"modifiers": [{"stat": "damage_mult", "modifier_type": "additive", "value": 0.05}]}
	assert_array(RelicSchema.validate(relic, "qa_pool")).is_empty()
