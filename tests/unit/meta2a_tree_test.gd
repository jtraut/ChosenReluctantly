class_name Meta2aTreeTest
extends GdUnitTestSuite
## META2a: the passive tree format and its validator (each rule), the loader, and the node-cost defaults. The test tree is fixture data; no tree ships.

const VALID_DIR := "res://tests/fixtures/trees_valid"
const BAD_DIR := "res://tests/fixtures/trees_bad"


func before_test() -> void:
	MetaConfig.reset()
	RelicDatabase.load_all()
	TreeDatabase.reset()


func after_test() -> void:
	TreeDatabase.reset()
	MetaConfig.reset()


static func fixture_tree() -> Dictionary:
	var file := FileAccess.open(VALID_DIR + "/test_tree.json", FileAccess.READ)
	return (JSON.parse_string(file.get_as_text()) as Dictionary)


func _problems(tree: Dictionary) -> Array[String]:
	return PassiveTree.validate(tree, "test_tree", RelicDatabase.all_relics())


func _has(problems: Array[String], needle: String) -> bool:
	return problems.any(func(p: String) -> bool: return p.contains(needle))


func _node(tree: Dictionary, id: String) -> Dictionary:
	for node: Variant in (tree["nodes"] as Array):
		if (node as Dictionary)["id"] == id:
			return node
	return {}


func test_fixture_tree_is_valid() -> void:
	assert_array(_problems(fixture_tree())).is_empty()


func test_shipped_trees_load_clean() -> void:
	assert_array(TreeDatabase.load_all()).is_empty()  # none ship in META2a; this keeps holding when META2b adds the Rogue tree


func test_loader_loads_fixture_and_reports_bad_files() -> void:
	assert_array(TreeDatabase.load_all(VALID_DIR)).is_empty()
	assert_bool(TreeDatabase.has_tree("test_tree")).is_true()
	assert_int((TreeDatabase.get_tree("test_tree")["nodes"] as Array).size()).is_equal(10)


func test_default_costs_and_cap_math() -> void:
	var tree: Dictionary = fixture_tree()
	assert_int(MetaConfig.node_cost("small")).is_equal(10)
	assert_int(MetaConfig.node_cost("notable")).is_equal(30)
	assert_int(MetaConfig.node_cost("keystone")).is_equal(60)
	assert_int(PassiveTree.node_cost(_node(tree, "start"))).is_equal(0)
	# 5 smalls 50 + 2 notables 60 + 2 keystones 120
	assert_int(PassiveTree.full_cost(tree)).is_equal(230)
	assert_int(PassiveTree.cap_shares(tree)).is_equal(138)
	_node(tree, "dmg1")["cost"] = 25
	assert_int(PassiveTree.full_cost(tree)).is_equal(245)


func test_node_costs_in_data_are_validated() -> void:
	var good: Dictionary = {"shares_per_elite": 3, "node_costs": {"small": 10, "notable": 30, "keystone": 60}, "shares_per_boss": {"mini_boss_act1": 1, "mini_boss_act2": 1, "final_boss": 1}}
	assert_array(MetaConfig.validate(good)).is_empty()
	var bad: Dictionary = good.duplicate(true)
	(bad["node_costs"] as Dictionary)["small"] = 0
	assert_bool(_has(MetaConfig.validate(bad), "node_costs.small")).is_true()
	(bad["node_costs"] as Dictionary).erase("small")
	assert_bool(_has(MetaConfig.validate(bad), "node_costs.small")).is_true()


func test_rejects_a_link_that_does_not_resolve() -> void:
	var tree: Dictionary = fixture_tree()
	(_node(tree, "hp1")["links"] as Array).append("ghost")
	assert_bool(_has(_problems(tree), "'ghost', which does not exist")).is_true()


func test_rejects_a_one_way_link() -> void:
	var tree: Dictionary = fixture_tree()
	(_node(tree, "hp1")["links"] as Array).append("notable_a")
	assert_bool(_has(_problems(tree), "does not link back")).is_true()


func test_rejects_an_unreachable_node() -> void:
	var tree: Dictionary = fixture_tree()
	(tree["nodes"] as Array).append({"id": "island", "kind": "small", "name": "Island", "links": [], "rule_text": "x", "effect": {"modifiers": [{"stat": "move_speed", "modifier_type": "multiplicative", "value": 0.01}]}})
	assert_bool(_has(_problems(tree), "not reachable from the start: island")).is_true()


func test_rejects_missing_or_second_start() -> void:
	var tree: Dictionary = fixture_tree()
	_node(tree, "hp1")["kind"] = "start"
	_node(tree, "hp1").erase("effect")
	_node(tree, "hp1").erase("rule_text")
	assert_bool(_has(_problems(tree), "exactly one start node (found 2)")).is_true()
	var none: Dictionary = fixture_tree()
	_node(none, "start")["kind"] = "small"
	assert_bool(_has(_problems(none), "exactly one start node (found 0)")).is_true()


