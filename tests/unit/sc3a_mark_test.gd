class_name Sc3aMarkTest
extends GdUnitTestSuite
## SC3a, the mark engine (fixtures only): the damage_taken_up status, the per-enemy dash_passed_enemy event, relic gating by subclass pool,
## and the crit passive and crit buff reaching the roll. Nothing here ships: the two marks are injected into StatusDatabase for one test.

const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"
const BOSS_PATHS: Array[String] = ["res://scenes/enemies/BossGuardian.tscn", "res://scenes/enemies/BossBrute.tscn", "res://scenes/enemies/BossDuelist.tscn"]
const SUB_DIR := "res://tests/fixtures/subclasses_sc3a"
const SUB_POOL := "wizard_battlemage"
const MARKS: Dictionary = {
	"t_marked": {"display_name": "Marked", "effect_type": "damage_taken_up", "bonus": 0.25},
	"t_noted": {"display_name": "Noted", "effect_type": "damage_taken_up", "bonus": 0.15},
}
const DASH: Dictionary = {"distance": 4.0, "speed": 16.0, "pass_through": true, "hit_radius": 0.9, "status_id": "t_marked", "status_duration": 4.0}


func before_test() -> void:
	BodyFlag.set_collide(false)
	CombatEvents.reset()
	RelicDatabase.load_all()
	StatusDatabase.has_status("burn")  # loads and validates the shipped table before the fixtures go in
	for id: String in MARKS:
		StatusDatabase._table._cache[id] = (MARKS[id] as Dictionary).duplicate(true)


func after() -> void:
	LoadoutSession.reset()  # threed_qa: a suite that can end a run resets the session


func after_test() -> void:
	for id: String in MARKS:
		StatusDatabase._table._cache.erase(id)
	SubclassDatabase.reset()
	BodyFlag.reset()
	CombatEvents.reset()
	Juice.reset()
	GamePause.reset()
	Engine.time_scale = 1.0


func _spawn_main() -> Main:
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.camera = null
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	main.player.health.damage_immune = true
	return main


func _target(main: Node, hp: float = 1000.0, at: Vector3 = Vector3.ZERO) -> RelayTarget:
	var target := RelayTarget.new("enemy", hp)
	main.add_child(target)
	target.global_position = at
	return target


func _frames(count: int) -> void:
	for i in range(count):
		await get_tree().physics_frame


func _mark(target: Node, id: String, source: Node = null, duration: float = 4.0) -> void:
	(target.get_node("StatusEffectManager") as StatusEffectManager).apply_status(id, StatusDatabase.get_status(id), duration, source, "card:t")


## HP one hit removes.
func _removed(target: Node, source: Node, origin: String, kind: StringName = Health.KIND_HIT, amount: float = 10.0) -> float:
	var health := target.get_node("Health") as Health
	var before: float = health.current_health
	health.take_damage(amount, "physical", Vector3.ZERO, source, kind, origin)
	return before - health.current_health


func _effect(main: Main, template: String, params: Dictionary, origin: String = "card:t_ambush") -> void:
	var context := EffectContext.new(main.player, main, "player")
	context.origin = origin
	EffectTemplates.execute(template, params, context)


## Puts the rng on a seed whose next roll lands in [low, high).
func _next_roll(rng: RandomNumberGenerator, low: float, high: float) -> void:
	for seed_value in range(2000):
		rng.seed = seed_value
		var roll: float = rng.randf()
		if roll >= low and roll < high:
			rng.seed = seed_value
			return
	fail("no seed found")


# --- the status type --------------------------------------------------------------------------------

func test_damage_taken_up_validates_its_bonus_and_cannot_stack() -> void:
	var entry: Dictionary = {"display_name": "M", "effect_type": "damage_taken_up", "bonus": 1.0}
	assert_array(StatusDatabase.validate_entry(entry)).is_empty()
	for bad: Variant in [0.0, -0.1, 1.01, "0.2", null]:
		entry["bonus"] = bad
		assert_array(StatusDatabase.validate_entry(entry)).override_failure_message(str(bad)).is_not_empty()
	entry["bonus"] = 0.25
	entry["stacking"] = {"max_stacks": 3}
	assert_array(StatusDatabase.validate_entry(entry)).is_not_empty()
	assert_bool(StatusDatabase.STACKABLE_TYPES.has("damage_taken_up")).is_false()


