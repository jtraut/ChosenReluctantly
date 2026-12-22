class_name StatCaps
extends RefCounted
## STAT1a: the player stat table (data/stats.json) and the ONE place a stat's floor, cap and soft cap are applied, when a
## final value is read. No call site clamps a capped stat itself: it asks `final()` (or `limit()` for a raw number).
## Pure reads: nothing here draws from an RNG.

const PATH := "res://data/stats.json"
const KINDS: Array[String] = ["absolute", "ratio"]
const GROUPS: Array[String] = ["Offence", "Speed", "Defence", "Utility"]
const UNITS: Array[String] = ["percent", "points", "count", "seconds"]
const STAT_KEYS: Array[String] = ["id", "name", "group", "kind", "base", "floor", "cap", "soft_cap", "enforced", "unit", "pattern", "base_source", "cap_note"]
const READOUT_KEYS: Array[String] = ["crit", "evade"]

static var _loaded: bool = false
static var _stats: Dictionary = {}  # id -> entry
static var _order: Array[String] = []
static var _readouts: Dictionary = {}
static var _problems: Array[String] = []


## Problems in a parsed stats file (an empty list = valid). Pure, so tests feed it fixtures.
static func validate(config: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(config) != TYPE_DICTIONARY:
		errors.append("stats file must be a JSON object")
		return errors
	var dict: Dictionary = config
	var list: Variant = dict.get("stats")
	if typeof(list) != TYPE_ARRAY or (list as Array).is_empty():
		errors.append("'stats' must be a non-empty array")
		return errors
	var seen: Dictionary = {}
	for entry_value: Variant in (list as Array):
		if typeof(entry_value) != TYPE_DICTIONARY:
			errors.append("every stat must be an object")
			continue
		var entry: Dictionary = entry_value
		var id: String = String(entry.get("id", ""))
		var where: String = "stat '%s'" % id
		if id.is_empty():
			errors.append("a stat has no id")
			continue
		if seen.has(id):
			errors.append("%s is listed twice" % where)
		seen[id] = true
		for key: Variant in entry.keys():
			if not STAT_KEYS.has(String(key)):
				errors.append("%s has an unknown key '%s'" % [where, str(key)])
		for key: String in ["name", "group", "kind", "unit"]:
			if typeof(entry.get(key)) != TYPE_STRING or String(entry.get(key)).is_empty():
				errors.append("%s needs a text '%s'" % [where, key])
		if not GROUPS.has(String(entry.get("group", ""))):
			errors.append("%s group must be one of %s" % [where, ", ".join(GROUPS)])
		if not KINDS.has(String(entry.get("kind", ""))):
			errors.append("%s kind must be absolute or ratio" % where)
		if not UNITS.has(String(entry.get("unit", ""))):
			errors.append("%s unit must be one of %s" % [where, ", ".join(UNITS)])
		if not _is_number(entry.get("base")):
			errors.append("%s needs a numeric 'base'" % where)
		for key: String in ["floor", "cap"]:
			if not entry.has(key):
				errors.append("%s needs '%s' (a number or null)" % [where, key])
			elif entry[key] != null and not _is_number(entry[key]):
				errors.append("%s '%s' must be a number or null" % [where, key])
		if typeof(entry.get("enforced")) != TYPE_BOOL:
			errors.append("%s needs a true or false 'enforced'" % where)
		if _is_number(entry.get("floor")) and _is_number(entry.get("cap")) and float(entry["floor"]) > float(entry["cap"]):
			errors.append("%s floor is above its cap" % where)
		if entry.has("soft_cap"):
			var soft: Variant = entry["soft_cap"]
			if typeof(soft) != TYPE_DICTIONARY or not _is_number((soft as Dictionary).get("above")) or not _is_number((soft as Dictionary).get("rate")):
				errors.append("%s soft_cap needs numbers 'above' and 'rate'" % where)
			else:
				var above: float = float((soft as Dictionary)["above"])
				var rate: float = float((soft as Dictionary)["rate"])
				if rate <= 0.0 or rate >= 1.0:
					errors.append("%s soft_cap rate must be above 0 and below 1" % where)
				if not _is_number(entry.get("cap")):
					errors.append("%s soft_cap needs a hard cap" % where)
				elif above >= float(entry["cap"]):
					errors.append("%s soft_cap 'above' must be below the cap" % where)
		if entry.has("pattern") and typeof(entry["pattern"]) != TYPE_BOOL:
			errors.append("%s 'pattern' must be true or false" % where)
	var readouts: Variant = dict.get("readouts")
	if typeof(readouts) != TYPE_DICTIONARY:
		errors.append("'readouts' must be an object")
	else:
		for key: String in READOUT_KEYS:
			if typeof((readouts as Dictionary).get(key)) != TYPE_DICTIONARY:
				errors.append("readouts needs an object '%s'" % key)
		var crit: Dictionary = (readouts as Dictionary).get("crit", {})
		for key: String in ["scale", "hit_stop_duration", "hit_stop_scale"]:
			if not _is_number(crit.get(key)):
				errors.append("readouts.crit needs a number '%s'" % key)
		for key: String in ["color", "suffix"]:
			if typeof(crit.get(key)) != TYPE_STRING:
				errors.append("readouts.crit needs a text '%s'" % key)
		var evade: Dictionary = (readouts as Dictionary).get("evade", {})
		for key: String in ["scale", "height"]:
			if not _is_number(evade.get(key)):
				errors.append("readouts.evade needs a number '%s'" % key)
		for key: String in ["word", "color"]:
			if typeof(evade.get(key)) != TYPE_STRING or String(evade.get(key)).is_empty():
				errors.append("readouts.evade needs a text '%s'" % key)
	return errors


static func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		_problems.append("could not open " + PATH)
		push_error("StatCaps: could not open " + PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_problems = validate(parsed)
	if not _problems.is_empty():
		push_error("StatCaps: invalid %s: %s" % [PATH, "; ".join(_problems)])
		return
	for entry_value: Variant in ((parsed as Dictionary)["stats"] as Array):
		var entry: Dictionary = entry_value
		_stats[String(entry["id"])] = entry
		_order.append(String(entry["id"]))
	_readouts = (parsed as Dictionary)["readouts"]


## Drops the cache so the next read reloads the file (tests).
static func reset() -> void:
	_loaded = false
	_stats = {}
	_order = []
	_readouts = {}
	_problems = []


static func problems() -> Array[String]:
	_load()
	return _problems.duplicate()


## Every stat id in file order (pattern rows included).
static func ids() -> Array[String]:
	_load()
	return _order.duplicate()


static func has_stat(id: String) -> bool:
	_load()
	return _stats.has(id)


## The stat's entry (a copy), or an empty dictionary for an id not in the file.
static func entry(id: String) -> Dictionary:
	_load()
	return (_stats[id] as Dictionary).duplicate(true) if _stats.has(id) else {}


static func readout(key: String) -> Dictionary:
	_load()
	return (_readouts.get(key, {}) as Dictionary).duplicate(true)


## The soft cap applied to a raw value (no hard cap, no floor): up to `above` it counts in full, past it each point counts `rate`.
static func soft(raw: float, above: float, rate: float) -> float:
	return raw if raw <= above else above + (raw - above) * rate


## A raw value after the stat's floor, soft cap and cap, in the same units. `base` is the reader's neutral value; it
## matters for a "ratio" stat only (its floor and cap are multiples of `base`). A stat not in the file, or one whose
## cap is not enforced (`enforced` false), is not capped: its floor and cap are display data only.
static func limit(stat_id: String, raw: float, base: float = 1.0) -> float:
	_load()
	if not _stats.has(stat_id):
		return raw
	var def: Dictionary = _stats[stat_id]
	if not bool(def["enforced"]):
		return raw
	var scale: float = base if String(def["kind"]) == "ratio" else 1.0
	var value: float = raw
	if def.has("soft_cap"):
		var soft_def: Dictionary = def["soft_cap"]
		value = soft(value, float(soft_def["above"]) * scale, float(soft_def["rate"]))
	if def["cap"] != null:
		value = minf(value, float(def["cap"]) * scale)
	if def["floor"] != null:
		value = maxf(value, float(def["floor"]) * scale)
	return value


## The final value of `stat_id`: the modifier stack applied to `base`, then limit(). The way every capped stat is read.
static func final(stat_id: String, modifiers: StatModifiers, base: float = 1.0) -> float:
	var raw: float = modifiers.apply(stat_id, base) if modifiers != null else base
	return limit(stat_id, raw, base)


## True when the stat's cap (or floor, or soft cap) changed `raw`: the sheet shows "(cap)".
static func is_capped(stat_id: String, raw: float, base: float = 1.0) -> bool:
	return not is_equal_approx(limit(stat_id, raw, base), raw)
