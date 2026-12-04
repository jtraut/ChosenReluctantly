class_name Benefits
extends RefCounted
## META5a: Company Benefits, the account-wide stat ranks bought with shares (docs/META.md sections 4, 5, 6). Pure over plain data (`ranks` is {benefit id: rank}), so the HQ
## screen (META5b) and the tests call the same functions. The definitions live in data/meta.json `benefits`:
##   {id, name, rule_text, ranks: [cost of rank 1, rank 2, ...], modifiers: [{stat, modifier_type, value}]}   the modifiers are PER RANK; rank n applies them n times over.
## Allowed stats are the existing ones: max_hp, damage_mult, move_speed, slot_cooldown.<slot type>.
##
## Benefits are NOT relics and NOT passives: they never enter RunState.relics or RunState.passives, so no relic cap, relic count, trigger or sim median sees them. A run reads the owned
## ranks ONCE at its start into a snapshot (RunState.benefits), and a saved run keeps that snapshot.
##
## Budget (META.md section 4): a loadout can spend the wallet minus `held(ranks)`. A buy that would leave a saved loadout over its budget is refused (`buy`), naming the loadout and
## the shortfall, because PassiveStart.apply drops a whole over-budget allocation and the buy would silently strip those passives.

const STATS_FIXED: Array[String] = ["max_hp", "damage_mult", "move_speed"]
const SLOT_TYPES: Array[String] = ["attack_single", "attack_aoe", "utility", "movement", "recovery"]
const MODIFIER_TYPES: Array[String] = ["additive", "multiplicative"]
const ENTRY_KEYS: Array[String] = ["id", "name", "rank", "modifiers"]
const DEFAULT_SHARES_PER_LEVEL := 50


# ---- data ----

## Problems with a `benefits` list (empty = valid): shape, unique ids, ranks and the allowed stats.
static func problems(list: Variant) -> Array[String]:
	var out: Array[String] = []
	if typeof(list) != TYPE_ARRAY:
		out.append("benefits must be a list")
		return out
	var seen: Dictionary = {}
	for item: Variant in (list as Array):
		if typeof(item) != TYPE_DICTIONARY:
			out.append("benefits holds an entry that is not an object")
			continue
		var def: Dictionary = item
		var id: String = str(def.get("id", ""))
		for key: Variant in def.keys():
			if not ["id", "name", "rule_text", "ranks", "modifiers"].has(String(key)):
				out.append("benefit '%s' has an unknown key '%s'" % [id, str(key)])
		if typeof(def.get("id")) != TYPE_STRING or id.is_empty() or id != id.to_lower() or id.contains(" ") or id.contains(":") or id.contains("+"):
			out.append("benefit id '%s' must be lower-case text without spaces, ':' or '+'" % id)
		elif seen.has(id):
			out.append("benefit id '%s' is listed twice" % id)
		seen[id] = true
		for key: String in ["name", "rule_text"]:
			if typeof(def.get(key)) != TYPE_STRING or String(def[key]).strip_edges().is_empty():
				out.append("benefit '%s' needs text in '%s'" % [id, key])
		var ranks: Variant = def.get("ranks")
		if typeof(ranks) != TYPE_ARRAY or (ranks as Array).is_empty():
			out.append("benefit '%s' needs 'ranks': a list of rank costs" % id)
		else:
			for cost: Variant in (ranks as Array):
				if not UserJson.is_whole(cost) or int(cost) < 1:
					out.append("benefit '%s' has a rank cost that is not a whole number from 1" % id)
					break
		var mods: Variant = def.get("modifiers")
		if typeof(mods) != TYPE_ARRAY or (mods as Array).is_empty():
			out.append("benefit '%s' needs 'modifiers': a list of {stat, modifier_type, value}" % id)
			continue
		for mod: Variant in (mods as Array):
			out.append_array(_modifier_problems(id, mod))
	return out


static func _modifier_problems(id: String, mod: Variant) -> Array[String]:
	var out: Array[String] = []
	if typeof(mod) != TYPE_DICTIONARY:
		out.append("benefit '%s' has a modifier that is not an object" % id)
		return out
	var data: Dictionary = mod
	for key: Variant in data.keys():
		if not ["stat", "modifier_type", "value"].has(String(key)):
			out.append("benefit '%s' modifier has an unknown key '%s'" % [id, str(key)])
	if not is_known_stat(str(data.get("stat", ""))):
		out.append("benefit '%s' modifier stat '%s' is not one of max_hp, damage_mult, move_speed, slot_cooldown.<%s>" % [id, str(data.get("stat", "")), "|".join(SLOT_TYPES)])
	if not MODIFIER_TYPES.has(str(data.get("modifier_type", ""))):
		out.append("benefit '%s' modifier_type must be additive or multiplicative" % id)
	if typeof(data.get("value")) not in [TYPE_INT, TYPE_FLOAT]:
		out.append("benefit '%s' modifier value must be a number" % id)
	return out


