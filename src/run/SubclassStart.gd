class_name SubclassStart
extends RefCounted
## SC1a: the run's subclasses (BUILD_DEPTH 15.1). `RunState.subclasses` is {class: id, element: id} (a side is absent until picked) and `RunState.subclass_passives` is the snapshot
## of each held subclass's passive, one entry per subclass: {id, subclass, side, pool, name, rule_text, modifiers, triggers}, plus `steal` when the subclass has one (SC3c: snapshotted like the passive,
## so a resumed run keeps the steal it started with even if the data changed). The passive runs like a tree entry (RunController runs it in
## the PassiveRules manager) but lives in its own list: not a relic, not in `state.passives`, in no relic cap, median or tree budget. A run holding none is exactly today's run.
## `grant` is the one way a subclass enters a run (the debug flag now, the post-boss pick in SC1b); it never touches a profile.

const ENTRY_KEYS: Array[String] = ["id", "subclass", "side", "pool", "name", "rule_text", "modifiers", "triggers"]
## Keys an entry may have. Never required, so a save from before SC3c loads.
const OPTIONAL_KEYS: Array[String] = ["steal"]


## "" when `subclass_id` can be granted to `state` now, else why not (unknown id, a side already taken).
static func grant_problem(state: RunState, subclass_id: String) -> String:
	if not SubclassDatabase.has_subclass(subclass_id):
		return "unknown subclass '%s' (known: %s)" % [subclass_id, ", ".join(SubclassDatabase.ids()) if not SubclassDatabase.ids().is_empty() else "none yet"]
	var side: String = SubclassDatabase.side_of(subclass_id)
	if side == "class":
		var parent: String = String(SubclassDatabase.get_subclass(subclass_id).get("parent", ""))
		var own: String = CharacterDatabase.class_pool(state.character_id)
		if parent != own:
			return "subclass '%s' belongs to the '%s' class, not this run's class '%s' (%s)" % [subclass_id, parent, state.character_id, own]
	if state.subclasses.has(side):
		return "'%s' and '%s' are both %s subclasses; a run holds one per side" % [String(state.subclasses[side]), subclass_id, side]
	return ""


## Problems (empty = fine) with a whole list: each id known and no two on one side. Nothing is granted.
static func list_problems(ids: Array[String]) -> Array[String]:
	var problems: Array[String] = []
	var taken: Dictionary = {}
	for id: String in ids:
		if not SubclassDatabase.has_subclass(id):
			problems.append("unknown subclass '%s' (known: %s)" % [id, ", ".join(SubclassDatabase.ids()) if not SubclassDatabase.ids().is_empty() else "none yet"])
			continue
		var side: String = SubclassDatabase.side_of(id)
		if taken.has(side):
			problems.append("'%s' and '%s' are both %s subclasses; a run holds one per side" % [String(taken[side]), id, side])
		taken[side] = id
	return problems


## Gives `state` the subclass: records the side and snapshots its passive. Returns the problem (nothing changed) or "".
static func grant(state: RunState, subclass_id: String) -> String:
	var problem: String = grant_problem(state, subclass_id)
	if not problem.is_empty():
		return problem
	var sub: Dictionary = SubclassDatabase.get_subclass(subclass_id)
	var passive: Dictionary = sub["passive"]
	state.subclasses[String(sub["side"])] = subclass_id
	var entry: Dictionary = {
		"id": SubclassDatabase.relic_id(subclass_id), "subclass": subclass_id, "side": String(sub["side"]), "pool": String(sub["pool"]), "name": String(sub["display_name"]), "rule_text": String(passive["rule_text"]),
		"modifiers": (passive["modifiers"] as Array).duplicate(true), "triggers": (passive["triggers"] as Array).duplicate(true),
	}
	if sub.has("steal"):
		entry["steal"] = (sub["steal"] as Dictionary).duplicate(true)
	state.subclass_passives.append(entry)
	return ""


## The card pools a run opens to by holding its subclasses (the pool ids, class side first). [] with none.
static func held_pools(state: RunState) -> Array[String]:
	var pools: Array[String] = []
	for side: String in SubclassDatabase.SIDES:
		for entry: Dictionary in state.subclass_passives:
			if String(entry["side"]) == side and not pools.has(String(entry["pool"])):
				pools.append(String(entry["pool"]))
	return pools


