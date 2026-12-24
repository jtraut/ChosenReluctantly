class_name Sc3eRecheckQaTest
extends GdUnitTestSuite
## qa SC3e re-check: B1 (mark_cue validation) and N4 (one child Label3D per line when an enemy's label lines differ in colour).

const CHASER := "res://scenes/enemies/MeleeChaser.tscn"


func before_test() -> void:
	StatusStackLabel.reset_intros()


func after_test() -> void:
	StatusStackLabel.reset_intros()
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


func _apply(enemy: Enemy, id: String, times: int = 1, seconds: float = 30.0) -> void:
	var def: Dictionary = StatusDatabase.get_status(id).duplicate(true)
	if id == "bleed" or id == "burn":
		def["stacking"] = {"max_stacks": 5}  # a stat raises the cap in a run
	for i: int in times:
		enemy.status_manager.apply_status(id, def, seconds)


func _label(enemy: Enemy) -> StatusStackLabel:
	return enemy.find_child("StatusStackLabel", true, false) as StatusStackLabel


## What the camera draws, top to bottom: the root (render layers on) or its visible children, never both.
func _drawn(label: StatusStackLabel) -> Array[String]:
	var layers_on: Array[Label3D] = []
	for child: Node in label.get_children():
		if child is Label3D and (child as Label3D).visible:
			layers_on.append(child)
	layers_on.sort_custom(func(a: Label3D, b: Label3D) -> bool: return a.offset.y > b.offset.y)
	assert_bool(label.layers == 0).override_failure_message("root drawn with children, or nothing drawn: %s" % label.text).is_equal(not layers_on.is_empty())
	var out: Array[String] = []
	if layers_on.is_empty():
		out.assign(Array(label.text.split("\n", false)))
	for layer: Label3D in layers_on:
		out.append(layer.text)
	return out


func _check(label: StatusStackLabel, expected: Array[String], step: String) -> void:
	assert_array(_drawn(label)).override_failure_message("%s: drew %s" % [step, _drawn(label)]).contains_exactly(expected)
	assert_str(label.text).override_failure_message(step).is_equal("\n".join(expected))


func test_children_follow_the_lines_and_are_never_drawn_with_the_root() -> void:
	StatusStackLabel._introduced = {"bleed": true, "burn": true, "marked": true, "noted": true}
	var enemy: Enemy = await _enemy()
	var label: StatusStackLabel = _label(enemy)
	_apply(enemy, "bleed", 3)
	_check(label, ["Bleed x3"], "one status")
	var bleed_color: Color = label.modulate
	assert_int(label.get_child_count()).is_equal(0)
	_apply(enemy, "burn", 2)
	_check(label, ["Bleed x3", "Burn x2"], "two colours")
	assert_int(label.get_child_count()).is_equal(2)
	var burn_color: Color = (label.get_child(1) as Label3D).modulate
	assert_that((label.get_child(0) as Label3D).modulate).is_equal(bleed_color)
	assert_that(burn_color).is_not_equal(bleed_color)
	enemy.status_manager.consume_status("bleed")
	_check(label, ["Burn x2"], "bleed gone")
	assert_that(label.modulate).is_equal(burn_color)
	enemy.status_manager.consume_status("burn")
	assert_bool(label.visible).is_false()
	assert_str(label.text).is_empty()
	for i: int in 3:  # back and forth: the two children are reused, not added to
		_apply(enemy, "bleed", 2)
		_apply(enemy, "burn", 2)
		_check(label, ["Bleed x2", "Burn x2"], "mixed again")
		assert_int(label.get_child_count()).is_equal(2)
		enemy.status_manager.consume_status("bleed")
		enemy.status_manager.consume_status("burn")
		assert_bool(label.visible).is_false()


