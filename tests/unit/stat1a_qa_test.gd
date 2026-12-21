class_name Stat1aQaTest
extends GdUnitTestSuite
## STAT1a qa: closes the live-Player RNG-isolation gap. A real Player scene takes and deals hits at 0% crit and 0% evade
## (modifier present and absent): crit_rng, evade_rng and status_rng must not move. At a real chance only the roll's own stream moves.

class Attacker extends Node:
	var stat_modifiers := StatModifiers.new()


func _player(seed_value: int = 77) -> Player:
	var player: Player = auto_free((load("res://scenes/player/Player.tscn") as PackedScene).instantiate())
	player.default_rng_seed = seed_value
	add_child(player)
	return player


func _dummy() -> Health:
	var holder: Node3D = auto_free(Node3D.new())
	add_child(holder)
	var health := Health.new()
	health.max_health = 1.0e6
	holder.add_child(health)
	health.current_health = 1.0e6
	return health


func test_streams_are_seeded_from_the_run_seed_with_distinct_salts() -> void:
	var player: Player = _player(77)
	var fresh := RandomNumberGenerator.new()
	fresh.seed = 77 + Player.CRIT_RNG_SALT
	assert_int(player.crit_rng.state).is_equal(fresh.state)
	fresh.seed = 77 + Player.EVADE_RNG_SALT
	assert_int(player.evade_rng.state).is_equal(fresh.state)
	assert_int(player.status_rng.state).is_not_equal(player.crit_rng.state)
	player.reseed(5)
	fresh.seed = 5 + Player.CRIT_RNG_SALT
	assert_int(player.crit_rng.state).is_equal(fresh.state)


func test_live_player_at_zero_percent_moves_no_stream() -> void:
	var player: Player = _player()
	player.stat_modifiers.add_modifier("crit_chance", "qa", StatModifiers.ADDITIVE, 0.0)
	player.stat_modifiers.add_modifier("crit_chance.light", "qa", StatModifiers.ADDITIVE, 0.0)
	player.stat_modifiers.add_modifier("evade_chance", "qa", StatModifiers.ADDITIVE, 0.0)
	var status_before: int = player.status_rng.state
	var crit_before: int = player.crit_rng.state
	var evade_before: int = player.evade_rng.state
	var target: Health = _dummy()
	var attacker: Attacker = auto_free(Attacker.new())
	add_child(attacker)
	var hp_before: float = player.health.current_health
	for i in range(80):
		# the player deals: card, light and heavy hits
		target.take_damage(5.0, "physical", Vector3.ZERO, player, Health.KIND_HIT, "card:x")
		target.take_damage(5.0, "physical", Vector3.ZERO, player, Health.KIND_HIT, "light")
		target.take_damage(5.0, "fire", Vector3.ZERO, player, Health.KIND_ECHO, "card:x")
		# the player takes: an enemy hit, a status tick, a hazard tick
		player.hurtbox.receive_damage(0.1, "physical", Vector3.ZERO, attacker)
		player.hurtbox.receive_damage(0.1, "fire", Vector3.ZERO, attacker, Health.KIND_DOT, "status:burn")
	assert_float(target.current_health).is_equal_approx(1.0e6 - 80.0 * 15.0, 0.01)
	assert_float(hp_before - player.health.current_health).is_greater(0.0)
	assert_int(player.status_rng.state).is_equal(status_before)
	assert_int(player.crit_rng.state).is_equal(crit_before)
	assert_int(player.evade_rng.state).is_equal(evade_before)


func test_live_player_with_no_modifiers_moves_no_stream() -> void:
	var player: Player = _player()
	var states: Array[int] = [player.status_rng.state, player.crit_rng.state, player.evade_rng.state]
	var target: Health = _dummy()
	var attacker: Attacker = auto_free(Attacker.new())
	add_child(attacker)
	for i in range(40):
		target.take_damage(5.0, "physical", Vector3.ZERO, player, Health.KIND_HIT, "card:x")
		player.hurtbox.receive_damage(0.1, "physical", Vector3.ZERO, attacker)
	assert_array([player.status_rng.state, player.crit_rng.state, player.evade_rng.state]).is_equal(states)


