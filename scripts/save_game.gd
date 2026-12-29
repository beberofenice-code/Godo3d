class_name SaveGame
## The save of Waipu Hospital, in user://save.json. Only a lit lantern writes it, through LevelSave. Craben Hospital has one
## of its own beside it, see keep_apart().

const VERSION := 1

static var path := "user://save.json"
## CONTINUE sets this. The level then starts from the save instead of the beginning.
static var resuming := false

## Where his own save lies while a try-out has the other one, see try_out(). Empty when none is on.
static var _own_path := ""
## Where the save of Waipu lies while the level of another map is there. Empty when none is.
static var _main_path := ""


## Writes a second file first, so that a phone that dies halfway keeps the old save.
static func write(data: Dictionary) -> Error:
	data["version"] = VERSION
	var draft := path + ".tmp"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		DirAccess.remove_absolute(draft)
		return result
	return DirAccess.rename_absolute(draft, path)


## Empty if there is no save, or none that can be used.
static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or json.data is not Dictionary:
		return {}
	var data: Dictionary = json.data
	# Older saves lack these two. They are all his.
	data.get_or_add("character", GameSession.DEFAULT_CHARACTER)
	data.get_or_add("states", {})
	return data if _is_good(data) else {}


static func exists() -> bool:
	return not read().is_empty()


static func erase() -> void:
	resuming = false
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## For the test button of the main menu. Until end_try_out() all saving goes into a file of its own, so that his save stays
## as it is.
static func try_out(data: Dictionary) -> Error:
	if not is_try_out():
		_own_path = path
		path = path.get_basename() + "_try_out.json"
	return write(data)


static func is_try_out() -> bool:
	return not _own_path.is_empty()


static func end_try_out() -> void:
	if not is_try_out():
		return
	erase()
	path = _own_path
	_own_path = ""


## While the level of this map is there, all saving goes into a file of its own.
static func keep_apart(map_id: String) -> void:
	if _main_path.is_empty():
		_main_path = path
		path = path_of(map_id)


static func back_to_main() -> void:
	if not _main_path.is_empty():
		path = _main_path
		_main_path = ""


static func path_of(map_id: String) -> String:
	return (_main_path if _main_path else path).get_basename() + "_%s.json" % map_id


## The save of another map, from outside of its level. Empty if there is none.
static func read_of(map_id: String) -> Dictionary:
	return _read_from(path_of(map_id))


## How far the squad of this phone's host has come on this map, on this phone alone. See scripts/craben/craben.gd.
static func squad_path(map_id: String) -> String:
	return path_of(map_id).get_basename() + "_squad.json"


static func read_squad(map_id: String) -> Dictionary:
	var data := _read_from(squad_path(map_id))
	return data if data.get("map") == map_id and data.get("own") is Dictionary else {}


static func write_squad(map_id: String, data: Dictionary) -> Error:
	var before := path
	path = squad_path(map_id)
	var result := write(data)
	path = before
	return result


static func erase_squad(map_id: String) -> void:
	if FileAccess.file_exists(squad_path(map_id)):
		DirAccess.remove_absolute(squad_path(map_id))


static func _read_from(file: String) -> Dictionary:
	var before := path
	path = file
	var data := read()
	path = before
	return data


static func map_path(map_id: String) -> String:
	return "res://maps/%s.tres" % map_id


static func character_path(character_id: String) -> String:
	return "res://characters/%s.tres" % character_id


static func _is_good(data: Dictionary) -> bool:
	if data.get("version") != float(VERSION):
		return false
	for key: String in ["map", "character", "lantern", "floor"]:
		if data.get(key) is not String:
			return false
	for key: String in ["items", "open", "taken"]:
		if data.get(key) is not Array or not data[key].all(func(entry: Variant) -> bool: return entry is String):
			return false
	if data.states is not Dictionary or not data.states.values().all(func(entry: Variant) -> bool: return entry is Dictionary):
		return false
	var at: Variant = data.get("position")
	if at is not Array or at.size() != 3 or not at.all(func(entry: Variant) -> bool: return entry is float):
		return false
	return data.get("facing") is float and data.get("crouched") is bool \
			and data.map.is_valid_filename() and ResourceLoader.exists(map_path(data.map)) \
			and data.character.is_valid_filename() and ResourceLoader.exists(character_path(data.character))
