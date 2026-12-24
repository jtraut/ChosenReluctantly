extends Node
## qa SC3e tool (needs a renderer):
##   godot --path . res://tools/Sc3eQaCapture.tscn -- --mode=windup|elite|shooter|stolen|cost|labels [--size=1152x648] --out=<png>
## windup: a BossDuelist, a chaser and a shooter, all marked, captured while their attacks are winding up.
## stolen: a Thief's room reward made of the longest Wizard cards, each tagged.
## elite: elite-tier chaser and shooter and a mini-boss-tier BossBrute (the box body), all marked, with their tier markers and HP bars showing.
## shooter: a marked RangedShooter captured while its shot lane is telegraphed. It starts in range with no cooldown, so it winds up on its first tick, before it has turned:
## the lane follows the default -Z facing, not the player.
## labels: a Bleed+Burn chaser, a Bleed+Marked chaser and a mixed-label Guardian. Also saves <out>_root.png, the same frame with every label drawn by its root
## alone (one colour), to check that the per-line children sit where the whole text does.
## cost: process and frame time of a large frozen wave, unmarked then marked then unmarked again (vsync off).

const WAVE := 60


func _ready() -> void:
	var size := Vector2i(1152, 648)
	var mode := "windup"
	var out := "screenshots/sc3e_qa/shot.png"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var parts: PackedStringArray = arg.substr(7).split("x")
			size = Vector2i(parts[0].to_int(), parts[1].to_int())
		elif arg.begins_with("--mode="):
			mode = arg.substr(7)
		elif arg.begins_with("--out="):
			out = arg.substr(6)
	var container := SubViewportContainer.new()
	add_child(container)
	var sub := SubViewport.new()
	sub.size = size
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(sub)
	if mode == "stolen":
		await _stolen(sub)
	else:
		var main: Main = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
		(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
		sub.add_child(main)
		main.player.health.damage_immune = true
		main.player.attacks.set_auto(&"light", false)
		main.player.attacks.set_auto(&"heavy", false)
		if mode == "cost":
			await _cost(main, sub)
			get_tree().quit()
			return
		if mode == "elite":
			await _elite(main)
		elif mode == "shooter":
			await _shooter(main)
		elif mode == "labels":
			await _labels(main)
		else:
			await _windup(main)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out.get_base_dir()))
	sub.get_texture().get_image().save_png(ProjectSettings.globalize_path(out))
	print("saved ", out)
	if mode == "labels":
		for node: Node in get_tree().get_nodes_in_group(StatusStackLabel.GROUP):
			var label := node as StatusStackLabel
			label.layers = 1
			for child: Node in label.get_children():
				(child as Label3D).visible = false
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var root_out: String = out.get_basename() + "_root.png"
		sub.get_texture().get_image().save_png(ProjectSettings.globalize_path(root_out))
		print("saved ", root_out)
	get_tree().quit()


func _labels(main: Main) -> void:
	var rows: Array = [["MeleeChaser", Vector3(-3.5, 0.0, 0.5), {"bleed": 3, "burn": 2}], ["MeleeChaser", Vector3(3.5, 0.0, 0.5), {"bleed": 3, "marked": 1}],
		["BossGuardian", Vector3(0.0, 0.0, -3.0), {"bleed": 3, "burn": 2, "marked": 1}]]
	var enemies: Array[Enemy] = []
	for row: Array in rows:
		var enemy: Enemy = _spawn(main, String(row[0]), row[1])
		enemy.set_physics_process(false)
		enemies.append(enemy)
	await get_tree().create_timer(0.3).timeout
	for i: int in rows.size():
		StatusStackLabel.reset_intros()
		var wanted: Dictionary = rows[i][2]
		for id: String in wanted:
			var def: Dictionary = StatusDatabase.get_status(id).duplicate(true)
			if id == "bleed" or id == "burn":
				def["stacking"] = {"max_stacks": 5}
				def["tick_interval"] = 100.0  # no tick numbers over the lines being looked at
			for n: int in int(wanted[id]):
				enemies[i].status_manager.apply_status(id, def, 30.0)
	await get_tree().create_timer(1.2).timeout
	for node: Node in get_tree().get_nodes_in_group(StatusStackLabel.GROUP):
		var label := node as StatusStackLabel
		label.set_process(false)  # hold the intro names and positions for both shots
		print("label ", label.get_parent().name, " layers=", label.layers, " text=", label.text.c_escape())


func _spawn(main: Main, scene: String, offset: Vector3) -> Enemy:
	var enemy: Enemy = (load("res://scenes/enemies/%s.tscn" % scene) as PackedScene).instantiate()
	enemy.position = main.player.global_position + offset
	enemy.target = main.player
	main.add_child(enemy)
	return enemy


func _mark(enemy: Enemy, seconds: float) -> void:
	for id: String in ["marked", "noted"]:
		enemy.status_manager.apply_status(id, StatusDatabase.get_status(id), seconds)