## The owned pools plus the held subclass pools: what a card offer and the merchant draw from (the gate of BUILD_DEPTH 15.1).
static func pools_for(state: RunState, owned_pools: Array) -> Array:
	var all: Array = owned_pools.duplicate()
	for pool: String in held_pools(state):
		if not all.has(pool):
			all.append(pool)
	return all


## What the held subclasses steal, from the snapshot: {pools: [ids], slots: n}, or {} with none.
static func steal_of(state: RunState) -> Dictionary:
	var pools: Array[String] = []
	var slots: int = 0
	for entry: Dictionary in state.subclass_passives:
		if not entry.has("steal"):
			continue
		var block: Dictionary = entry["steal"]
		slots += int(block["slots"])
		for pool: Variant in (block["pools"] as Array):
			if not pools.has(String(pool)):
				pools.append(String(pool))
	return {} if slots <= 0 else {"pools": pools, "slots": slots}


## The relic-format dictionary a snapshot entry runs as.
static func relic_of(entry: Dictionary) -> Dictionary:
	return {
		"id": String(entry["id"]), "name": String(entry["name"]), "pool": "neutral", "rarity": "tier1", "sources": ["starter"], "keywords": [],
		"modifiers": entry["modifiers"], "triggers": entry["triggers"], "rule_text": String(entry["rule_text"]), "flavor_text": "",
	}


## "" when `item` is a sound snapshot entry, else why not.
static func entry_problem(item: Variant) -> String:
	if typeof(item) != TYPE_DICTIONARY:
		return "not an object"
	var entry: Dictionary = item
	for key: String in ENTRY_KEYS:
		if not entry.has(key):
			return "missing '%s'" % key
	for key: Variant in entry.keys():
		if not ENTRY_KEYS.has(String(key)) and not OPTIONAL_KEYS.has(String(key)):
			return "unknown key '%s'" % str(key)
	for key: String in ["id", "subclass", "side", "pool", "name", "rule_text"]:
		if typeof(entry[key]) != TYPE_STRING:
			return "'%s' is not text" % key
	if not SubclassDatabase.SIDES.has(String(entry["side"])):
		return "unknown side"
	if typeof(entry["modifiers"]) != TYPE_ARRAY or typeof(entry["triggers"]) != TYPE_ARRAY:
		return "modifiers and triggers must be arrays"
	if entry.has("steal"):
		var steal_problems: Array[String] = SubclassDatabase.steal_shape_problems(entry["steal"])
		if not steal_problems.is_empty():
			return "; ".join(steal_problems)
	var problems: Array[String] = RelicSchema.validate(relic_of(entry), "")
	return "; ".join(problems) if not problems.is_empty() else ""


## Reads saved `subclass_passives` (RunState.from_dict): bad entries are dropped with an error, one entry per side kept.
static func entries_of(value: Variant) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if typeof(value) != TYPE_ARRAY:
		push_error("RunState.from_dict: 'subclass_passives' must be an array; using none")
		return entries
	var sides: Dictionary = {}
	for item: Variant in (value as Array):
		var reason: String = entry_problem(item)
		if not reason.is_empty():
			push_error("RunState.from_dict: a 'subclass_passives' entry is invalid (%s); dropped" % reason)
		elif sides.has(String((item as Dictionary)["side"])):
			push_error("RunState.from_dict: two 'subclass_passives' entries on one side; the second is dropped")
		else:
			sides[String((item as Dictionary)["side"])] = true
			entries.append((item as Dictionary).duplicate(true))
	return entries


## Reads saved `subclasses`: {side: id}. Anything else is dropped with an error. Ids are not checked against the data (the snapshot is what runs, like `passives`).
static func held_of(value: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(value) != TYPE_DICTIONARY:
		push_error("RunState.from_dict: 'subclasses' must be an object; using none")
		return out
	for key: Variant in (value as Dictionary).keys():
		var entry: Variant = (value as Dictionary)[key]
		if typeof(key) == TYPE_STRING and SubclassDatabase.SIDES.has(String(key)) and typeof(entry) == TYPE_STRING and not String(entry).is_empty():
			out[String(key)] = String(entry)
		else:
			push_error("RunState.from_dict: 'subclasses' entry '%s' is not a side (class or element) with a subclass id; dropped" % str(key))
	return out