func test_one_mark_raises_every_direct_player_hit_and_no_tick() -> void:
	var main := _spawn_main()
	var target := _target(main)
	_mark(target, "t_marked")
	for origin: String in ["card:x", "light", "heavy", "relic:x"]:
		assert_float(_removed(target, main.player, origin)).override_failure_message(origin).is_equal_approx(12.5, 0.001)
	assert_float(_removed(target, main.player, "card:x", Health.KIND_ECHO)).is_equal_approx(12.5, 0.001)
	for origin: String in ["status:burn", "enemy", ""]:
		assert_float(_removed(target, main.player, origin)).override_failure_message(origin).is_equal_approx(10.0, 0.001)
	assert_float(_removed(target, main.player, "card:x", Health.KIND_DOT)).is_equal_approx(10.0, 0.001)  # a zone tick
	assert_float(_removed(_target(main), main.player, "card:x")).is_equal_approx(10.0, 0.001)  # unmarked


func test_a_real_burn_tick_is_not_raised() -> void:
	var main := _spawn_main()
	var target := _target(main)
	_mark(target, "t_marked")
	var manager := target.status_manager
	manager.apply_status("burn", StatusDatabase.get_status("burn"), 4.0, main.player, "card:x")
	var before: float = target.health.current_health
	manager._process(1.05)
	assert_float(before - target.health.current_health).is_equal_approx(float(StatusDatabase.get_status("burn")["damage_per_tick"]), 0.001)


func test_both_marks_add_and_a_reapply_refreshes_without_stacking() -> void:
	var main := _spawn_main()
	var target := _target(main)
	var manager := target.status_manager
	_mark(target, "t_marked")
	_mark(target, "t_noted")
	assert_float(_removed(target, main.player, "card:x")).is_equal_approx(14.0, 0.001)  # +25% and +15% add, they do not multiply
	manager._process(3.0)
	_mark(target, "t_marked")
	assert_int(manager.stacks_of("t_marked")).is_equal(1)
	assert_float(manager.status_time_left("t_marked")).is_equal_approx(4.0, 0.001)
	assert_float(manager.damage_taken_bonus()).is_equal_approx(0.4, 0.0001)
	manager._process(1.5)  # Noted runs out, the refreshed mark stays
	assert_float(_removed(target, main.player, "card:x")).is_equal_approx(12.5, 0.001)
	manager._process(3.0)
	assert_float(_removed(target, main.player, "card:x")).is_equal_approx(10.0, 0.001)


func test_the_mark_and_a_crit_multiply_and_a_marked_hit_without_crit_draws_nothing() -> void:
	var main := _spawn_main()
	var target := _target(main)
	_mark(target, "t_marked")
	var state_before: int = main.player.crit_rng.state
	_removed(target, main.player, "card:x")
	assert_int(main.player.crit_rng.state).is_equal(state_before)
	main.player.stat_modifiers.add_modifier("crit_chance", "t", StatModifiers.ADDITIVE, 0.15)
	_next_roll(main.player.crit_rng, 0.0, 0.15)
	assert_float(_removed(target, main.player, "card:x")).is_equal_approx(10.0 * 1.25 * 1.5, 0.001)
	assert_bool(target.health.last_crit).is_true()


# --- Step 0: a status-carrying dash marks the bosses --------------------------------------------------

func test_a_pass_through_dash_marks_the_final_boss_and_both_mini_bosses() -> void:
	BodyFlag.set_collide(true)  # the shipped setting: bodies are solid unless the move passes through
	for path: String in BOSS_PATHS:
		Juice.reset()  # the last boss's hit-stop must not slow this dash
		Engine.time_scale = 1.0
		CombatEvents.reset()
		var main := _spawn_main()
		main.player.global_position = Vector3.ZERO
		var boss: Node3D = (load(path) as PackedScene).instantiate()
		boss.position = Vector3(0, 0, -2.5)  # placed before it enters the tree, so it never overlaps the player at the origin
		main.add_child(boss)
		boss.set("target", main.player)
		await _frames(2)
		var passed: Array[Node] = []
		var on_pass := func(_card: String, target: Node, _at: Vector3) -> void: passed.append(target)
		CombatEvents.dash_passed_enemy.connect(on_pass)
		var health := boss.get_node("Health") as Health
		health.damage_immune = true  # a phase roar: it takes no damage but can still be marked
		_effect(main, "dash", DASH)
		await _frames(30)
		CombatEvents.dash_passed_enemy.disconnect(on_pass)
		var manager := boss.get_node("StatusEffectManager") as StatusEffectManager
		assert_bool(manager.has_status("t_marked")).override_failure_message(path).is_true()
		assert_array(passed).override_failure_message(path).is_equal([boss])
		assert_float(main.player.global_position.z).override_failure_message(path + " stopped at the body: player %s boss %s scale %s" % [main.player.global_position, boss.global_position, Engine.time_scale]).is_less(boss.global_position.z)
		health.damage_immune = false
		var before: float = health.current_health
		health.take_damage(10.0, "physical", Vector3.ZERO, main.player, Health.KIND_HIT, "card:x")
		var marked: float = before - health.current_health
		manager.consume_status("t_marked")
		before = health.current_health
		health.take_damage(10.0, "physical", Vector3.ZERO, main.player, Health.KIND_HIT, "card:x")
		assert_float(marked).override_failure_message(path).is_equal_approx((before - health.current_health) * 1.25, 0.01)
		main.free()