func _windup(main: Main) -> void:
	var enemies: Array[Enemy] = [
		_spawn(main, "BossDuelist", Vector3(0.0, 0.0, -2.2)),
		_spawn(main, "MeleeChaser", Vector3(-1.4, 0.0, 0.2)),
		_spawn(main, "RangedShooter", Vector3(5.5, 0.0, 0.0)),
		_spawn(main, "MeleeChaser", Vector3(1.4, 0.0, 0.2)),
	]
	for i: int in range(3):  # the last chaser stays unmarked, for comparison
		_mark(enemies[i], 30.0)
	var waited: float = 0.0
	while waited < 6.0:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
		var boss := enemies[0] as Boss
		if boss.telegraph_left() > 0.05 and float(enemies[1].get("_telegraph_remaining")) > 0.0:
			break
	for enemy: Enemy in enemies:
		print("telegraph left ", enemy.name, " ", enemy.get("_telegraph_remaining"), " boss=", (enemy as Boss).telegraph_left() if enemy is Boss else -1.0)
		enemy.set_physics_process(false)
	await get_tree().create_timer(0.05).timeout


func _elite(main: Main) -> void:
	var tiers: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/run.json")) as Dictionary)["tiers"]
	var rows: Array = [["MeleeChaser", Vector3(-4.0, 0.0, -1.0), "elite"], ["RangedShooter", Vector3(3.5, 0.0, -1.0), "elite"], ["BossBrute", Vector3(0.0, 0.0, -4.0), "mini_boss"], ["MeleeChaser", Vector3(-2.5, 0.0, 2.0), ""]]
	for row: Array in rows:
		var enemy: Enemy = _spawn(main, String(row[0]), row[1])
		enemy.set_physics_process(false)
		if String(row[2]) != "":
			enemy.apply_tier(String(row[2]), tiers[row[2]])
		await get_tree().process_frame
		_mark(enemy, 30.0)
		enemy.health.take_damage(1.0, "physical")
	await get_tree().create_timer(1.2).timeout


func _shooter(main: Main) -> void:
	var enemy: Enemy = _spawn(main, "RangedShooter", Vector3(5.0, 0.0, -0.5))
	_mark(enemy, 30.0)
	var waited: float = 0.0
	while waited < 8.0 and float(enemy.get("_telegraph_remaining")) <= 0.1:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	print("shooter telegraph left ", enemy.get("_telegraph_remaining"))
	enemy.set_physics_process(false)
	await get_tree().create_timer(0.05).timeout


func _measure(sub: SubViewport) -> String:
	await get_tree().create_timer(1.5).timeout
	var process: float = 0.0
	var gpu: float = 0.0
	var cpu: float = 0.0
	var frames: int = 0
	var start: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < 5_000_000:
		await get_tree().process_frame
		process += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(sub.get_viewport_rid())
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(sub.get_viewport_rid())
		frames += 1
	var wall: float = (Time.get_ticks_usec() - start) / 1000.0 / frames
	return "frames %d, frame %.3f ms, process %.3f ms, render cpu %.3f ms, gpu %.3f ms, draw calls %d" % [frames, wall, process / frames, cpu / frames, gpu / frames,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]


func _cost(main: Main, sub: SubViewport) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(sub.get_viewport_rid(), true)
	var enemies: Array[Enemy] = []
	for i: int in range(WAVE):
		var enemy: Enemy = _spawn(main, "MeleeChaser", Vector3(-6.75 + 1.5 * (i % 10), 0.0, -7.0 + 1.6 * int(i / 10)))
		enemy.set_physics_process(false)
		enemies.append(enemy)
	for pass_index: int in range(2):
		print("COST unmarked ", WAVE, ": ", await _measure(sub))
		for enemy: Enemy in enemies:
			_mark(enemy, 600.0)
		print("COST marked ", WAVE, ": ", await _measure(sub))
		for enemy: Enemy in enemies:
			enemy.status_manager.consume_status("marked")
			enemy.status_manager.consume_status("noted")


func _stolen(sub: SubViewport) -> void:
	var screen: RunPromptScreen = (load("res://scenes/ui/RunPromptScreen.tscn") as PackedScene).instantiate()
	sub.add_child(screen)
	await get_tree().create_timer(0.3).timeout
	RunSession.start_subclasses = ["thief"]
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	var ctx: Dictionary = RunChoices.shipped_context(CharacterDatabase.pools("rogue"))
	var wizard: Array[Dictionary] = []
	for card: Dictionary in CardDatabase.all_cards():
		if String(card.get("pool", "")) == "wizard" and String(card.get("availability", "")) != "starter":
			var option: Dictionary = RunChoices.card_option(String(card["id"]), "card", String(card["id"]), ctx)
			wizard.append({"id": String(card["id"]), "length": str(option.get("detail", "")).length() + String(card.get("flavor_text", "")).length(), "name": String(card["name"]).length()})
	wizard.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["length"]) > int(b["length"]))
	var offer: Array[String] = [String(wizard[0]["id"]), String(wizard[1]["id"])]
	wizard.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["name"]) > int(b["name"]))
	for entry: Dictionary in wizard:
		if not offer.has(String(entry["id"])):
			offer.append(String(entry["id"]))
			break
	print("stolen offer ", offer)
	state.offer = offer
	state.offer_rarity = ""
	state.pending = RunState.PENDING_REWARD
	screen.show_choice(RunChoices.model(state, ctx))
	screen.disarm()
	await get_tree().create_timer(0.6).timeout
