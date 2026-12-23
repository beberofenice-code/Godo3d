extends SceneTree
## Every node written in a scene file is there once it is loaded. Godot leaves one out without a word when the number before
## it has a mistake in it. And no two resources in a file share an id: Godot keeps only one of them.
##   godot --headless --path . -s tests/scenes.gd

var failures := 0


func _initialize() -> void:
	var files := _files("res://scenes")
	for path in files:
		var loaded := (load(path) as PackedScene).get_state()
		var there := {}
		for i in loaded.get_node_count():
			there[str(loaded.get_node_path(i))] = true
		var missing: PackedStringArray = []
		var pattern := RegEx.create_from_string("(?m)^\\[node name=\"([^\"]+)\"(?:[^\\n]*? parent=\"([^\"]+)\")?")
		for found in pattern.search_all(FileAccess.get_file_as_string(path)):
			var parent := found.get_string(2)
			var at := "." if parent == "" else "./" + ("" if parent == "." else parent + "/") + found.get_string(1)
			if not there.has(at):
				missing.append(at)
		var ids := {}
		var twice: PackedStringArray = []
		var resource := RegEx.create_from_string("(?m)^\\[sub_resource [^\\n]*id=\"([^\"]+)\"")
		for found in resource.search_all(FileAccess.get_file_as_string(path)):
			if ids.has(found.get_string(1)):
				twice.append(found.get_string(1))
			ids[found.get_string(1)] = true
		_check(twice.is_empty(), "%s %s" % [path, "has two of " + ", ".join(twice) if twice else "has each id once"])
		_check(missing.is_empty(), "%s %s" % [path, "lacks " + ", ".join(missing) if missing else "is whole"])
	_check(files.size() > 30, "%d scenes" % files.size())
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _files(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".tscn"):
			found.append(folder.path_join(name))
	for name in DirAccess.get_directories_at(folder):
		found.append_array(_files(folder.path_join(name)))
	return found


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1
