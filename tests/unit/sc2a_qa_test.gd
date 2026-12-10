class_name Sc2aQaTest
extends GdUnitTestSuite
## SC2a qa: edge cases the build suite leaves open: an exhaustive stance table (every input combination against the stated rules), the empty-id tally edge, and the pool lookup with no data.


func after_test() -> void:
	SubclassDatabase.reset()


func test_stance_table_over_every_input_combination() -> void:
	for ranged: bool in [false, true]:
		for no_kite: bool in [false, true]:
			for flag: String in BotStance.FLAGS:
				for hook: bool in [false, true]:
					var want: String
					if flag == "close":
						want = BotStance.CLOSE
					elif flag == "kite":
						want = BotStance.KITE
					else:
						want = BotStance.CLOSE if (hook or no_kite or not ranged) else BotStance.KITE
					assert_str(BotStance.stance(ranged, no_kite, flag, hook)).is_equal(want)


func test_an_unknown_flag_is_treated_as_auto_by_the_pure_function_and_rejected_by_the_validator() -> void:
	assert_bool(BotStance.is_valid_flag("bogus")).is_false()
	assert_str(BotStance.stance(true, false, "bogus", false)).is_equal(BotStance.KITE)


func test_the_rogue_path_never_uses_tight_numbers_under_auto_without_a_subclass() -> void:
	assert_bool(BotStance.tight("auto", false)).is_false()
	assert_bool(BotStance.tight("kite", false)).is_false()


func test_the_tally_ignores_an_empty_subclass_id_and_an_unrelated_id() -> void:
	var tally: Dictionary = {}
	SubclassTally.record(tally, SubclassPick.OPTION_PREFIX)
	SubclassTally.record(tally, "")
	assert_bool(tally.is_empty()).is_true()
	assert_str(SubclassTally.line(tally)).is_equal("none")


func test_subclass_of_pool_is_empty_for_no_pool_unknown_pool_or_no_data() -> void:
	assert_str(SubclassPick.subclass_of_pool("")).is_equal("")
	assert_str(SubclassPick.subclass_of_pool("no_such_pool")).is_equal("")
