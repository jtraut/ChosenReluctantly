class_name HqView
extends RefCounted
## META3b: the pure side of the HQ screen (unit-tested, no scene). It turns `HqModel.state()` data into what the screen draws and says: where each node sits, what a node
## looks like for its kind and state (a shape, a glyph and a fill, so owned, buyable and blocked never rely on colour), which nodes are lost to a fork, and the plain-words
## line for a hovered or focused node. The rules stay in HqModel and PassiveAllocation; nothing here decides what may be bought. Words are data (run.json ui.hq).

const GLYPH_CHECK := "check"
const GLYPH_PLUS := "plus"
const GLYPH_LOCK := "lock"
const GLYPH_CROSS := "cross"
const GLYPH_NONE := "none"

const FILL_SOLID := "solid"  # owned
const FILL_RING := "ring"  # buyable: dark inside, a thick bright outline
const FILL_DIM := "dim"  # blocked: dark, a thin dim outline
const FILL_LOST := "lost"  # lost to a fork: as dim, crossed out

## The node radius in design pixels (before the UI scale) per kind; `look` gives the kind, the screen scales it.
const RADIUS: Dictionary = {"start": 16.0, "small": 13.0, "notable": 18.0, "keystone": 22.0}


## Where each node sits, as fractions (0 to 1) of the drawing area: {id: Vector2}. Automatic from the links, so any tree works: a node's column is its distance from the start,
## each leaf of the walk from the start gets its own row, and a node sits at the mean row of its children (a fork's parent is centred between its two lanes). When EVERY node
## has a `ui_pos` the hint wins (scaled to fill the area). Nodes the start can't reach stack in the first column under the rest, so nothing is ever hidden.
static func layout(nodes: Array) -> Dictionary:
	var out: Dictionary = {}
	if nodes.is_empty():
		return out
	var by_id: Dictionary = {}
	var hinted: int = 0
	for node: Variant in nodes:
		by_id[String((node as Dictionary)["id"])] = node
		if ((node as Dictionary).get("ui_pos", []) as Array).size() == 2:
			hinted += 1
	if hinted == nodes.size():
		return _from_hints(nodes)
	var start: String = ""
	for node: Variant in nodes:
		if String((node as Dictionary)["kind"]) == PassiveTree.START_KIND:
			start = String((node as Dictionary)["id"])
			break
	if start == "":
		start = String((nodes[0] as Dictionary)["id"])
	# Breadth-first from the start: depth and tree parent (the first node to reach a node is its parent).
	var depth: Dictionary = {start: 0}
	var children: Dictionary = {start: []}
	var queue: Array[String] = [start]
	var head: int = 0
	while head < queue.size():
		var id: String = queue[head]
		head += 1
		for link: Variant in ((by_id[id] as Dictionary)["links"] as Array):
			var next: String = String(link)
			if by_id.has(next) and not depth.has(next):
				depth[next] = int(depth[id]) + 1
				children[next] = []
				(children[id] as Array).append(next)
				queue.append(next)
	# Rows: depth-first, each leaf takes the next row; a parent takes the mean of its children.
	var rows: Dictionary = {}
	var counter: Array[int] = [0]
	_assign_rows(start, children, rows, counter)
	var max_depth: int = 1
	for id: Variant in depth:
		max_depth = maxi(max_depth, int(depth[id]))
	var row_count: int = counter[0]
	var strays: Array[String] = []
	for node: Variant in nodes:
		var id: String = String((node as Dictionary)["id"])
		if not depth.has(id):
			strays.append(id)
	row_count += strays.size()
	for stray: String in strays:
		rows[stray] = float(counter[0])
		depth[stray] = 0
		counter[0] += 1
	var span: float = maxf(float(row_count - 1), 1.0)
	for id: Variant in rows:
		out[String(id)] = Vector2(float(depth[id]) / float(max_depth), (float(rows[id]) / span) if row_count > 1 else 0.5)
	return out


static func _assign_rows(id: String, children: Dictionary, rows: Dictionary, counter: Array[int]) -> void:
	var kids: Array = children[id]
	if kids.is_empty():
		rows[id] = float(counter[0])
		counter[0] += 1
		return
	var total: float = 0.0
	for kid: Variant in kids:
		_assign_rows(String(kid), children, rows, counter)
		total += float(rows[String(kid)])
	rows[id] = total / float(kids.size())


