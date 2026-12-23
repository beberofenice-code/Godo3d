extends SceneTree
## Mission 07, the lullaby in the children's room, with real input: the speed, the chalk dots, the song, the sealed glass.
##   godot --headless --path . --fixed-fps 60 -s tests/lullaby.gd -- way
##   (parts: way, touch, wrong, answers, saved)

const AT_TRAY := Vector3(-27.5, 4.02, -9.9)

var level: Node
var player: Player
var room: ChildrensRoom
var tape: CassettePlayer
var frame: PuzzleFrame
var case_file: CaseFile
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://lullaby_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	room = level.get_node("ChildrensRoom")
	tape = room.get_node("Tray/Cassette")
	frame = level.get_node("PuzzleFrame")
	case_file = level.get_node("CaseFile")
	level.get_node("Nurse").process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("Jose").process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("Jose").position.y = -20.0


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "touch", "wrong", "answers", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## Through the door, to the wall, to the tape, and to the glass, on the keyboard. Only what he is shown is used.
func _test_way() -> void:
	player.global_position = Vector3(-24.4, 4.02, -9.9)
	await _look(Vector3(-25.1, 5.3, -9.9))
	await _use()
	await _wait(100)
	await _go([Vector2(-26.0, -9.75), Vector2(-27.0, -9.4), Vector2(-27.45, -10.1)])
	await _look(Vector3(-27.38, 5.34, -11.8))
	check(player.interaction_target() == room.get_node("MuralNiche"), "the glass in the mural is in reach over the tray")
	await _use()
	check("sealed" in _message() and not case_file.lines.has(8), _message())
	await _look(Vector3(-27.6, 5.9, -11.9))
	check(player.interaction_target() == room.get_node("MuralMarks"), "so are the chalk dots")
	await _use()
	var words := RegEx.create_from_string("(\\w+) (\\d)")
	var note_of := {}
	for found in words.search_all(_message()):
		note_of[int(found.get_string(2))] = CassettePlayer.ANIMALS.find(found.get_string(1).to_upper())
	check(note_of.size() == 5 and case_file.lines[7] == "chalk dots: a note per animal", _message())
	await _look(tape.global_position + Vector3(0, 0.12, 0))
	check(player.interaction_target() == tape, "and the cassette player")
	await _use()
	check(frame.is_open() and "FOOTSTEPS" in (frame.get_node("%Live") as Label).text, "it opens in the frame")
	await _wait(20)
	var view: TapeView = frame.get_node("%Work").get_child(0).get_node("%View")
	# He watches which way the dots drift.
	var presses := 0
	while presses < 60:
		var before := view._shift
		await _wait(3)
		var drift := wrapf(view._shift - before, -TapeView.GAP / 2.0, TapeView.GAP / 2.0)
		if is_zero_approx(drift):
			break
		await _key(KEY_A if drift > 0.0 else KEY_D)
		presses += 1
	check(tape.in_tune(), "the dots stand still after %d presses" % presses)
	var heard: Array[int] = []
	var listen := func(index: int) -> void: heard.append(index)
	tape.note.connect(listen)
	await _wait(60 * 6)
	tape.note.disconnect(listen)
	check([0, 1, 2, 3].all(func(i: int) -> bool: return i in heard), "the four notes are played: %s" % [heard])
	for i in 4:
		await _key(TapeWork.ANIMAL_KEYS[note_of[roundi(view.height_of(i))]])
	check(tape.solved and case_file.solved.has(7), "the song is right: " + case_file.lines[7])
	check(tape._tape.playing, "the lullaby plays")
	await _key(KEY_ESCAPE)
	await _wait(100)
	var niche: MuralNiche = room.get_node("MuralNiche")
	check(niche.is_open and not (niche.get_node("Pane") as Node3D).visible, "the pane has slid away")
	await _look(niche.global_position)
	await _use()
	check("rings" in _message() and case_file.lines[8] == "chalk: count the rings", "the clue for mission 8: " + _message())
	await _look(tape.global_position + Vector3(0, 0.12, 0))
	check(tape.get_prompt(player) == "Stop the tape", "now it is only a cassette player")
	# Also with the tray rolled aside.
	await _look(Vector3(-27.5, 4.4, -10.7))
	await _use()
	await _wait(150)
	check(room.tray.is_aside, "the tray can still be rolled aside")
	await _look(tape.global_position + Vector3(0, 0.12, 0))
	check(player.interaction_target() == tape, "and the player is in reach there too")


