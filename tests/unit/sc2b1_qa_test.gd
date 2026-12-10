class_name Sc2b1QaTest
extends GdUnitTestSuite
## SC2b1 qa: gaps found in review. RunController runs TWO RelicManagers on one player (the relics, then the passive snapshot / subclass passives).

const RELIC_DIR := "res://tests/fixtures/relics_override"
const MAIN_SCENE_PATH := "res://scenes/main/Main.tscn"


func before_test() -> void:
	BodyFlag.set_collide(false)


func after_test() -> void:
	BodyFlag.reset()
	Juice.reset()


func _main(character: String) -> Main:
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(main.get_node("Player") as Player).character_id = character
	add_child(main)
	auto_free(main)
	main.player.camera = null
	return main


func _manager(main: Main, catalog: Dictionary) -> RelicManager:
	var manager := RelicManager.new()
	main.add_child(manager)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	manager.configure(main.player, main, rng, CombatEvents, catalog)
	return manager


func _fixture(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(RELIC_DIR + "/" + file + ".json")) as Dictionary


func _plain(id: String) -> Dictionary:
	return {id: {"id": id, "name": "p", "pool": "neutral", "rarity": "tier1", "sources": ["elite"], "flavor_text": "",
			"modifiers": [{"stat": "move_speed", "modifier_type": "multiplicative", "value": 0.1}]}}


## The second manager (RunController._passive_rules, built after the relic manager) must not wipe the first manager's override when it adds a passive.
func test_a_second_manager_adding_a_relic_keeps_the_first_managers_override() -> void:
	var main: Main = _main("rogue")
	var relics: RelicManager = _manager(main, {"test_hands_on": _fixture("test_hands_on")})
	relics.add_relic("test_hands_on")
	assert_float(float(main.player.attacks.get_def(&"light")["range"])).is_equal(2.0)
	var passives: RelicManager = _manager(main, _plain("plain_passive"))
	passives.add_relic("plain_passive")
	assert_float(float(main.player.attacks.get_def(&"light")["range"])).override_failure_message("a passive manager's add_relic reset the player's attack overrides to {}").is_equal(2.0)
	assert_str(String(main.player.attacks.get_def(&"heavy")["shape"])).is_equal("targeted_aoe")


## The same, in the order RunController uses: the relic manager loads first, then the passive manager loads its list.
func test_load_relics_on_a_second_manager_keeps_the_override() -> void:
	var main: Main = _main("rogue")
	var relics: RelicManager = _manager(main, {"test_hands_on": _fixture("test_hands_on")})
	relics.load_relics(["test_hands_on"] as Array[String])
	var passives: RelicManager = _manager(main, _plain("plain_passive"))
	passives.load_relics(["plain_passive"] as Array[String])
	assert_float(float(main.player.attacks.get_def(&"light")["range"])).is_equal(2.0)


## A mid-room add (an event or chest relic) while the heavy is winding up: the rebuild must not error or leave a stale attack, and the class attack returns on removal.
func test_a_mid_room_add_rebuilds_cleanly_and_removal_restores() -> void:
	var main: Main = _main("rogue")
	var manager: RelicManager = _manager(main, {"test_hands_on": _fixture("test_hands_on")})
	main.player.attacks.set_auto(&"light", false)
	var class_light: Dictionary = main.player.attacks.get_def(&"light")
	manager.add_relic("test_hands_on")
	assert_bool(main.player.attacks.is_busy()).is_false()
	manager.remove_relic("test_hands_on")
	assert_float(float(main.player.attacks.get_def(&"light")["range"])).is_equal(float(class_light["range"]))
