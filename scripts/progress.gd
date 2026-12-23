class_name Progress
## Who the game was finished with, in user://progress.cfg. Apart from the save, so NEW GAME never takes it away.

static var path := "user://progress.cfg"


## The ending calls this. It is not built yet, so nothing does.
static func finish(character_id: String) -> Error:
	var file := _read()
	file.set_value("finished", character_id, true)
	return file.save(path)


static func has_finished(character_id: String) -> bool:
	return _read().get_value("finished", character_id, false) == true


static func erase() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _read() -> ConfigFile:
	var file := ConfigFile.new()
	if FileAccess.file_exists(path):
		file.load(path)
	return file
