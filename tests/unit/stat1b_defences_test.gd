class_name Stat1bDefencesTest
extends GdUnitTestSuite
## STAT1b: the player's armour cap (75%), resistances from stats, the energy shield, the damage order, the evade feel nit, StatSheet rows.

const MAIN_PATH := "res://scenes/main/Main.tscn"
const BOSS_PATH := "res://scenes/enemies/BossGuardian.tscn"

var _damaged: Array[float] = []
var _health_changed: int = 0
var _es_changed: int = 0


func before_test() -> void:
	StatCaps.reset()
	_damaged = []
	_health_changed = 0
	_es_changed = 0
	Juice.hit_stop_enabled = false


func after_test() -> void:
	Juice.hit_stop_enabled = true
	Juice.reset()
	GamePause.reset()
	Engine.time_scale = 1.0
	BossConfig.reset_cache()


func _body(player: bool, hp: float = 1000.0) -> Health:
	var holder: Node3D = auto_free(Node3D.new())
	add_child(holder)
	var health := Health.new()
	health.max_health = hp
	holder.add_child(health)
	health.current_health = hp
	health.is_player_body = player
	health.stat_modifiers = StatModifiers.new() if player else null
	health.damaged.connect(func(amount: float, _t: String, _k: Vector3) -> void: _damaged.append(amount))
	health.health_changed.connect(func(_c: float, _m: float) -> void: _health_changed += 1)
	health.energy_shield_changed.connect(func(_c: float, _m: float) -> void: _es_changed += 1)
	return health


func _add(health: Health, stat: String, value: float, type: String = StatModifiers.ADDITIVE) -> void:
	health.stat_modifiers.add_modifier(stat, "t_" + stat, type, value)


## A seed whose first `count` draws are all below `limit`, so a 95% evade chance is certain to fire for those draws.
func _seed_below(limit: float, count: int) -> int:
	for candidate in range(1, 500):
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var ok: bool = true
		for i in range(count):
			ok = ok and rng.randf() < limit
		if ok:
			return candidate
	return 1


# ---- armour cap (acceptance 3) ----

func test_player_armour_caps_at_75_percent_and_enemies_at_50() -> void:
	var player: Health = _body(true)
	_add(player, "armor", 150.0)
	assert_float(player.get_armor_reduction()).is_equal_approx(0.75, 0.0001)
	_add(player, "armor", 500.0)
	assert_float(player.get_armor_reduction()).is_equal_approx(0.75, 0.0001)
	player.take_damage(100.0, "physical")
	assert_float(_damaged[0]).is_equal_approx(25.0, 0.001)
	var enemy: Health = _body(false)
	enemy.base_armor = 150.0
	assert_float(enemy.get_armor_reduction()).is_equal_approx(0.5, 0.0001)
	enemy.take_damage(100.0, "physical")
	assert_float(_damaged[1]).is_equal_approx(50.0, 0.001)


func test_both_caps_are_data_and_the_player_cap_defaults_to_the_enemy_one() -> void:
	assert_float(ArmorConfig.reduction_cap()).is_equal(0.5)
	assert_float(ArmorConfig.player_reduction_cap()).is_equal(0.75)
	assert_array(ArmorConfig.validate({"k": 50.0, "armor_reduction_cap": 0.5, "non_elemental_types": ["physical"]})).is_empty()
	assert_array(ArmorConfig.validate({"k": 50.0, "armor_reduction_cap": 0.5, "player_armor_reduction_cap": 0.75, "non_elemental_types": ["physical"]})).is_empty()
	assert_array(ArmorConfig.validate({"k": 50.0, "armor_reduction_cap": 0.5, "player_armor_reduction_cap": 1.5, "non_elemental_types": ["physical"]})).is_not_empty()


# ---- resistances (acceptance 2) ----

func test_a_fire_hit_at_40_percent_resistance_takes_60_percent_and_physical_ignores_it() -> void:
	var player: Health = _body(true)
	_add(player, "resist.fire", 0.4)
	player.take_damage(100.0, "fire")
	assert_float(_damaged[0]).is_equal_approx(60.0, 0.001)
	assert_str(String(player.last_channel)).is_equal("resistance")
	player.take_damage(100.0, "physical")
	assert_float(_damaged[1]).is_equal_approx(100.0, 0.001)  # no armour, and resistance never touches physical
	player.take_damage(100.0, "cold")
	assert_float(_damaged[2]).is_equal_approx(100.0, 0.001)  # the matching resistance only


func test_a_resistance_stack_past_the_cap_reads_75_percent() -> void:
	var player: Health = _body(true)
	_add(player, "resist.lightning", 0.5)
	player.stat_modifiers.add_modifier("resist.lightning", "second", StatModifiers.ADDITIVE, 0.9)
	assert_float(player.get_resistance("lightning")).is_equal_approx(0.75, 0.0001)
	player.take_damage(100.0, "lightning")
	assert_float(_damaged[0]).is_equal_approx(25.0, 0.001)