static func is_known_stat(stat: String) -> bool:
	if STATS_FIXED.has(stat):
		return true
	return stat.begins_with("slot_cooldown.") and SLOT_TYPES.has(stat.substr(14))


## Every benefit definition (the shipped data/meta.json), in file order. Empty when the file is invalid.
static func all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var list: Variant = MetaConfig.get_config().get("benefits", [])
	if typeof(list) == TYPE_ARRAY:
		for item: Variant in (list as Array):
			out.append(item as Dictionary)
	return out


static func ids() -> Array[String]:
	var out: Array[String] = []
	for def: Dictionary in all():
		out.append(String(def["id"]))
	return out


static func has(id: String) -> bool:
	return ids().has(id)


static func get_def(id: String) -> Dictionary:
	for def: Dictionary in all():
		if String(def["id"]) == id:
			return def
	return {}


static func max_rank(id: String) -> int:
	return (get_def(id).get("ranks", []) as Array).size()


## Cost of the next rank above `rank` (0 at the top).
static func next_cost(id: String, rank: int) -> int:
	var costs: Array = get_def(id).get("ranks", [])
	return int(costs[rank]) if rank >= 0 and rank < costs.size() else 0


# ---- ranks and the budget ----

## The rank owned of `id`, clamped to what the data allows (an unknown id, a negative or a too-high saved number never counts).
static func rank_of(ranks: Dictionary, id: String) -> int:
	return clampi(int(ranks.get(id, 0)), 0, max_rank(id))


## Shares the owned ranks hold: the sum of the rank costs paid.
static func held(ranks: Dictionary) -> int:
	var total: int = 0
	for id: String in ids():
		for i in range(rank_of(ranks, id)):
			total += next_cost(id, i)
	return total


static func has_any(ranks: Dictionary) -> bool:
	for id: String in ids():
		if rank_of(ranks, id) > 0:
			return true
	return false


## The shares each saved loadout's passives cost: [{class_id, slot, name, spend}] for every usable loadout that owns a node.
static func loadout_spends(store: LoadoutStore) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if store == null:
		return out
	for class_id: String in CharacterDatabase.ids():
		for slot: int in store.usable_indices(class_id):
			var entry: Dictionary = store.entry(class_id, slot)
			var raw: Variant = entry.get("passive_allocation")
			if raw == null or not PassiveAllocation.shape_problems(raw).is_empty():
				continue
			var allocation: Dictionary = PassiveAllocation.normalised(raw as Dictionary)
			if PassiveAllocation.is_empty(allocation):
				continue
			var spend: int = int(PassiveAllocation.check(allocation, -1)["total"])
			out.append({"class_id": class_id, "slot": slot, "name": String(entry.get("name", "")), "spend": spend})
	return out


## Could the next rank of `id` be bought? {ok, reason, message, loadout, class_id, slot, shortfall, cost}. `reason` is "" when ok, else
## unknown | maxed | wallet | loadout. For "loadout": `loadout` names the first loadout (most over first) that would lose its passives, `shortfall` is how many shares it would be over.
static func can_buy(profile: PlayerProfile, store: LoadoutStore, id: String) -> Dictionary:
	var verdict: Dictionary = {"ok": false, "reason": "", "message": "", "loadout": "", "class_id": "", "slot": -1, "shortfall": 0, "cost": 0}
	if not has(id):
		return _blocked(verdict, "unknown", "no benefit '%s'" % id)
	var rank: int = rank_of(profile.benefit_ranks, id)
	if rank >= max_rank(id):
		return _blocked(verdict, "maxed", "%s is at its top rank" % String(get_def(id)["name"]))
	var cost: int = next_cost(id, rank)
	verdict["cost"] = cost
	var left: int = PassiveAllocation.budget_for(profile)
	if cost > left:
		verdict["shortfall"] = cost - left
		return _blocked(verdict, "wallet", "needs %d shares, %d left to spend (short %d)" % [cost, left, cost - left])
	var after: int = left - cost
	var worst: Dictionary = {}
	for loadout: Dictionary in loadout_spends(store):
		var over: int = int(loadout["spend"]) - after
		if over > 0 and (worst.is_empty() or over > int(worst["shortfall"])):
			worst = {"loadout": String(loadout["name"]), "class_id": String(loadout["class_id"]), "slot": int(loadout["slot"]), "shortfall": over}
	if not worst.is_empty():
		verdict["loadout"] = worst["loadout"]
		verdict["class_id"] = worst["class_id"]
		verdict["slot"] = worst["slot"]
		verdict["shortfall"] = worst["shortfall"]
		return _blocked(verdict, "loadout", "Free %d shares in %s first" % [int(worst["shortfall"]), String(worst["loadout"])])
	verdict["ok"] = true
	return verdict


