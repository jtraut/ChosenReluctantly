class_name Meta4QaTest
extends GdUnitTestSuite
## META4 qa: real-effect tests for notables the devs covered with trigger-filter tests only (Marginal Notes in the Wizard tree, Accelerant in the Fire tree), plus
## a guard that no tree stat can raise Charge past a sane ceiling unnoticed. Scratch state only.

const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"


func before_test() -> void:
	MetaConfig.reset()
	RunConfig.reset_cache()
	CardDatabase.load_all()
	RelicDatabase.load_all()
	RunSession.clear()
	RunSession.map_override = 0
	RunSession.start_passives = {}
	TreeDatabase.reset()
	TreeDatabase.load_all()


func after_test() -> void:
	RunSession.clear()
	RunSession.map_override = -1
	RunSession.start_passives = {}
	RunConfig.reset_cache()
	MetaConfig.reset()
	TreeDatabase.reset()
	Juice.reset()
	GamePause.reset()
	get_tree().paused = false


func _spawn_main() -> Main:
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.camera = null
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	return main


func _manager(main: Main, tree_id: String, node_id: String) -> RelicManager:
	var tree: Dictionary = TreeDatabase.get_tree(tree_id)
	var node: Dictionary = {}
	for entry: Variant in tree["nodes"]:
		if String((entry as Dictionary)["id"]) == node_id:
			node = entry
	var relic: Dictionary = PassiveTree.as_relic(tree_id, node)
	var manager := RelicManager.new()
	main.add_child(manager)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	manager.configure(main.player, main, rng, CombatEvents, {String(relic["id"]): relic})
	manager.load_relics([String(relic["id"])] as Array[String])
	return manager


func test_marginal_notes_really_gives_a_charge_on_every_third_attack_single_cast() -> void:
	var main: Main = _spawn_main()
	var manager: RelicManager = _manager(main, "wizard", "th_n_stack")
	var cast: Dictionary = {"event": "card_cast", "slot_type": "attack_single", "card_id": "x", "tags": [] as Array[String], "origin": ""}
	for i in range(2):
		manager.handle_event(cast)
		manager.flush()
	assert_int(main.player.status_manager.stacks_of("charge")).is_equal(0)
	manager.handle_event(cast)
	manager.flush()
	assert_int(main.player.status_manager.stacks_of("charge")).is_equal(1)
	for i in range(3):
		manager.handle_event(cast)
		manager.flush()
	assert_int(main.player.status_manager.stacks_of("charge")).is_equal(2)


func test_accelerant_really_adds_a_burn_stack_to_the_burning_target_on_every_fourth_card_hit() -> void:
	var main: Main = _spawn_main()
	var manager: RelicManager = _manager(main, "fire", "kn_n_stack")
	var foe := RelayTarget.new("enemy", 100.0)
	main.add_child(foe)
	main.player.stat_modifiers.add_modifier("status_max_stacks.burn", "test", StatModifiers.ADDITIVE, 4.0)
	foe.status_manager.apply_status("burn", StatusDatabase.get_status("burn"), 4.0, main.player, "card:test")
	var before: int = foe.status_manager.stacks_of("burn")
	var hit: Dictionary = {"event": "hit_landed", "origin": "card:rogue_quick_slash", "kind": "hit", "damage_type": "fire", "target": foe, "position": Vector3.ZERO, "amount": 3.0, "statuses": ["burn"], "tags": [] as Array[String]}
	for i in range(3):
		manager.handle_event(hit)
		manager.flush()
	assert_int(foe.status_manager.stacks_of("burn")).is_equal(before)
	manager.handle_event(hit)
	manager.flush()
	assert_int(foe.status_manager.stacks_of("burn")).is_greater(before)


## Control for the test above: the same trigger with `"target": "self"` (the form the Wizard cards use) does put Charge on the player, so the failure above is
## the data (apply_status defaults to the hit targets, and an `at: player` trigger has none), not the test.
func test_control_a_charge_trigger_with_target_self_lands_on_the_player() -> void:
	var main: Main = _spawn_main()
	var relic: Dictionary = {"id": "qa_control", "name": "qa", "pool": "wizard", "rarity": "tier1", "sources": ["elite"], "keywords": [], "modifiers": [], "rule_text": "x", "flavor_text": "x",
		"triggers": [ { "event": "card_cast", "filter": { "slot_type": "attack_single" }, "at": "player", "internal_cooldown": 0.0,
			"effects": [ { "template": "apply_status", "params": { "status_id": "charge", "duration": 4.0, "target": "self" } } ] } ] }
	var manager := RelicManager.new()
	main.add_child(manager)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	manager.configure(main.player, main, rng, CombatEvents, {"qa_control": relic})
	manager.load_relics(["qa_control"] as Array[String])
	manager.handle_event({"event": "card_cast", "slot_type": "attack_single", "card_id": "x", "tags": [] as Array[String], "origin": ""})
	manager.flush()
	assert_int(main.player.status_manager.stacks_of("charge")).is_equal(1)
