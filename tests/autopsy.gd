extends SceneTree
## Mission 09, the report on case 14, with real input: three clues in the morgue, the keypad, the buzzer, drawer 10.
##   godot --headless --path . --fixed-fps 60 -s tests/autopsy.gd -- way
##   (parts: way, touch, wrong, answers, saved)

const AT_REPORT := Vector3(39.4, -3.98, -9.9)
const LANTERN := Vector3(14.3, -3.98, -6.4)

var level: Node
var player: Player
var room: Morgue
var report: AutopsyReport
var frame: PuzzleFrame
var case_file: CaseFile
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://autopsy_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	room = level.get_node("Morgue")
	report = room.get_node("Report")
	frame = level.get_node("PuzzleFrame")
	case_file = level.get_node("CaseFile")


func _run() -> void:
	await _wait(10)
	_put_jose_away()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "touch", "wrong", "answers", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _open_room() -> void:
	room.laundry._take_sheets_away()
	room.doors.open(true)


func _digits(text: String) -> String:
	var found := ""
	for part in RegEx.create_from_string("\\d+").search_all(text):
		found += part.get_string()
	return found


## Only what he reads is used, on the keyboard, with the key left where it is.
func _test_way() -> void:
	_open_room()
	player.global_position = Vector3(42.4, -3.98, -5.9)
	await _look(Vector3(44, -2.35, -6))
	await _use()
	var from := _digits(_message()).trim_prefix("14")
	check(from.length() == 3, _message())
	check("key on the toe tag" in case_file.lines[9], "the notebook: " + case_file.lines[9])
	await _go([Vector2(41.5, -7.2), Vector2(37.8, -7.0)])
	await _look(Vector3(37.7, -2.4, -5))
	check(player.interaction_target() == report.organ_scale, "the organ scale is in reach")
	await _use()
	var weight := _digits(_message())
	check(weight.length() == 3, _message())
	check(is_equal_approx(fposmod(-report.needle.rotation.z, TAU) / TAU * 500.0, float(weight)), "the needle says the same")
	await _go([Vector2(37.8, -8.9)])
	await _look(Vector3(37.24, -2.58, -9.94))
	check(player.interaction_target() == report.tag, "the toe tag")
	await _use()
	var time := _digits(_message()).trim_prefix("14")
	check(time.length() == 4, _message())
	check(room.has_node("StairKey") and visitor_away(), "reading it does not take the key")
	check(case_file.lines[9] == "room %s, died %s, heart %s g" % [from, time.insert(2, ":"), weight], "the notebook: " + case_file.lines[9])
	await _go([Vector2(37.95, -9.4)])
	await _look(Vector3(37.65, -3.0, -10.95))
	check(player.interaction_target() == report.drawer, "drawer 10")
	await _use()
	check("Sealed" in _message(), _message())
	await _go([Vector2(39.4, -9.7)])
	await _look(Vector3(39.4, -2.6, -10.9))
	check(player.interaction_target() == report, "the report")
	await _use()
	check(frame.is_open() and "FOOTSTEPS" in (frame.get_node("%Live") as Label).text, "opens in the frame")
	for digit in from + time + weight:
		await _key((KEY_0 + int(digit)) as Key)
	check(report.filled == [from, time, weight], "the gaps fill one after another: %s" % [report.filled])
	await _key(KEY_E)
	check(report.solved and case_file.solved.has(9) and report.drawer.is_open, report.said)
	await _key(KEY_ESCAPE)
	await _wait(80)
	await _wait(40)
	check(not player.frozen and visitor_away(), "he steps back, nobody came")
	await _go([Vector2(38.0, -9.4)])
	await _look(report.note.global_position)
	check(player.interaction_target() == report.note, "the note in drawer 10 is in reach")
	await _use()
	check("Hz" in _message() and "Hz" in case_file.lines[10], "the clue for mission 10: " + case_file.lines[10])
	await _go([Vector2(39.4, -9.7)])
	await _look(Vector3(39.4, -2.6, -10.9))
	await _use()
	check(not frame.is_open() and "Filed" in _message(), "afterwards: " + _message())


func visitor_away() -> bool:
	return room.visitor.state == MorgueVisitor.State.AWAY


func _test_touch() -> void:
	player.hud.touch.switch_on(true)
	player.global_position = AT_REPORT
	await _look(Vector3(39.4, -2.6, -10.9))
	report.interact(player)
	await _wait(20)
	var work: Control = frame.get_node("%Work").get_child(0)
	var screen := root.get_visible_rect()
	var good := true
	for button: Button in work.get_node("%Keys").get_children() + work.get_node("%Gaps").get_children():
		good = good and button.size.x >= 85.0 and button.size.y >= 85.0 and screen.encloses(button.get_global_rect())
	check(good, "all keys and gaps are big enough and on the screen")
	var gaps: Array[Node] = work.get_node("%Gaps").get_children()
	await _tap(gaps[2])
	await _tap(work.get_node("%Keys/Key9"))
	await _tap(work.get_node("%Del"))
	check(report.filled == ["", "", ""], "DEL erases")
	await _tap(work.get_node("%Keys/Key1"))
	await _tap(work.get_node("%File"))
	check(not report.is_busy() and "gaps" in report.said, "a report with gaps is no wrong answer: " + report.said)
	await _tap(work.get_node("%Del"))
	for gap: int in [2, 0, 1]:
		await _tap(gaps[gap])
		for digit in report.right[gap]:
			await _tap(work.get_node("%Keys/Key" + digit))
	check(report.filled == report.right, "typed with a thumb, in any order: %s" % [report.filled])
	await _tap(work.get_node("%File"))
	check(report.solved, "FILE")
	await _tap(frame.get_node("%StepBack"))
	await _wait(20)
	check(not player.frozen and not frame.visible, "STEP BACK")