static func _from_hints(nodes: Array) -> Dictionary:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for node: Variant in nodes:
		var hint: Array = (node as Dictionary)["ui_pos"]
		low = Vector2(minf(low.x, float(hint[0])), minf(low.y, float(hint[1])))
		high = Vector2(maxf(high.x, float(hint[0])), maxf(high.y, float(hint[1])))
	var out: Dictionary = {}
	for node: Variant in nodes:
		var hint: Array = (node as Dictionary)["ui_pos"]
		out[String((node as Dictionary)["id"])] = Vector2(
				(float(hint[0]) - low.x) / (high.x - low.x) if high.x > low.x else 0.5,
				(float(hint[1]) - low.y) / (high.y - low.y) if high.y > low.y else 0.5)
	return out


## Ids the player can no longer reach in this tree without a respec: a node that lost its choice group, and everything that is only reachable through one. Presentation
## only (the model reports the far side of a lost fork as "adjacency", which reads as "buy a neighbour first", and that is not true). A stale tree has no lost nodes.
static func lost_ids(nodes: Array) -> Dictionary:
	var by_id: Dictionary = {}
	var start: String = ""
	for node: Variant in nodes:
		by_id[String((node as Dictionary)["id"])] = node
		if String((node as Dictionary)["kind"]) == PassiveTree.START_KIND:
			start = String((node as Dictionary)["id"])
		if String((node as Dictionary).get("reason", "")) == "stale":
			return {}
	var seen: Dictionary = {}
	if start != "":
		var queue: Array[String] = [start]
		seen[start] = true
		var head: int = 0
		while head < queue.size():
			var id: String = queue[head]
			head += 1
			for link: Variant in ((by_id[id] as Dictionary)["links"] as Array):
				var next: String = String(link)
				if not by_id.has(next) or seen.has(next):
					continue
				var entry: Dictionary = by_id[next]
				if String(entry["state"]) != "owned" and String(entry.get("reason", "")) == "choice_group":
					continue
				seen[next] = true
				queue.append(next)
	var lost: Dictionary = {}
	for id: Variant in by_id:
		var entry: Dictionary = by_id[id]
		if String(entry["state"]) != "owned" and not seen.has(String(id)):
			lost[String(id)] = true
	return lost


## What a node looks like: {shape, radius (design px), glyph, fill, cost_label (the number drawn under it, 0 = none)}. Shape follows the kind, fill and glyph follow the state.
static func look(node: Dictionary, lost: bool) -> Dictionary:
	var kind: String = String(node["kind"])
	var shape: String = RunIcons.SHAPE_CIRCLE
	match kind:
		"start":
			shape = RunIcons.SHAPE_SQUARE
		"notable":
			shape = RunIcons.SHAPE_DIAMOND
		"keystone":
			shape = RunIcons.SHAPE_HEX
	var fill: String = FILL_DIM
	var glyph: String = GLYPH_LOCK
	var state: String = String(node["state"])
	if state == "owned":
		fill = FILL_SOLID
		glyph = GLYPH_NONE if kind == "start" else GLYPH_CHECK
	elif state == "buyable":
		fill = FILL_RING
		glyph = GLYPH_PLUS
	elif lost:
		fill = FILL_LOST
		glyph = GLYPH_CROSS
	return {"shape": shape, "radius": float(RADIUS.get(kind, 11.0)), "glyph": glyph, "fill": fill, "cost_label": 0 if state == "owned" else int(node["cost"])}


## The one state word of a node for the detail panel: Owned, Can buy, Lost or Blocked (data ui.hq.state_*).
static func state_word(node: Dictionary, lost: bool, texts: Dictionary) -> String:
	var state: String = String(node["state"])
	if state == "owned":
		return String(texts.get("state_owned", "Owned"))
	if state == "buyable":
		return String(texts.get("state_buyable", "Can buy"))
	return String(texts.get("state_lost", "Lost")) if lost else String(texts.get("state_blocked", "Blocked"))


## The kind word ("Notable") for the detail panel.
static func kind_word(node: Dictionary, texts: Dictionary) -> String:
	return String((texts.get("kind", {}) as Dictionary).get(String(node["kind"]), String(node["kind"])))