func test_live_player_evade_only_moves_evade_rng_and_deals_nothing() -> void:
	var player: Player = _player()
	player.stat_modifiers.add_modifier("evade_chance", "qa", StatModifiers.ADDITIVE, 5.0)  # the 95% cap
	var status_before: int = player.status_rng.state
	var crit_before: int = player.crit_rng.state
	var evade_before: int = player.evade_rng.state
	var attacker: Attacker = auto_free(Attacker.new())
	add_child(attacker)
	var evades_before: int = Juice.evade_count
	var hp_before: float = player.health.current_health
	var hits: int = 100
	for i in range(hits):
		player.hurtbox.receive_damage(0.01, "physical", Vector3.ZERO, attacker)
	var landed: int = int(round((hp_before - player.health.current_health) / 0.01))
	var evaded: int = Juice.evade_count - evades_before
	assert_int(landed + evaded).is_equal(hits)
	assert_int(evaded).is_greater(80)
	assert_int(player.evade_rng.state).is_not_equal(evade_before)
	assert_int(player.status_rng.state).is_equal(status_before)
	assert_int(player.crit_rng.state).is_equal(crit_before)
	# ticks are never evaded and never draw
	var evade_mid: int = player.evade_rng.state
	var hp_mid: float = player.health.current_health
	for i in range(20):
		player.hurtbox.receive_damage(0.01, "fire", Vector3.ZERO, attacker, Health.KIND_DOT, "status:burn")
	assert_int(player.evade_rng.state).is_equal(evade_mid)
	assert_float(hp_mid - player.health.current_health).is_equal_approx(0.2, 0.0001)


func test_live_player_crit_moves_only_crit_rng() -> void:
	var player: Player = _player()
	player.stat_modifiers.add_modifier("crit_chance", "qa", StatModifiers.ADDITIVE, 5.0)
	var status_before: int = player.status_rng.state
	var evade_before: int = player.evade_rng.state
	var crit_before: int = player.crit_rng.state
	var target: Health = _dummy()
	for i in range(50):
		target.take_damage(10.0, "physical", Vector3.ZERO, player, Health.KIND_HIT, "card:x")
	assert_float(target.current_health).is_less(1.0e6 - 50.0 * 10.0)
	assert_int(player.crit_rng.state).is_not_equal(crit_before)
	assert_int(player.status_rng.state).is_equal(status_before)
	assert_int(player.evade_rng.state).is_equal(evade_before)


# ---- A real light attack in the Main scene: the origin the Player really sends must reach crit_chance.light ----

func _main_with_front_enemy() -> Array:
	BodyFlag.set_collide(false)
	var main: Main = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	main.player.camera = null
	main.player.rotation = Vector3.ZERO
	var enemy: Enemy = (load("res://scenes/enemies/MeleeChaser.tscn") as PackedScene).instantiate()
	main.add_child(enemy)
	enemy.global_position = main.player.global_position + Vector3(0.0, 0.0, -1.2)
	enemy.health.max_health = 1.0e6
	enemy.health.current_health = 1.0e6
	return [main, enemy]


func test_a_real_light_attack_crits_through_the_light_stat_only() -> void:
	var pair: Array = await _main_with_front_enemy()
	var main: Main = pair[0]
	var enemy: Enemy = pair[1]
	var crits: Array[bool] = []
	var origins: Array[String] = []
	enemy.health.damaged.connect(func(_a: float, _t: String, _k: Vector3) -> void:
		crits.append(enemy.health.last_crit)
		origins.append(enemy.health.last_origin))
	# The generic stat alone must never crit a light attack (and must draw nothing for it).
	main.player.stat_modifiers.add_modifier("crit_chance", "qa", StatModifiers.ADDITIVE, 5.0)
	var crit_before: int = main.player.crit_rng.state
	for i in range(8):
		main.player._on_attack_fired(&"light")
	assert_bool(origins.is_empty()).override_failure_message("the light attack never landed").is_false()
	assert_array(origins).contains(["light"])
	assert_bool(crits.has(true)).is_false()
	assert_int(main.player.crit_rng.state).is_equal(crit_before)
	# The light stat does crit it.
	crits.clear()
	main.player.stat_modifiers.add_modifier("crit_chance.light", "qa", StatModifiers.ADDITIVE, 5.0)
	for i in range(30):
		main.player._on_attack_fired(&"light")
	assert_bool(crits.has(true)).is_true()
	BodyFlag.reset()
	Juice.reset()