func test_armour_does_not_reduce_an_elemental_hit_and_enemies_keep_their_table() -> void:
	var player: Health = _body(true)
	_add(player, "armor", 100.0)
	player.take_damage(100.0, "poison")
	assert_float(_damaged[0]).is_equal_approx(100.0, 0.001)
	var enemy: Health = _body(false)
	enemy.resistances = {"fire": 0.3}
	enemy.take_damage(100.0, "fire")
	assert_float(_damaged[1]).is_equal_approx(70.0, 0.001)
	enemy.resistances = {"fire": 0.9}  # past the enemy's own 50% cap
	enemy.take_damage(100.0, "fire")
	assert_float(_damaged[2]).is_equal_approx(50.0, 0.001)


# ---- the energy shield (acceptance 4) ----

func test_the_shield_pool_absorbs_restarts_its_delay_and_refills() -> void:
	var shield := EnergyShield.new()
	assert_float(shield.current(100.0)).is_equal(100.0)  # starts full
	assert_float(shield.absorb(30.0, 100.0, 2.0)).is_equal(30.0)
	assert_float(shield.current(100.0)).is_equal(70.0)
	assert_bool(shield.tick(1.9, 100.0, 0.25)).is_false()  # still waiting
	assert_float(shield.current(100.0)).is_equal(70.0)
	assert_bool(shield.tick(0.2, 100.0, 0.25)).is_true()  # the delay ends 0.1 s into this step; the rest refills
	assert_float(shield.current(100.0)).is_equal_approx(72.5, 0.0001)
	assert_bool(shield.tick(1.0, 100.0, 0.25)).is_true()
	assert_float(shield.current(100.0)).is_equal_approx(97.5, 0.0001)  # 25% of the maximum per second
	shield.absorb(1.0, 100.0, 2.0)  # a hit restarts the wait
	assert_float(shield.delay_left()).is_equal(2.0)
	assert_float(shield.absorb(500.0, 100.0, 2.0)).is_equal_approx(96.5, 0.0001)  # takes only what it has
	assert_float(shield.absorb(5.0, 100.0, 2.0)).is_equal(0.0)  # empty: takes nothing, but the delay restarts
	assert_float(shield.delay_left()).is_equal(2.0)


func test_at_zero_shield_there_is_no_timer_no_state_and_no_signal() -> void:
	var shield := EnergyShield.new()
	assert_float(shield.absorb(10.0, 0.0, 2.0)).is_equal(0.0)
	assert_bool(shield.tick(1.0, 0.0, 0.25)).is_false()
	assert_float(shield.delay_left()).is_equal(0.0)
	var player: Health = _body(true)
	_add(player, "armor", 10.0)
	player.take_damage(10.0, "physical")
	player.tick_energy_shield(5.0)
	assert_int(_es_changed).is_equal(0)
	assert_float(player.energy_shield_max()).is_equal(0.0)
	assert_float(_damaged[0]).is_equal_approx(10.0 * (1.0 - CombatMath.armor_reduction(10.0, ArmorConfig.k(), 0.75)), 0.001)


func test_shield_takes_damage_before_hp_and_a_fully_absorbed_hit_still_fires_damaged() -> void:
	var player: Health = _body(true)
	_add(player, "energy_shield", 50.0)
	assert_float(player.energy_shield_current()).is_equal(50.0)
	player.take_damage(30.0, "physical", Vector3(1, 0, 0))
	assert_float(player.current_health).is_equal(1000.0)
	assert_int(_damaged.size()).is_equal(1)  # damaged fired: knockback, flash and the relay still happen
	assert_int(_health_changed).is_equal(0)  # no HP moved
	assert_float(player.last_es_absorbed).is_equal(30.0)
	player.take_damage(40.0, "physical")  # 20 left in the shield, 20 to HP
	assert_float(player.current_health).is_equal(980.0)
	assert_float(player.energy_shield_current()).is_equal(0.0)
	assert_int(_health_changed).is_equal(1)


func test_a_dot_tick_restarts_the_delay_and_healing_never_restores_shield() -> void:
	var player: Health = _body(true)
	_add(player, "energy_shield", 100.0)
	player.take_damage(50.0, "physical")
	player.tick_energy_shield(2.5)  # delay over, 0.5 s of refill: +12.5
	assert_float(player.energy_shield_current()).is_equal_approx(62.5, 0.001)
	player.take_damage(2.0, "fire", Vector3.ZERO, null, Health.KIND_DOT, "status:burn")  # a tick restarts the wait
	player.tick_energy_shield(1.0)
	assert_float(player.energy_shield_current()).is_equal_approx(60.5, 0.001)  # no refill yet
	player.heal(500.0)
	assert_float(player.energy_shield_current()).is_equal_approx(60.5, 0.001)
	player.tick_energy_shield(1.5)  # 1.0 s left of the wait is gone, 0.5 s of refill
	assert_float(player.energy_shield_current()).is_equal_approx(73.0, 0.001)
	player.refill_energy_shield()
	assert_float(player.energy_shield_current()).is_equal(100.0)