## The display name of the owned node that holds `node`'s choice group, or "" (the fork the player took instead).
static func sibling_name(node: Dictionary, nodes: Array) -> String:
	var group: String = String(node.get("choice_group", ""))
	if group.is_empty():
		return ""
	for other: Variant in nodes:
		var entry: Dictionary = other
		if String(entry["id"]) != String(node["id"]) and String(entry.get("choice_group", "")) == group and String(entry["state"]) == "owned":
			return String(entry["name"])
	return ""


## The plain-words line under a node's rule text: what a click does, or why it can't be bought or refunded. Never the model's raw message (it quotes node ids).
## `tree` is the model's tree_state (for the cap and the nodes), `left` the shares still to spend.
static func status_line(node: Dictionary, tree: Dictionary, left: int, lost: bool, texts: Dictionary) -> String:
	var state: String = String(node["state"])
	if state == "owned":
		if String(node["kind"]) == "start":
			return String(texts.get("status_start", ""))
		if bool(node["refundable"]):
			return String(texts.get("status_owned_refund", "")) % int(node["cost"])
		return String(texts.get("status_owned_depends", ""))
	if state == "buyable":
		return String(texts.get("status_buyable", "")) % int(node["cost"])
	var reason: String = String(node.get("reason", ""))
	if reason == "choice_group":
		var other: String = sibling_name(node, tree["nodes"])
		return String(texts.get("why_choice_group", "")) % other if other != "" else String(texts.get("why_choice_group_unknown", ""))
	if lost:
		return String(texts.get("why_lost", ""))
	match reason:
		"cap":
			return String(texts.get("why_cap", "")) % [int(tree["spend"]), int(tree["cap"]), int(node["cost"])]
		"budget":
			return String(texts.get("why_budget", "")) % [int(node["cost"]), left]
		"stale":
			return String(texts.get("why_stale", ""))
	return String(texts.get("why_adjacency", ""))


## The spend-against-cap bar: the fill fraction (0 to 1) of a tree's `spend` over its `cap`.
static func bar_fraction(tree: Dictionary) -> float:
	var cap: int = int(tree.get("cap", 0))
	return clampf(float(int(tree.get("spend", 0))) / float(cap), 0.0, 1.0) if cap > 0 else 0.0


## The label over a tree's bar ("Rogue: 130 of 336 shares"), or the no-tree line.
static func bar_label(tree: Dictionary, texts: Dictionary) -> String:
	if not bool(tree["has_tree"]):
		return String(texts.get("tab_none", "%s")) % String(tree["owner"]).capitalize()
	var full: bool = int(tree["cap"]) > 0 and int(tree["spend"]) >= int(tree["cap"])
	return String(texts.get("bar_label_full" if full else "bar_label", "")) % [String(tree["name"]), int(tree["spend"]), int(tree["cap"])]


## True when a tree has picks to respec (any owned node besides the free start).
static func has_picks(tree: Dictionary) -> bool:
	for node: Variant in (tree["nodes"] as Array):
		if String((node as Dictionary)["state"]) == "owned" and String((node as Dictionary)["kind"]) != "start":
			return true
	return false


## The shares a tree's owned picks cost (what a respec returns).
static func picks_cost(tree: Dictionary) -> int:
	var total: int = 0
	for node: Variant in (tree["nodes"] as Array):
		if String((node as Dictionary)["state"]) == "owned":
			total += int((node as Dictionary)["cost"])
	return total


# ---- META3c: words for what the picks add up to, the one-line explainer, the wallet line, and focus by layout ----

## The one wallet line (F6): the wallet, what this loadout used, and what is left, in one sentence.
static func wallet_line(state: Dictionary, texts: Dictionary) -> String:
	return String(texts.get("wallet_line", "%d / %d / %d")) % [int(state.get("wallet", 0)), int(state.get("spent", 0)), int(state.get("left", 0))]