func _test_touch() -> void:
	player.hud.touch.switch_on(true)
	player.global_position = AT_TRAY
	await _look(tape.global_position)
	tape.interact(player)
	await _wait(20)
	var work: Control = frame.get_node("%Work").get_child(0)
	var fox: Button = work.get_node("%Animals/Fox")
	check(fox.text == "FOX\n?", "without the chalk dots there is a question mark")
	(room.get_node("MuralMarks") as MuralMarks).read.emit()
	check(fox.text == "FOX\n%d" % tape.dots[4], "with them the number of the note")
	await _tap(fox)
	check(tape.pressed.is_empty() and not tape.is_busy() and "speed" in tape.said, "out of tune an animal does nothing: " + tape.said)
	var knob: Control = work.get_node("%Knob")
	var middle := knob.get_global_rect().get_center()
	var way := signi(tape.right_speed)
	await _finger(true, middle + Vector2(70, 0))
	var angle := 0.0
	for i in 400:
		if tape.in_tune():
			break
		angle += 0.02 * way
		var drag := InputEventScreenDrag.new()
		drag.position = root.get_final_transform() * (middle + Vector2.from_angle(angle) * 70.0)
		drag.relative = Vector2(1, 1)
		Input.parse_input_event(drag)
		await process_frame
	await _finger(false, middle + Vector2.from_angle(angle) * 70.0)
	check(tape.in_tune(), "a finger turns the dial to %d" % tape.speed)
	var screen := root.get_visible_rect()
	for button: Control in work.get_node("%Animals").get_children() + [knob, frame.get_node("%StepBack")]:
		check(button.size.x >= 85.0 and button.size.y >= 85.0 or button.name == "StepBack", "%s is big enough for a thumb: %s" % [button.name, button.size])
		check(screen.encloses(button.get_global_rect()), "and on the screen")
	var view: Control = work.get_node("%View")
	check(view.size.x >= 330.0 and view.size.y >= 150.0 and screen.encloses(view.get_global_rect()), "so are the notes: %s" % view.size)
	for i in 4:
		await _tap(work.get_node("%Animals").get_child(tape.song[i]))
	check(tape.solved, "four taps solve it")
	await _tap(frame.get_node("%StepBack"))
	await _wait(20)
	check(not player.frozen and not frame.visible, "STEP BACK")


## Every other song screams, and the visitor comes to the door.
func _test_wrong() -> void:
	player.global_position = AT_TRAY
	await _look(tape.global_position)
	tape.interact(player)
	var alarms := [0]
	tape.alarmed.connect(func() -> void: alarms[0] += 1)
	tape.turn(tape.right_speed)
	var wrong := tape.song.duplicate()
	wrong.reverse()
	for animal: int in wrong:
		tape.press(animal)
	check(tape.is_busy() and tape.pressed.is_empty() and alarms[0] == 1 and tape._scream.playing, "a wrong song screams")
	tape.press(0)
	tape.turn(1)
	check(tape.pressed.is_empty() and tape.in_tune(), "nothing works meanwhile")
	check(room.visitor == ChildrensRoom.Visitor.COMING, "someone heard it")
	await _wait(60 * 4)
	check(room.visitor == ChildrensRoom.Visitor.THERE and (room.get_node("Shoes") as Node3D).visible, "and stands outside the door while he works on")
	check(not tape.is_busy() and tape.is_working(), "the tape runs again")
	var tried := 0
	for code in 625:
		var guess: Array[int] = [code % 5, code / 5 % 5, code / 25 % 5, code / 125]
		if guess == tape.song:
			continue
		for animal in guess:
			tape.press(animal)
		tape._alarm_left = 0.0
		tried += 1
	check(tried == 624 and not tape.solved and alarms[0] == 625, "%d wrong songs, none opens it" % tried)
	check(room.visitor == ChildrensRoom.Visitor.THERE, "the visitor stays one visitor")
	for animal in tape.song.duplicate():
		tape.press(animal)
	check(tape.solved, "the right one does")
	frame.step_back()
	# He crouches, sees the shoes, and looks away.
	player.global_position = Vector3(-26.6, 4.02, -9.7)
	Input.action_press("crouch")
	await _wait(2)
	Input.action_release("crouch")
	await _wait(40)
	await _look(Vector3(-25.1, 4.7, -9.9))
	await _wait(60)
	await _look(Vector3(-32, 5, -9))
	await _wait(10)
	check(room.visitor == ChildrensRoom.Visitor.GONE, "and goes once he has been seen")