func test_three_lines_down_to_two_and_the_intro_running_out() -> void:
	StatusStackLabel._introduced = {"bleed": true, "burn": true}
	var enemy: Enemy = await _enemy()
	var label: StatusStackLabel = _label(enemy)
	_apply(enemy, "bleed", 2)
	_apply(enemy, "burn", 2)
	_apply(enemy, "marked")
	_apply(enemy, "noted")
	_check(label, ["Bleed x2", "Burn x2", "Marked", "Noted"], "four lines")
	assert_that((label.get_child(2) as Label3D).modulate).is_equal((label.get_child(3) as Label3D).modulate)
	enemy.status_manager.consume_status("burn")
	_check(label, ["Bleed x2", "Marked", "Noted"], "burn gone")
	enemy.status_manager.consume_status("bleed")
	_check(label, ["Marked", "Noted"], "only the two violet names: one colour, the root draws")
	assert_int(label.layers).is_equal(1)
	_apply(enemy, "bleed", 2)
	label._process(float(UiConfig.status_stacks()["intro_seconds"]) + 0.1)
	_check(label, ["Bleed x2"], "intro over")


func test_every_child_dims_under_a_neighbours_number_and_not_under_its_own() -> void:
	var enemy: Enemy = await _enemy()
	var label: StatusStackLabel = _label(enemy)
	var camera := Camera3D.new()
	add_child(camera)
	auto_free(camera)
	camera.global_position = label.global_position + Vector3(0.0, 0.0, 8.0)
	camera.make_current()
	_apply(enemy, "bleed", 3)
	_apply(enemy, "burn", 2)
	var floor_alpha: float = float(UiConfig.status_stacks()["number_dim_alpha"])
	var spot: Vector3 = label.global_position
	for case: Array in [[Vector3(0.1, 0.0, 0.0), 1.0], [Vector3(float(UiConfig.status_stacks()["own_number_radius"]) + 0.05, 0.0, 0.0), floor_alpha]]:
		var number := DamageNumber.new()
		add_child(number)
		number.global_position = spot + (case[0] as Vector3)
		number.text = "1234567"
		number.font_size = 96
		number.pixel_size = 0.01
		DamageNumber.live.append(number)
		for i: int in 60:
			label._process(0.05)
		for child: Node in label.get_children():
			assert_float((child as Label3D).modulate.a).override_failure_message("%s at %s" % [(child as Label3D).text, case[0]]).is_equal_approx(float(case[1]), 0.001)
		DamageNumber.live.erase(number)
		number.free()
	for i: int in 60:
		label._process(0.05)
	for child: Node in label.get_children():
		assert_float((child as Label3D).modulate.a).is_equal(1.0)


func test_children_leave_size_and_height_alone_and_go_with_the_enemy() -> void:
	var enemy: Enemy = await _enemy()
	var label: StatusStackLabel = _label(enemy)
	_apply(enemy, "bleed", 3)
	_apply(enemy, "burn", 2)
	assert_vector(label.cached_size()).is_equal(StatusStackLabel.text_size(label.text, label.font_size, label.pixel_size))
	assert_float(label.position.y).is_equal(label.base_world().y - (label.get_parent() as Node3D).global_position.y)
	var first: Label3D = label.get_child(0)
	enemy.health.take_damage(1.0e9, "physical")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(is_instance_valid(label)).is_false()
	assert_bool(is_instance_valid(first)).is_false()


func test_each_bad_mark_cue_field_and_a_missing_one_are_each_reported() -> void:
	for key: String in ["shape", "side", "color", "outline_color"]:
		var missing: Dictionary = StatusDatabase.get_status("marked").duplicate(true)
		(missing["mark_cue"] as Dictionary).erase(key)
		assert_int(StatusDatabase.validate_entry(missing).size()).override_failure_message(key).is_equal(1)
	for bad: Variant in [5, 1.5, [], {}, null, false, ""]:
		var entry: Dictionary = StatusDatabase.get_status("marked").duplicate(true)
		entry["mark_cue"] = {"shape": bad, "side": bad, "color": bad, "outline_color": bad}
		assert_int(StatusDatabase.validate_entry(entry).size()).override_failure_message(str(bad)).is_equal(4)
		entry["mark_cue"] = bad
		assert_int(StatusDatabase.validate_entry(entry).size()).override_failure_message("block %s" % str(bad)).is_equal(1 if typeof(bad) != TYPE_DICTIONARY else 4)
