extends Node
## Only in test builds, with config/test_build above 0. Notes how far the start of the hospital gets, because a phone that
## closes the game says nothing. After a failed start the main menu shows the notes, and each new try leaves something out.
## It also keeps a trail of the whole game, the lobby and co-op too. One that breaks off is shown at the next start.

const DIARY := "user://start_diary.txt"
## Exists only while Android is asked why the game closed, so that a phone that cannot answer is asked once.
const ASKING := "user://asking_android"
const GOOD := "PLAYED"
## The way that got to the game. It is used from then on.
const GOOD_WAY := "user://start_way.txt"
const PLAYED_AFTER := 10.0
## What the game has done since it was opened.
const TRAIL := "user://trail.txt"
const TRAIL_EVERY := 5.0
## Such a line at the end of the trail means that the game was not closed by a fault.
const CLOSED_WELL: Array[String] = ["CLOSED", "IN THE BACKGROUND"]
const NOTED_FRAMES: Array[int] = [1, 2, 3, 10, 60, 300]
const TRIES: Array[String] = ["normal", "without sound, shadows, culling and the third floor look", "no sound", "no occlusion culling", "third floor plain"]
const REASONS := {1: "closed itself", 2: "killed by a signal", 3: "LOW MEMORY", 4: "crash in Java", 5: "CRASH IN NATIVE CODE", 6: "not responding", 7: "failed to start", 9: "used too much", 10: "closed by the user", 11: "user stopped", 13: "other"}

## Tests switch it on by hand.
var active := OS.has_feature("android") and _version() != "0"

var _began := 0
var _frame := 0
var _way := 0
var _since := 0.0
var _team := -1
## The end of the last trail, if it broke off.
var _broke_off := PackedStringArray()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if active:
		follow()


## Looks at the last trail and begins a new one.
func follow() -> void:
	_broke_off = _last_trail()
	_write("version %s\n" % _version(), FileAccess.WRITE, TRAIL)
	step("OPENED")
	if failed_starts() > 0 or _broke_off:
		show_report()
	get_tree().scene_changed.connect(func() -> void: step("scene " + get_tree().current_scene.name))
	# It comes after this one.
	await get_tree().process_frame
	var net := Network.it
	net.joined.connect(func() -> void:
		step("joined a room" + (" online" if net.line() else ""))
		if net.line():
			net.line().renewed.connect(func(after: int) -> void: step("a new line after %d ms" % after)))
	net.line_changed.connect(func(id: int, is_up: bool) -> void: step("line of %d %s" % [id, "is back" if is_up else "is cut"]))
	net.team_changed.connect(_on_team)
	net.called.connect(step.bind("co-op: loading"))
	net.entered.connect(step.bind("co-op: everybody enters"))
	net.voice.noted.connect(step)
	net.closed.connect(func(why: String) -> void: step("co-op closed: " + why))


## It also comes with every ping.
func _on_team() -> void:
	if GameSession.players.size() != _team:
		_team = GameSession.players.size()
		step("squad of %d" % _team)


func _process(delta: float) -> void:
	_since += delta
	if active and _since > TRAIL_EVERY:
		step("%d fps%s" % [Engine.get_frames_per_second(), ", ping %d" % Network.it.slowest() if Network.in_match() else ""])


func _notification(what: int) -> void:
	if not active:
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			step(CLOSED_WELL[1])
		NOTIFICATION_APPLICATION_RESUMED:
			step("BACK")
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE:
			step(CLOSED_WELL[0])


func step(what: String) -> void:
	_since = 0.0
	_write("%.0f s  %s%s\n" % [Time.get_ticks_msec() / 1000.0, what, _memory()], FileAccess.READ_WRITE, TRAIL)


func _last_trail() -> PackedStringArray:
	if not FileAccess.file_exists(TRAIL):
		return []
	var lines := FileAccess.get_file_as_string(TRAIL).strip_edges().split("\n")
	if lines[0] != "version " + _version() or CLOSED_WELL.any(func(end: String) -> bool: return lines[-1].contains(end)):
		return []
	return lines.slice(maxi(1, lines.size() - 12))