func _test_wrong() -> void:
	_open_room()
	player.global_position = AT_REPORT
	await _look(Vector3(39.4, -2.6, -10.9))
	report.interact(player)
	report.filled = ["999", "9999", "999"]
	report.file()
	check(report.is_busy() and report.filled == ["", "", ""] and report._buzzer.playing, report.said)
	report.type(0, 1)
	check(report.filled[0] == "", "nothing works meanwhile")
	check(room.dark and room.visitor.state == MorgueVisitor.State.COMING, "the lights go out, and somebody comes")
	frame.step_back()
	await _wait(5)
	check(not player.frozen, "he can step back at once")
	player.global_position = Vector3(36.8, -3.98, -8.5)
	await _look(Vector3(36.8, -3.75, -9.3))
	await _use()
	await _wait(60 * 17)
	check(visitor_away() and player.hidden_in == room.drawer, "drawer 04 hides him from it")
	check(not room.dark and not room.over and (room.get_node("Drawer14/Body") as Node3D).visible and room.has_node("StairKey"), "with the key still there, drawer 14 stays full and the tubes burn again")
	await _use()
	await _wait(60)
	room._key.interact(player)
	await _wait(5)
	check(room.dark and room.visitor.state == MorgueVisitor.State.COMING, "the key brings it all the same")
	var at := room.visitor.global_position
	report._alarm_left = 0.0
	report.filled = ["999", "9999", "999"]
	report.file()
	await _wait(5)
	check(room.visitor.global_position.distance_to(at) < 1.0, "and it is only one")
	report._alarm_left = 0.0
	for gap in 3:
		report.filled = report.right.duplicate()
		report.filled[gap] = "0".repeat(AutopsyReport.DIGITS[gap])
		report.file()
		check(not report.solved, "wrong in %s only" % AutopsyReport.GAPS[gap])
		report._alarm_left = 0.0
	report.filled = report.right.duplicate()
	report.file()
	check(report.solved, "the right one is accepted")


func _test_answers() -> void:
	var good := true
	var seen := {}
	for night in 3000:
		report.night = night
		seen[str(report.right)] = true
		good = good and report.right[0].length() == 3 and report.right[1].length() == 4 and report.right[2].length() == 3
		good = good and report.right[0] in report.board.says and report.right[0] in report.board.text and report.right[2] in report.organ_scale.says
		good = good and report._time() in report.tag.says and report._time() in report.tag.text
		good = good and int(report.right[2]) >= 250 and int(report.right[2]) <= 450 and int(report.right[1]) <= 1255
	check(good, "3,000 nights: every gap has its clue")
	check(seen.size() > 2800, "%d different reports" % seen.size())
	report.night = 2196
	check("19.0 Hz" in report.note.text, "night 2196: 19.0 Hz, as on the sheet")
	report.night = 2197
	check("21.2 Hz" in report.note.text, "night 2197: 21.2 Hz, as on the sheet")


func _test_saved() -> void:
	_open_room()
	var right := report.right.duplicate()
	report.tag.interact(player)
	report.type(0, 3)
	player.global_position = LANTERN
	await _wait(10)
	await _load_again()
	check(report.right == right and report.filled == ["3", "", ""] and report.knows == [false, true, false], "clues and digits are kept: " + case_file.lines[9])
	report.filled = report.right.duplicate()
	report.file()
	report.note.interact(player)
	player.global_position = Vector3(20, -3.98, -3)
	await _wait(10)
	player.global_position = LANTERN
	await _wait(10)
	await _load_again()
	check(report.solved and case_file.solved.has(9) and "Hz" in case_file.lines[10] and report.drawer.is_open and report.drawer.position.z > -10.3, "solved, drawer 10 open, " + case_file.lines[10])
	var data := SaveGame.read()
	data.states.erase("Morgue/Report")
	data.states["Morgue"] = {"over": false, "board": true}
	SaveGame.write(data)
	await _load_again()
	check(not report.solved and not report.drawer.is_open and report.knows[0] and not case_file.lines.has(10), "a save from before the report still knows the case log: " + case_file.lines[9])


func _load_again() -> void:
	level.free()
	SaveGame.resuming = true
	_load()
	_put_jose_away()
	await _wait(10)


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _message() -> String:
	return (player.get_node("Hud/Message") as Label).text

func _put_jose_away() -> void:
	level.get_node("Jose").process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("Jose").position.y = -20.0

func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame

func _face(at: Vector3) -> void:
	var to := at - player.head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())

func _look(at: Vector3) -> void:
	_face(at)
	await _wait(4)

func _use() -> void:
	Input.action_press("interact")
	await _wait(2)
	Input.action_release("interact")
	await _wait(4)

func _go(points: Array[Vector2]) -> void:
	for point in points:
		var left := 720
		Input.action_press("move_forward")
		while left > 0 and Vector2(player.global_position.x, player.global_position.z).distance_to(point) > 0.12:
			_face(Vector3(point.x, player.head.global_position.y, point.y))
			await physics_frame
			left -= 1
		Input.action_release("move_forward")
		if left == 0:
			check(false, "reach %s" % point)
	await _wait(15)


func _push(toward: Vector2, ticks: int) -> void:
	Input.action_press("move_forward")
	for i in ticks:
		_face(Vector3(toward.x, player.head.global_position.y, toward.y))
		await physics_frame
	Input.action_release("move_forward")
	await _wait(15)


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await physics_frame


func _tap(button: Control) -> void:
	await _finger(true, button.get_global_rect().get_center())
	await _finger(false, button.get_global_rect().get_center())
	await _wait(3)


func _finger(down: bool, at: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = down
	touch.position = root.get_final_transform() * at
	Input.parse_input_event(touch)
	await process_frame
	await process_frame