static func _blocked(verdict: Dictionary, reason: String, message: String) -> Dictionary:
	verdict["reason"] = reason
	verdict["message"] = message
	return verdict


## Buys the next rank of `id` into `profile` (and writes it). Returns can_buy's verdict, plus `written`. Nothing changes when refused.
static func buy(profile: PlayerProfile, store: LoadoutStore, id: String) -> Dictionary:
	var verdict: Dictionary = can_buy(profile, store, id)
	if not bool(verdict["ok"]):
		verdict["written"] = false
		return verdict
	profile.benefit_ranks[id] = rank_of(profile.benefit_ranks, id) + 1
	verdict["written"] = profile.write()
	return verdict


## Refunds the top rank of `id` (always allowed: it only raises the loadouts' budget). {ok, message, written}.
static func refund(profile: PlayerProfile, id: String) -> Dictionary:
	var rank: int = rank_of(profile.benefit_ranks, id)
	if rank <= 0:
		return {"ok": false, "message": "no rank of '%s' to refund" % id, "written": false}
	if rank == 1:
		profile.benefit_ranks.erase(id)
	else:
		profile.benefit_ranks[id] = rank - 1
	return {"ok": true, "message": "", "written": profile.write()}


## Respec: refunds every rank at once (free and global, META.md section 5).
static func respec_all(profile: PlayerProfile) -> Dictionary:
	profile.benefit_ranks = {}
	return {"ok": true, "message": "", "written": profile.write()}


# ---- what the HQ shows ----

## Per benefit {id, name, rule_text, rank, max_rank, next_cost, can_buy, blocked_reason, blocked_loadout, shortfall} (next_cost 0 at the top rank; blocked_reason is the message of
## can_buy, "" when buyable), in file order.
static func rows(profile: PlayerProfile, store: LoadoutStore) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for def: Dictionary in all():
		var id: String = String(def["id"])
		var verdict: Dictionary = can_buy(profile, store, id)
		out.append({
			"id": id, "name": String(def["name"]), "rule_text": String(def["rule_text"]), "rank": rank_of(profile.benefit_ranks, id), "max_rank": max_rank(id),
			"next_cost": next_cost(id, rank_of(profile.benefit_ranks, id)), "can_buy": bool(verdict["ok"]), "blocked_reason": String(verdict["message"]),
			"blocked_loadout": String(verdict["loadout"]), "shortfall": int(verdict["shortfall"]),
		})
	return out


## The budget split: {wallet, held, left} (left = what each loadout can spend).
static func budget_split(profile: PlayerProfile) -> Dictionary:
	return {"wallet": profile.shares_wallet, "held": held(profile.benefit_ranks), "left": PassiveAllocation.budget_for(profile)}


## The player level (META.md section 5): 1 + floor(total shares ever earned / 50). A display number; MD0 owns what scales from it.
static func level_for(shares_total: int) -> int:
	return 1 + maxi(shares_total, 0) / shares_per_level()


static func shares_per_level() -> int:
	var value: int = int(MetaConfig.get_config().get("shares_per_level", DEFAULT_SHARES_PER_LEVEL))
	return value if value > 0 else DEFAULT_SHARES_PER_LEVEL


## {level, shares_total, into_level, per_level, to_next}: progress to the next level.
static func level_info(profile: PlayerProfile) -> Dictionary:
	var per: int = shares_per_level()
	var into: int = maxi(profile.shares_total, 0) % per
	return {"level": level_for(profile.shares_total), "shares_total": profile.shares_total, "into_level": into, "per_level": per, "to_next": per - into}


# ---- the run snapshot ----

