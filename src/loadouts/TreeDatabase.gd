class_name TreeDatabase
extends RefCounted
## META2a: the passive-tree loader. Reads every *.json in data/trees (one tree per file, the id equals the file name), validates each with PassiveTree and
## push_error()s and skips anything invalid, like RelicDatabase does for relics. A missing or empty data/trees is fine and means "no trees" (git keeps no empty
## directories, and no tree ships until META2b), so an account with no allocation never touches this.
## Tests load a fixture directory with `load_all(dir)` and call `reset()` afterwards.

const DEFAULT_DIR := "res://data/trees"

static var _trees: Dictionary = {}
static var _loaded_dir: String = ""
static var _problems: Array[String] = []


## Loads `dir_path` (replacing what was loaded) and returns the problems found; each is also push_error'd.
static func load_all(dir_path: String = DEFAULT_DIR) -> Array[String]:
	_trees.clear()
	_problems = []
	_loaded_dir = dir_path
	if not DirAccess.dir_exists_absolute(dir_path):
		return _problems
	var dir := DirAccess.open(dir_path)
	if dir == null:
		_report("could not open directory '%s'" % dir_path)
		return _problems
	var files: Array[String] = []
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			files.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	files.sort()
	for name: String in files:
		_load_file(dir_path.path_join(name))
	return _problems


static func reset() -> void:
	_trees.clear()
	_problems = []
	_loaded_dir = ""


static func problems() -> Array[String]:
	_ensure_loaded()
	return _problems


static func has_tree(tree_id: String) -> bool:
	_ensure_loaded()
	return _trees.has(tree_id)


static func get_tree(tree_id: String) -> Dictionary:
	_ensure_loaded()
	return _trees.get(tree_id, {})


## All loaded trees by id (a copy of the table; the trees themselves are shared, do not edit them).
static func all_trees() -> Dictionary:
	_ensure_loaded()
	return _trees.duplicate()


static func ids() -> Array[String]:
	_ensure_loaded()
	var result: Array[String] = []
	for id: Variant in _trees.keys():
		result.append(String(id))
	result.sort()
	return result


static func _ensure_loaded() -> void:
	if _loaded_dir.is_empty():
		load_all()


static func _load_file(file_path: String) -> void:
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		_report("could not open '%s'" % file_path)
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		_report("'%s' is not valid JSON (line %d: %s)" % [file_path, json.get_error_line(), json.get_error_message()])
		return
	var errors: Array[String] = PassiveTree.validate(json.data, file_path.get_file().get_basename(), RelicDatabase.all_relics())
	if not errors.is_empty():
		_report("'%s' is invalid: %s" % [file_path, "; ".join(errors)])
		return
	_trees[String((json.data as Dictionary)["id"])] = json.data


static func _report(problem: String) -> void:
	_problems.append(problem)
	push_error("TreeDatabase: " + problem)
