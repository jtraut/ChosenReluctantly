class_name RelicSchema
extends RefCounted
## Pure validation of one relic file (data/relics/<id>.json), BUILD_DEPTH 4.2: returns problems as strings (empty =
## valid) and never logs, so tests can feed it bad data. RelicDatabase is the loader that logs.
##
## Also the single place that knows the relay events a trigger can listen to, what each carries, and which filter keys
## each event understands (EVENTS). RelicManager reads the same table, so the validator and the matcher cannot drift.

const RARITIES: Array[String] = ["tier1", "tier2", "tier3", "boss"]
const SOURCES: Array[String] = ["elite", "relic_room", "merchant", "mini_boss", "curse_room", "buff_room", "boss", "starter", "event", "altar"]
const BOSS_SOURCE := "mini_boss"
const TOP_KEYS: Array[String] = ["id", "name", "pool", "rarity", "sources", "keywords", "modifiers", "triggers", "rule_text", "flavor_text", "sacrifice_cost", "attack_override"]
## `condition` (BD3b-C2): one caster condition (EffectCondition) checked when the event matches. While false the trigger neither counts the match (every_nth)
## nor starts its internal cooldown, so "three Fire casts in 4 s, then 8 s quiet" is data.
const TRIGGER_KEYS: Array[String] = ["event", "filter", "at", "internal_cooldown", "cooldown_group", "condition", "effects"]
const MODIFIER_KEYS: Array[String] = ["stat", "modifier_type", "value", "per_run_stat", "per", "condition"]
## Run stats a modifier may scale by (MAP2-B): the modifier's value is multiplied by floor(stat / per). RunController feeds the values.
const RUN_STATS: Array[String] = ["gold_spent_merchant"]
## SC2b2: the event a manager raises itself every PROXIMITY_TICK_INTERVAL seconds, only while a trigger listens to it. Pair it with an `enemies_within` trigger `condition` and an `internal_cooldown`.
const PROXIMITY_TICK := "proximity_tick"
const AT_PLAYER := "player"
const AT_EVENT_POSITION := "event_position"
const AT_EVENT_TARGET := "event_target"
## BD3b-B: only for an event that carries a path (dash_ended: the start and the end). A zone effect at the path is a line laid from the
## start to the end; its `length` in data is a placeholder the path replaces. Any other effect there is placed at the path's end.
const AT_EVENT_PATH := "event_path"
## BD3b-C2: only for an event that names who caused it (player_damaged): the effects land on that attacker (a status goes on it, and a placed
## effect is centred on it). It is the cause, where event_target is the one hit.
const AT_ATTACKER := "attacker"
const AT_VALUES: Array[String] = [AT_PLAYER, AT_EVENT_POSITION, AT_EVENT_TARGET, AT_EVENT_PATH, AT_ATTACKER]
const MAX_INTERNAL_COOLDOWN := 600.0
const MAX_EVERY_NTH := 100
const MAX_RULE_TEXT_LENGTH := 120
const MIN_SACRIFICE_COST := 1
const MAX_SACRIFICE_COST := 2
const KINDS: Array[String] = ["hit", "echo", "dot"]
const TEAMS: Array[String] = ["enemy", "player"]
const ATTACK_IDS: Array[String] = ["light", "heavy"]

## What a filter key means (the value type), shared by the events that accept it.
##   string_list: a string or an array of strings, any of which may match.
const FILTER_KINDS: Dictionary = {
	"origin": "origin", "damage_type": "string_list", "kind": "kind", "target_team": "team", "target_has_status": "status",
	"status_id": "status", "reason": "reason", "slot_type": "slot_type", "card_id": "string_list", "tag": "tag",
	"attack_id": "attack", "shape": "shape", "room_type": "string_list", "min_amount": "number",
	"allow_relic_origin": "bool", "every_nth": "nth", "melee": "bool",
}