## How many starts in a row did not reach the game, with this version of the app.
func failed_starts() -> int:
	var count := 0
	for part in _parts():
		count = 0 if part.contains(GOOD) else count + 1
	return count


func next_way() -> int:
	var good := FileAccess.get_file_as_string(GOOD_WAY).to_int() if FileAccess.file_exists(GOOD_WAY) else 0
	return (good + failed_starts()) % TRIES.size()


## Called with the hospital before it enters the tree.
func begin(level: Node) -> void:
	if not active:
		return
	var number := failed_starts()
	_way = next_way()
	if number == 0:
		_write("", FileAccess.WRITE)
	_began = Time.get_ticks_msec()
	_frame = 0
	_note("START app %s, way %d: %s" % [_version(), _way + 1, TRIES[_way]])
	if _way in [1, 2]:
		# Held for good, the sound thread has nothing to do.
		AudioServer.lock()
	get_tree().root.use_occlusion_culling = _way not in [1, 3]
	if _way in [1, 4] and level.has_node("ThirdFloor"):
		for thing: MultiMeshInstance3D in level.get_node("ThirdFloor").find_children("*", "MultiMeshInstance3D", true, false):
			thing.multimesh = null
	if _way == 1:
		for light: Light3D in level.find_children("*", "Light3D", true, false):
			light.shadow_enabled = false
	for child in level.get_children():
		child.tree_entered.connect(_note.bind("in: " + child.name), CONNECT_ONE_SHOT)
	level.ready.connect(_on_level_ready, CONNECT_ONE_SHOT)


func _on_level_ready() -> void:
	_note("all rooms ready")
	RenderingServer.frame_pre_draw.connect(_on_drawing)
	RenderingServer.frame_post_draw.connect(_on_drawn)
	await get_tree().create_timer(PLAYED_AFTER).timeout
	RenderingServer.frame_pre_draw.disconnect(_on_drawing)
	RenderingServer.frame_post_draw.disconnect(_on_drawn)
	_note(GOOD)
	var file := FileAccess.open(GOOD_WAY, FileAccess.WRITE)
	if file:
		file.store_string(str(_way))


func _on_drawing() -> void:
	_frame += 1
	if _frame in NOTED_FRAMES:
		_note("drawing picture %d" % _frame)


