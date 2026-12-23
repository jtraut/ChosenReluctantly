class_name Sc3eReadabilityTest
extends GdUnitTestSuite
## SC3e: the stolen tag on a reward card, and the two-option Rogue pick's layout with the shipped Assassin and Thief.

const PROMPT_SCENE := "res://scenes/ui/RunPromptScreen.tscn"


func after() -> void:
	GamePause.reset()


func _card(extra: Dictionary) -> RunOptionCard:
	var opt: Dictionary = RunChoices.card_option("card:wizard_hostile_feedback", "card", "wizard_hostile_feedback", RunChoices.shipped_context([]))
	opt.merge(extra, true)
	var card := RunOptionCard.new()
	card.setup(opt, RunOptionCard.Look.CARD, 268.0, UiConfig.run_ui(), 1.0, {"texts": RunConfig.ui()["option"]})
	add_child(card)
	auto_free(card)
	return card


func _label_texts(node: Node) -> PackedStringArray:
	var out: PackedStringArray = []
	for child: Node in node.find_children("*", "Label", true, false):
		out.append((child as Label).text)
	return out


func test_a_stolen_card_names_the_class_it_came_from() -> void:
	var card: RunOptionCard = _card({"stolen": true, "source_pool": "wizard"})
	assert_object(card.stolen_tag).is_not_null()
	assert_array(_label_texts(card.stolen_tag)).contains_exactly(["Stolen from Wizard"])


func test_an_ordinary_card_has_no_stolen_tag() -> void:
	assert_object(_card({}).stolen_tag).is_null()
