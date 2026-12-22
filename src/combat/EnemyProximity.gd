class_name EnemyProximity
extends RefCounted
## SC2b2: the one proximity test ("N or more live enemies within R metres of the caster"), shared by the `enemies_within` effect condition, a relic's
## conditional modifier and a proximity_tick trigger. Pure over positions, so tests need no scene; the live positions come from the enemy roster.
## Distance is flat (XZ), and a point exactly at the radius counts (<=).

const ENEMY_SCRIPT := "res://src/enemies/Enemy.gd"
## Test seam: when valid, it replaces the roster as the source of enemy positions (Callable() -> Array[Vector3]).
static var positions_override: Callable = Callable()


## How many of `positions` are within `radius` metres (flat) of `center`, edge included.
static func count_within(center: Vector3, positions: Array[Vector3], radius: float) -> int:
	var count: int = 0
	var limit: float = radius * radius
	for position: Vector3 in positions:
		var dx: float = position.x - center.x
		var dz: float = position.z - center.z
		if dx * dx + dz * dz <= limit:
			count += 1
	return count


## The live enemy positions now (the roster, or the test override).
static func enemy_positions() -> Array[Vector3]:
	if positions_override.is_valid():
		var overridden: Array[Vector3] = []
		overridden.assign(positions_override.call())
		return overridden
	# Resolved at call time: a static `Enemy` reference would make every script that reaches this class compile Enemy.gd (which needs the Juice autoload),
	# and the headless sims load these scripts with no autoloads.
	var found: Array[Vector3] = []
	found.assign((load(ENEMY_SCRIPT) as GDScript).call(&"live_positions"))
	return found


## True when `condition` ({radius, count}) holds around `caster`. A missing or freed caster is false.
static func condition_met(condition: Dictionary, caster: Node) -> bool:
	if caster == null or not is_instance_valid(caster) or not (caster is Node3D):
		return false
	var body: Node3D = caster
	var center: Vector3 = body.global_position if body.is_inside_tree() else body.position
	return condition_met_at(condition, center)


## SC2f: the same test from a bare centre point (the slot glow has a view origin, not a caster node). condition_met delegates here, so glow and cast agree.
static func condition_met_at(condition: Dictionary, center: Vector3) -> bool:
	return count_within(center, enemy_positions(), float(condition["radius"])) >= int(condition["count"])
