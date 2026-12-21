class_name Stat1aRollsTest
extends GdUnitTestSuite
## STAT1a: the crit roll, the evade roll, their isolated RNG streams (nothing drawn at 0%) and their readouts.


class Dealer extends Node3D:
	var stat_modifiers := StatModifiers.new()
	var crit_rng := RandomNumberGenerator.new()


var _taken: Array[float] = []
var _evaded: int = 0


func before_test() -> void:
	StatCaps.reset()
	_taken = []
	_evaded = 0


func after_test() -> void:
	Engine.time_scale = 1.0


func _target(evade_value: float = -1.0) -> Health:
	var holder: Node3D = auto_free(Node3D.new())
	add_child(holder)
	var health := Health.new()
	health.max_health = 100000.0
	holder.add_child(health)
	health.current_health = 100000.0
	health.stat_modifiers = StatModifiers.new()
	health.evade_rng = RandomNumberGenerator.new()
	health.evade_rng.seed = 11
	if evade_value >= 0.0:
		health.stat_modifiers.add_modifier("evade_chance", "t", StatModifiers.ADDITIVE, evade_value)
	health.damaged.connect(func(amount: float, _type: String, _kb: Vector3) -> void: _taken.append(amount))
	health.evaded.connect(func() -> void: _evaded += 1)
	return health


func _dealer(stat: String = "", value: float = 0.0, crit_bonus: float = 0.0) -> Dealer:
	var dealer: Dealer = auto_free(Dealer.new())
	add_child(dealer)
	dealer.crit_rng.seed = 5
	if stat != "":
		dealer.stat_modifiers.add_modifier(stat, "t", StatModifiers.ADDITIVE, value)
	if crit_bonus != 0.0:
		dealer.stat_modifiers.add_modifier("crit_mult", "t2", StatModifiers.ADDITIVE, crit_bonus)
	return dealer


func test_a_card_hit_crits_for_the_crit_multiplier_and_adds_points() -> void:
	var health: Health = _target()
	var dealer: Dealer = _dealer("crit_chance", 5.0, 0.5)  # past the 69% cap, and crit damage 150% -> 200%
	for i in range(300):
		health.take_damage(10.0, "physical", Vector3.ZERO, dealer, Health.KIND_HIT, "card:strike")
	var crits: int = _taken.filter(func(a: float) -> bool: return is_equal_approx(a, 20.0)).size()
	assert_int(crits + _taken.filter(func(a: float) -> bool: return is_equal_approx(a, 10.0)).size()).is_equal(300)
	assert_float(float(crits) / 300.0).is_between(0.6, 0.78)  # the 69% cap, not 100%


func test_crit_is_rolled_before_armour() -> void:
	var health: Health = _target()
	health.base_armor = 50.0
	var reduction: float = CombatMath.armor_reduction(50.0, ArmorConfig.k(), ArmorConfig.reduction_cap())
	var dealer: Dealer = _dealer("crit_chance", 5.0)
	for i in range(40):
		health.take_damage(10.0, "physical", Vector3.ZERO, dealer, Health.KIND_HIT, "card:strike")
	for amount: float in _taken:
		var ok: bool = is_equal_approx(amount, 10.0 * (1.0 - reduction)) or is_equal_approx(amount, 15.0 * (1.0 - reduction))
		assert_bool(ok).override_failure_message("armour must apply to the critted amount, got %s" % amount).is_true()


func test_light_and_heavy_crit_only_through_their_own_stats() -> void:
	var health: Health = _target()
	var generic: Dealer = _dealer("crit_chance", 5.0)
	var before: int = generic.crit_rng.state
	for i in range(60):
		health.take_damage(10.0, "physical", Vector3.ZERO, generic, Health.KIND_HIT, "light")
		health.take_damage(10.0, "physical", Vector3.ZERO, generic, Health.KIND_HIT, "heavy")
	assert_int(generic.crit_rng.state).is_equal(before)
	for amount: float in _taken:
		assert_float(amount).is_equal(10.0)
	var light: Dealer = _dealer("crit_chance.light", 5.0)
	_taken = []
	for i in range(100):
		health.take_damage(10.0, "physical", Vector3.ZERO, light, Health.KIND_HIT, "light")
	assert_bool(_taken.any(func(a: float) -> bool: return is_equal_approx(a, 15.0))).is_true()
	assert_str(Health.crit_stat_for("card:x")).is_equal("crit_chance")
	assert_str(Health.crit_stat_for("heavy")).is_equal("crit_chance.heavy")
	assert_str(Health.crit_stat_for("status:burn")).is_empty()
	assert_str(Health.crit_stat_for("enemy")).is_empty()


