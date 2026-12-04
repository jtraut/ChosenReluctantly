class_name Meta3cTest
extends GdUnitTestSuite
## META3c: the run-start passives log line and the bad named path warning. Pure logic only; no real profile or loadouts file is touched.

const TREES_DIR := "res://tests/fixtures/trees_valid"
const TREE := "test_tree"


func before_test() -> void:
	TreeDatabase.load_all(TREES_DIR)


func after_test() -> void:
	TreeDatabase.reset()


func test_one_line_per_tree_with_nodes_and_spend() -> void:
	var state: RunState = RunState.new()
	var allocation: Dictionary = PassiveAllocation.make({TREE: ["dmg1", "hp1"]})
	assert_array(PassiveStart.apply(state, allocation, 500, {"character_id": "rogue", "element": "fire"})).is_empty()
	var table: Dictionary = TreeDatabase.all_trees()
	var lines: Array[String] = PassiveStart.applied_lines(state.passives, table)
	assert_int(lines.size()).is_equal(1)
	var spend: int = PassiveAllocation.spend_of(table[TREE], ["dmg1", "hp1"])
	assert_str(lines[0]).is_equal("Passives applied: %s 2 nodes (%d shares)" % [TREE, spend])


func test_an_empty_allocation_logs_nothing() -> void:
	assert_array(PassiveStart.applied_lines([] as Array[Dictionary], TreeDatabase.all_trees())).is_empty()


func test_a_missing_folder_warns_and_names_the_path() -> void:
	var path: String = "/c/no_such_folder_meta3c/profile.json"
	var message: String = LoadoutSession.path_warning("--profile-path", path)
	assert_str(message).contains(path)
	assert_str(message).contains("--profile-path")


func test_an_existing_folder_or_no_path_is_quiet() -> void:
	DirAccess.make_dir_recursive_absolute("user://tests")
	assert_str(LoadoutSession.path_warning("--profile-path", "user://tests/x.json")).is_empty()
	assert_str(LoadoutSession.path_warning("--loadouts-path", "")).is_empty()
