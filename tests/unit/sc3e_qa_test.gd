class_name Sc3eQaTest
extends GdUnitTestSuite
## SC3e qa: the mark cue's lifetime in the real run scene (every enemy and boss, hit flash, stun, wind-up, expiry, freed, room change), the stolen tag
## only on stolen reward cards, the dash text, and bad mark_cue / run_ui data.

const RUN_MAIN_PATH := "res://scenes/main/Main.tscn"
const ENEMIES: Array[String] = ["MeleeChaser", "RangedShooter", "FireResistantGolem", "BossBrute", "BossDuelist", "BossGuardian"]
const MARKS: Array[String] = ["marked", "noted"]


func after_test() -> void:
	RunSession.start_subclasses = []
	RunSession.current = null
	CombatEvents.reset()
	Juice.reset()
	GamePause.reset()
	Engine.time_scale = 1.0


func _frames(count: int = 3) -> void:
	for i in range(count):
		await get_tree().process_frame


func _arena() -> Main:
	var main: Main = (load(RUN_MAIN_PATH) as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child(main)
	auto_free(main)
	main.player.health.damage_immune = true
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	return main


func _enemy(main: Main, scene: String) -> Enemy:
	var enemy: Enemy = (load("res://scenes/enemies/%s.tscn" % scene) as PackedScene).instantiate()
	main.add_child(enemy)
	enemy.global_position = Vector3(3, 0, -3)
	enemy.set_physics_process(false)
	return enemy




func _cue(enemy: Node) -> StatusMarkCue:
	return enemy.get_node_or_null(StatusMarkCue.NODE_NAME) as StatusMarkCue


func _mark(enemy: Enemy, id: String, seconds: float = 4.0) -> void:
	enemy.status_manager.apply_status(id, StatusDatabase.get_status(id), seconds)


## Every shipped enemy and boss: one cue through the game's own HP bar, an icon per mark, an outline on the body that leaves the body's own material alone,
## and both gone on expiry.
func test_every_enemy_and_boss_in_the_real_scene_gets_a_cue_and_is_restored() -> void:
	for scene: String in ENEMIES:
		var main: Main = _arena()
		var enemy: Enemy = _enemy(main, scene)
		await _frames()
		var cue: StatusMarkCue = _cue(enemy)
		assert_object(cue).override_failure_message(scene + ": no mark cue").is_not_null()
		var body: MeshInstance3D = enemy.body_mesh
		var own: Material = body.material_override
		var colour: Color = (own as StandardMaterial3D).albedo_color
		assert_object(body.material_overlay).override_failure_message(scene).is_null()
		for id: String in MARKS:
			_mark(enemy, id)
		assert_array(cue.shown_ids()).override_failure_message(scene).contains_exactly(MARKS)
		assert_bool(cue.is_outlined()).override_failure_message(scene + ": no outline").is_true()
		assert_object(body.material_override).is_same(own)
		assert_that((own as StandardMaterial3D).albedo_color).is_equal(colour)
		assert_int(enemy.find_children(StatusMarkCue.NODE_NAME, "", false, false).size()).is_equal(1)
		enemy.status_manager._process(10.0)
		assert_array(cue.shown_ids()).override_failure_message(scene + ": icon lingers").is_empty()
		assert_object(body.material_overlay).override_failure_message(scene + ": outline lingers").is_null()
		assert_bool(cue.is_processing()).is_false()
		main.free()


func test_hit_flash_and_stun_tint_run_under_the_outline_and_return_to_the_rest_colour() -> void:
	var main: Main = _arena()
	var enemy: Enemy = _enemy(main, "MeleeChaser")
	await _frames()
	var material := enemy.body_mesh.material_override as StandardMaterial3D
	var rest: Color = material.albedo_color
	_mark(enemy, "marked", 30.0)
	var overlay: Material = enemy.body_mesh.material_overlay
	enemy.health.take_damage(1.0, "physical")
	assert_that(material.albedo_color).is_not_equal(rest)
	assert_object(enemy.body_mesh.material_overlay).is_same(overlay)
	await get_tree().create_timer(0.6, true, false, true).timeout
	assert_that(material.albedo_color).is_equal(rest)
	enemy.status_manager.apply_status("stun", StatusDatabase.get_status("stun"), 0.5)
	assert_bool(enemy.is_stunned()).is_true()
	assert_object(enemy.body_mesh.material_overlay).is_same(overlay)
	enemy.status_manager._process(1.0)
	assert_bool(enemy.is_stunned()).is_false()
	assert_that(material.albedo_color).is_equal(rest)
	assert_bool(_cue(enemy).is_outlined()).is_true()


func test_a_marked_enemy_still_shows_its_wind_up_colour() -> void:
	for scene: String in ["MeleeChaser", "RangedShooter", "BossDuelist"]:
		var main: Main = _arena()
		var enemy: Enemy = _enemy(main, scene)
		await _frames()
		_mark(enemy, "marked", 30.0)
		var material := enemy.body_mesh.material_override as StandardMaterial3D
		enemy.call("_start_telegraph")
		assert_that(material.albedo_color).override_failure_message(scene).is_equal(Enemy.TELEGRAPH_COLOR)
		assert_bool(_cue(enemy).is_outlined()).is_true()
		assert_that((enemy.body_mesh.material_overlay as ShaderMaterial).get_shader_parameter("tint")).is_not_equal(Enemy.TELEGRAPH_COLOR)
		main.free()


func test_consume_death_and_freeing_while_marked_leave_nothing_behind() -> void:
	var main: Main = _arena()
	var first: Enemy = _enemy(main, "MeleeChaser")
	var second: Enemy = _enemy(main, "MeleeChaser")
	var third: Enemy = _enemy(main, "MeleeChaser")
	await _frames()
	for enemy: Enemy in [first, second, third]:
		_mark(enemy, "marked")
	# One shared material per colour and shape, not one per enemy.
	assert_object(first.body_mesh.material_overlay).is_same(second.body_mesh.material_overlay)
	first.status_manager.consume_status("marked")
	assert_object(first.body_mesh.material_overlay).is_null()
	assert_bool(_cue(second).is_outlined()).is_true()
	var dying: StatusMarkCue = _cue(second)
	var freed: StatusMarkCue = _cue(third)
	second.health.take_damage(999999.0, "physical")
	assert_array(dying.shown_ids()).is_empty()
	third.queue_free()
	await _frames()
	assert_bool(is_instance_valid(dying)).is_false()
	assert_bool(is_instance_valid(freed)).is_false()


func test_a_room_change_and_a_continue_start_with_no_marks() -> void:
	var state: RunState = RunSession.begin_new_run(31, "rogue")
	for pass_index in range(2):  # the first scene, then the same saved state loaded into a new one (Continue)
		var main: Main = _arena()
		var enemy: Enemy = _enemy(main, "MeleeChaser")
		await _frames()
		assert_array(_cue(enemy).shown_ids()).override_failure_message("pass %d" % pass_index).is_empty()
		assert_object(enemy.body_mesh.material_overlay).is_null()
		_mark(enemy, "marked", 30.0)
		var cue: StatusMarkCue = _cue(enemy)
		main.free()
		assert_bool(is_instance_valid(cue)).is_false()
		var saved: RunState = RunState.from_dict(state.to_dict())
		assert_object(saved).is_not_null()
		RunSession.current = saved


func _thief_state() -> RunState:
	RunSession.start_subclasses = ["thief"]
	return RunSession.begin_new_run(31, "rogue")


func _stolen_ids(options: Array) -> Array[String]:
	var out: Array[String] = []
	for option: Variant in options:
		if bool((option as Dictionary).get("stolen", false)):
			out.append(String((option as Dictionary).get("card_id", (option as Dictionary).get("id", ""))))
	return out


func test_only_a_thiefs_normal_reward_marks_a_card_stolen() -> void:
	var ctx: Dictionary = RunChoices.shipped_context(CharacterDatabase.pools("rogue"))
	var state: RunState = _thief_state()
	assert_dict(SubclassStart.steal_of(state)).is_not_empty()
	state.offer = ["rogue_momentum", "wizard_parting_gift"] as Array[String]
	state.pending = RunState.PENDING_REWARD
	assert_int(_stolen_ids(RunChoices.model(state, ctx)["options"]).size()).is_equal(1)
	for rarity: String in ["rare", "legendary", RunState.OFFER_SUBCLASS]:  # mini-boss offers and the pick-time offer
		state.offer_rarity = rarity
		assert_array(_stolen_ids(RunChoices.model(state, ctx)["options"])).override_failure_message(rarity).is_empty()
	RunSession.start_subclasses = []
	var plain: RunState = RunSession.begin_new_run(31, "wizard")
	plain.subclass_passives = []
	plain.offer = ["wizard_parting_gift"] as Array[String]
	plain.pending = RunState.PENDING_REWARD
	assert_array(_stolen_ids(RunChoices.model(plain, RunChoices.shipped_context(CharacterDatabase.pools("wizard")))["options"])).is_empty()


func test_the_merchant_never_marks_a_card_stolen_for_a_thief() -> void:
	var ctx: Dictionary = RunChoices.shipped_context(CharacterDatabase.pools("rogue"))
	var state: RunState = _thief_state()
	RunMerchant.open_for_room(state, ctx)
	var options: Array = RunChoices.model(state, ctx)["options"]
	assert_int(options.size()).is_greater(1)
	assert_array(_stolen_ids(options)).is_empty()


func test_the_stolen_tag_text_falls_back_without_a_pool_or_a_format() -> void:
	assert_str(RunOptionCard.stolen_text({"stolen": true}, "Stolen from %s")).is_empty()
	assert_str(RunOptionCard.stolen_text({"stolen": true, "source_pool": "wizard"}, "")).is_empty()
	assert_str(RunOptionCard.stolen_text({"source_pool": "wizard"}, "Stolen from %s")).is_empty()


## Every shipped pass-through dash says it goes through enemies, once.
func test_every_pass_through_dash_says_it_goes_through_enemies() -> void:
	var seen: int = 0
	for card: Dictionary in CardDatabase.all_cards():
		var through: bool = false
		for effect: Dictionary in (card.get("effects", []) as Array):
			through = through or (String(effect.get("template", "")) == "dash" and bool((effect.get("params", {}) as Dictionary).get("pass_through", false)))
		if not through:
			continue
		seen += 1
		var option: Dictionary = RunChoices.card_option(String(card["id"]), "card", String(card["id"]), RunChoices.shipped_context([]))
		var text: String = str(option).to_lower()
		print("SC3e qa dash | %s | %s" % [card["id"], str(option.get("detail", ""))])
		assert_bool(text.contains("through enemies") or text.contains("you pass through")).override_failure_message("%s: %s" % [card["id"], text]).is_true()
	assert_int(seen).is_greater_equal(6)


func test_bad_mark_cue_values_of_the_wrong_type_are_refused_with_a_message() -> void:
	for bad: Variant in [5, [1], {"a": 1}, null, true]:  # StatusMarkCue and StatusStackLabel feed these values to String() and Color.html()
		for key: String in ["shape", "side", "color", "outline_color"]:
			var entry: Dictionary = StatusDatabase.get_status("marked").duplicate(true)
			(entry["mark_cue"] as Dictionary)[key] = bad
			var errors: Array[String] = StatusDatabase.validate_entry(entry)
			assert_int(errors.size()).override_failure_message("%s = %s" % [key, bad]).is_equal(1)
	var not_object: Dictionary = StatusDatabase.get_status("marked").duplicate(true)
	not_object["mark_cue"] = "reticle"
	assert_array(StatusDatabase.validate_entry(not_object)).contains_exactly(["'mark_cue' must be an object"])
	for key: String in UiConfig.DEFAULT_MARK_CUE:
		for bad: Variant in [0, -1, "big", null]:
			var block: Dictionary = UiConfig.DEFAULT_MARK_CUE.duplicate()
			block[key] = bad
			assert_int(UiConfig.validate_mark_cue(block).size()).override_failure_message("%s = %s" % [key, bad]).is_equal(1)


func test_bad_subclass_layout_keys_are_each_named() -> void:
	for key: String in ["option_subclass_width", "option_subclass_skip_wide_width", "subclass_two_column_min_inner", "option_subclass_wide_widths"]:
		for bad: Variant in [null, "wide", -5]:
			var block: Dictionary = UiConfig.DEFAULT_RUN_UI.duplicate(true)
			block[key] = bad
			var problems: Array[String] = UiConfig.validate_subclass_layout(block)
			assert_int(problems.size()).override_failure_message("%s = %s" % [key, bad]).is_equal(1)
			assert_str(problems[0]).contains(key)
	# An empty width list is legal: every panel then uses option_subclass_width.
	assert_float(RunPromptScreen.subclass_width({"option_subclass_wide_widths": [], "option_subclass_width": 256, "option_card_width": 268}, 2)).is_equal(256.0)
