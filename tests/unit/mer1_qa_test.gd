extends GdUnitTestSuite
## MER1 qa (MER1-C guard): no player-facing text in /data says the lowercase word "gold" (money shows as $N), and the
## money format strings keep their literal "$". Keys and ids keep "gold"; only string VALUES are scanned. Proper names
## (Golden ...) are not the word "gold". The map legend's "Gold ring" is a colour name and is capitalised on purpose.

const MONEY_FORMATS: Dictionary = {
	"price_format": "$%d", "need_more": "Need $%d more", "gold_format": "$%d", "gold_earned": "+$%d",
	"gain_gold": "Gain $%d", "lose_gold": "Lose $%d", "item_format": "%s - $%d", "removal_format": "Remove a card - $%d",
}


func _json_files(dir: String, out: Array[String]) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		_json_files(dir.path_join(d), out)


func _scan(node: Variant, path: String, hits: Array[String], formats: Dictionary) -> void:
	var word := RegEx.new()
	word.compile("\bgold\b")
	if typeof(node) == TYPE_STRING:
		if word.search(String(node)) != null:
			hits.append("%s: %s" % [path, String(node)])
	elif typeof(node) == TYPE_DICTIONARY:
		for key: Variant in (node as Dictionary):
			var value: Variant = (node as Dictionary)[key]
			if MONEY_FORMATS.has(String(key)) and typeof(value) == TYPE_STRING:
				formats[String(key)] = String(value)
			_scan(value, "%s.%s" % [path, str(key)], hits, formats)
	elif typeof(node) == TYPE_ARRAY:
		var i: int = 0
		for item: Variant in (node as Array):
			_scan(item, "%s[%d]" % [path, i], hits, formats)
			i += 1


func test_no_data_string_value_says_gold_and_the_dollar_formats_survive() -> void:
	var files: Array[String] = []
	_json_files("res://data", files)
	assert_int(files.size()).is_greater(20)
	var hits: Array[String] = []
	var formats: Dictionary = {}
	for file: String in files:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
		assert_bool(parsed != null).override_failure_message("unparseable: " + file).is_true()
		_scan(parsed, file, hits, formats)
	assert_array(hits).override_failure_message("lowercase 'gold' in player-facing text: %s" % str(hits)).is_empty()
	for key: String in MONEY_FORMATS:
		if formats.has(key):  # a key may legitimately live in only some files
			assert_str(String(formats[key])).override_failure_message("%s lost its literal $: %s" % [key, formats[key]]).contains("$")
	assert_str(String(formats.get("price_format", ""))).is_equal("$%d")
	assert_str(String(formats.get("need_more", ""))).is_equal("Need $%d more")


func test_the_dollar_fallbacks_format_without_error() -> void:
	assert_str(String("$%d") % 12).is_equal("$12")
	assert_str(String("Needs $%d (you have $%d)") % [30, 5]).is_equal("Needs $30 (you have $5)")