func test_a_pass_through_dash_with_no_path_effect_still_reports_each_boss() -> void:
	BodyFlag.set_collide(true)
	for path: String in BOSS_PATHS:
		Juice.reset()  # the last boss's hit-stop must not slow this dash
		Engine.time_scale = 1.0
		CombatEvents.reset()
		var main := _spawn_main()
		main.player.global_position = Vector3.ZERO
		var boss: Node3D = (load(path) as PackedScene).instantiate()
		boss.position = Vector3(0, 0, -2.5)  # placed before it enters the tree, so it never overlaps the player at the origin
		main.add_child(boss)
		boss.set("target", main.player)
		await _frames(2)
		var passed: Array[Node] = []
		var on_pass := func(_card: String, target: Node, _at: Vector3) -> void: passed.append(target)
		CombatEvents.dash_passed_enemy.connect(on_pass)
		_effect(main, "dash", {"distance": 4.0, "speed": 16.0, "pass_through": true}, "card:rogue_ugh_fine_moving")
		await _frames(30)
		CombatEvents.dash_passed_enemy.disconnect(on_pass)
		assert_array(passed).override_failure_message(path).is_equal([boss])
		main.free()


# --- the per-enemy event ------------------------------------------------------------------------------

func _noted_relic() -> Dictionary:
	return {
		"id": "t_interview", "name": "T", "pool": "neutral", "rarity": "tier2", "sources": ["elite"], "rule_text": "Passed enemies are noted.", "flavor_text": "",
		"triggers": [{"event": "dash_passed_enemy", "at": "event_target", "effects": [{"template": "apply_status", "params": {"status_id": "t_noted", "duration": 4.0}}]}],
	}


func _manager(main: Main) -> RelicManager:
	var manager := RelicManager.new()
	main.add_child(manager)
	var rng := RandomNumberGenerator.new()
	manager.configure(main.player, main, rng, CombatEvents, {"t_interview": _noted_relic(), "chasing_paper": RelicDatabase.get_relic("chasing_paper")})
	manager.load_relics(["t_interview", "chasing_paper"] as Array[String])
	return manager


func test_the_per_enemy_trigger_notes_each_enemy_while_chasing_paper_fires_once() -> void:
	assert_array(RelicSchema.validate(_noted_relic(), "t_interview")).is_empty()
	var main := _spawn_main()
	main.player.global_position = Vector3.ZERO
	var enemies: Array[RelayTarget] = []
	for z: float in [-1.0, -2.0, -3.0]:
		enemies.append(_target(main, 1000.0, Vector3(0, 0, z)))
	var manager := _manager(main)
	var fired: Dictionary = {}
	manager.relic_triggered.connect(func(id: String, _i: int, _e: String) -> void: fired[id] = int(fired.get(id, 0)) + 1)
	await _frames(2)
	_effect(main, "dash", DASH)
	await _frames(30)
	assert_int(int(fired.get("t_interview", 0))).is_equal(3)
	assert_int(int(fired.get("chasing_paper", 0))).is_equal(1)
	for enemy: RelayTarget in enemies:
		assert_float(enemy.status_manager.damage_taken_bonus()).is_equal_approx(0.4, 0.0001)


