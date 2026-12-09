class_name Ux3bSlotNamesTest
extends GdUnitTestSuite
## UX3b: authored player-facing text names a slot one way only, "<Slot> slot (<key>)" (eyes 76 default). A slot name without its key, or the
## tile names "Attack: Single" / "Attack: AoE", fails here so new content keeps the rule. Card names and "Movement card" are not flagged.

const SLOT_KEYS: Dictionary = {"Attack": "Q", "Area": "E", "Utility": "F", "Movement": "Ctrl", "Recovery": "R"}
const TEXT_DIRS: Array[String] = ["res://data/relics", "res://data/trees", "res://data/events", "res://data/cards", "res://data/subclasses"]
const TEXT_FILES: Array[String] = ["res://data/meta.json", "res://data/statuses.json", "res://data/keywords.json", "res://data/ui.json", "res://data/characters.json"]
const SKIP_KEYS: Array[String] = ["id", "name", "display_name", "stat", "slot", "slot_type", "type", "kind"]


## Problems in one authored string (empty when fine).
static func slot_problems(text: String) -> Array[String]:
	var problems: Array[String] = []
	var tile := RegEx.create_from_string("Attack: (Single|AoE)")
	if tile.search(text) != null:
		problems.append("tile name used: " + text)
	for slot: String in SLOT_KEYS:
		var key: String = SLOT_KEYS[slot]
		var named := RegEx.create_from_string("\\b%s slot(?! \\(%s\\))" % [slot, key])
		if named.search(text) != null:
			problems.append("'%s slot' without (%s): %s" % [slot, key, text])
		if slot != "Attack" and slot != "Area":
			var bare := RegEx.create_from_string("\\b%s( base)? cooldowns?\\b" % slot)
			if bare.search(text) != null:
				problems.append("'%s cooldown' without 'slot (%s)': %s" % [slot, key, text])
	return problems


static func _collect(node: Variant, key: String, out: Array[String]) -> void:
	if node is Dictionary:
		for k: Variant in (node as Dictionary):
			_collect((node as Dictionary)[k], String(k), out)
	elif node is Array:
		for item: Variant in (node as Array):
			_collect(item, key, out)
	elif node is String and not SKIP_KEYS.has(key) and not key.begins_with("_"):
		out.append(node)


func _files() -> Array[String]:
	var files: Array[String] = TEXT_FILES.duplicate()
	for dir_path: String in TEXT_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		for file_name: String in dir.get_files():
			if file_name.ends_with(".json"):
				files.append(dir_path + "/" + file_name)
	return files


func test_checker_flags_bad_text_and_passes_good_text() -> void:
	assert_array(slot_problems("Movement cooldown -3%.")).is_not_empty()
	assert_array(slot_problems("Your Recovery slot takes 50% longer.")).is_not_empty()
	assert_array(slot_problems("Your Recovery slot's base cooldown is 2 s longer.")).is_not_empty()
	assert_array(slot_problems("Every 3rd Attack: AoE card you cast.")).is_not_empty()
	assert_array(slot_problems("Movement slot (R) cooldown -3%.")).is_not_empty()  # wrong key
	assert_array(slot_problems("Movement slot (Ctrl) cooldown -3%.")).is_empty()
	assert_array(slot_problems("Area slot (E) card cooldowns -5%.")).is_empty()
	assert_array(slot_problems("Movement cards leave a 2 s line of fire. Swapping a dead Utility or Movement card is free.")).is_empty()
	assert_array(slot_problems("Light attacks are faster. Attack the Area.")).is_empty()


func test_shipped_authored_text_names_slots_with_their_key() -> void:
	var failures: Array[String] = []
	var scanned: int = 0
	for path: String in _files():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed == null:
			continue
		var strings: Array[String] = []
		_collect(parsed, "", strings)
		for text: String in strings:
			scanned += 1
			for problem: String in slot_problems(text):
				failures.append(path.get_file() + ": " + problem)
	assert_int(scanned).is_greater(500)
	assert_array(failures).is_empty()
