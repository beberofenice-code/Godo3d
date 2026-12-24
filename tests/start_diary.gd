extends SceneTree
## godot --headless --path . --fixed-fps 60 -s tests/start_diary.gd
## The notes about the start of the hospital, kept while the test builds are tried on phones.

var failures := 0
var diary: Node


func _initialize() -> void:
	await process_frame
	diary = root.get_node("StartDiary")
	check(not diary.active, "it does nothing on a computer")
	DirAccess.remove_absolute(diary.DIARY)
	DirAccess.remove_absolute(diary.GOOD_WAY)
	diary.active = true
	check(diary.failed_starts() == 0, "no failed start yet")
	for way in 5:
		var level: Node = load("res://scenes/greybox.tscn").instantiate()
		diary.begin(level)
		root.add_child(level)
		await process_frame
		var plain: bool = level.get_node("ThirdFloor").find_children("*", "MultiMeshInstance3D", true, false).all(func(m: MultiMeshInstance3D) -> bool: return m.multimesh == null)
		check(plain == (way in [1, 4]), "way %d %s the look of the third floor" % [way + 1, "leaves out" if way in [1, 4] else "has"])
		check(root.use_occlusion_culling == (way not in [1, 3]), "way %d culling" % (way + 1))
		check(diary.failed_starts() == way + 1, "a start that never got to the game counts, %d" % (way + 1))
		var text := FileAccess.get_file_as_string(diary.DIARY)
		check(text.contains("in: Chapel") and text.contains("all rooms ready"), "it notes the rooms")
		if way in [1, 2]:
			AudioServer.unlock()
		if way < 4:
			level.free()
			for link: Dictionary in RenderingServer.get_signal_connection_list("frame_pre_draw"):
				RenderingServer.disconnect("frame_pre_draw", link.callable)
			for link: Dictionary in RenderingServer.get_signal_connection_list("frame_post_draw"):
				RenderingServer.disconnect("frame_post_draw", link.callable)
	var report: String = diary.report()
	print(report)
	check(report.count("TRY:") == 5, "the report has all five tries")
	diary.show_report()
	await process_frame
	var button: Button = diary.get_node("Report").find_child("Close", true, false)
	button.pressed.emit()
	await process_frame
	check(not diary.has_node("Report"), "it closes")
	check(diary.readable("xx\u0001libGLES_mali.so\u0001SIGSEGV\u0001hello there".to_utf8_buffer()) == PackedStringArray(["libGLES_mali.so", "SIGSEGV"]), "it finds names in a trace")
	diary._note(diary.GOOD)
	check(diary.failed_starts() == 0, "reaching the game clears it")
	FileAccess.open(diary.GOOD_WAY, FileAccess.WRITE).store_string("2")
	check(diary.next_way() == 2, "a way that worked is kept")
	DirAccess.remove_absolute(diary.GOOD_WAY)
	DirAccess.remove_absolute(diary.DIARY)
	await _trail()
	print("%d failed" % failures)
	quit(mini(failures, 1))


## The trail of the whole game: what is shown at the next start if it breaks off.
func _trail() -> void:
	DirAccess.remove_absolute(diary.TRAIL)
	await diary.follow()
	check(not diary.has_node("Report"), "no report the first time")
	change_scene_to_file("res://scenes/ui/squad_lobby.tscn")
	for i in 30:
		await process_frame
	Network.it.host(load("res://maps/waipu_hospital.tres"))
	await process_frame
	Network.it.leave()
	var text := FileAccess.get_file_as_string(diary.TRAIL)
	check(text.contains("OPENED") and text.contains("scene SquadLobby") and text.contains("squad of 1"), "it follows him into the lobby")
	var last: PackedStringArray = diary._last_trail()
	check(last.size() == 3 and last[-1].contains("SquadLobby"), "a trail that breaks off is found")
	diary._broke_off = last
	check(diary.report().contains("THE END OF THE LAST TIME") and diary.report().contains("squad of 1"), "and it is in the report")
	diary.show_report()
	check(diary.get_node("Report").find_child("Close", true, false).text == "2. PLAY ON", "it can be closed")
	diary.get_node("Report").free()
	diary.step("IN THE BACKGROUND")
	check(diary._last_trail().is_empty(), "closed from the background is no fault")
	diary.step("BACK")
	check(not diary._last_trail().is_empty(), "after he came back it is one again")
	diary.step("CLOSED")
	check(diary._last_trail().is_empty(), "closed well is no fault")
	diary.active = false
	DirAccess.remove_absolute(diary.TRAIL)


func check(passed: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", text])
	failures += int(not passed)