## Per event: `filter` (accepted filter keys), `position` (it has a place an effect can happen at), `target` (it names a
## combatant the effect can be aimed at), `origin` (it carries who caused it) and, optionally, `path` (it has a start and an end), `attacker` (it names the node that caused it) and `amount` (it carries an amount, for a `scale` by event_amount). `allow_relic_origin` and `every_nth` are accepted by every event.
const EVENTS: Dictionary = {
	"hit_landed": {"filter": ["origin", "damage_type", "kind", "target_team", "target_has_status", "min_amount", "tag", "slot_type"], "position": true, "target": true, "origin": true, "amount": true},
	"enemy_killed": {"filter": ["origin", "target_has_status"], "position": true, "target": true, "origin": true},
	"status_applied": {"filter": ["origin", "status_id", "target_team"], "position": true, "target": true, "origin": true},
	"status_ended": {"filter": ["origin", "status_id", "reason", "target_team"], "position": true, "target": true, "origin": true},
	"card_cast": {"filter": ["slot_type", "card_id", "tag"], "position": false, "target": false, "origin": false},
	"attack_fired": {"filter": ["attack_id"], "position": true, "target": false, "origin": false},
	"dash_ended": {"filter": ["card_id"], "position": true, "target": false, "origin": false, "path": true},
	"dash_passed_through": {"filter": ["card_id"], "position": true, "target": false, "origin": false},
	"dash_passed_enemy": {"filter": ["card_id"], "position": true, "target": true, "origin": false},  # SC3a: once per enemy passed
	"player_damaged": {"filter": ["origin", "min_amount", "melee"], "position": false, "target": false, "origin": true, "attacker": true, "amount": true},
	"zone_started": {"filter": ["shape"], "position": true, "target": false, "origin": false},
	"zone_ended": {"filter": ["shape"], "position": true, "target": false, "origin": false},
	"proximity_tick": {"filter": [], "position": true, "target": false, "origin": false},  # SC2b2: not a relay signal; RelicManager raises it on a cheap tick
	"room_started": {"filter": ["room_type"], "position": false, "target": false, "origin": false},
	"room_cleared": {"filter": ["room_type"], "position": false, "target": false, "origin": false},
}

static var _origin_pattern: RegEx = null


static func event_ids() -> Array:
	return EVENTS.keys()


static func is_known_event(event_id: String) -> bool:
	return EVENTS.has(event_id)


## True when the event carries an origin (so the recursion guard applies to it).
static func event_has_origin(event_id: String) -> bool:
	return bool((EVENTS.get(event_id, {}) as Dictionary).get("origin", false))


static func validate(data: Variant, expected_id: String = "") -> Array[String]:
	var errors: Array[String] = []
	if typeof(data) != TYPE_DICTIONARY:
		errors.append("a relic file must be a JSON object")
		return errors
	var relic: Dictionary = data
	for key: Variant in relic.keys():
		if not TOP_KEYS.has(String(key)):
			errors.append("unknown key '%s'" % str(key))
	_validate_identity(relic, expected_id, errors)
	_validate_pool(relic, errors)
	_validate_rarity_and_sources(relic, errors)
	if relic.has("sacrifice_cost"):
		var cost: Variant = relic["sacrifice_cost"]
		if not _is_whole(cost) or int(cost) < MIN_SACRIFICE_COST or int(cost) > MAX_SACRIFICE_COST:
			errors.append("sacrifice_cost must be a whole number from %d to %d" % [MIN_SACRIFICE_COST, MAX_SACRIFICE_COST])
	_validate_keywords(relic, errors)
	var override_count: int = _validate_attack_override(relic, errors)
	var modifiers_count: int = _validate_modifiers(relic, errors)
	var triggers_count: int = _validate_triggers(relic, errors)
	if modifiers_count == 0 and triggers_count == 0 and override_count == 0 and not _has_problem_in(errors, "modifiers") and not _has_problem_in(errors, "triggers"):
		errors.append("a relic needs at least one modifier or trigger")
	return errors


