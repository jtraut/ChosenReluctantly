class_name StatSheet
extends RefCounted
## STAT1a: the shared read of the player's stats for the character sheet (STAT2), the pause screen and the sims, so they
## cannot disagree. Pure reads of a StatModifiers stack through StatCaps: no RNG, no writes.
## A row: {id, name, group, unit, kind, base, raw, final, cap, floor, soft_cap, enforced, capped, over_design_cap, changed}.
## - raw: the stack's value before any floor or cap (for evade this is the raw chance; final is the effective one).
## - final: after StatCaps (equal to raw when the cap is not enforced).
## - capped: the cap, floor or soft cap changed the value ("(cap)" on the sheet).
## - over_design_cap: an unenforced design cap (move speed's +40%) is passed; the sheet may say so.
## - changed: final differs from the base (the "only changed stats" view).


## One stat's row. `bases` may override an entry's base per id (class data: max HP, move speed in m/s). Empty = unknown id.
static func row(stat_id: String, modifiers: StatModifiers, bases: Dictionary = {}) -> Dictionary:
	var def: Dictionary = StatCaps.entry(stat_id)
	if def.is_empty():
		return {}
	var base: float = float(bases.get(stat_id, def["base"]))
	var raw: float = modifiers.apply(stat_id, base) if modifiers != null else base
	var final_value: float = StatCaps.limit(stat_id, raw, base)
	var scale: float = base if String(def["kind"]) == "ratio" else 1.0
	var over: bool = not bool(def["enforced"]) and def["cap"] != null and raw > float(def["cap"]) * scale + 0.000001
	return {
		"id": stat_id, "name": String(def["name"]), "group": String(def["group"]), "unit": String(def["unit"]), "kind": String(def["kind"]),
		"base": base, "raw": raw, "final": final_value,
		"cap": def["cap"], "floor": def["floor"], "soft_cap": def.get("soft_cap", {}), "enforced": bool(def["enforced"]),
		"capped": not is_equal_approx(final_value, raw), "over_design_cap": over, "changed": not is_equal_approx(final_value, base),
	}


## Every concrete stat (pattern rows are skipped), in file order.
static func rows(modifiers: StatModifiers, bases: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in StatCaps.ids():
		if bool(StatCaps.entry(id).get("pattern", false)):
			continue
		out.append(row(id, modifiers, bases))
	return out


## The rows for a live Player (its own modifier stack, and its class's base move speed).
static func for_player(player: Node) -> Array[Dictionary]:
	var mods: Variant = player.get(&"stat_modifiers")
	return rows(mods if mods is StatModifiers else null, {})
