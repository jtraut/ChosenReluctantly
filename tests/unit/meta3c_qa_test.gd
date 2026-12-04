class_name Meta3cQaTest
extends GdUnitTestSuite
## META3c (qa): the HQ build summary is checked against an independent sum from the tree JSON and against what StatModifiers applies when a run starts, on the capped
## Bleed fixture. Also the apply_args call site of the bad-path warning. Reads fixtures only; never touches the real profile or loadouts.

const FIXTURE := "res://tests/fixtures/hq/loadouts_bleed.json"


func before_test() -> void:
	CardDatabase.load_all()
	RelicDatabase.load_all()
	MetaConfig.reset()
	TreeDatabase.reset()
	RunConfig.reset_cache()


func after_test() -> void:
	LoadoutSession.reset()
	TreeDatabase.reset()
	MetaConfig.reset()
	RunConfig.reset_cache()


func _fixture_picks() -> Array[String]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var picks: Array[String] = []
	picks.assign((((parsed["classes"]["rogue"]["slots"][0] as Dictionary)["passive_allocation"] as Dictionary)["trees"] as Dictionary)["rogue"])
	return picks


func _summary_for(picks: Array[String]) -> Dictionary:
	var state: Dictionary = HqModel.new("rogue", "fire", {"version": 2, "trees": {"rogue": picks.duplicate()}}, 400).state()
	return HqView.build_summary([{"state": state["trees"][0], "data": TreeDatabase.get_tree("rogue")}], RunConfig.ui().get("hq", {}))


## What a run applies: the snapshot entries' modifiers fed into one StatModifiers, read back per stat.
func _applied(picks: Array[String]) -> Dictionary:
	var allocation: Dictionary = {"version": 2, "trees": {"rogue": picks.duplicate()}}
	var entries: Array[Dictionary] = PassiveStart.entries_for(allocation, TreeDatabase.all_trees())
	var mods := StatModifiers.new()
	var stats: Dictionary = {}
	for entry: Dictionary in entries:
		for mod: Variant in (entry["modifiers"] as Array):
			var m: Dictionary = mod
			mods.add_modifier(String(m["stat"]), String(entry["id"]), String(m["modifier_type"]), float(m["value"]))
			stats[String(m["stat"])] = String(m["modifier_type"])
	var out: Dictionary = {}
	for stat: String in stats:
		# base 100 for multiplicative stats, base 0 for additive: the result is the total change.
		out[stat] = {"type": stats[stat], "total": mods.apply(stat, 100.0) - 100.0 if stats[stat] == "multiplicative" else mods.apply(stat, 0.0)}
	return out


func test_the_fixture_summary_matches_an_independent_sum_and_what_the_run_applies() -> void:
	var picks: Array[String] = _fixture_picks()
	var applied: Dictionary = _applied(picks)
	var lines: Array = _summary_for(picks)["stats"]
	var texts: Dictionary = RunConfig.ui().get("hq", {})
	# one summary line per applied stat with a non-zero total, each line equal to what StatModifiers produced
	var expected: Array[String] = []
	for stat: String in applied:
		var total: float = float(applied[stat]["total"])
		if absf(total) < 0.00001:
			continue
		var mod_type: String = String(applied[stat]["type"])
		expected.append("%s %s" % [HqView.value_text(total / 100.0 if mod_type == "multiplicative" else total, mod_type), HqView.stat_name(stat, texts, false)])
	assert_array(lines).contains_exactly_in_any_order(expected)


func test_fixture_totals_against_the_tree_json_by_hand() -> void:
	var lines: Array = _summary_for(_fixture_picks())["stats"]
	# The fixture holds the Bleed keystone too. By hand from data/trees/rogue.json: stacks 1 + 2 + 7 = +10; Bleed damage 5% + 25% = +30%; light damage -35% + 4% = -31%;
	# heavy damage -35% + 4% = -31%; light delay -3% + -4% = -7% (multiplicative fractions sum, as StatModifiers does); max HP 2 + 2 = +4.
	assert_array(lines).contains(["+10 Bleed max stacks"])
	assert_array(lines).contains(["+30% Bleed damage"])
	assert_array(lines).contains(["-31% light attack damage"])
	assert_array(lines).contains(["-31% heavy attack damage"])
	assert_array(lines).contains(["-7% light attack delay"])
	assert_int(lines.size()).is_equal(14)
	assert_array(lines).contains(["+4 max HP"])
	assert_array(lines).contains(["+3 armor"])
	assert_array(lines).contains(["+4% card damage vs Bleed"])


func test_the_stacked_values_are_the_run_values_for_two_multiplicatives_on_one_stat() -> void:
	var picks: Array[String] = ["bl1", "bl2", "bl3", "bl_deep", "bl_n_deep", "bl_k"]
	var applied: Dictionary = _applied(picks)
	# status_damage_mult.bleed: bl2 +5% and bl_k +25%: one stack of factor 1.30, not 1.05 * 1.25
	assert_float(float(applied["status_damage_mult.bleed"]["total"])).is_equal_approx(30.0, 0.0001)
	assert_array(_summary_for(picks)["stats"]).contains(["+30% Bleed damage"])


func test_apply_args_with_a_missing_folder_path_still_keeps_the_named_path_and_has_no_errors() -> void:
	var profile: String = "/c/no_such_folder_meta3c_qa/profile.json"
	var loadouts: String = "/c/no_such_folder_meta3c_qa/loadouts.json"
	var errors: Array[String] = LoadoutSession.apply_args(PackedStringArray(["--profile-path=" + profile, "--loadouts-path=" + loadouts]))
	assert_array(errors).is_empty()
	assert_bool(LoadoutSession.profile_path_named).is_true()
	assert_str(LoadoutSession.profile_path).is_equal(profile)
	assert_str(LoadoutSession.path_warning("--profile-path", LoadoutSession.profile_path)).contains(profile)
	assert_str(LoadoutSession.path_warning("--loadouts-path", LoadoutSession.loadouts_path)).contains(loadouts)
	assert_bool(FileAccess.file_exists(profile)).is_false()


func test_the_summary_max_hp_line_is_what_the_run_start_path_adds() -> void:
	var state: RunState = RunState.new()
	var allocation: Dictionary = {"version": 2, "trees": {"rogue": _fixture_picks()}}
	assert_array(PassiveStart.apply(state, allocation, 400, {"character_id": "rogue", "element": "fire"})).is_empty()
	assert_float(state.passive_max_hp).is_equal_approx(4.0, 0.0001)
	assert_array(_summary_for(_fixture_picks())["stats"]).contains(["+4 max HP"])