## META5b: the wallet as one or two lines (F6). Nothing held by Benefits: one sentence. Otherwise two: earned and held, then this loadout's used and left. Held is wallet minus
## the model's budget (PassiveAllocation.budget_for), so it is the same number the budget uses.
static func wallet_lines(state: Dictionary, texts: Dictionary) -> Array[String]:
	var wallet: int = int(state.get("wallet", 0))
	var held: int = maxi(wallet - int(state.get("budget", wallet)), 0)
	var used: int = int(state.get("spent", 0))
	var left: int = int(state.get("left", 0))
	var lines: Array[String] = []
	if held <= 0:
		lines.append(String(texts.get("wallet_line_plain", "%d / %d / %d")) % [wallet, used, left])
		return lines
	lines.append(String(texts.get("wallet_line_held", "%d / %d")) % [wallet, held])
	lines.append(String(texts.get("wallet_line_split", "%d / %d")) % [used, left])
	return lines


## META5b: "Level 3: 38 shares to level 4" from Benefits.level_info.
static func level_line(info: Dictionary, texts: Dictionary) -> String:
	return String(texts.get("level_line", "%d %d %d")) % [int(info.get("level", 1)), int(info.get("to_next", 0)), int(info.get("level", 1)) + 1]


## Progress to the next level, 0 to 1.
static func level_fraction(info: Dictionary) -> float:
	var per: int = maxi(int(info.get("per_level", 1)), 1)
	return clampf(float(int(info.get("into_level", 0))) / float(per), 0.0, 1.0)


## What a Benefit row says under its name: {text, kind} with kind "next" (buyable), "maxed", "loadout" (a buy would strip a saved loadout) or "wallet" (not enough left).
## `left` is what the wallet has left after the owned ranks (Benefits.budget_split).
static func benefit_status(row: Dictionary, left: int, texts: Dictionary) -> Dictionary:
	if int(row["rank"]) >= int(row["max_rank"]):
		return {"text": String(texts.get("benefit_maxed", "")), "kind": "maxed"}
	if bool(row["can_buy"]):
		return {"text": String(texts.get("benefit_next", "%d")) % int(row["next_cost"]), "kind": "next"}
	if String(row.get("blocked_loadout", "")) != "":
		return {"text": String(texts.get("benefit_blocked_loadout", "%d %s")) % [int(row["shortfall"]), String(row["blocked_loadout"])], "kind": "loadout"}
	return {"text": String(texts.get("benefit_blocked_wallet", "%d %d")) % [int(row["next_cost"]), left], "kind": "wallet"}


## The words for one owned Benefit's effect at its rank, from its snapshot entry: "+4 max HP". Modifiers with one value and type that cover every slot cooldown fold to one clause.
static func benefit_effect(entry: Dictionary, texts: Dictionary) -> String:
	var mods: Array = entry.get("modifiers", [])
	var parts: Array[String] = []
	var cooldowns: Array = []
	for mod: Variant in mods:
		if String((mod as Dictionary)["stat"]).begins_with("slot_cooldown."):
			cooldowns.append(mod)
	var folded: bool = cooldowns.size() == Benefits.SLOT_TYPES.size()
	if folded:
		for mod: Variant in cooldowns:
			folded = folded and is_equal_approx(float((mod as Dictionary)["value"]), float((cooldowns[0] as Dictionary)["value"]))
	var wrote_cooldowns: bool = false
	for mod: Variant in mods:
		var m: Dictionary = mod
		var stat: String = String(m["stat"])
		if folded and stat.begins_with("slot_cooldown."):
			if not wrote_cooldowns:
				parts.append("%s %s" % [value_text(float(m["value"]), String(m["modifier_type"])), String(texts.get("benefit_all_cooldowns", "cooldowns"))])
				wrote_cooldowns = true
			continue
		parts.append("%s %s" % [value_text(float(m["value"]), String(m["modifier_type"]), is_percent_stat(stat, texts)), stat_name(stat, texts, false)])
	return ", ".join(PackedStringArray(parts))