static func _has_problem_in(errors: Array[String], prefix: String) -> bool:
	for error: String in errors:
		if error.begins_with(prefix):
			return true
	return false


static func _validate_identity(relic: Dictionary, expected_id: String, errors: Array[String]) -> void:
	var id: Variant = relic.get("id")
	if typeof(id) != TYPE_STRING or String(id).is_empty():
		errors.append("'id' must be a non-empty string")
	elif expected_id != "" and String(id) != expected_id:
		errors.append("'id' is '%s' but the file name says '%s'" % [String(id), expected_id])
	elif not String(id).is_valid_identifier():
		errors.append("'id' must be letters, digits and underscores only")
	for field: String in ["name"]:
		if typeof(relic.get(field)) != TYPE_STRING or String(relic[field]).is_empty():
			errors.append("'%s' must be a non-empty string" % field)
	if typeof(relic.get("flavor_text")) != TYPE_STRING:
		errors.append("'flavor_text' must be a string")
	# The plain rule in one line, for the HUD chip and the pause list (BD2-B). Required: a relic with no stated rule is unreadable.
	var rule: Variant = relic.get("rule_text")
	if typeof(rule) != TYPE_STRING or String(rule).strip_edges().is_empty():
		errors.append("'rule_text' must be a non-empty string (the rule in one plain line)")
	elif String(rule).contains("\n") or String(rule).length() > MAX_RULE_TEXT_LENGTH:
		errors.append("'rule_text' must be one line of at most %d characters" % MAX_RULE_TEXT_LENGTH)


## SC2b1: optional `attack_override` {light: <name>, heavy: <name>}: names in data/attacks.json "attack_overrides" whose "slot" matches the key. At least one key. Returns how many keys it has.
static func _validate_attack_override(relic: Dictionary, errors: Array[String]) -> int:
	if not relic.has("attack_override"):
		return 0
	if typeof(relic["attack_override"]) != TYPE_DICTIONARY or (relic["attack_override"] as Dictionary).is_empty():
		errors.append("attack_override must be an object {light, heavy} with at least one key")
		return 0
	var block: Dictionary = relic["attack_override"]
	for key: Variant in block.keys():
		var slot: String = String(key)
		if not AttackDatabase.SLOTS.has(slot):
			errors.append("attack_override: unknown key '%s' (use light or heavy)" % slot)
		elif typeof(block[key]) != TYPE_STRING or not AttackDatabase.has_override(String(block[key])):
			errors.append("attack_override.%s: '%s' is not an entry in attacks.json attack_overrides" % [slot, str(block[key])])
		elif AttackDatabase.override_slot(String(block[key])) != slot:
			errors.append("attack_override.%s: '%s' is an override for the %s slot" % [slot, String(block[key]), AttackDatabase.override_slot(String(block[key]))])
	return block.size()


static func _validate_pool(relic: Dictionary, errors: Array[String]) -> void:
	var pool: Variant = relic.get("pool")
	if typeof(pool) != TYPE_STRING or not PoolDatabase.has(String(pool)):
		errors.append("pool must be one of %s" % [PoolDatabase.known_ids()])


static func _validate_rarity_and_sources(relic: Dictionary, errors: Array[String]) -> void:
	var rarity: Variant = relic.get("rarity")
	var rarity_ok: bool = typeof(rarity) == TYPE_STRING and RARITIES.has(String(rarity))
	if not rarity_ok:
		errors.append("rarity must be one of %s" % [RARITIES])
	var sources: Variant = relic.get("sources")
	if typeof(sources) != TYPE_ARRAY or (sources as Array).is_empty():
		errors.append("sources must be a non-empty array of %s" % [SOURCES])
		return
	var seen: Dictionary = {}
	for source: Variant in (sources as Array):
		if typeof(source) != TYPE_STRING or not SOURCES.has(String(source)):
			errors.append("unknown source '%s' (known: %s)" % [str(source), SOURCES])
		elif seen.has(source):
			errors.append("source '%s' is listed twice" % String(source))
		else:
			seen[source] = true
	if rarity_ok and String(rarity) == "boss":
		for source: Variant in seen.keys():
			if String(source) != BOSS_SOURCE:
				errors.append("a boss-rarity relic can only have the source '%s', not '%s'" % [BOSS_SOURCE, String(source)])


