class_name Sc3eMarkCueTest
extends GdUnitTestSuite
## SC3e: the mark's icons and outline (StatusMarkCue): apply, refresh, expiry, death, both marks at once, and the data behind them.

const CHASER := "res://scenes/enemies/MeleeChaser.tscn"
const GUARDIAN := "res://scenes/enemies/BossGuardian.tscn"


## A suite that emits a death signal resets the account session (threed_qa guard, SC3f2).
func after() -> void:
	LoadoutSession.reset()


func after_test() -> void:
	CombatEvents.reset()
	Juice.reset()
	Engine.time_scale = 1.0


func _enemy() -> Enemy:
	var enemy: Enemy = (load(CHASER) as PackedScene).instantiate()
	add_child(enemy)
	auto_free(enemy)
	enemy.set_physics_process(false)
	await get_tree().process_frame
	return enemy


func _apply(manager: StatusEffectManager, id: String, seconds: float = 4.0) -> void:
	manager.apply_status(id, StatusDatabase.get_status(id), seconds)


func _cue(host: Node) -> StatusMarkCue:
	return host.get_node_or_null(StatusMarkCue.NODE_NAME) as StatusMarkCue


func test_an_enemy_gets_one_cue_that_shows_nothing_until_marked() -> void:
	var enemy: Enemy = await _enemy()
	var cue: StatusMarkCue = _cue(enemy)
	assert_object(cue).is_not_null()
	assert_array(cue.shown_ids()).is_empty()
	assert_bool(cue.is_processing()).is_false()
	assert_object(enemy.body_mesh.material_overlay).is_null()


func test_a_mark_shows_an_icon_and_an_outline_and_other_statuses_do_not() -> void:
	var enemy: Enemy = await _enemy()
	_apply(enemy.status_manager, "bleed")
	_apply(enemy.status_manager, "burn")
	assert_array(_cue(enemy).shown_ids()).is_empty()
	_apply(enemy.status_manager, "marked")
	assert_array(_cue(enemy).shown_ids()).contains_exactly(["marked"])
	assert_bool(_cue(enemy).is_outlined()).is_true()


func test_a_refresh_keeps_the_same_icon_and_outline() -> void:
	var enemy: Enemy = await _enemy()
	_apply(enemy.status_manager, "marked")
	var icon: Sprite3D = _cue(enemy).icon_of("marked")
	var overlay: Material = enemy.body_mesh.material_overlay
	_apply(enemy.status_manager, "marked")
	assert_object(_cue(enemy).icon_of("marked")).is_same(icon)
	assert_bool(icon.visible).is_true()
	assert_object(enemy.body_mesh.material_overlay).is_same(overlay)


func test_both_marks_hold_their_own_side_and_one_expiring_leaves_the_other() -> void:
	var enemy: Enemy = await _enemy()
	_apply(enemy.status_manager, "marked", 5.0)
	_apply(enemy.status_manager, "noted", 0.1)
	var cue: StatusMarkCue = _cue(enemy)
	assert_array(cue.shown_ids()).contains_exactly(["marked", "noted"])
	assert_float(cue.icon_of("marked").offset.x).is_less(0.0)
	assert_float(cue.icon_of("noted").offset.x).is_greater(0.0)
	var left: float = cue.icon_of("marked").offset.x
	enemy.status_manager._process(0.2)
	assert_array(cue.shown_ids()).contains_exactly(["marked"])
	assert_float(cue.icon_of("marked").offset.x).is_equal(left)
	assert_bool(cue.is_outlined()).is_true()
	enemy.status_manager._process(5.0)
	assert_array(cue.shown_ids()).is_empty()
	assert_object(enemy.body_mesh.material_overlay).is_null()
	assert_bool(cue.is_processing()).is_false()


