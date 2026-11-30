class_name Tl5PresetsTest
extends GdUnitTestSuite
## TL5: the capture presets land on the screen their names promise (a map change must fail here, not capture the wrong screen), and a
## --press list that a comma split cut apart is refused instead of losing its later steps (the run-mode "stall" of the UX1e smoke).

const PRESET_FILE := "res://tools/capture_presets.json"


func _presets() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PRESET_FILE))
	assert_bool(parsed is Dictionary).override_failure_message("capture_presets.json is not valid JSON").is_true()
	return parsed as Dictionary


## The value of `--<name>=...` in a preset's extra args, or "" when absent.
func _flag(extra: Array, name: String) -> String:
	for arg: Variant in extra:
		var text: String = String(arg)
		if text.begins_with("--%s=" % name):
			return text.substr(name.length() + 3)
	return ""


## The map the preset's launch builds (act 1 of `--acts=N`, default data/map.json `acts`), or {} when the launch is not a map run.
func _map_of(extra: Array) -> Dictionary:
	var run_seed: int = int(_flag(extra, "run-seed")) if _flag(extra, "run-seed") != "" else 1
	var cfg: Dictionary = MapConfig.get_config()
	var acts: int = int(_flag(extra, "acts")) if _flag(extra, "acts") != "" else MapConfig.acts(cfg)
	var result: Dictionary = MapGenerator.build(run_seed, cfg, {}, 1, acts)
	assert_bool(bool(result["ok"])).is_true()
	return result["map"]


func _node_id(map: Dictionary, extra: Array) -> int:
	if _flag(extra, "run-node") != "":
		return int(_flag(extra, "run-node"))
	var route: Array[int] = MapGraph.first_route(map)
	return route[int(_flag(extra, "run-room")) - 1]


func test_presets_that_name_a_node_resolve_to_that_node_type() -> void:
	var checked: int = 0
	var presets: Dictionary = _presets()
	for key: String in presets:
		var preset: Dictionary = presets[key]
		var extra: Array = preset.get("extra", [])
		var names_node: bool = _flag(extra, "run-node") != ""
		if names_node:
			assert_bool(preset.has("node_type")).override_failure_message("%s: --run-node needs a node_type in the preset" % key).is_true()
		if not preset.has("node_type"):
			continue
		var map: Dictionary = _map_of(extra)
		var id: int = _node_id(map, extra)
		var entry: Dictionary = MapGraph.node(map, id)
		assert_bool(entry.is_empty()).override_failure_message("%s: node %d is not on the map" % [key, id]).is_false()
		assert_str(String(entry["type"])).override_failure_message("%s: node %d is %s" % [key, id, entry["type"]]).is_equal(String(preset["node_type"]))
		if preset.has("leads_to"):
			var kinds: Array[String] = []
			for next_id: int in MapGraph.next_ids(map, id):
				kinds.append(String(MapGraph.node(map, next_id)["type"]))
			assert_array(kinds).override_failure_message("%s: node %d leads to %s" % [key, id, kinds]).contains([String(preset["leads_to"])])
		if preset.has("chest"):
			assert_str(String(entry.get("chest", ""))).override_failure_message("%s: chest size" % key).is_equal(String(preset["chest"]))
		checked += 1
	assert_int(checked).is_greater_equal(8)


func test_the_merchant_pickable_preset_exists_with_its_recipe() -> void:
	var preset: Dictionary = _presets()["merchant_pickable"]
	assert_array(preset["extra"]).contains_exactly(["--run-seed=54", "--run-node=30", "--run-clear-after=1", "--run-auto-choose=skip"])
	assert_str(String(preset["after"])).is_equal("4.0")


func test_descriptions_say_money_not_gold() -> void:
	var presets: Dictionary = _presets()
	var word := RegEx.create_from_string("(?i)\\bgold\\b")
	for key: String in presets:
		var text: String = String((presets[key] as Dictionary)["description"])
		assert_bool(word.search(text) != null).override_failure_message("%s: description says gold" % key).is_false()


func test_a_split_press_list_is_refused() -> void:
	# What `-Extra "--run-room=1,--press=0.1:dodge,1:slot_1"` became before TL5: only the first step stayed in --press.
	var parsed: Dictionary = CaptureArgs.parse(PackedStringArray(["--run-room=1", "--press=0.1:dodge", "1:slot_1", "2:attack_light"]))
	assert_str(String(parsed["press_error"])).contains("1:slot_1")
	assert_str(String(parsed["error"])).is_not_empty()
	var whole: Dictionary = CaptureArgs.parse(PackedStringArray(["--run-room=1", "--press=0.1:dodge,1:slot_1,2:attack_light"]))
	assert_str(String(whole["press_error"])).is_empty()
	assert_int((whole["presses"] as Array).size()).is_equal(3)


func test_the_capture_script_splits_extra_only_before_a_flag() -> void:
	var text: String = FileAccess.get_file_as_string("res://tools/capture_screenshot.ps1")
	assert_bool(text.contains('-split ",(?=--)"')).is_true()
	assert_bool(text.contains('-split ","')).override_failure_message("a plain comma split cuts a --press list").is_false()