func test_delay_floors_at_0_8_seconds_and_regen_is_a_stat() -> void:
	var player: Health = _body(true)
	_add(player, "energy_shield", 100.0)
	_add(player, "energy_shield_delay", -5.0)
	_add(player, "energy_shield_regen", 0.25)  # 50% per second
	player.take_damage(100.0, "physical")
	player.tick_energy_shield(0.8)
	assert_float(player.energy_shield_current()).is_equal(0.0)
	player.tick_energy_shield(1.0)
	assert_float(player.energy_shield_current()).is_equal_approx(50.0, 0.001)


# ---- the damage order (acceptance 5) ----

func test_all_five_layers_apply_in_order_on_one_hit() -> void:
	var player: Health = _body(true)
	player.evade_rng = RandomNumberGenerator.new()
	player.evade_rng.seed = _seed_below(1.0, 1)
	var rng_probe := RandomNumberGenerator.new()
	rng_probe.seed = player.evade_rng.seed
	var chance: float = 0.5
	while rng_probe.randf() < chance:  # pick a seed whose first draw misses the 50% evade
		player.evade_rng.seed += 1
		rng_probe.seed = player.evade_rng.seed
	_add(player, "evade_chance", chance)  # 1 evade (the roll is drawn and misses)
	_add(player, "armor", 50.0)  # 2 armour: 50 / (50 + 50) = 50% of a physical hit
	_add(player, "damage_taken_mult", -0.2, StatModifiers.MULTIPLICATIVE)  # 3 x0.8
	_add(player, "energy_shield", 25.0)  # 4 shield
	player.take_damage(100.0, "physical")  # 100 -> 50 -> 40 -> 15 to HP after 25 shield
	assert_float(_damaged[0]).is_equal_approx(40.0, 0.001)
	assert_float(player.last_es_absorbed).is_equal_approx(25.0, 0.001)
	assert_float(player.current_health).is_equal_approx(985.0, 0.001)  # 5 HP
	assert_bool(player.last_evaded).is_false()
	# The same with a fire hit: resistance replaces armour at step 2, the rest is the same.
	var burned: Health = _body(true)
	burned.evade_rng = RandomNumberGenerator.new()
	burned.evade_rng.seed = player.evade_rng.seed
	_add(burned, "evade_chance", chance)
	_add(burned, "resist.fire", 0.5)
	_add(burned, "armor", 500.0)  # armour must not touch a fire hit
	_add(burned, "damage_taken_mult", -0.2, StatModifiers.MULTIPLICATIVE)
	_add(burned, "energy_shield", 25.0)
	burned.take_damage(100.0, "fire")
	assert_float(burned.current_health).is_equal_approx(985.0, 0.001)


func test_an_evaded_hit_touches_no_later_layer() -> void:
	var player: Health = _body(true)
	player.evade_rng = RandomNumberGenerator.new()
	player.evade_rng.seed = _seed_below(0.95, 1)
	_add(player, "evade_chance", 5.0)  # the 95% cap
	_add(player, "energy_shield", 25.0)
	player.take_damage(100.0, "physical", Vector3(1, 0, 0))
	assert_bool(player.last_evaded).is_true()
	assert_int(_damaged.size()).is_equal(0)
	assert_float(player.current_health).is_equal(1000.0)
	assert_float(player.energy_shield_current()).is_equal(25.0)
	assert_int(_es_changed).is_equal(0)


# ---- StatSheet (acceptance 7) ----