func test_an_enemy_killed_or_freed_during_the_dash_is_skipped() -> void:
	var main := _spawn_main()
	main.player.global_position = Vector3.ZERO
	var dies := _target(main, 1.0, Vector3(0, 0, -1.0))
	var freed := _target(main, 1000.0, Vector3(0, 0, -2.0))
	var lives := _target(main, 1000.0, Vector3(0, 0, -3.0))
	var lingering := _target(main, 1000.0, Vector3(0.3, 0, -2.5))  # dead but still in the world (a boss's death beat)
	var passed: Array[Node] = []
	var on_pass := func(_card: String, target: Node, _at: Vector3) -> void: passed.append(target)
	CombatEvents.dash_passed_enemy.connect(on_pass)
	var died: Array[bool] = []
	dies.health.died.connect(func() -> void: died.append(true))
	await _frames(2)
	var params: Dictionary = DASH.duplicate()
	params["damage"] = 5
	params["damage_type"] = "physical"
	_effect(main, "dash", params)
	await _frames(12)  # past the second enemy, before the 0.25 s move ends
	freed.free()
	lingering.health._is_dead = true
	await _frames(20)
	CombatEvents.dash_passed_enemy.disconnect(on_pass)
	assert_array(died).has_size(1)
	assert_bool(is_instance_valid(lingering)).is_true()
	assert_array(passed).is_equal([lives])


func test_an_enemy_freed_between_the_event_and_the_trigger_is_harmless() -> void:
	var main := _spawn_main()
	var target := _target(main)
	var manager := _manager(main)
	CombatEvents.notify_dash_passed_enemy("t_ambush", target)
	target.free()
	manager.flush()
	assert_int(manager.fired_total()).is_equal(1)


func test_the_dodge_and_walk_through_everyone_mark_nothing() -> void:
	var main := _spawn_main()
	main.player.global_position = Vector3.ZERO
	var enemy := _target(main, 1000.0, Vector3(0, 0, -1.5))
	var manager := _manager(main)
	var passed: Array[Node] = []
	var on_pass := func(_card: String, target: Node, _at: Vector3) -> void: passed.append(target)
	CombatEvents.dash_passed_enemy.connect(on_pass)
	await _frames(2)
	main.player.start_forced_move(Vector3(0, 0, -1), 14.0, 0.3, true)  # what the dodge calls
	await _frames(30)
	main.player.global_position = Vector3.ZERO
	await _frames(2)
	for effect: Dictionary in CardDatabase.get_card("rogue_shadow_step")["effects"]:
		_effect(main, String(effect["template"]), effect["params"], "card:rogue_shadow_step")
	main.player.start_forced_move(Vector3(0, 0, -1), 14.0, 0.3, true)
	await _frames(30)
	CombatEvents.dash_passed_enemy.disconnect(on_pass)
	manager.flush()
	assert_array(passed).is_empty()
	assert_int(manager.fired_total()).is_equal(0)
	assert_float(enemy.status_manager.damage_taken_bonus()).is_equal(0.0)


# --- the crit passive and the crit buff ---------------------------------------------------------------

func test_a_subclass_passive_and_a_refresh_buff_reach_the_crit_roll() -> void:
	var pools: Dictionary = SubclassDatabase.shipped_pools()
	pools["rogue_t_sharpshooter"] = {"kind": "subclass", "parent": "rogue"}
	assert_array(SubclassDatabase.load_all(SUB_DIR, pools)).is_empty()
	var state := RunState.new_run(1, [] as Array[String], 3, "rogue")
	assert_str(SubclassStart.grant(state, "t_sharpshooter")).is_empty()
	var relic: Dictionary = SubclassStart.relic_of(state.subclass_passives[0])
	var main := _spawn_main()
	var manager := RelicManager.new()
	main.add_child(manager)
	manager.configure(main.player, main, RandomNumberGenerator.new(), CombatEvents, {String(relic["id"]): relic})
	manager.load_relics([String(relic["id"])] as Array[String])
	var target := _target(main)
	_next_roll(main.player.crit_rng, 0.0, 0.15)
	assert_float(_removed(target, main.player, "card:x")).is_equal_approx(20.0, 0.001)  # 200%
	_next_roll(main.player.crit_rng, 0.15, 0.30)
	assert_float(_removed(target, main.player, "card:x")).is_equal_approx(10.0, 0.001)
	var buff: Dictionary = {"stat": "crit_chance", "modifier_type": "additive", "value": 0.15, "duration": 6.0, "refresh": true}
	assert_array(EffectTemplates.validate_params("buff", buff)).is_empty()
	_effect(main, "buff", buff, "card:t_lucky")
	_effect(main, "buff", buff, "card:t_lucky")
	assert_float(StatCaps.final("crit_chance", main.player.stat_modifiers, 0.0)).is_equal_approx(0.30, 0.0001)  # refreshed, not 0.45
	_next_roll(main.player.crit_rng, 0.15, 0.30)
	assert_float(_removed(target, main.player, "card:x")).is_equal_approx(20.0, 0.001)