func _on_drawn() -> void:
	if _frame in NOTED_FRAMES:
		_note("picture %d done, %d materials ready, video %d MB" % [_frame,
				Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


func _note(what: String) -> void:
	_write("%.1f s  %s%s\n" % [(Time.get_ticks_msec() - _began) / 1000.0, what, _memory()], FileAccess.READ_WRITE)


func _write(text: String, mode: FileAccess.ModeFlags, path := DIARY) -> void:
	if not FileAccess.file_exists(path):
		mode = FileAccess.WRITE
	var file := FileAccess.open(path, mode)
	if file:
		file.seek_end()
		file.store_string(text)
		# Closing it writes it out, so the last line is there after a crash.
		file.close()


func _parts() -> PackedStringArray:
	var parts := PackedStringArray()
	for part in FileAccess.get_file_as_string(DIARY).split("0.0 s  START ", false) if FileAccess.file_exists(DIARY) else PackedStringArray():
		if part.begins_with("app %s," % _version()):
			parts.append(part)
	return parts


func _version() -> String:
	return str(ProjectSettings.get_setting("application/config/test_build", 0))


## What this program holds in memory, and what the phone has left.
func _memory() -> String:
	var file := FileAccess.open("/proc/self/status", FileAccess.READ)
	while file and not file.eof_reached():
		var line := file.get_line()
		if line.begins_with("VmRSS"):
			return ", uses %d MB, free %d MB" % [line.to_int() / 1024.0, OS.get_memory_info().available / 1048576.0]
		if line.begins_with("Threads"):
			break
	return ""


func report() -> String:
	var lines := PackedStringArray()
	var device := RenderingServer.get_rendering_device()
	lines.append("%s, Android %s, %s, memory %d MB, %s" % [OS.get_model_name(), OS.get_version(), RenderingServer.get_video_adapter_name(),
			OS.get_memory_info().physical / 1048576.0, RenderingServer.get_video_adapter_api_version()])
	if device == null:
		lines.append("no Vulkan")
	lines.append_array(_android_says())
	if _broke_off:
		lines.append("THE END OF THE LAST TIME:")
		lines.append_array(_broke_off)
	var parts := _parts() if failed_starts() > 0 else PackedStringArray()
	for part in parts:
		var notes := part.strip_edges().split("\n")
		lines.append("TRY: %s" % notes[0])
		# The last try in full, of the others only how far they came.
		lines.append_array(notes.slice(maxi(1, notes.size() - (9 if part == parts[-1] else 1))))
	lines.append_array(_errors())
	return "\n".join(lines)


## Android 11 and newer remember why a program ended.
func _android_says() -> PackedStringArray:
	var said := PackedStringArray()
	if not Engine.has_singleton("AndroidRuntime"):
		return said
	if FileAccess.file_exists(ASKING):
		said.append("Android was not asked: that failed before")
		return said
	FileAccess.open(ASKING, FileAccess.WRITE).close()
	var activity: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	var manager: Variant = activity.getSystemService("activity") if activity else null
	var ends: Variant = manager.getHistoricalProcessExitReasons(activity.getPackageName(), 0, 3) if manager else null
	for i: int in ends.size() if ends else 0:
		var end: Variant = ends.get(i)
		if end == null:
			continue
		var reason: int = end.getReason()
		said.append("ANDROID: %s (%d, %d), %s, used %d MB" % [REASONS.get(reason, "reason"), reason, end.getStatus(), end.getDescription(), end.getRss() / 1024.0])
		if i == 0 and reason == 5:
			said.append_array(_trace(end))
	DirAccess.remove_absolute(ASKING)
	return said


## The trace of a native crash is binary. The names of the libraries and functions in it can be read.
func _trace(end: Variant) -> PackedStringArray:
	var names := PackedStringArray()
	var stream: Variant = end.getTraceInputStream()
	var bytes: Variant = stream.readAllBytes() if stream else null
	if bytes is PackedByteArray:
		names = readable(bytes)
	return names


static func readable(bytes: PackedByteArray) -> PackedStringArray:
	var found := PackedStringArray()
	var word := ""
	for byte in bytes.slice(0, 60000):
		if byte >= 32 and byte < 127:
			word += char(byte)
			continue
		if word.length() > 5 and (word.contains(".so") or word.contains("SIG") or word.contains("abort") or word.begins_with("_Z") or word.contains("vk") or word.contains("Vulkan")) and word not in found:
			found.append(word.right(90))
			if found.size() >= 14:
				break
		word = ""
	return found


## What the engine itself complained about last time.
func _errors() -> PackedStringArray:
	var found := PackedStringArray()
	var logs := Array(DirAccess.get_files_at("user://logs")).filter(func(file: String) -> bool: return file != "godot.log")
	logs.sort()
	if logs.is_empty():
		return found
	for line in FileAccess.get_file_as_string("user://logs/" + logs[-1]).split("\n"):
		if line.contains("ERROR") and line.left(150) not in found:
			found.append(line.left(150))
	return found.slice(-6)


func show_report() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Report"
	layer.layer = 100
	var back := ColorRect.new()
	back.color = Color(0.02, 0.03, 0.04, 1)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	back.add_child(box)
	var title := Label.new()
	title.text = "The game closed while it was starting." if failed_starts() > 0 else "The game closed by itself last time."
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	var text := report()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var copy := Button.new()
	copy.name = "Copy"
	copy.text = "1. COPY THE REPORT"
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(text)
		copy.text = "COPIED. PASTE IT IN THE CHAT")
	var close := Button.new()
	close.name = "Close"
	close.text = "2. TRY AGAIN (TRY %d)" % (next_way() + 1) if failed_starts() > 0 else "2. PLAY ON"
	close.pressed.connect(layer.queue_free)
	for button: Button in [copy, close]:
		button.custom_minimum_size.y = 90
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 28)
		row.add_child(button)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var label := Label.new()
	label.name = "Text"
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 17)
	scroll.add_child(label)
	add_child(layer)