func _test_answers() -> void:
	var speeds := {}
	var songs := {}
	var first := {}
	var good := true
	for night in 3000:
		tape.night = night
		speeds[tape.right_speed] = true
		songs[tape.song.duplicate()] = true
		first[tape.dots[0]] = first.get(tape.dots[0], 0) + 1
		var notes := {}
		for dots in tape.dots:
			notes[dots] = true
		var animals := {}
		for animal in tape.song:
			animals[animal] = true
		good = good and notes.size() == 5 and notes.keys().min() == 1 and notes.keys().max() == 5 and animals.size() == 4
		good = good and absi(tape.right_speed) >= 5 and absi(tape.right_speed) <= 18
	check(good, "3,000 nights: five different notes, four different animals, and the tape is always off")
	check(speeds.size() == 28 and songs.size() == 120, "%d speeds and %d songs" % [speeds.size(), songs.size()])
	check(first.size() == 5 and first.values().min() > 450, "the rabbit gets every note: %s" % first)
	level.free()
	_load()
	await _wait(5)
	check(tape.night == (level.get_node("BoilerRoom") as BoilerRoom).valves.night, "the level gives it the night of the boiler room")


func _test_saved() -> void:
	var right := [tape.right_speed, tape.dots.duplicate(), tape.song.duplicate()]
	(room.get_node("MuralMarks") as MuralMarks).interact(player)
	tape.turn(3)
	await _save()
	await _load_again()
	check(right == [tape.right_speed, tape.dots.duplicate(), tape.song.duplicate()] and tape.speed == 3, "the same song and speed after loading")
	check(tape.knows_marks and not tape.solved and not (room.get_node("MuralNiche") as MuralNiche).is_open, "with the clue: " + case_file.lines[7])
	tape.turn(tape.right_speed - tape.speed)
	for animal in tape.song.duplicate():
		tape.press(animal)
	(room.get_node("MuralNiche") as MuralNiche).interact(player)
	await _save()
	await _load_again()
	check(tape.solved and (room.get_node("MuralNiche") as MuralNiche).is_open and case_file.solved.has(7), "solved, the case stays open")
	check(case_file.lines.get(8) == "chalk: count the rings", "and the clue for mission 8 stays in the notebook")
	check(not tape._tape.playing, "in silence")
	# A save from before the mission.
	var data := SaveGame.read()
	data.states.erase("ChildrensRoom/Tray/Cassette")
	SaveGame.write(data)
	await _load_again()
	check(not tape.solved and tape.speed == 0 and not case_file.lines.has(7), "an older save loads with the mission still to do")


func _save() -> void:
	player.global_position = Vector3(-27.4, 4.02, -8.4)
	await _wait(5)
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(10)
	check(SaveGame.exists(), "saved at the psychiatry lantern")


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await physics_frame


func _scaled(event: InputEvent) -> InputEvent:
	return event.xformed_by(root.get_final_transform())


func _finger(down: bool, at: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = down
	touch.position = root.get_final_transform() * at
	Input.parse_input_event(touch)
	await process_frame
	await process_frame


func _tap(button: Control) -> void:
	await _finger(true, button.get_global_rect().get_center())
	await _finger(false, button.get_global_rect().get_center())
	await _wait(3)


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _start_over() -> void:
	SaveGame.erase()
	level.free()
	_load()
	await _wait(10)


func _load_again() -> void:
	level.free()
	SaveGame.resuming = true
	_load()
	await _wait(10)


func _message() -> String:
	return (player.get_node("Hud/Message") as Label).text


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _until(done: Callable, most: int) -> int:
	var ticks := 0
	while ticks < most and not done.call():
		await physics_frame
		ticks += 1
	if ticks == most:
		check(false, "waited %d ticks for nothing" % most)
	return ticks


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
			check(false, "reach %s, stuck at %s" % [point, player.global_position])
	await _wait(15)


func _push(toward: Vector2, ticks: int) -> void:
	Input.action_press("move_forward")
	for i in ticks:
		_face(Vector3(toward.x, player.head.global_position.y, toward.y))
		await physics_frame
	Input.action_release("move_forward")
	await _wait(15)