# --- relic gating by subclass pool --------------------------------------------------------------------

func _gate_relic(id: String, pool: String, rarity: String = "tier2", sources: Array = ["elite", "relic_room", "merchant", "event", "starter"]) -> Dictionary:
	return {"id": id, "name": id, "pool": pool, "rarity": rarity, "sources": sources, "keywords": [], "modifiers": [{"stat": "damage_mult", "modifier_type": "additive", "value": 0.05}], "triggers": [], "rule_text": "x", "flavor_text": ""}


func _gate_ctx(state: RunState) -> Dictionary:
	var catalog: Array = [
		_gate_relic("t_sub", SUB_POOL), _gate_relic("t_plain", "neutral"),
		_gate_relic("t_sub_boss", SUB_POOL, "boss", ["mini_boss"]), _gate_relic("t_plain_boss", "neutral", "boss", ["mini_boss"]),
	]
	var by_id: Dictionary = {}
	for relic: Dictionary in catalog:
		by_id[relic["id"]] = relic
	var ctx: Dictionary = RunChoices.shipped_context(SubclassStart.pools_for(state, CharacterDatabase.pools(state.character_id)))  # what RunController builds
	(ctx["relics"] as Dictionary)["enabled"] = true
	(ctx["relics"] as Dictionary)["catalog"] = catalog
	(ctx["relics"] as Dictionary)["by_id"] = by_id
	return ctx


## Every offer path for one run: path name -> offered ids.
func _offers(state: RunState) -> Dictionary:
	var result: Dictionary = {}
	for room_type: String in ["elite", "relic_room", "mini_boss"]:
		state.pending = RunState.PENDING_NONE
		RunRelics.open_for_room(state, room_type, false, _gate_ctx(state))
		result[room_type] = state.offer.duplicate()
	var ctx: Dictionary = _gate_ctx(state)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var weights: Dictionary = RelicConfig.tier_weights_for_act(1)
	result["merchant"] = Merchant._draw_relics(state, 4, 0, ctx, {"relic_stock": 3, "shop_only_slots": 0}, [] as Array[String])
	result["event"] = EventEngine._offer_from(state, ctx, weights, 3, rng)
	result["dig"] = RunChoices.dig_offer_ids(state, ctx)
	return result


func test_a_subclass_relic_is_offered_on_every_path_only_while_the_subclass_is_held() -> void:
	var without := RunState.new_run(7, [] as Array[String], 3, "wizard")
	var held := RunState.new_run(7, [] as Array[String], 3, "wizard")
	assert_str(SubclassStart.grant(held, "battlemage")).is_empty()
	var bare: Dictionary = _offers(without)
	var with_sub: Dictionary = _offers(held)
	for path: String in bare:
		var sub_id: String = "t_sub_boss" if path == "mini_boss" else "t_sub"
		var plain_id: String = "t_plain_boss" if path == "mini_boss" else "t_plain"
		assert_array(bare[path]).override_failure_message(path + " (not held): " + str(bare[path])).contains([plain_id]).not_contains([sub_id])
		assert_array(with_sub[path]).override_failure_message(path + " (held): " + str(with_sub[path])).contains([sub_id])
	# starter relics are picked before any subclass is held, so a subclass relic is never one
	assert_bool(CharacterDatabase.pools("wizard").has(SUB_POOL)).is_false()


func test_for_run_reads_the_held_subclass_pools() -> void:
	var held := RunState.new_run(7, [] as Array[String], 3, "wizard")
	SubclassStart.grant(held, "battlemage")
	var shipped: Array[String] = []
	for relic: Dictionary in RelicDatabase.all_relics():
		if String(relic["pool"]) == SUB_POOL:
			shipped.append(String(relic["id"]))
	# the shipped catalog: a relic of the held pool (none ships yet) is injected for this call only
	RelicDatabase.all_relics()  # loaded
	RelicDatabase._relics["t_sub"] = _gate_relic("t_sub", SUB_POOL)
	var rng := RandomNumberGenerator.new()
	var offered: Array[String] = RelicOffer.for_run("elite", 200, rng, 1, held)
	var bare: Array[String] = RelicOffer.for_run("elite", 200, rng, 1, RunState.new_run(7, [] as Array[String], 3, "wizard"))
	var starters: Array[String] = LoadoutCollection.starter_relics("wizard")  # t_sub lists the starter source
	RelicDatabase.load_all()
	assert_array(starters).not_contains(["t_sub"])
	assert_array(offered).contains(["t_sub"])
	assert_array(bare).not_contains(["t_sub"])
