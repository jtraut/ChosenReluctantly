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