## "Your build" lines for the owned Benefits (kept apart from tree passives): [{text, bad}] in file order, "" ranks skipped. `ranks` is {benefit id: rank}.
static func benefit_lines(ranks: Dictionary, texts: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in Benefits.snapshot(ranks):
		var bad: bool = false
		for mod: Variant in (entry["modifiers"] as Array):
			bad = bad or is_penalty(String((mod as Dictionary)["stat"]), float((mod as Dictionary)["value"]), texts)
		out.append({"text": String(texts.get("benefit_summary_line", "%s %d %s")) % [String(entry["name"]), int(entry["rank"]), benefit_effect(entry, texts)], "bad": bad})
	return out


## The one-line explainer (F1): what shares buy, and what the cap of this tree means in shares and percent. A scope with no tree gets the line without a cap.
static func explainer(tree: Dictionary, texts: Dictionary) -> String:
	if not bool(tree.get("has_tree", false)) or int(tree.get("full_cost", 0)) <= 0:
		return String(texts.get("explainer_none", ""))
	var pct: int = roundi(100.0 * float(int(tree["cap"])) / float(int(tree["full_cost"])))
	return String(texts.get("explainer", "")) % [int(tree["cap"]), int(tree["full_cost"]), pct]


## How shares are earned, read from data/meta.json (never typed here): mini-boss act 1, mini-boss act 2, the final boss, an elite. "" when the words are missing.
static func earn_line(texts: Dictionary) -> String:
	var words: String = String(texts.get("explainer_earn", ""))
	if words == "":
		return ""
	return words % [MetaConfig.shares_for("mini_boss_act1"), MetaConfig.shares_for("mini_boss_act2"), MetaConfig.shares_for("final_boss"), MetaConfig.shares_per_elite()]


## The summary as rows for the screen: [{text, tone}] with tone "bad" (a penalty), "good", "more" (the fold line) or "info" (notables and keystones). Pure: `open` shows every
## stat; closed, it shows `limit` of them (stretched to hold every penalty) and a "more" row. The marker and colours for a tone come from data (penalty_marker and so on).
static func summary_rows(made: Dictionary, texts: Dictionary, open: bool) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var stats: Array = made["stats"]
	var negatives: int = int(made.get("negatives", 0))
	var limit: int = stats.size() if open else maxi(int(texts.get("summary_limit", 8)), negatives)
	var shown: int = mini(stats.size(), limit)
	# UX2: penalties first, then the notables and keystones (so a long build never pushes them below the fold), then the plain gains, then the fold line.
	for index: int in mini(shown, negatives):
		rows.append({"text": String(stats[index]), "tone": "bad"})
	if not (made["notables"] as Array).is_empty():
		rows.append({"text": String(texts.get("summary_notables", "%s")) % ", ".join(PackedStringArray(made["notables"])), "tone": "info"})
	if not (made["keystones"] as Array).is_empty():
		rows.append({"text": String(texts.get("summary_keystones", "%s")) % ", ".join(PackedStringArray(made["keystones"])), "tone": "info"})
	for index: int in range(negatives, shown):
		rows.append({"text": String(stats[index]), "tone": "good"})
	if stats.size() > limit:
		rows.append({"text": String(texts.get("summary_more", "%d")) % (stats.size() - limit), "tone": "more", "hidden": stats.size() - limit})
	return rows


## UX2 (N2): why a loadout's allocation is flagged: "budget" when the only broken rule is the budget (the picks cost more than the wallet leaves, e.g. after a Benefit purchase
## or a hand-edit), "rules" for anything else, "" when the allocation is fine. Pure over the model's `problems`.
static func stale_kind(problems: Array) -> String:
	if problems.is_empty():
		return ""
	for problem: Variant in problems:
		if String((problem as Dictionary).get("rule", "")) != "budget":
			return "rules"
	return "budget"


## UX2: the run-start note, one line per thing applied. `benefits` and `passives` are RunState.benefits and RunState.passives (the entries applied at the run start). Empty when
## nothing was applied, so an empty account shows nothing.
static func run_note_lines(benefits: Array, passives: Array, texts: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	if not benefits.is_empty():
		var parts: Array[String] = []
		for entry: Variant in benefits:
			parts.append(String(texts.get("run_note_benefit", "%s %d")) % [String((entry as Dictionary).get("name", "")), int((entry as Dictionary).get("rank", 0))])
		lines.append(String(texts.get("run_note_benefits", "%s")) % ", ".join(PackedStringArray(parts)))
	if not passives.is_empty():
		lines.append(String(texts.get("run_note_passives", "%d")) % passives.size())
	return lines


## A modifier's words: `stat` ("slot_cooldown.movement") to its name, long or short (data ui.hq.stats, exact key first, then the prefix up to and including the dot; the
## part after the dot is a word from ui.hq.stat_words). An unknown stat shows its raw id, which is honest if ugly.
static func stat_name(stat: String, texts: Dictionary, short: bool) -> String:
	var table: Dictionary = texts.get("stats", {})
	var index: int = 1 if short else 0
	if table.has(stat):
		return String((table[stat] as Array)[index])
	var dot: int = stat.find(".")
	if dot > 0 and table.has(stat.substr(0, dot + 1)):
		var tail: String = stat.substr(dot + 1)
		var words: Dictionary = texts.get("stat_words", {})
		return String((table[stat.substr(0, dot + 1)] as Array)[index]) % String(words.get(tail, tail.replace("_", " ")))
	return stat


## "+4%" or "-3%" for a multiplicative value (a fraction), "+2" for an additive one. One decimal only when it is not whole.
static func value_text(value: float, mod_type: String, as_percent: bool = false) -> String:
	var percent: bool = mod_type == "multiplicative" or as_percent  # a chance held as an additive fraction (0.05) reads as 5%
	var shown: float = value * 100.0 if percent else value
	var rounded: float = snappedf(shown, 0.1)
	var body: String = "%d" % absi(roundi(rounded)) if is_equal_approx(rounded, roundf(rounded)) else "%.1f" % absf(rounded)
	return ("-" if rounded < 0.0 else "+") + body + ("%" if percent else "")


## True when `stat` is an additive fraction shown as a percent (data ui.hq.percent_stats).
static func is_percent_stat(stat: String, texts: Dictionary) -> bool:
	return (texts.get("percent_stats", []) as Array).has(stat)


## The modifiers of a tree-data node ([] when it has none).
static func node_modifiers(data_node: Dictionary) -> Array:
	return ((data_node.get("effect", {}) as Dictionary).get("modifiers", []) as Array)


## A small node's short label under its dot ("+4% dmg"), "" when its effect is triggers only (a notable shows its name instead). Several modifiers: the first two joined.
static func short_label(data_node: Dictionary, texts: Dictionary) -> String:
	var parts: Array[String] = []
	for mod: Variant in node_modifiers(data_node):
		var entry: Dictionary = mod
		parts.append("%s %s" % [value_text(float(entry["value"]), String(entry["modifier_type"]), is_percent_stat(String(entry["stat"]), texts)), stat_name(String(entry["stat"]), texts, true)])
		if parts.size() == 2:
			break
	return ", ".join(PackedStringArray(parts))


## True when a lower value of `stat` is better for the player (data ui.hq.lower_is_better: exact ids or prefixes ending in a dot, like cooldowns and attack delays).
static func is_lower_better(stat: String, texts: Dictionary) -> bool:
	for entry: Variant in (texts.get("lower_is_better", []) as Array):
		var id: String = String(entry)
		if stat == id or (id.ends_with(".") and stat.begins_with(id)):
			return true
	return false


## True when a total of `value` on `stat` is bad for the player: negative on a higher-is-better stat, positive on a lower-is-better one.
static func is_penalty(stat: String, value: float, texts: Dictionary) -> bool:
	return value > 0.0 if is_lower_better(stat, texts) else value < 0.0


## What the owned picks add up to, honestly from their effect modifiers (the same ones a run applies, stacked the way StatModifiers stacks them: additive values sum, and
## multiplicative fractions sum). `trees` is a list of {state: the model's tree_state, data: the tree's JSON}. Returns
## {stats: Array[String] (one "+4% damage" line per stat, in the order first met), notables: Array[String], keystones: Array[String]}. The free start node adds nothing.
static func build_summary(trees: Array, texts: Dictionary) -> Dictionary:
	var order: Array[String] = []
	var totals: Dictionary = {}
	var notables: Array[String] = []
	var keystones: Array[String] = []
	for pair: Variant in trees:
		var data_by_id: Dictionary = {}
		for data_node: Variant in ((pair as Dictionary).get("data", {}) as Dictionary).get("nodes", []):
			data_by_id[String((data_node as Dictionary)["id"])] = data_node
		for node: Variant in (((pair as Dictionary)["state"] as Dictionary).get("nodes", []) as Array):
			var entry: Dictionary = node
			if String(entry["state"]) != "owned" or String(entry["kind"]) == PassiveTree.START_KIND:
				continue
			if String(entry["kind"]) == "notable":
				notables.append(String(entry["name"]))
			elif String(entry["kind"]) == "keystone":
				keystones.append(String(entry["name"]))
			for mod: Variant in node_modifiers(data_by_id.get(String(entry["id"]), {})):
				var key: String = "%s|%s" % [String((mod as Dictionary)["stat"]), String((mod as Dictionary)["modifier_type"])]
				if not totals.has(key):
					totals[key] = 0.0
					order.append(key)
				totals[key] = float(totals[key]) + float((mod as Dictionary)["value"])
	# Penalties (bad for the player, not just negative) first, then by size (largest first); ties keep tree order. The screen only folds positive lines (never hides a penalty).
	var entries: Array[Dictionary] = []
	for key: String in order:
		var parts: PackedStringArray = key.split("|")
		var total: float = float(totals[key])
		if absf(total) < 0.00001:
			continue
		entries.append({"text": "%s %s" % [value_text(total, parts[1], is_percent_stat(parts[0], texts)), stat_name(parts[0], texts, false)], "value": total, "bad": is_penalty(parts[0], total, texts), "index": entries.size()})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_neg: bool = bool(a["bad"])
		var b_neg: bool = bool(b["bad"])
		if a_neg != b_neg:
			return a_neg
		var a_abs: float = absf(float(a["value"]))
		var b_abs: float = absf(float(b["value"]))
		if not is_equal_approx(a_abs, b_abs):
			return a_abs > b_abs
		return int(a["index"]) < int(b["index"]))
	var stats: Array[String] = []
	var negatives: int = 0
	for entry: Dictionary in entries:
		stats.append(String(entry["text"]))
		if bool(entry["bad"]):
			negatives += 1
	return {"stats": stats, "negatives": negatives, "notables": notables, "keystones": keystones}


## Focus by layout (F7): for each node, the node that Left, Right, Up and Down reach, from the drawn positions. `centres` is {id: Vector2} in the drawn area's pixels, `links` is
## {id: Array of linked ids}. A direction with no node that way maps to "" (the screen then keeps the focus where it is or hands it to a neighbouring control).
## Rule: Left and Right look only at nodes strictly that side (a linked node, or an unlinked one on the same row), a linked node beats an unlinked one, then the smallest
## sideways gap, then the nearest. Up and Down look at nodes strictly above or below the same way, the same column first (the other lane). No wrap and no jumps: the same inputs always give the same answer.
static func neighbours(centres: Dictionary, links: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var ids: Array = centres.keys()
	ids.sort()
	for id: Variant in ids:
		var here: Vector2 = centres[id]
		var best: Dictionary = {"left": "", "right": "", "up": "", "down": ""}
		var best_cost: Dictionary = {"left": INF, "right": INF, "up": INF, "down": INF}
		for other: Variant in ids:
			if other == id:
				continue
			var d: Vector2 = (centres[other] as Vector2) - here
			var linked: bool = (links.get(id, []) as Array).has(other) or (links.get(other, []) as Array).has(id)
			var bonus: float = 0.25 if linked else 1.0
			var tries: Array[Array] = []
			var sideways: bool = linked or absf(d.y) <= absf(d.x) * 0.2  # an unlinked node only counts on the same row (a narrow cone), so Right never hops to another lane
			var vertical: bool = linked or absf(d.x) <= absf(d.y) * 0.2  # and Up or Down on the same column
			if d.x > 1.0 and sideways:
				tries.append(["right", (absf(d.y) * 4.0 + d.x) * bonus])
			if d.x < -1.0 and sideways:
				tries.append(["left", (absf(d.y) * 4.0 - d.x) * bonus])
			if d.y > 1.0 and vertical:
				tries.append(["down", (absf(d.x) * 4.0 + d.y) * bonus])
			if d.y < -1.0 and vertical:
				tries.append(["up", (absf(d.x) * 4.0 - d.y) * bonus])
			for attempt: Array in tries:
				var way: String = attempt[0]
				if float(attempt[1]) < float(best_cost[way]) - 0.0001:
					best_cost[way] = attempt[1]
					best[way] = String(other)
		out[String(id)] = best
	return out
