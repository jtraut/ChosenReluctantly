class_name MetaShares
extends RefCounted
## META1: banks company shares at a boss kill and counts elite kills into the profile (docs/META.md sections 2 and 6). Static helpers over a RunState and
## `LoadoutSession.profile()`; the rules, in one place:
##   - Shares are paid at the kill, once per run and boss. The run's `shares_paid` is the marker, and it is also patched into the run save at once
##     (`RunSave.patch_markers`), so quitting at the reward screen and continuing cannot pay the same boss twice.
##   - Elites are counted the same way (`kills_counted`) and earn nothing yet.
##   - Only a profile that `can_earn()` (a real file or a named scratch file, never a gated launch or a faked count) pays or counts. Otherwise nothing changes.
##   - The amounts come from data/meta.json (`MetaConfig.shares_for`).

## Every run is Fire today and a run has no element value yet (META.md section 4): the one place that says so. When runs get an element, `run_element` reads it.
const DEFAULT_ELEMENT := "fire"


## The element a run is recorded under.
static func run_element(_state: RunState) -> String:
	return DEFAULT_ELEMENT


## The data key of the boss a cleared room of `room_type` is in act `act`: a mini-boss is "mini_boss_act<N>", the last boss "final_boss", "" for any other room.
static func boss_key(room_type: String, act: int) -> String:
	if room_type == "boss":
		return "final_boss"
	if room_type == "mini_boss":
		return "mini_boss_act%d" % act
	return ""


## Call once when a fight room is cleared. Returns {boss_key, amount} when a boss paid just now, else {}.
static func on_room_cleared(state: RunState, room_type: String) -> Dictionary:
	if state == null:
		return {}
	var key: String = boss_key(room_type, state.act)
	if not key.is_empty():
		return _pay_boss(state, key)
	if room_type == "elite":
		_count_elite(state, "a%d_r%d" % [state.act, state.room_index])
	return {}


## Call once when an event's elite fight is won (the room was already recorded when the event opened).
static func on_event_fight_won(state: RunState, tier: String) -> void:
	if state != null and tier == "elite":
		_count_elite(state, "a%d_r%d_event" % [state.act, state.room_index])


static func _pay_boss(state: RunState, key: String) -> Dictionary:
	if state.shares_paid.has(key):
		return {}
	var profile: PlayerProfile = LoadoutSession.profile()
	if not profile.can_earn():
		return {}
	if not MetaConfig.BOSS_KEYS.has(key) or not MetaConfig.is_valid():
		push_error("MetaShares: no shares for boss '%s' (data/meta.json shares_per_boss); nothing paid" % key)
		return {}
	var amount: int = MetaConfig.shares_for(key)
	state.shares_paid[key] = amount  # the marker first: a crash between these steps loses the shares rather than paying them twice
	RunSave.patch_markers(state)
	profile.bank_boss(key, amount, state.character_id, run_element(state))
	return {"boss_key": key, "amount": amount}


static func _count_elite(state: RunState, marker: String) -> void:
	if state.kills_counted.has(marker):
		return
	var profile: PlayerProfile = LoadoutSession.profile()
	if not profile.can_earn():
		return
	state.kills_counted.append(marker)
	RunSave.patch_markers(state)
	profile.count_elite(state.character_id, run_element(state))


## What the screens read for a run: [{boss_key, amount}] for every boss that paid this run, in boss order (empty when none paid or the launch cannot earn).
static func lines(state: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state == null:
		return out
	for key: String in MetaConfig.BOSS_KEYS:
		if state.shares_paid.has(key):
			out.append({"boss_key": key, "amount": int(state.shares_paid[key])})
	return out