static func _validate_keywords(relic: Dictionary, errors: Array[String]) -> void:
	if not relic.has("keywords"):
		return
	var keywords: Variant = relic["keywords"]
	if typeof(keywords) != TYPE_ARRAY:
		errors.append("'keywords' must be an array of tags")
		return
	var seen: Dictionary = {}
	for keyword: Variant in (keywords as Array):
		if typeof(keyword) != TYPE_STRING or not CardTags.is_known_tag(String(keyword)):
			errors.append("unknown keyword '%s'" % str(keyword))
		elif seen.has(keyword):
			errors.append("keyword '%s' is listed twice" % String(keyword))
		else:
			seen[keyword] = true


## Returns how many modifiers there are (problems go to `errors`).
static func _validate_modifiers(relic: Dictionary, errors: Array[String]) -> int:
	if not relic.has("modifiers"):
		return 0
	var modifiers: Variant = relic["modifiers"]
	if typeof(modifiers) != TYPE_ARRAY:
		errors.append("modifiers must be an array")
		return 0
	var list: Array = modifiers
	for i in range(list.size()):
		var entry: Variant = list[i]
		if typeof(entry) != TYPE_DICTIONARY:
			errors.append("modifiers[%d] must be an object {stat, modifier_type, value}" % i)
			continue
		var modifier: Dictionary = entry
		for key: Variant in modifier.keys():
			if not MODIFIER_KEYS.has(String(key)):
				errors.append("modifiers[%d]: unknown key '%s' (a relic modifier has no duration or charges)" % [i, str(key)])
		var stat: Variant = modifier.get("stat")
		if typeof(stat) != TYPE_STRING or String(stat).is_empty():
			errors.append("modifiers[%d].stat must be a non-empty string" % i)
		if typeof(modifier.get("modifier_type")) != TYPE_STRING or not [StatModifiers.ADDITIVE, StatModifiers.MULTIPLICATIVE].has(String(modifier["modifier_type"])):
			errors.append("modifiers[%d].modifier_type must be '%s' or '%s'" % [i, StatModifiers.ADDITIVE, StatModifiers.MULTIPLICATIVE])
		if modifier.has("per_run_stat") != modifier.has("per"):
			errors.append("modifiers[%d]: 'per_run_stat' and 'per' go together" % i)
		elif modifier.has("per_run_stat"):
			if typeof(modifier["per_run_stat"]) != TYPE_STRING or not RUN_STATS.has(String(modifier["per_run_stat"])):
				errors.append("modifiers[%d].per_run_stat must be one of %s" % [i, RUN_STATS])
			if not _is_whole(modifier["per"]) or int(modifier["per"]) < 1:
				errors.append("modifiers[%d].per must be a whole number from 1" % i)
		if modifier.has("condition"):
			var cond: Variant = modifier["condition"]
			if typeof(cond) != TYPE_DICTIONARY or String((cond as Dictionary).get("type", "")) != EffectCondition.ENEMIES_WITHIN:
				errors.append("modifiers[%d].condition must be an enemies_within condition {type, radius, count} (the only kind checked on a tick)" % i)
			else:
				for problem: String in EffectCondition.validate(cond, ""):
					errors.append("modifiers[%d].condition: %s" % [i, problem])
			if typeof(stat) == TYPE_STRING and String(stat) == RunMaxHp.STAT:
				errors.append("modifiers[%d]: max_hp cannot be conditional" % i)
		if typeof(stat) == TYPE_STRING and String(stat) == RunMaxHp.STAT:
			# HP1: a run-level stat (RunMaxHp), added once when the relic is gained: whole, positive, additive, never scaled by a run stat.
			if String(modifier.get("modifier_type", "")) != StatModifiers.ADDITIVE or modifier.has("per_run_stat"):
				errors.append("modifiers[%d]: max_hp must be an additive modifier with no per_run_stat" % i)
			if not (_is_number(modifier.get("value")) and float(modifier["value"]) == floorf(float(modifier["value"])) and float(modifier["value"]) >= 1.0 and float(modifier["value"]) <= float(EffectTemplates.MAX_GAIN_MAX_HP)):
				errors.append("modifiers[%d].value of max_hp must be a whole number from 1 to %d" % [i, EffectTemplates.MAX_GAIN_MAX_HP])
			continue
		if not _is_number(modifier.get("value")):
			errors.append("modifiers[%d].value must be a number" % i)
		elif typeof(stat) == TYPE_STRING:
			# The same buff rules cards follow (the status_damage_mult floor, the cooldown-skip shape), with a stand-in duration.
			var as_buff: Dictionary = {"stat": stat, "modifier_type": modifier.get("modifier_type", ""), "value": modifier["value"], "duration": 1.0}
			for problem: String in EffectTemplates.validate_params("buff", as_buff):
				errors.append("modifiers[%d]: %s" % [i, problem])
	return list.size()


