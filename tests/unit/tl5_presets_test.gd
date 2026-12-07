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


const ROOMS_PER_ACT := 10  # TL6: --run-room=N past act 1 (rooms 11-20, 21-30) lives on the act's own map

## The act a preset's `--run-room=N` falls in (1 when it gives a --run-node or no room).
func _act_of(extra: Array) -> int:
	if _flag(extra, "run-node") != "" or _flag(extra, "run-room") == "":
		return 1
	return 1 + (int(_flag(extra, "run-room")) - 1) / ROOMS_PER_ACT


## The map the preset's launch builds (the act its room is in, of `--acts=N`, default data/map.json `acts`), or {} when the launch is not a map run.
func _map_of(extra: Array) -> Dictionary:
	var run_seed: int = int(_flag(extra, "run-seed")) if _flag(extra, "run-seed") != "" else 1
	var cfg: Dictionary = MapConfig.get_config()
	var acts: int = int(_flag(extra, "acts")) if _flag(extra, "acts") != "" else MapConfig.acts(cfg)
	var result: Dictionary = MapGenerator.build(run_seed, cfg, {}, _act_of(extra), acts)
	assert_bool(bool(result["ok"])).is_true()
	return result["map"]


func _node_id(map: Dictionary, extra: Array) -> int:
	if _flag(extra, "run-node") != "":
		return int(_flag(extra, "run-node"))
	var route: Array[int] = MapGraph.first_route(map)
	return route[(int(_flag(extra, "run-room")) - 1) % ROOMS_PER_ACT]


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
	assert_int(checked).is_greater_equal(20)


## TL6: a run-mode preset (scenario "") promises a screen, so it either resolves a node_type headless (the test above) or says why it can't in
## `unchecked_reason`. Arena presets (a scenario) name no map node and are exempt. A stale preset is removed, not excused.
func test_every_run_mode_preset_has_a_node_type_or_an_unchecked_reason() -> void:
	var presets: Dictionary = _presets()
	var unchecked: int = 0
	for key: String in presets:
		var preset: Dictionary = presets[key]
		if String(preset.get("scenario", "")) != "":
			continue
		var typed: bool = preset.has("node_type") or preset.has("screen")  # META3b: "screen" names a menu screen ("hq" or "start"), checked by the HQ preset test below
		var reason: String = String(preset.get("unchecked_reason", ""))
		assert_bool(typed or reason != "").override_failure_message("%s: a run-mode preset needs a node_type or an unchecked_reason" % key).is_true()
		assert_bool(typed and reason != "").override_failure_message("%s: node_type and unchecked_reason together; pick one" % key).is_false()
		if _flag(preset.get("extra", []), "run-room") != "" and not (preset.get("extra", []) as Array).has("--no-map"):
			assert_bool(typed).override_failure_message("%s: a map-run --run-room preset must be typed, not excused" % key).is_true()
		if not typed:
			unchecked += 1
	assert_int(unchecked).is_less_equal(8)


## META3b: a preset with `screen` is a menu screen over the run-2 start screen: it seeds scratch files, names no map node, and the "hq" ones carry the --open-hq flag.
func test_menu_screen_presets_seed_scratch_files_and_hq_ones_open_hq() -> void:
	var seen: int = 0
	for key: String in _presets():
		var preset: Dictionary = _presets()[key]
		if not preset.has("screen"):
			continue
		seen += 1
		assert_bool(["hq", "start"].has(String(preset["screen"]))).override_failure_message("%s: screen must be hq or start" % key).is_true()
		assert_bool(preset.has("node_type") or _flag(preset["extra"], "run-node") != "").override_failure_message("%s: a menu screen names no node" % key).is_false()
		assert_bool(preset.has("seed_profile") and preset.has("seed_loadouts")).override_failure_message("%s: needs scratch seeds" % key).is_true()
		assert_str(_flag(preset["extra"], "runs-finished")).override_failure_message("%s: the start screen needs --runs-finished=1" % key).is_equal("1")
		assert_str(_flag(preset["extra"], "open-hq")).override_failure_message("%s: --open-hq" % key).is_equal("1" if String(preset["screen"]) == "hq" else "")
	assert_int(seen).is_equal(15)  # UX2 added hq_rogue_overbudget, hq_rogue_level and hq_rogue_start_level (12 -> 15; qa updated the pinned count, the new presets pass every per-preset check above); META5b added hq_benefits_none, hq_benefits_ranks, hq_benefits_blocked and hq_rogue_ranks (8 -> 12); META4c added hq_rogue_fire, hq_wizard_fire, hq_rogue_flash and hq_rogue_bleed_open (qa updated the pinned count from 4)


func test_the_game_over_shares_preset_uses_a_scratch_profile() -> void:
	var preset: Dictionary = _presets()["game_over_shares"]
	var extra: Array = preset["extra"]
	assert_str(_flag(extra, "profile-path")).starts_with("user://scratch/")
	assert_str(_flag(extra, "profile-path")).is_not_equal("user://profile.json")
	assert_str(_flag(extra, "run-hp")).is_equal("1")
	assert_str(String(preset["actions"])).is_equal("6.6:ui_accept,8.0:ui_accept")
	assert_str(String(preset["after"])).is_equal("60")
	assert_bool(_presets().has("map_beat_skip")).override_failure_message("map_beat_skip was retired in TL6").is_false()


func test_the_capture_script_merges_extra_into_a_preset() -> void:
	var text: String = FileAccess.get_file_as_string("res://tools/capture_screenshot.ps1")
	assert_bool(text.contains("ReplaceExtra")).is_true()
	assert_bool(text.contains("explicit -Extra value wins")).is_true()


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