func test_stat_sheet_reports_the_new_stats_with_raw_final_cap_and_capped() -> void:
	var mods := StatModifiers.new()
	mods.add_modifier("armor", "a", StatModifiers.ADDITIVE, 200.0)
	mods.add_modifier("resist.cold", "r", StatModifiers.ADDITIVE, 0.9)
	mods.add_modifier("energy_shield", "e", StatModifiers.ADDITIVE, 40.0)
	mods.add_modifier("energy_shield_delay", "d", StatModifiers.ADDITIVE, -1.9)
	var reduction: Dictionary = StatSheet.row("armor_reduction", mods)
	assert_float(float(reduction["raw"])).is_equal_approx(0.8, 0.0001)
	assert_float(float(reduction["final"])).is_equal_approx(0.75, 0.0001)
	assert_float(float(reduction["cap"])).is_equal_approx(0.75, 0.0001)
	assert_bool(bool(reduction["capped"])).is_true()
	var cold: Dictionary = StatSheet.row("resist.cold", mods)
	assert_float(float(cold["raw"])).is_equal_approx(0.9, 0.0001)
	assert_float(float(cold["final"])).is_equal_approx(0.75, 0.0001)
	assert_bool(bool(cold["capped"])).is_true()
	assert_float(float(StatSheet.row("energy_shield", mods)["final"])).is_equal(40.0)
	var delay: Dictionary = StatSheet.row("energy_shield_delay", mods)
	assert_float(float(delay["raw"])).is_equal_approx(0.1, 0.0001)
	assert_float(float(delay["final"])).is_equal_approx(0.8, 0.0001)
	assert_bool(bool(delay["capped"])).is_true()
	assert_float(float(StatSheet.row("energy_shield_regen", mods)["final"])).is_equal(0.25)
	var ids: Array[String] = []
	for row: Dictionary in StatSheet.rows(mods):
		ids.append(String(row["id"]))
	for id: String in ["armor", "armor_reduction", "resist.fire", "resist.cold", "resist.lightning", "resist.poison", "energy_shield", "energy_shield_delay", "energy_shield_regen"]:
		assert_bool(ids.has(id)).override_failure_message("missing row " + id).is_true()
	assert_int(ids.find("armor_reduction")).is_equal(ids.find("armor") + 1)


# ---- damage_type default (acceptance 1) ----

func test_an_attack_without_a_damage_type_is_physical_and_shipped_attacks_all_are() -> void:
	assert_str(EnemyConfig.DEFAULT_DAMAGE_TYPE).is_equal("physical")
	assert_str(BossConfig.DEFAULT_DAMAGE_TYPE).is_equal("physical")
	assert_bool(EnemyConfig.validate_stats("x", {"max_health": 10}).size() > 0).is_true()  # still rejects bad stats
	for text: String in [FileAccess.get_file_as_string("res://data/enemies.json"), FileAccess.get_file_as_string("res://data/bosses.json")]:
		for line: String in text.split("\n"):
			if line.contains("damage_type"):
				assert_bool(line.contains("\"physical\"")).override_failure_message("a shipped attack is not physical: " + line).is_true()


# ---- the evade feel nit (acceptance 6) ----

func _spawn_main() -> Main:
	var main: Main = (load(MAIN_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.camera = null
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	return main


func _frames(count: int) -> void:
	for i in range(count):
		await get_tree().physics_frame


## Runs one scripted boss attack at an evading player; returns {landed: Array[bool], evaded: int, hp: float}.
func _boss_vs_evader(attack_id: String, distance: float) -> Dictionary:
	var main: Main = _spawn_main()
	var boss: Boss = (load(BOSS_PATH) as PackedScene).instantiate()
	boss.position = main.player.global_position + Vector3(0.0, 0.0, -distance)
	boss.target = main.player
	boss.spawn_index = 0
	main.add_child(boss)
	boss.set_seed(7)
	main.player.stat_modifiers.add_modifier("evade_chance", "t", StatModifiers.ADDITIVE, 5.0)
	main.player.evade_rng.seed = _seed_below(0.95, 4)
	var result: Dictionary = {"landed": [] as Array[bool], "evaded": 0, "hp": 0.0}
	boss.attack_landed.connect(func(_id: String, hit: bool) -> void: (result["landed"] as Array[bool]).append(hit))
	main.player.health.evaded.connect(func() -> void: result["evaded"] = int(result["evaded"]) + 1)
	boss.debug_script_attacks([attack_id] as Array[String])
	boss._attack_cooldown_remaining = 0.0
	var ticks: int = 0
	while (result["landed"] as Array[bool]).is_empty() and ticks < 900:
		await _frames(1)
		ticks += 1
	await _frames(30)
	result["hp"] = main.player.health.current_health - main.player.health.max_health
	return result


func test_an_evaded_boss_cone_is_a_miss_and_deals_nothing() -> void:
	var result: Dictionary = await _boss_vs_evader("smash", 1.5)
	assert_int(int(result["evaded"])).is_greater_equal(1)
	assert_bool((result["landed"] as Array[bool]).has(true)).override_failure_message("an evaded cone reported attack_landed(true)").is_false()
	assert_float(float(result["hp"])).is_equal(0.0)


func test_an_evaded_boss_charge_spends_its_one_hit_and_reports_a_miss() -> void:
	var result: Dictionary = await _boss_vs_evader("charge", 6.0)
	assert_int(int(result["evaded"])).override_failure_message("the charge must roll evade once, not every tick").is_equal(1)
	assert_bool((result["landed"] as Array[bool]).has(true)).is_false()
	assert_float(float(result["hp"])).is_equal(0.0)