## Returns how many triggers there are (problems go to `errors`).
static func _validate_triggers(relic: Dictionary, errors: Array[String]) -> int:
	if not relic.has("triggers"):
		return 0
	var triggers: Variant = relic["triggers"]
	if typeof(triggers) != TYPE_ARRAY:
		errors.append("triggers must be an array")
		return 0
	var list: Array = triggers
	for i in range(list.size()):
		var entry: Variant = list[i]
		if typeof(entry) != TYPE_DICTIONARY:
			errors.append("triggers[%d] must be an object" % i)
			continue
		_validate_trigger(entry, i, errors)
	return list.size()


## BD3b-B: problems with one trigger written in the relic trigger format (empty = fine). Public for a buff's `triggers` block
## (EffectTemplates), which uses the same format; `index` only labels the messages ("triggers[0]").
static func validate_trigger(trigger: Variant, index: int) -> Array[String]:
	var errors: Array[String] = []
	if typeof(trigger) != TYPE_DICTIONARY:
		errors.append("triggers[%d] must be an object" % index)
		return errors
	_validate_trigger(trigger, index, errors)
	return errors


static func _validate_trigger(trigger: Dictionary, index: int, errors: Array[String]) -> void:
	var label: String = "triggers[%d]" % index
	for key: Variant in trigger.keys():
		if not TRIGGER_KEYS.has(String(key)):
			errors.append("%s: unknown key '%s'" % [label, str(key)])
	var event_id: Variant = trigger.get("event")
	var event_known: bool = typeof(event_id) == TYPE_STRING and EVENTS.has(String(event_id))
	if not event_known:
		errors.append("%s.event must be one of %s" % [label, EVENTS.keys()])
	var filter: Variant = trigger.get("filter", {})
	if typeof(filter) != TYPE_DICTIONARY:
		errors.append("%s.filter must be an object" % label)
	elif event_known:
		_validate_filter(filter, String(event_id), label, errors)
	if trigger.has("at"):
		var at: Variant = trigger["at"]
		if typeof(at) != TYPE_STRING or not AT_VALUES.has(String(at)):
			errors.append("%s.at must be one of %s" % [label, AT_VALUES])
		elif event_known:
			var spec: Dictionary = EVENTS[String(event_id)]
			if String(at) == AT_EVENT_POSITION and not bool(spec["position"]):
				errors.append("%s: the event '%s' has no position, so 'at' cannot be event_position" % [label, String(event_id)])
			if String(at) == AT_EVENT_TARGET and not bool(spec["target"]):
				errors.append("%s: the event '%s' has no target, so 'at' cannot be event_target" % [label, String(event_id)])
			if String(at) == AT_ATTACKER and not bool(spec.get("attacker", false)):
				errors.append("%s: the event '%s' has no attacker, so 'at' cannot be attacker" % [label, String(event_id)])
			if String(at) == AT_EVENT_PATH and not bool(spec.get("path", false)):
				errors.append("%s: the event '%s' has no path, so 'at' cannot be event_path" % [label, String(event_id)])
	if trigger.has("condition"):
		var trigger_condition: Variant = trigger["condition"]
		if typeof(trigger_condition) == TYPE_DICTIONARY and EffectCondition.is_target_condition(trigger_condition):
			errors.append("%s.condition: a trigger condition is about the caster, not a target" % label)
		else:
			for problem: String in EffectCondition.validate(trigger_condition, ""):
				errors.append("%s.condition: %s" % [label, problem])
	if trigger.has("internal_cooldown"):
		var cooldown: Variant = trigger["internal_cooldown"]
		if not _is_number(cooldown) or float(cooldown) < 0.0 or float(cooldown) > MAX_INTERNAL_COOLDOWN:
			errors.append("%s.internal_cooldown must be a number from 0 to %s" % [label, str(MAX_INTERNAL_COOLDOWN)])
	if trigger.has("cooldown_group"):
		var group: Variant = trigger["cooldown_group"]
		if typeof(group) != TYPE_STRING or String(group).is_empty():
			errors.append("%s.cooldown_group must be a non-empty string" % label)
		elif not trigger.has("internal_cooldown"):
			errors.append("%s.cooldown_group needs an internal_cooldown to share" % label)
	var effects: Variant = trigger.get("effects")
	if typeof(effects) != TYPE_ARRAY or (effects as Array).is_empty():
		errors.append("%s.effects must be a non-empty array" % label)
		return
	var effect_errors: Array[String] = []
	for j in range((effects as Array).size()):
		var max_hp_entry: Variant = (effects as Array)[j]
		if typeof(max_hp_entry) == TYPE_DICTIONARY and String((max_hp_entry as Dictionary).get("template", "")) == RunMaxHp.EFFECT:
			if not (event_known and String(event_id) == "room_cleared"):
				effect_errors.append("effects[%d]: gain_max_hp only works on the event room_cleared (the run applies it when a room is cleared)" % j)
		CardSchema.validate_effect_entry((effects as Array)[j], j, effect_errors)
		var scale_entry: Variant = (effects as Array)[j]
		if typeof(scale_entry) == TYPE_DICTIONARY and typeof((scale_entry as Dictionary).get("scale")) == TYPE_DICTIONARY and String(((scale_entry as Dictionary)["scale"] as Dictionary).get("by", "")) == EffectScale.EVENT_AMOUNT:
			if not event_known or not bool((EVENTS[String(event_id)] as Dictionary).get("amount", false)):
				effect_errors.append("effects[%d]: a scale by event_amount needs an event that carries an amount (%s)" % [j, str(_events_with("amount"))])
		# A buff inside a trigger may not carry triggers of its own: a buff's triggers are live only while the buff lasts, and a trigger
		# that starts new ones would make the chain unbounded by data.
		var entry: Variant = (effects as Array)[j]
		if typeof(entry) == TYPE_DICTIONARY and String((entry as Dictionary).get("template", "")) == "buff":
			var entry_params: Variant = (entry as Dictionary).get("params", {})
			if typeof(entry_params) == TYPE_DICTIONARY and (entry_params as Dictionary).has("triggers"):
				effect_errors.append("effects[%d] (buff): a buff inside a trigger cannot carry 'triggers'" % j)
		if String(trigger.get("at", "")) == AT_EVENT_PATH and typeof(entry) == TYPE_DICTIONARY and String((entry as Dictionary).get("template", "")) == "zone":
			var zone_params: Variant = (entry as Dictionary).get("params", {})
			if typeof(zone_params) == TYPE_DICTIONARY and String((zone_params as Dictionary).get("shape", "")) != ZoneShape.LINE:
				effect_errors.append("effects[%d] (zone): at event_path a zone must be a line (it is laid from the path's start to its end)" % j)
	for problem: String in effect_errors:
		errors.append("%s: %s" % [label, problem])


