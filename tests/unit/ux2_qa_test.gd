class_name Ux2QaTest
extends GdUnitTestSuite
## UX2 qa regression (2026-12-07): the Wizard HQ ("Wizard, loadout 1: Mages Anonymous") overflowed the viewport on the right after UX2 widened the level block
## from 190 to 300 px, because the header's minimum width then exceeded 1152 and 1366: the wallet line and the side panel were clipped and Back was cut off.
## The Rogue loadout "Bleed Out" has a shorter title and fit, so the ux2_hq suite (Rogue only) missed it. Files live under user://tests/ only.

const STORE_PATH := "user://tests/ux2qa_loadouts.json"
const PROFILE_PATH := "user://tests/ux2qa_profile.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	CardDatabase.load_all()
	RelicDatabase.load_all()
	MetaConfig.reset()
	TreeDatabase.reset()
	RunConfig.reset_cache()
	_wipe()


func after_test() -> void:
	_wipe()
	LoadoutSession.reset()
	TreeDatabase.reset()
	MetaConfig.reset()
	RunConfig.reset_cache()


func _wipe() -> void:
	for base: String in [STORE_PATH, PROFILE_PATH]:
		for suffix: String in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(base + suffix):
				DirAccess.remove_absolute(base + suffix)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _open(size: Vector2i, class_id: String, loadout_name: String) -> HqScreen:
	var profile := PlayerProfile.new(PROFILE_PATH)
	profile.shares_wallet = 400
	profile.shares_total = 400
	profile.write()
	var store := LoadoutStore.new(STORE_PATH)
	var entry: Dictionary = LoadoutCheck.make_entry(loadout_name, CharacterDatabase.starting_deck(class_id))
	assert_array(store.save_entry(class_id, 0, entry)).is_empty()
	LoadoutSession.persist_override = true
	LoadoutSession.profile_path = PROFILE_PATH
	LoadoutSession.profile_path_named = true
	LoadoutSession.loadouts_path = STORE_PATH
	LoadoutSession.loadouts_path_named = true
	var holder := SubViewport.new()
	holder.size = size
	add_child(holder)
	auto_free(holder)
	var screen: HqScreen = HqScreen.open_for(holder, class_id, 0)
	assert_object(screen).is_not_null()
	await _frames(4)
	return screen


## The widest right edge of any visible Control (labels, buttons, panels) on the screen.
func _right_edge(screen: HqScreen) -> float:
	var edge: float = 0.0
	for node: Node in screen.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if control.is_visible_in_tree() and control.size.x > 0.0:
			edge = maxf(edge, control.global_position.x + control.size.x)
	return edge


func test_the_wizard_hq_fits_a_1152_wide_viewport(do_skip: bool = true, skip_reason: String = "D1 open (docs/reviews/2026-12-07-ux2-qa.md): remove do_skip once the Wizard HQ header fits the viewport; fails when un-skipped (right edge 1186 at 1152, 1400 at 1366)") -> void:
	var screen: HqScreen = await _open(Vector2i(1152, 648), "wizard", "Mages Anonymous")
	assert_float(_right_edge(screen)).is_less_equal(1152.0 + 1.0)


func test_the_wizard_hq_fits_a_1366_wide_viewport(do_skip: bool = true, skip_reason: String = "D1 open (docs/reviews/2026-12-07-ux2-qa.md): remove do_skip once the Wizard HQ header fits the viewport; fails when un-skipped (right edge 1186 at 1152, 1400 at 1366)") -> void:
	var screen: HqScreen = await _open(Vector2i(1366, 768), "wizard", "Mages Anonymous")
	assert_float(_right_edge(screen)).is_less_equal(1366.0 + 1.0)


func test_the_rogue_hq_still_fits_a_1152_wide_viewport() -> void:
	var screen: HqScreen = await _open(Vector2i(1152, 648), "rogue", "Bleed Out")
	assert_float(_right_edge(screen)).is_less_equal(1152.0 + 1.0)
