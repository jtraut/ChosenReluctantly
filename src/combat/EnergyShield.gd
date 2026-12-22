class_name EnergyShield
extends RefCounted
## STAT1b (docs/STATS.md section 4, rules 1 to 5): the energy shield pool of one body. Pure state, no scene and no RNG, so tests
## run it bare. The owner (Health) passes the stats in each call: `maximum` (stat `energy_shield`), `delay` (`energy_shield_delay`,
## seconds) and `regen` (`energy_shield_regen`, the fraction of the maximum refilled per second).
## At a maximum of 0 every call returns at once and leaves the state alone: no timer, no change, so a run without ES is untouched.

## Current points. -1 = never filled yet: it fills to the maximum the first time it is read (so it starts each room full).
var _current: float = -1.0
## Seconds left before it refills. Any hit that reaches the shield restarts it.
var _delay_left: float = 0.0


## The points now (0 with no shield). Fills a new shield, and clamps one whose maximum dropped.
func current(maximum: float) -> float:
	if maximum <= 0.0:
		return 0.0
	if _current < 0.0:
		_current = maximum
	_current = minf(_current, maximum)
	return _current


## Takes up to `amount` and returns how much it took. A hit that reaches it (amount above 0) restarts the delay, even when the shield
## was already empty, so a body under fire does not recharge.
func absorb(amount: float, maximum: float, delay: float) -> float:
	if maximum <= 0.0 or amount <= 0.0:
		return 0.0
	var available: float = current(maximum)
	var taken: float = minf(amount, available)
	_current = available - taken
	_delay_left = maxf(delay, 0.0)
	return taken


## Advances the delay, then refills at `regen` x maximum per second with whatever time is left of the step (so the step size does not
## matter). True when the points changed (the owner emits its signal).
func tick(delta: float, maximum: float, regen: float) -> bool:
	if maximum <= 0.0:
		return false
	var before: float = _current
	var points: float = current(maximum)
	var left: float = delta
	if _delay_left > 0.0:
		var waited: float = minf(_delay_left, left)
		_delay_left -= waited
		left -= waited
	if left <= 0.0 or points >= maximum or regen <= 0.0:
		return before < 0.0  # only the first fill is a change
	_current = minf(points + maximum * regen * left, maximum)
	return true


## Back to full with no delay (a new room).
func refill(maximum: float) -> void:
	_current = maximum if maximum > 0.0 else -1.0
	_delay_left = 0.0


func delay_left() -> float:
	return _delay_left