static func _events_with(key: String) -> Array:
	var ids: Array = []
	for id: Variant in EVENTS.keys():
		if bool((EVENTS[id] as Dictionary).get(key, false)):
			ids.append(id)
	return ids


static func _validate_filter(filter: Dictionary, event_id: String, label: String, errors: Array[String]) -> void:
	var allowed: Array = (EVENTS[event_id] as Dictionary)["filter"]
	for key: Variant in filter.keys():
		var name: String = String(key)
		if name == "allow_relic_origin" or name == "every_nth":
			if name == "allow_relic_origin" and not event_has_origin(event_id):
				errors.append("%s.filter: '%s' means nothing for the event '%s' (it carries no origin)" % [label, name, event_id])
		elif not allowed.has(name):
			errors.append("%s.filter: unknown key '%s' for the event '%s' (known: %s)" % [label, name, event_id, allowed + ["allow_relic_origin", "every_nth"]])
			continue
		for problem: String in _filter_value_problems(name, filter[key]):
			errors.append("%s.filter.%s: %s" % [label, name, problem])


## Problems with one filter value (empty = fine).
static func _filter_value_problems(key: String, value: Variant) -> Array[String]:
	var errors: Array[String] = []
	var kind: String = String(FILTER_KINDS.get(key, ""))
	match kind:
		"bool":
			if typeof(value) != TYPE_BOOL:
				errors.append("must be true or false")
		"number":
			if not _is_number(value) or float(value) < 0.0:
				errors.append("must be a number from 0")
		"nth":
			if not _is_whole(value) or int(value) < 2 or int(value) > MAX_EVERY_NTH:
				errors.append("must be a whole number from 2 to %d" % MAX_EVERY_NTH)
		_:
			var items: Array = []
			if typeof(value) == TYPE_STRING:
				items = [value]
			elif typeof(value) == TYPE_ARRAY and not (value as Array).is_empty():
				items = value
			if items.is_empty():
				errors.append("must be a text value or a non-empty list of them")
				return errors
			for item: Variant in items:
				if typeof(item) != TYPE_STRING or String(item).is_empty():
					errors.append("'%s' is not a text value" % str(item))
				elif not _known_value(kind, String(item)):
					errors.append("'%s' is not a known %s" % [String(item), kind])
	return errors