## The snapshot a run keeps: one entry per owned benefit {id, name, rank, modifiers: [{stat, modifier_type, value}]} with the per-rank values already multiplied by the rank. Empty for no ranks.
static func snapshot(ranks: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for def: Dictionary in all():
		var id: String = String(def["id"])
		var rank: int = rank_of(ranks, id)
		if rank <= 0:
			continue
		var mods: Array = []
		for mod: Variant in (def["modifiers"] as Array):
			mods.append({"stat": String((mod as Dictionary)["stat"]), "modifier_type": String((mod as Dictionary)["modifier_type"]), "value": float((mod as Dictionary)["value"]) * rank})
		out.append({"id": id, "name": String(def["name"]), "rank": rank, "modifiers": mods})
	return out


## "Benefits applied: health_plan r2, lumbar_support r1" (the one run-start log line). "" for an empty snapshot.
static func applied_line(entries: Array[Dictionary]) -> String:
	if entries.is_empty():
		return ""
	var parts: Array[String] = []
	for entry: Dictionary in entries:
		parts.append("%s r%d" % [String(entry["id"]), int(entry["rank"])])
	return "Benefits applied: " + ", ".join(parts)


## The max HP the snapshot adds once, with the starting HP.
static func max_hp_of(entries: Array) -> float:
	var total: float = 0.0
	for entry: Variant in entries:
		for mod: Variant in ((entry as Dictionary).get("modifiers", []) as Array):
			if String((mod as Dictionary).get("stat", "")) == RunMaxHp.STAT:
				total += float((mod as Dictionary)["value"])
	return total


## Writes the snapshot of `ranks` into a fresh `state` (once, at the run start) and logs the one line. Nothing happens, and nothing prints, for no ranks.
static func apply(state: RunState, ranks: Dictionary) -> void:
	var entries: Array[Dictionary] = snapshot(ranks)
	if entries.is_empty():
		return
	state.benefits = entries
	state.benefit_max_hp = max_hp_of(entries)
	print(applied_line(entries))


## Parses `--benefits=<id>:<rank>+<id>:<rank>` (also "," between pairs) into {id: rank}. {} when the text is malformed (benefit_problems then says why).
static func parse_flag(text: String) -> Dictionary:
	var out: Dictionary = {}
	for part: String in text.replace("+", ",").split(",", false):
		var pieces: PackedStringArray = part.split(":", false)
		if pieces.size() != 2 or not pieces[1].strip_edges().is_valid_int():
			return {}
		out[pieces[0].strip_edges()] = pieces[1].strip_edges().to_int()
	return out


static func flag_problems(ranks: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if ranks.is_empty():
		out.append("--benefits needs <id>:<rank>+<id>:<rank>, as --benefits=%s:2 (known: %s)" % [("health_plan" if has("health_plan") else "<id>"), ", ".join(ids())])
		return out
	for key: Variant in ranks.keys():
		var id: String = String(key)
		if not has(id):
			out.append("--benefits: unknown benefit '%s' (known: %s)" % [id, ", ".join(ids())])
		elif int(ranks[key]) < 1 or int(ranks[key]) > max_rank(id):
			out.append("--benefits: %s rank must be 1 to %d" % [id, max_rank(id)])
	return out


## Reads a saved `benefits` list (RunState.from_dict). Invalid entries are dropped with an error, never half-applied.
static func entries_of(value: Variant) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if typeof(value) != TYPE_ARRAY:
		push_error("RunState.from_dict: 'benefits' must be an array; using none")
		return entries
	for item: Variant in (value as Array):
		var reason: String = entry_problem(item)
		if reason.is_empty():
			var entry: Dictionary = (item as Dictionary).duplicate(true)
			entry["rank"] = int(entry["rank"])  # JSON reads whole numbers as floats
			entries.append(entry)
		else:
			push_error("RunState.from_dict: a 'benefits' entry is invalid (%s); dropped" % reason)
	return entries


static func entry_problem(item: Variant) -> String:
	if typeof(item) != TYPE_DICTIONARY:
		return "not an object"
	var entry: Dictionary = item
	for key: String in ENTRY_KEYS:
		if not entry.has(key):
			return "missing '%s'" % key
	for key: Variant in entry.keys():
		if not ENTRY_KEYS.has(String(key)):
			return "unknown key '%s'" % str(key)
	if typeof(entry["id"]) != TYPE_STRING or typeof(entry["name"]) != TYPE_STRING or not UserJson.is_whole(entry["rank"]) or typeof(entry["modifiers"]) != TYPE_ARRAY:
		return "wrong types"
	for mod: Variant in (entry["modifiers"] as Array):
		var issues: Array[String] = _modifier_problems(String(entry["id"]), mod)
		if not issues.is_empty():
			return issues[0]
	return ""


## Puts a snapshot's modifiers (all but max_hp, which is run-level) on a player's StatModifiers, ids "benefit:<id>:<n>" so applying twice replaces.
static func apply_to_player(entries: Array, mods: StatModifiers) -> void:
	for entry: Variant in entries:
		var list: Array = (entry as Dictionary)["modifiers"]
		for i in range(list.size()):
			var mod: Dictionary = list[i]
			if String(mod["stat"]) == RunMaxHp.STAT:
				continue
			mods.add_modifier(String(mod["stat"]), "benefit:%s:%d" % [String((entry as Dictionary)["id"]), i], String(mod["modifier_type"]), float(mod["value"]))