func test_status_ticks_never_crit() -> void:
	var health: Health = _target()
	var dealer: Dealer = _dealer("crit_chance", 5.0)
	var before: int = dealer.crit_rng.state
	for i in range(60):
		health.take_damage(3.0, "fire", Vector3.ZERO, dealer, Health.KIND_DOT, "status:burn")
		health.take_damage(3.0, "fire", Vector3.ZERO, dealer, Health.KIND_DOT, "card:zone")
	for amount: float in _taken:
		assert_float(amount).is_equal(3.0)
	assert_int(dealer.crit_rng.state).is_equal(before)


func test_evade_deals_nothing_and_fires_the_signal() -> void:
	var health: Health = _target(5.0)  # raw 500% -> the 95% cap
	for i in range(300):
		health.take_damage(10.0, "physical", Vector3.ZERO, null, Health.KIND_HIT, "enemy")
	assert_int(_evaded + _taken.size()).is_equal(300)
	assert_float(float(_evaded) / 300.0).is_between(0.9, 1.0)
	assert_float(health.current_health).is_equal_approx(100000.0 - 10.0 * float(_taken.size()), 0.001)


func test_damage_over_time_and_hazards_are_never_evaded() -> void:
	var health: Health = _target(5.0)
	var before: int = health.evade_rng.state
	for i in range(50):
		health.take_damage(2.0, "fire", Vector3.ZERO, null, Health.KIND_DOT, "status:burn")
		health.take_damage(2.0, "physical", Vector3.ZERO, null, Health.KIND_DOT, "enemy")
	assert_int(_taken.size()).is_equal(100)
	assert_int(_evaded).is_equal(0)
	assert_int(health.evade_rng.state).is_equal(before)


func test_rng_isolation_nothing_is_drawn_at_zero_percent() -> void:
	var target_plain: Health = _target()
	var target_zero: Health = _target(0.0)  # a modifier is present but the chance is 0
	var dealer_plain: Dealer = _dealer()
	var dealer_zero: Dealer = _dealer("crit_chance", 0.0)
	var other := RandomNumberGenerator.new()  # stands in for status_rng and card_rng: the roll code is never handed them
	other.seed = 99
	var other_state: int = other.state
	var crit_state: int = dealer_zero.crit_rng.state
	var evade_state: int = target_zero.evade_rng.state
	for i in range(100):
		for target: Health in [target_plain, target_zero]:
			for dealer: Dealer in [dealer_plain, dealer_zero]:
				target.take_damage(4.0, "physical", Vector3.ZERO, dealer, Health.KIND_HIT, "card:x")
				target.take_damage(4.0, "physical", Vector3.ZERO, dealer, Health.KIND_HIT, "light")
	assert_int(dealer_zero.crit_rng.state).is_equal(crit_state)
	assert_int(target_zero.evade_rng.state).is_equal(evade_state)
	assert_int(target_plain.evade_rng.state).is_equal(evade_state)
	assert_int(other.state).is_equal(other_state)
	for amount: float in _taken:
		assert_float(amount).is_equal(4.0)
	assert_int(_evaded).is_equal(0)


func test_player_streams_are_salted_apart_from_the_others() -> void:
	assert_bool(Player.CRIT_RNG_SALT != Player.EVADE_RNG_SALT).is_true()
	assert_bool(Player.CRIT_RNG_SALT > 1 and Player.EVADE_RNG_SALT > 1).is_true()  # status_rng uses +0 and card_rng +1


func test_a_crit_readout_is_bigger_marked_and_stops_time_briefly() -> void:
	Juice.hit_stop_enabled = true
	var before: int = Juice.crit_count
	Juice.on_hit_landed(Vector3.ZERO, 12.0, "physical", Health.KIND_HIT, Health.CHANNEL_NONE, 0.0, true)
	assert_int(Juice.crit_count).is_equal(before + 1)
	assert_float(Engine.time_scale).is_less(1.0)
	var look: Dictionary = StatCaps.readout("crit")
	assert_str(String(look["suffix"])).is_equal("!")
	assert_float(float(look["scale"])).is_greater(1.0)
	Juice.on_hit_landed(Vector3.ZERO, 12.0, "physical", Health.KIND_HIT)
	assert_int(Juice.crit_count).is_equal(before + 1)


func test_an_evade_readout_shows_the_word() -> void:
	var before: int = Juice.evade_count
	Juice.on_evaded(Vector3.ZERO)
	assert_int(Juice.evade_count).is_equal(before + 1)
	assert_str(Juice.last_popup_text).is_equal("Evaded")