func test_cap_pct_must_be_50_to_75() -> void:
	for pct: int in [49, 76, 0, 100]:
		var tree: Dictionary = fixture_tree()
		tree["spend_cap_pct"] = pct
		assert_bool(_has(_problems(tree), "spend_cap_pct must be a whole number from 50 to 75")).override_failure_message("pct %d accepted" % pct).is_true()
	for pct: int in [50, 60, 75]:
		var ok: Dictionary = fixture_tree()
		ok["spend_cap_pct"] = pct
		assert_array(_problems(ok)).is_empty()
	var text: Dictionary = fixture_tree()
	text["spend_cap_pct"] = "60"
	assert_bool(_has(_problems(text), "spend_cap_pct")).is_true()
	var missing: Dictionary = fixture_tree()
	missing.erase("spend_cap_pct")
	assert_bool(_has(_problems(missing), "spend_cap_pct")).is_true()


func test_cap_must_be_below_full_cost() -> void:
	# A tree with only a start node has full cost 0, so no cap is below it.
	var tree: Dictionary = {"id": "test_tree", "name": "T", "scope": "class", "owner": "rogue", "spend_cap_pct": 60, "nodes": [{"id": "start", "kind": "start", "name": "S", "links": []}]}
	assert_bool(_has(_problems(tree), "not below the tree's full cost")).is_true()


func test_choice_group_needs_two_members() -> void:
	var tree: Dictionary = fixture_tree()
	_node(tree, "keystone_b").erase("choice_group")
	assert_bool(_has(_problems(tree), "choice_group 'keystones' has 1 node")).is_true()


func test_small_cannot_carry_triggers_and_needs_an_effect() -> void:
	var tree: Dictionary = fixture_tree()
	var spec: Dictionary = (_node(tree, "notable_a")["effect"] as Dictionary).duplicate(true)
	_node(tree, "hp1")["effect"] = spec
	assert_bool(_has(_problems(tree), "stat modifiers only")).is_true()
	var empty: Dictionary = fixture_tree()
	_node(empty, "hp1")["effect"] = {}
	assert_bool(_has(_problems(empty), "at least one modifier or trigger")).is_true()


func test_modifiers_use_the_relic_rules() -> void:
	var tree: Dictionary = fixture_tree()
	_node(tree, "spd1")["effect"] = {"modifiers": [{"stat": "move_speed", "modifier_type": "sideways", "value": 0.03}]}
	assert_bool(_has(_problems(tree), "modifier_type")).is_true()
	var hp: Dictionary = fixture_tree()
	_node(hp, "hp1")["effect"] = {"modifiers": [{"stat": "max_hp", "modifier_type": "additive", "value": 0.5}]}
	assert_bool(_has(_problems(hp), "max_hp")).is_true()


func test_bad_trigger_in_a_notable_is_rejected() -> void:
	var tree: Dictionary = fixture_tree()
	((_node(tree, "notable_a")["effect"] as Dictionary)["triggers"] as Array)[0]["event"] = "no_such_event"
	assert_bool(not _problems(tree).is_empty()).is_true()


func test_notable_may_not_copy_a_relic_rule_exactly() -> void:
	var tree: Dictionary = fixture_tree()
	var heavy: Dictionary = RelicDatabase.get_relic("heavy_sigh")
	_node(tree, "notable_a")["effect"] = {"triggers": heavy["triggers"].duplicate(true), "modifiers": []}
	assert_bool(_has(_problems(tree), "copies the rule of relic 'heavy_sigh'")).is_true()
	# A keystone too, and a number that is 6 in the relic and 6.0 here is still the same rule.
	var again: Dictionary = fixture_tree()
	var copy: Array = heavy["triggers"].duplicate(true)
	copy[0]["effects"][0]["params"]["damage"] = 6.0
	_node(again, "keystone_a")["effect"] = {"triggers": copy}
	assert_bool(_has(_problems(again), "node 'keystone_a'")).is_true()
	# A small is not checked (its numbers are a stat step), and a changed number is not a copy.
	var changed: Dictionary = fixture_tree()
	var tweaked: Array = heavy["triggers"].duplicate(true)
	tweaked[0]["effects"][0]["params"]["damage"] = 7
	_node(changed, "notable_a")["effect"] = {"triggers": tweaked}
	assert_array(_problems(changed)).is_empty()


func test_rejects_unknown_keys_kind_owner_and_duplicates() -> void:
	var tree: Dictionary = fixture_tree()
	tree["colour"] = 1
	_node(tree, "hp1")["kind"] = "huge"
	tree["owner"] = "fire"
	(tree["nodes"] as Array).append((_node(tree, "spd1")).duplicate(true))
	var problems: Array[String] = _problems(tree)
	assert_bool(_has(problems, "unknown key 'colour'")).is_true()
	assert_bool(_has(problems, "'kind' must be one of")).is_true()
	assert_bool(_has(problems, "not a class pool")).is_true()
	assert_bool(_has(problems, "duplicate node id")).is_true()
	assert_bool(_has(PassiveTree.validate("nope", "", []), "must be a JSON object")).is_true()


func test_loader_skips_and_reports_invalid_files() -> void:
	var problems: Array[String] = TreeDatabase.load_all(BAD_DIR)
	assert_int(problems.size()).is_equal(2)
	assert_array(TreeDatabase.ids()).is_empty()
