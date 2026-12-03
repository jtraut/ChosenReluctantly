extends SceneTree
## META2b: prints a passive tree as a readable list (id, kind, cost, links, choice group, rule text), so qa and the director can read it without a UI.
## Run via tools/run_tree_print.ps1 or:
##   godot --headless --path . -s res://tools/tree_print.gd -- --tree=rogue [--dir=res://data/trees]
## Output goes to stdout. Exits 1 when the tree is missing or invalid. Reads data only; touches no profile or save.


func _initialize() -> void:
	var tree_id: String = "rogue"
	var dir_path: String = TreeDatabase.DEFAULT_DIR
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tree="):
			tree_id = arg.substr(7)
		elif arg.begins_with("--dir="):
			dir_path = arg.substr(6)
	RelicDatabase.load_all()
	var problems: Array[String] = TreeDatabase.load_all(dir_path)
	if not problems.is_empty() or not TreeDatabase.has_tree(tree_id):
		for problem: String in problems:
			print("INVALID: ", problem)
		print("no valid tree '%s' in %s" % [tree_id, dir_path])
		quit(1)
		return
	for line: String in listing(TreeDatabase.get_tree(tree_id)):
		print(line)
	quit(0)


## The tree as text lines: a header, then every node in file order.
static func listing(tree: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var full: int = PassiveTree.full_cost(tree)
	var kinds: Dictionary = {}
	for node: Variant in (tree["nodes"] as Array):
		var kind: String = String((node as Dictionary)["kind"])
		kinds[kind] = int(kinds.get(kind, 0)) + 1
	lines.append("Passive tree '%s' (%s), scope %s, owner %s" % [tree["id"], tree["name"], tree["scope"], tree["owner"]])
	lines.append("%d nodes (start %d, small %d, notable %d, keystone %d); full cost %d shares; spend cap %d%% = %d shares" % [
		(tree["nodes"] as Array).size(), int(kinds.get("start", 0)), int(kinds.get("small", 0)), int(kinds.get("notable", 0)), int(kinds.get("keystone", 0)),
		full, int(tree["spend_cap_pct"]), PassiveTree.cap_shares(tree)])
	lines.append("A choice group allows one owned node; you buy a node only next to one you own.")
	lines.append("")
	for node: Variant in (tree["nodes"] as Array):
		var data: Dictionary = node
		var group: String = String(data.get("choice_group", ""))
		lines.append("%-12s %-8s %3d  %s%s" % [data["id"], data["kind"], PassiveTree.node_cost(data), data["name"], ("  [group: %s]" % group) if group != "" else ""])
		lines.append("    links: %s" % ", ".join(PackedStringArray(data["links"])))
		if data.has("rule_text"):
			lines.append("    rule:  %s" % data["rule_text"])
		lines.append("")
	return lines
