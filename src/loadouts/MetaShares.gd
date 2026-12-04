class_name MetaShares
extends RefCounted
## META1: banks company shares at a boss kill and counts elite kills into the profile (docs/META.md sections 2 and 6). Static helpers over a RunState and
## `LoadoutSession.profile()`; the rules, in one place:
##   - Shares are paid at the kill, once per run and boss. The run's `shares_paid` is the marker, and it is also patched into the run save at once
##     (`RunSave.patch_markers`), so quitting at the reward screen and continuing cannot pay the same boss twice.
##   - Elites pay a severance (`shares_per_elite`, META1b) the same way: `kills_counted` is both the counted marker and the paid marker, written first.
##     Kills counted before META1b are not back-paid.
##   - Only a profile that `can_earn()` (a real file or a named scratch file, never a gated launch or a faked count) pays or counts. Otherwise nothing changes.
##   - The amounts come from data/meta.json (`MetaConfig.shares_for`).

## The last resort when a run has no element and its class names none (never true for a shipped class).
const DEFAULT_ELEMENT := "fire"


## The element a run is recorded under (META3a): the run's own `element` (from its loadout, kept in the run save), else its class's `element_pool` (a run with no loadout, or a
## save from before META3a), else Fire.
static func run_element(state: RunState) -> String:
	if state != null:
		if not state.element.is_empty():
			return state.element
		var pooled: String = CharacterDatabase.element_pool(state.character_id)
		if not pooled.is_empty():
			return pooled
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
	if not MetaConfig.is_valid():
		push_error("MetaShares: no severance (data/meta.json shares_per_elite invalid); the elite is counted but pays 0")
	state.kills_counted.append(marker)  # the marker first, as for a boss
	RunSave.patch_markers(state)
	profile.bank_elite(MetaConfig.shares_per_elite(), state.character_id, run_element(state))


## What the screens read for a run: [{boss_key, amount}] for every boss that paid this run, in boss order (empty when none paid or the launch cannot earn).
static func lines(state: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state == null:
		return out
	for key: String in MetaConfig.BOSS_KEYS:
		if state.shares_paid.has(key):
			out.append({"boss_key": key, "amount": int(state.shares_paid[key])})
	return out


## META1b: what the screens read for this run's severance: {count, per_elite, total}. `count` is the elites paid this run (the run's counted markers, which are
## only written by a launch that can earn, so it is 0 otherwise); `total` is count * the data value. A run resumed from a save made before META1b counts its
## old kills too, which were not paid (a rare dev-time case).
static func elite_summary(state: RunState) -> Dictionary:
	var count: int = state.kills_counted.size() if state != null else 0
	var per: int = MetaConfig.shares_per_elite()
	return {"count": count, "per_elite": per, "total": count * per}


## META3a: the same as `elite_summary` for one act only ({count, per_elite, total}), for the act screen. Markers start "a<act>_".
static func elite_summary_for_act(state: RunState, act: int) -> Dictionary:
	var count: int = 0
	if state != null:
		for marker: String in state.kills_counted:
			if marker.begins_with("a%d_" % act):
				count += 1
	var per: int = MetaConfig.shares_per_elite()
	return {"count": count, "per_elite": per, "total": count * per}
