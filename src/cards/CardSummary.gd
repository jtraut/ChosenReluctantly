class_name CardSummary
extends RefCounted
## Generic one-line description of a card, built from its effect templates and params (never from a card id),
## for the reward and rest screens: "12 fire damage (area), Burn 2 damage/s for 5 s. Cooldown 3.3 s". Conditional effects follow
## on their own lines, one per condition. Extra damage on top of the card's plain damage reads as an addition ("+4 physical damage if
## the target is Marked"), not as "If ...: 4 damage", which looked like it replaced the base hit (SC3g). Pure.


## `slot_base_cooldown` < 0 skips the cooldown part. `text` (data/run.json ui.effect plus a `slot_names` map) words the
## buff part; without it the built-in defaults below apply.
static func effect_line(card: Dictionary, slot_base_cooldown: float = -1.0, text: Dictionary = {}) -> String:
	var parts: Array[String] = []
	# Conditional effects are grouped by their condition, in card order: "If the target has Burn: 10 fire damage (area)".
	var conditional_keys: Array[String] = []
	var conditional_parts: Dictionary = {}
	var bonus_parts: Dictionary = {}  # condition key -> the "+N damage" parts
	var cooldown_parts: Array[String] = []  # SC3g: "Take 1 s off ..." reads in lower case after another part
	var base_damage: Array[Dictionary] = _plain_damage_effects(card)
	for effect: Variant in (card.get("effects", []) as Array):
		if typeof(effect) != TYPE_DICTIONARY:
			continue
		var effect_dict: Dictionary = effect
		var part: String = _effect_part(String(effect_dict.get("template", "")), effect_dict.get("params", {}), text)
		if part == "":
			continue
		if String(effect_dict.get("template", "")) == "reduce_cooldown":
			cooldown_parts.append(part)
		var conditional: bool = _has_condition(effect_dict)
		var bonus: bool = conditional and not base_damage.is_empty() and _deals_area_damage(effect_dict)
		if bonus:
			part = "+" + (_damage_words(effect_dict.get("params", {}), text) if _same_shape_as_any(effect_dict, base_damage) else part)
		var scale: Variant = effect_dict.get("scale")
		if typeof(scale) == TYPE_DICTIONARY and not (scale as Dictionary).is_empty():
			part += ", " + EffectScale.text(scale, _word(text, "scale"), _status_name(String((scale as Dictionary).get("status_id", "")), text))
		if conditional:
			var key: String = condition_text(effect_dict["condition"], text)
			if not conditional_parts.has(key):
				conditional_parts[key] = [] as Array[String]
				bonus_parts[key] = [] as Array[String]
				conditional_keys.append(key)
			((bonus_parts if bonus else conditional_parts)[key] as Array[String]).append(part)
		else:
			parts.append(part)
	var line: String = ", ".join(_lower_mid_sentence(_collapse_repeats(parts, text), cooldown_parts, 1))
	if slot_base_cooldown >= 0.0:
		var cooldown: float = maxf(slot_base_cooldown + float(card.get("cooldown_modifier", 0.0)), 0.0)
		line += ("" if line == "" else ". ") + String(_word(text, "cooldown")) % _num(cooldown)
	# BD1 ux: each condition gets a line of its own under the plain effects and the cooldown ("If the target has Burn: ..."),
	# so the part that depends on the board is easy to find.
	for key: String in conditional_keys:
		var extra: Array[String] = bonus_parts[key]
		var rest: Array[String] = conditional_parts[key]
		var sentence: String
		if extra.is_empty():
			sentence = String(_word(text, "condition_line")) % [key, ", ".join(_lower_mid_sentence(rest, cooldown_parts, 0))]
		else:
			# The bonus damage first, then anything else the same condition adds: "+10 fire damage and Burn ... if the target has Burn".
			var all: Array[String] = extra.duplicate()
			all.append_array(_lower_mid_sentence(rest, cooldown_parts, 0))
			sentence = String(_word(text, "condition_bonus_line")) % [String(_word(text, "condition_bonus_join")).join(all), _lower_first(key)]
		line += ("" if line == "" else "
") + sentence
	return line


## Params that decide where a hit lands. A bonus with the same values as a plain hit says only its damage.
const SHAPE_KEYS: Array[String] = ["radius", "max_range", "range", "angle_degrees", "half_angle_degrees", "duration", "tick_interval"]


static func _has_condition(effect: Dictionary) -> bool:
	var condition: Variant = effect.get("condition")
	return typeof(condition) == TYPE_DICTIONARY and not (condition as Dictionary).is_empty()


static func _deals_area_damage(effect: Dictionary) -> bool:
	var params: Variant = effect.get("params", {})
	return ["cone", "aoe", "projectile", "zone"].has(String(effect.get("template", ""))) and typeof(params) == TYPE_DICTIONARY and (params as Dictionary).has("damage")


## The effects that deal damage with no condition: only next to one of these is a conditional damage a "+" bonus.
static func _plain_damage_effects(card: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for effect: Variant in (card.get("effects", []) as Array):
		if typeof(effect) != TYPE_DICTIONARY or _has_condition(effect):
			continue
		var params: Variant = (effect as Dictionary).get("params", {})
		if typeof(params) == TYPE_DICTIONARY and (params as Dictionary).has("damage"):
			out.append(effect)
	return out


static func _same_shape_as_any(effect: Dictionary, others: Array[Dictionary]) -> bool:
	var params: Dictionary = effect.get("params", {})
	if params.has("status_id"):
		return false  # its "each hit applies ..." words would be lost
	for other: Dictionary in others:
		if String(other.get("template", "")) != String(effect.get("template", "")):
			continue
		var theirs: Dictionary = other.get("params", {})
		if SHAPE_KEYS.all(func(key: String) -> bool: return is_equal_approx(float(params.get(key, -1.0)), float(theirs.get(key, -1.0)))):
			return true
	return false


static func _damage_words(params: Dictionary, text: Dictionary) -> String:
	var hits: int = int(params.get("hits", 1))
	if hits > 1:
		return String(_word(text, "hits")) % [_num(float(params["damage"])), String(params.get("damage_type", "")), hits]
	return String(_word(text, "damage")) % [_num(float(params["damage"])), String(params.get("damage_type", ""))]


static func _lower_first(sentence: String) -> String:
	return sentence.left(1).to_lower() + sentence.substr(1)


## `parts` with the listed ones starting in lower case from index `from` on (0 when something already precedes the first).
static func _lower_mid_sentence(parts: Array[String], listed: Array[String], from: int) -> Array[String]:
	var out: Array[String] = parts.duplicate()
	for i in range(from, out.size()):
		if listed.has(out[i]):
			out[i] = _lower_first(out[i])
	return out


## BD3a: identical neighbouring parts read once with a count ("5 times: 3 physical damage (shot), each hit applies Bleed for 3 s"), so a fan of five
## knives does not print the same clause five times.
static func _collapse_repeats(parts: Array[String], text: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var i: int = 0
	while i < parts.size():
		var run: int = 1
		while i + run < parts.size() and parts[i + run] == parts[i]:
			run += 1
		out.append(parts[i] if run == 1 else String(_word(text, "repeat")) % [run, parts[i]])
		i += run
	return out


## The display text of one effect `condition` block ("If the target has Burn"), from data/run.json ui.effect.condition.
## Status and slot names come from `text.statuses` and `text.slot_names`. "" for an empty or unknown condition.
static func condition_text(condition: Variant, text: Dictionary = {}) -> String:
	if typeof(condition) != TYPE_DICTIONARY:
		return ""
	var c: Dictionary = condition
	var words: Dictionary = _word(text, "condition")
	var seconds: String = _num(float(c.get("seconds", 0.0)))
	match String(c.get("type", "")):
		"target_has_status":
			var status_id: String = String(c.get("status_id", ""))
			# SC3b: a mark is something a target IS ("is Marked"), not something it has. Chosen by effect type, never by id.
			var entry: Dictionary = (text.get("statuses", {}) as Dictionary).get(status_id, {})
			var key: String = "target_is_status" if String(entry.get("effect_type", "")) == "damage_taken_up" and words.has("target_is_status") else "target_has_status"
			return String(words[key]) % _status_name(status_id, text)
		"cast_within":
			var times: int = int(c.get("count", 1))  # BD3b-C2: "count" asks for at least that many casts; 1 keeps the old wording
			if c.has("slot_type"):
				var slot_type: String = String(c["slot_type"])
				var slot_name: String = String((text.get("slot_names", {}) as Dictionary).get(slot_type, slot_type.replace("_", " ").capitalize()))
				if times > 1 and words.has("cast_within_slot_count"):
					return String(words["cast_within_slot_count"]) % [times, slot_name, seconds]
				return String(words["cast_within_slot"]) % [slot_name, seconds]
			if times > 1 and words.has("cast_within_tag_count"):
				return String(words["cast_within_tag_count"]) % [times, String(c.get("tag", "")), seconds]
			return String(words["cast_within_tag"]) % [String(c.get("tag", "")), seconds]
		"zone_active":
			return String(words["zone_active"])
		"self_stacks_at_least":
			return String(words["self_stacks_at_least"]) % [int(c.get("count", 0)), _status_name(String(c.get("status_id", "")), text)]
		"deck_count_at_least":
			return String(words["deck_count_at_least"]) % [int(c.get("count", 0)), String(c.get("tag", ""))]
		"hp_below":
			return String(words["hp_below"]) % _num(roundf(float(c.get("fraction", 0.0)) * 100.0))
		"has_bonus_armor":
			return String(words.get("has_bonus_armor", ""))
		"enemies_within":
			return String(words["enemies_within"]) % [int(c.get("count", 1)), _num(float(c.get("radius", 0.0)))]
	return ""


## Words and units for the effect line. The shipped wording is data/run.json `ui.effect`; these defaults only back a
## test or a mod that gives no text. `statuses` (status id -> its statuses.json entry) lets a status be described by
## its numbers (Leech 40%, Burn 2 damage/s); `shapes` names a template for the player; `dash_modes` names a direction.
const DEFAULT_TEXT: Dictionary = {
	"damage": "%s %s damage",
	"hits": "%s %s damage x %d hits",
	"shape": "%s (%s)",
	"shapes": {"cone": "cone", "aoe": "area", "projectile": "shot", "zone": "zone"},
	"zone": "%s every %s s for %s s (%s)",
	"zone_status": "%d%% chance of %s for %s s",
	"heal": "Heal %s HP",
	"dash": "Dash %s m",
	"dash_through": " through enemies",
	"dash_modes": {"away_from_aim": " away from your aim"},
	"dash_damage": "%s %s damage",
	"repeat": "%d times: %s",
	"dash_status": "enemies you pass through get %s",
	"shot_status": "each hit applies %s",
	"reach": ", up to %s m",
	"pass_through": "Walk through enemies for %s s",
	"detonate": "Detonate %s: %s%% of its remaining damage at once",
	"reduce_cooldown": "Take %s s off your %s cooldown",
	"reduce_cooldown_attack": "%s attack",
	"reduce_cooldown_ready": "Your %s cooldown is ready again",
	"stack_cap": "%s can stack %s more times",
	"tick_rate": "%s ticks %s faster",
	"attack_interval": "%s attack delay %s",
	"attack_cooldown": "%s attack cooldown %s",
	"status_plain": "%s for %s s",
	"status_damage_taken_up": "%s (+%s%% damage from your direct hits) for %s s",
	"crit_chance": "%s card crit chance",
	"damage_mult": "Damage %s",
	"status_lifesteal": "%s %d%% for %s s",
	"status_damage_over_time": "%s %s damage/s for %s s",
	"status_heal_over_time": "%s %s HP/s for %s s",
	"cooldown": "Cooldown %s s",
	"slot_cooldown": "%s cooldown %s s",
	"armor": "%s armor",
	"move_speed": "Move speed %s",
	"for": "for %s s",
	"within": "%s, within %s s",
	"buff_stats": {"slot_cooldown_skip": "Next %s cast has no cooldown", "status_damage_mult": "%s you apply deals %s damage", "card_damage_mult_vs_status": "Cards deal %s to enemies with %s"},
	"condition": {
		"target_has_status": "If the target has %s",
		"target_is_status": "If the target is %s",
		"cast_within_slot": "If you used your %s slot in the last %s s",
		"cast_within_tag": "If you cast a %s card in the last %s s",
		"zone_active": "While you have a Zone active",
		"self_stacks_at_least": "If you have %d or more %s",
		"deck_count_at_least": "If your deck has %d or more %s cards",
		"hp_below": "While below %s%% HP",
		"has_bonus_armor": "While you have bonus armor",
		"cast_within_slot_count": "If you cast %d cards from your %s slot in the last %s s",
		"cast_within_tag_count": "If you cast %d %s cards in the last %s s",
		"enemies_within": "With at least %d enemies within %s m",
	},
	"scale": {"self_stacks": "+%s per %s", "deck_count": "+%s per %s card in your deck", "max": "(up to +%s)", "consume": "uses up your %s"},
	"condition_line": "%s: %s",
	"condition_bonus_line": "%s %s",
	"condition_bonus_join": " and ",
}


static func _word(text: Dictionary, key: String) -> Variant:
	return text.get(key, DEFAULT_TEXT[key])


## SC2d3: attacks that only reach this far say so ("up to 2.5 m"). Applies to a projectile's max_range and to an aoe centred on the caster (no max_range) by its radius;
## a thrown aoe (has max_range) and a cone keep the old text. Returns 0.0 when the effect is not short.
const SHORT_REACH_MAX := 3.0
const SHORT_AOE_MAX := 2.5


static func short_reach(template: String, params: Dictionary) -> float:
	if template == "projectile" and params.has("max_range") and float(params["max_range"]) <= SHORT_REACH_MAX:
		return float(params["max_range"])
	if template == "aoe" and not params.has("max_range") and params.has("radius") and float(params["radius"]) <= SHORT_AOE_MAX:
		return float(params["radius"])
	return 0.0


static func _effect_part(template: String, params: Dictionary, text: Dictionary = {}) -> String:
	var hits: int = int(params.get("hits", 1))
	var damage: String = _damage_words(params, text) if params.has("damage") else ""
	match template:
		"cone", "aoe", "projectile":
			var shape_line: String = String(_word(text, "shape")) % [damage, _shape_name(template, text)]
			if template == "projectile" and params.has("status_id"):
				shape_line += ", " + String(_word(text, "shot_status")) % status_text(String(params["status_id"]), float(params.get("status_duration", 0.0)), text)
			var reach: float = short_reach(template, params)
			if reach > 0.0:
				shape_line += String(_word(text, "reach")) % _num(reach)
			return shape_line
		"zone":
			var zone: String = String(_word(text, "zone")) % [damage, _num(float(params.get("tick_interval", 0.0))), _num(float(params.get("duration", 0.0))), _shape_name(template, text)]
			if params.has("status_id"):
				zone += ", " + String(_word(text, "zone_status")) % [roundi(float(params.get("status_chance", 1.0)) * 100.0), _status_name(String(params["status_id"]), text), _num(float(params.get("status_duration", 0.0)))]
			return zone
		"heal":
			return String(_word(text, "heal")) % _num(float(params.get("amount", 0.0)))
		"apply_status":
			var applied: String = status_text(String(params.get("status_id", "")), float(params.get("duration", 0.0)), text)
			# BD3a ux: a multi-hit card applies the status once per hit (that is what stacks), so say so.
			return String(_word(text, "shot_status")) % applied if hits > 1 else applied
		"dash":
			var dash: String = String(_word(text, "dash")) % _num(float(params.get("distance", 0.0)))
			dash += String((_word(text, "dash_modes") as Dictionary).get(String(params.get("direction_mode", "")), ""))
			if bool(params.get("pass_through", false)) and String(params.get("status_id", "")) == "":  # SC3e: a marking dash already says it ("enemies you pass through get ...")
				dash += String(_word(text, "dash_through"))
			if params.has("damage"):
				dash += ", " + String(_word(text, "dash_damage")) % [_num(float(params["damage"])), String(params.get("damage_type", ""))]
			if params.has("status_id"):
				dash += ", " + String(_word(text, "dash_status")) % status_text(String(params["status_id"]), float(params.get("status_duration", 0.0)), text)
			return dash
		"buff":
			return buff_text(params, text)
		"pass_through":
			return String(_word(text, "pass_through")) % _num(float(params.get("duration", 0.0)))
		"reduce_cooldown":
			var what: String = String(_word(text, "reduce_cooldown_attack")) % String(params.get("attack_id", "")).capitalize() if params.has("attack_id") 					else String((text.get("slot_names", {}) as Dictionary).get(String(params.get("slot_type", "")), String(params.get("slot_type", "")).replace("_", " ")))
			if float(params.get("seconds", 0.0)) >= READY_SECONDS:
				return String(_word(text, "reduce_cooldown_ready")) % what  # "60 s" reads as a number to wait out; it means "ready"
			return String(_word(text, "reduce_cooldown")) % [_num(float(params.get("seconds", 0.0))), what]
		"detonate_status":
			return String(_word(text, "detonate")) % [_status_name(String(params.get("status_id", "")), text), str(roundi(float(params.get("multiplier", 1.0)) * 100.0))]
	return template.replace("_", " ").capitalize()


static func _shape_name(template: String, text: Dictionary) -> String:
	return String((_word(text, "shapes") as Dictionary).get(template, template.replace("_", " ")))


static func _status_name(status_id: String, text: Dictionary) -> String:
	var entry: Dictionary = (text.get("statuses", {}) as Dictionary).get(status_id, {})
	return String(entry.get("display_name", status_id.replace("_", " ").capitalize()))


## "Leech 40% for 7 s", "Burn 2 damage/s for 5 s", "Regeneration 2 HP/s for 7 s": a status by its numbers, read from
## its entry in `text.statuses` by effect type (never by id). An unknown status reads "Name for 5 s".
static func status_text(status_id: String, duration: float, text: Dictionary = {}) -> String:
	var entry: Dictionary = (text.get("statuses", {}) as Dictionary).get(status_id, {})
	var status_name: String = _status_name(status_id, text)
	var seconds: String = _num(duration)
	var interval: float = float(entry.get("tick_interval", 1.0))
	match String(entry.get("effect_type", "")):
		"lifesteal":
			return String(_word(text, "status_lifesteal")) % [status_name, roundi(float(entry.get("fraction", 0.0)) * 100.0), seconds]
		"damage_over_time":
			return String(_word(text, "status_damage_over_time")) % [status_name, _num(float(entry.get("damage_per_tick", 0.0)) / maxf(interval, 0.01)), seconds]
		"heal_over_time":
			return String(_word(text, "status_heal_over_time")) % [status_name, _num(float(entry.get("heal_per_tick", 0.0)) / maxf(interval, 0.01)), seconds]
		"damage_taken_up":
			return String(_word(text, "status_damage_taken_up")) % [status_name, _num(float(entry.get("bonus", 0.0)) * 100.0), seconds]
	return String(_word(text, "status_plain")) % [status_name, seconds]


## "Attack: Single cooldown -0.5 s for 6 s" from a buff's params. A stat "slot_cooldown.<slot_type>" names the slot
## from `text.slot_names`; any other stat is its id with underscores as spaces ("Move speed +0.2 for 4 s").
## An additive value is signed, a multiplicative one reads "x1.2". Never reads a card id.
static func buff_text(params: Dictionary, text: Dictionary = {}) -> String:
	var stat: String = String(params.get("stat", ""))
	var value: float = float(params.get("value", 0.0))
	var multiplicative: bool = String(params.get("modifier_type", "additive")) == "multiplicative"
	var amount: String = ("x" + _num(value)) if multiplicative else _signed(value)
	var primed: bool = params.has("consume_on_cast")
	var seconds: String = _num(float(params.get("duration", 0.0)))
	var duration: String = String(_word(text, "for")) % seconds
	var buff_stats: Dictionary = _word(text, "buff_stats")
	var head: String
	if stat.begins_with("slot_cooldown_skip."):
		head = String(buff_stats["slot_cooldown_skip"]) % _slot_name(stat.get_slice(".", 1), text)
	elif stat.begins_with("status_damage_mult.") and multiplicative:
		head = String(buff_stats["status_damage_mult"]) % [_status_name(stat.get_slice(".", 1), text), _percent(value)]
	elif stat.begins_with("card_damage_mult_vs_status.") and multiplicative:
		head = String(buff_stats["card_damage_mult_vs_status"]) % [_percent(value), _status_name(stat.get_slice(".", 1), text)]
	elif stat.begins_with("status_max_stacks.") and not multiplicative:
		head = String(_word(text, "stack_cap")) % [_status_name(stat.get_slice(".", 1), text), _num(value)]
	elif stat.begins_with("status_tick_rate.") and multiplicative:
		head = String(_word(text, "tick_rate")) % [_status_name(stat.get_slice(".", 1), text), _percent(value).trim_prefix("+")]
	elif (stat.begins_with("attack_interval.") or stat.begins_with("attack_cooldown.")) and multiplicative:
		# "Light attack delay -30%": the time between swings (or the heavy's cooldown) shrinks by that share.
		head = String(_word(text, "attack_interval" if stat.begins_with("attack_interval.") else "attack_cooldown")) % [stat.get_slice(".", 1).capitalize(), _percent(value)]
	elif stat.begins_with("slot_cooldown.") and not multiplicative:
		head = String(_word(text, "slot_cooldown")) % [_slot_name(stat.get_slice(".", 1), text), amount]
	elif stat == "move_speed" and multiplicative:
		head = String(_word(text, "move_speed")) % _percent(value)  # MAP4-D: "Move speed -30%", for the Reply-All Storm curse
	elif stat == "crit_chance" and not multiplicative:
		head = String(_word(text, "crit_chance")) % _percent(value)  # SC3b: a chance reads as a percentage ("+15%"), not "+0.2"
	elif stat == "damage_mult" and multiplicative:
		head = String(_word(text, "damage_mult")) % _percent(value)  # SC3d: "Damage +25%" (Hostile Acquisition), not "x0.3"
	elif stat == "armor" and not multiplicative:
		head = String(_word(text, "armor")) % amount  # "+25 armor": the number says what it is
	else:
		head = "%s %s" % [stat.replace(".", " ").replace("_", " ").capitalize(), amount]
	if primed:
		# A primed buff waits for a cast: its time limit reads "within 3 s", not "for 3 s".
		return String(_word(text, "within")) % [head, seconds]
	return "%s %s" % [head, duration]


static func _slot_name(slot_type: String, text: Dictionary) -> String:
	return String((text.get("slot_names", {}) as Dictionary).get(slot_type, slot_type.replace("_", " ").capitalize()))


## A fractional change as a signed percentage: 0.5 reads "+50%", -0.2 reads "-20%".
static func _percent(fraction: float) -> String:
	var pct: float = snappedf(fraction * 100.0, 0.1)
	return ("+" if pct > 0.0 else "") + _num(pct) + "%"


static func _signed(value: float) -> String:
	return ("+" if value > 0.0 else "") + _num(value)


## 6.0 reads "6", 0.5 reads "0.5" (one decimal at most).
static func _num(value: float) -> String:
	var snapped: float = snappedf(value, 0.1)
	return str(roundi(snapped)) if is_equal_approx(snapped, roundf(snapped)) else str(snapped)


## Status ids a card can apply (apply_status and zone effects), for the `requires.status_sources` hook.
## A reduce_cooldown of at least this many seconds is worded as "ready again" (no cooldown in the game is longer than the cap, 60 s).
const READY_SECONDS := 30.0


static func status_ids(card: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for effect: Variant in (card.get("effects", []) as Array):
		if typeof(effect) != TYPE_DICTIONARY:
			continue
		var params: Variant = (effect as Dictionary).get("params", {})
		if typeof(params) == TYPE_DICTIONARY and (params as Dictionary).has("status_id") and String((effect as Dictionary).get("template", "")) != "detonate_status":
			out.append(String((params as Dictionary)["status_id"]))
	return out