static func _known_value(kind: String, value: String) -> bool:
	match kind:
		"origin":
			return origin_pattern().search(value) != null
		"kind":
			return KINDS.has(value)
		"team":
			return TEAMS.has(value)
		"status":
			return StatusDatabase.has_status(value)
		"reason":
			return CombatEventsRelay.STATUS_END_REASONS.has(value)
		"slot_type":
			return SlotTypeDatabase.has(value)
		"tag":
			return CardTags.is_known_tag(value)
		"attack":
			return ATTACK_IDS.has(value)
	return true


## An origin filter: light, heavy, enemy, or card:/status:/relic: followed by an id or * (any).
static func origin_pattern() -> RegEx:
	if _origin_pattern == null:
		_origin_pattern = RegEx.new()
		_origin_pattern.compile("^(light|heavy|enemy|(card|status|relic):(\\*|[A-Za-z0-9_]+))$")
	return _origin_pattern


## True when `origin` (an event's) matches `pattern` (a filter's): equal, or "card:*" style for any id of that prefix.
static func origin_matches(pattern: String, origin: String) -> bool:
	if pattern == origin:
		return true
	if pattern.ends_with(":*"):
		return origin.begins_with(pattern.trim_suffix("*"))
	return false


static func _is_number(value: Variant) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and not is_nan(float(value)) and not is_inf(float(value))


static func _is_whole(value: Variant) -> bool:
	return _is_number(value) and float(value) == floorf(float(value))
