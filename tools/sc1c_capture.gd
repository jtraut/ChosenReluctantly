extends Node
## SC1c capture: the subclass pick and its card offer from the SC1a/SC1b test fixtures, injected test-only (no shipped data is touched, nothing is written).
## Needs a renderer. Run:
##   godot --path . res://tools/Sc1cCapture.tscn -- --size=1152x648 --mode=three --out=docs/playtests/img/sc1c/three_1152x648.png
## SC2d real-data modes (shipped Battlemage, nothing injected): real_act1, real_act2 (the pick with its skip at that act), real_offer (the card offer after picking it).
## qa (SC2d) mode real_two: the real Battlemage plus a duplicated second panel (the two-option layout, which no shipped data produces yet).
## Modes: three (act 1, three options, no skip), one (the Wizard's single option plus the skip), four (three plus a fabricated fourth, layout check), offer (the pick-time card offer).

const VALID_DIR := "res://tests/fixtures/subclasses_valid"
const WIZARD_DIR := "res://tests/fixtures/subclasses_sc1b_wizard"
const FIXTURE_POOLS: Array[String] = ["test_rogue_assassin", "test_fire_pyro", "test_wizard_arcanist"]


func _ready() -> void:
	var size := Vector2i(1152, 648)
	var mode := "three"
	var out := "screenshots/sc1c.png"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var parts: PackedStringArray = arg.substr(7).split("x")
			size = Vector2i(parts[0].to_int(), parts[1].to_int())
		elif arg.begins_with("--mode="):
			mode = arg.substr(7)
		elif arg.begins_with("--out="):
			out = arg.substr(6)
	var pools: Dictionary = SubclassDatabase.shipped_pools()
	var real: bool = mode.begins_with("real")
	if not real:
		pools["test_rogue_assassin"] = {"kind": "subclass", "parent": "rogue", "display_name": "Test Assassin", "frame_color": "#d9b48a"}
		pools["test_fire_pyro"] = {"kind": "subclass", "parent": "fire", "display_name": "Test Pyro", "frame_color": "#ff6a1f"}
		pools["test_wizard_arcanist"] = {"kind": "subclass", "parent": "wizard", "display_name": "Test Arcanist", "frame_color": "#8a9ad9"}
		var template: Dictionary = CardDatabase.get_card("rogue_quick_slash").duplicate(true)
		for pool: String in FIXTURE_POOLS:
			for suffix: String in ["a", "b", "c", "d"]:
				var card: Dictionary = template.duplicate(true)
				card["id"] = "%s_%s" % [pool, suffix]
				card["name"] = "%s %s" % [String(pools[pool]["display_name"]), suffix.to_upper()]
				card["pool"] = pool
				CardDatabase._cards[String(card["id"])] = card
		SubclassDatabase.load_all(WIZARD_DIR if mode == "one" else VALID_DIR, pools)
	var container := SubViewportContainer.new()
	container.stretch = false
	add_child(container)
	var sub := SubViewport.new()
	sub.size = size
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(sub)
	var screen: RunPromptScreen = (load("res://scenes/ui/RunPromptScreen.tscn") as PackedScene).instantiate()
	sub.add_child(screen)
	await _wait(0.3)
	var deck: Array[String] = []
	var state: RunState = RunState.new_run(1, deck, 3, "wizard" if (mode == "one" or real) else "rogue")
	var ctx: Dictionary = RunChoices.shipped_context([])
	if not real:
		ctx["pool_defs"] = pools
	if mode == "real_act2":
		state.act = 2
	if mode == "real_offer":
		var cards: Array[String] = SubclassPeek.peek_ids(SubclassDatabase.pool_of("battlemage"), 3)
		state.offer = cards
		state.offer_rarity = RunState.OFFER_SUBCLASS
		state.pending = RunState.PENDING_REWARD
	elif real:
		state.offer = ["battlemage"]
		state.pending = RunState.PENDING_SUBCLASS
	elif mode == "offer":
		state.offer = ["test_rogue_assassin_a", "test_rogue_assassin_b", "test_rogue_assassin_c"]
		state.offer_rarity = RunState.OFFER_SUBCLASS
		state.pending = RunState.PENDING_REWARD
	else:
		state.offer = SubclassDatabase.ids()
		state.pending = RunState.PENDING_SUBCLASS
	var model: Dictionary = RunChoices.model(state, ctx)
	if mode == "four" or mode == "real_two":  # real_two (qa SC2d): the real Battlemage plus a duplicated second panel, the two-option layout at real data
		var extra: Dictionary = (model["options"] as Array)[0].duplicate()
		extra["id"] = "subclass:fake"
		(model["options"] as Array).append(extra)
	screen.show_choice(model)
	screen.disarm()
	await _wait(0.6)
	var image: Image = sub.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out).get_base_dir())
	image.save_png(ProjectSettings.globalize_path(out))
	print("saved ", out, " ", image.get_size())
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
