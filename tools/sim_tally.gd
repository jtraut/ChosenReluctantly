extends RefCounted
## SC3f1 `--sim-tally` (wave sim -Tally, run mode): read-only counts for one run, printed as one "    tally: {json}" line.
## Off by default. It draws nothing, awaits nothing and writes nothing back to the game: it only listens and reads.

const UPTIME_CARD := "thief_hostile_acquisition"
const UPTIME_MODIFIER := "buff_refresh_card:thief_hostile_acquisition_damage_mult_multiplicative"
const DETONATOR := "card:rogue_exsanguinate"

var data: Dictionary = {}
var _seen_offers: Dictionary = {}
var _frame_sums: Dictionary = {}


func reset() -> void:
	_seen_offers = {}
	_frame_sums = {}
	data = {"casts": {}, "offered": {}, "taken": {}, "stolen_offered": 0, "stolen_taken": {},
		"marks": {}, "direct_hits": 0, "marked_hits": 0, "direct_dmg": 0.0, "marked_dmg": 0.0, "boss_direct_dmg": 0.0, "boss_marked_dmg": 0.0, "boss_marks": 0,
		"ha_fight_s": 0.0, "ha_up_s": 0.0, "max_hit": 0.0, "max_hit_origin": "", "exsang_max": 0.0, "death": {}}


func _bump(key: String, id: String) -> void:
	var counts: Dictionary = data[key]
	counts[id] = int(counts.get(id, 0)) + 1


func on_cast(card_id: String) -> void:
	_bump("casts", card_id)


func on_status(target: Node, status_id: String, origin: String) -> void:
	if (status_id != "marked" and status_id != "noted") or CombatEventsRelay.team_of(target) != "enemy":
		return
	_bump("marks", "%s@%s" % [status_id, origin])
	if target is Boss:
		data["boss_marks"] = int(data["boss_marks"]) + 1


## New applications only (a refresh emits no status_applied). HP removed, so overkill is not counted.
func on_hit(target: Node, amount: float, origin: String) -> void:
	if CombatEventsRelay.team_of(target) != "enemy" or origin.begins_with("status:"):
		return
	var manager: StatusEffectManager = target.get_node_or_null("StatusEffectManager") as StatusEffectManager
	var marked: bool = manager != null and manager.damage_taken_bonus() > 0.0
	data["direct_hits"] = int(data["direct_hits"]) + 1
	data["direct_dmg"] = float(data["direct_dmg"]) + amount
	if marked:
		data["marked_hits"] = int(data["marked_hits"]) + 1
		data["marked_dmg"] = float(data["marked_dmg"]) + amount
	if target is Boss:
		data["boss_direct_dmg"] = float(data["boss_direct_dmg"]) + amount
		if marked:
			data["boss_marked_dmg"] = float(data["boss_marked_dmg"]) + amount
	if amount > float(data["max_hit"]):
		data["max_hit"] = amount
		data["max_hit_origin"] = origin
	if origin == DETONATOR:  # the card's hits on one target in one frame, summed
		var key: String = "%d:%d" % [target.get_instance_id(), Engine.get_physics_frames()]
		_frame_sums[key] = float(_frame_sums.get(key, 0.0)) + amount
		data["exsang_max"] = maxf(float(data["exsang_max"]), float(_frame_sums[key]))


## The uptime card's buff, read off the player's real modifier list, over fight time while the deck holds the card.
func on_fight_frame(player: Player, dt: float) -> void:
	var state: RunState = RunSession.current
	if state == null or not state.deck.has(UPTIME_CARD):
		return
	data["ha_fight_s"] = float(data["ha_fight_s"]) + dt
	for modifier: Variant in player.stat_modifiers._modifiers_by_stat.get("damage_mult", []):
		if modifier.id == UPTIME_MODIFIER:
			data["ha_up_s"] = float(data["ha_up_s"]) + dt
			return


## Called before the choice is applied. Each offered card counts once per screen; the source is the choice kind.
func on_choice(model: Dictionary, state: RunState, choice_id: String) -> void:
	var source: String = String(model["choice"])
	if state.offer_rarity == RunState.OFFER_SUBCLASS:
		source = "pick_time"
	for option: Dictionary in model["options"]:
		var kind: String = String(option.get("kind", ""))
		if kind != "card" and kind != "buy_card":
			continue
		var card_id: String = String(option.get("card_id", ""))
		var stolen: bool = bool(option.get("stolen", false))
		var picked: bool = String(option["id"]) == choice_id
		var key: String = "%d:%d:%s:%s" % [state.act, state.room_index, source, String(option["id"]) + card_id]
		if not _seen_offers.has(key):
			_seen_offers[key] = true
			_bump("offered", "%s@%s" % [card_id, source])
			if stolen:
				data["stolen_offered"] = int(data["stolen_offered"]) + 1
		if picked:
			_bump("taken", "%s@%s" % [card_id, source])
			if stolen:
				_bump("stolen_taken", card_id)


func line(seed_value: int, state: RunState, result: Dictionary) -> String:
	var out: Dictionary = data.duplicate(true)
	out["seed"] = seed_value
	out["outcome"] = String(result["outcome"])
	out["rooms"] = int(result["rooms_reached"])
	out["subclass"] = str(state.subclasses.values()) if state != null else "[]"
	out["relics"] = state.relics.size() if state != null else -1
	out["money_end"] = state.gold if state != null else -1
	out["money_spent"] = int(result.get("gold_spent", 0))
	out["deck"] = state.deck if state != null else []
	return "    tally: %s" % JSON.stringify(out)