func test_death_clears_the_mark_on_a_chaser_and_a_boss() -> void:
	var enemy: Enemy = await _enemy()
	var boss: Boss = (load(GUARDIAN) as PackedScene).instantiate()
	add_child(boss)
	auto_free(boss)
	boss.set_physics_process(false)
	StatusMarkCue.attach(boss, boss.status_manager)  # the game attaches it from BossHpBar
	for host: Node3D in [enemy, boss]:
		var manager := host.get_node("StatusEffectManager") as StatusEffectManager
		var body := host.get_node("BodyMesh") as MeshInstance3D
		_apply(manager, "marked")
		_apply(manager, "noted")
		assert_bool(_cue(host).is_outlined()).is_true()
		var health := host.get_node("Health") as Health
		if host is Boss:
			health.died.emit()  # a boss's phase gates keep one test hit from killing it; the death signal is what the cue listens to
		else:
			health.take_damage(999999.0, "physical")
		assert_array(_cue(host).shown_ids()).is_empty()
		assert_object(body.material_overlay).is_null()


func test_every_damage_taken_up_status_has_its_own_icon_shape() -> void:
	var shapes: Array[String] = []
	for id: String in ["marked", "noted"]:
		var cue: Dictionary = StatusMarkCue.cue_of(id)
		assert_dict(cue).is_not_empty()
		shapes.append(String(cue["shape"]))
	assert_str(shapes[0]).is_not_equal(shapes[1])
	# The silhouettes differ, not just the glyphs: the round one leaves the corners empty, the square sheet does not.
	var round_icon: Image = StatusMarkCue.icon_image("reticle", Color.WHITE)
	var square_icon: Image = StatusMarkCue.icon_image("note", Color.WHITE)
	assert_float(round_icon.get_pixel(8, 56).a).is_equal(0.0)
	assert_float(square_icon.get_pixel(8, 56).a).is_equal(1.0)


func test_a_bad_mark_cue_block_is_refused() -> void:
	var entry: Dictionary = StatusDatabase.get_status("marked").duplicate(true)
	assert_array(StatusDatabase.validate_entry(entry)).is_empty()
	entry["mark_cue"] = {"shape": "blob", "side": "up", "color": "red-ish"}
	assert_int(StatusDatabase.validate_entry(entry).size()).is_equal(4)
	assert_array(UiConfig.validate_mark_cue(UiConfig.mark_cue())).is_empty()


func test_a_status_with_a_bad_mark_cue_applies_without_a_cue() -> void:
	var enemy: Enemy = await _enemy()
	var def: Dictionary = StatusDatabase.get_status("marked")
	StatusDatabase._bad_ids["marked"] = true  # what the loader does with an entry validate_entry refuses
	_apply(enemy.status_manager, "marked")  # the database now hands out {} for it
	var shown: Array[String] = _cue(enemy).shown_ids()
	var overlay: Material = enemy.body_mesh.material_overlay
	StatusDatabase._bad_ids.erase("marked")
	assert_dict(def).is_not_empty()
	assert_array(shown).is_empty()
	assert_object(overlay).is_null()


func test_each_line_of_the_stack_label_keeps_its_own_colour() -> void:
	StatusStackLabel.reset_intros()
	var enemy: Enemy = await _enemy()
	var label := enemy.get_node("StatusStackLabel") as StatusStackLabel
	var stacking_bleed: Dictionary = StatusDatabase.get_status("bleed").duplicate(true)
	stacking_bleed["stacking"] = {"max_stacks": 5}  # a stat raises the cap in a run
	for i in 3:
		enemy.status_manager.apply_status("bleed", stacking_bleed, 9.0)
	var bleed_color: Color = label.modulate
	_apply(enemy.status_manager, "marked", 9.0)
	_apply(enemy.status_manager, "marked", 9.0)  # a later refresh inside the intro window keeps both colours
	assert_str(label.text).is_equal("Bleed x3\nMarked")
	assert_int(label.layers).is_equal(0)
	var drawn: Dictionary = {}
	for child: Node in label.get_children():
		var layer := child as Label3D
		if layer.visible:
			drawn[layer.text] = layer.modulate
	assert_dict(drawn).contains_keys(["Bleed x3", "Marked"])
	assert_that(drawn["Bleed x3"]).is_equal(bleed_color)
	assert_that(drawn["Marked"]).is_equal(Color.html(String(StatusMarkCue.cue_of("marked")["color"])))
	label._process(float(UiConfig.status_stacks()["intro_seconds"]) + 0.1)
	assert_str(label.text).is_equal("Bleed x3")
	assert_int(label.layers).is_equal(1)
	assert_that(label.modulate).is_equal(bleed_color)
	StatusStackLabel.reset_intros()
