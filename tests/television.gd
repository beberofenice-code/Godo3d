extends SceneTree
## Mission 02, the television in the waiting room, with real input: the notes, the dial, the tapes, the key, the howl.
##   godot --headless --path . --fixed-fps 60 -s tests/television.gd -- way
##   (parts: way, touch, wrong, caught, answers, saved)

const RIGHT := Vector3(-10.2, 0.02, -10.0)

var level: Node
var player: Player
var jose: Jose
var set_: Television
var frame: PuzzleFrame
var case_file: CaseFile
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://television_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	set_ = level.get_node("WaitingRoom/Television/Set")
	frame = level.get_node("PuzzleFrame")
	case_file = level.get_node("CaseFile")


func _put_jose_away() -> void:
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	jose.position.y = -20.0


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "touch", "wrong", "caught", "answers", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## From the locked door to the notes, the television, the key and back to the door, on the keyboard.
func _test_way() -> void:
	_put_jose_away()
	var door: DoubleDoor = level.get_node("Pharmacy/CorridorDoor")
	player.global_position = Vector3(-18.3, 0.02, -6.2)
	await _look(Vector3(-20, 1.2, -6))
	await _use()
	check("television" in _message() and not door.is_open, "the locked door points to the television")
	await _look(Vector3(-19.62, 0.27, -7.13))
	check(player.interaction_target() != set_.key, "the key cannot be found by chance")
	await _go([Vector2(-18.4, -8.5)])
	await _look(set_.channel_note.global_position)
	check(player.interaction_target() == set_.channel_note, "the note on the vending machine")
	await _use()
	check("%.1f MHz" % (set_.right_channel / 10.0) in _message() and "which tape" in case_file.lines[2], "names the frequency: " + case_file.lines[2])
	await _go([Vector2(-15.9, -9.5), Vector2(-14.9, -10.6)])
	await _look(set_.tape_note.global_position)
	check(player.interaction_target() == set_.tape_note, "the note on the rack")
	await _use()
	check(case_file.lines[2] == "tape %d, tune to %.1f MHz" % [set_.right_tape, set_.right_channel / 10.0], "names the tape: " + case_file.lines[2])
	await _go([Vector2(-10.2, -10.0)])
	await _look(set_.global_position)
	check(player.interaction_target() == set_, "the television is in reach")
	await _use()
	check(frame.visible and frame.is_open() and player.frozen and player.puzzle == frame, "opens the puzzle")
	check(set_.line < 0 and set_.tape == 0, "the same press plays nothing")
	var at := player.global_position
	await _key([KEY_1, KEY_2, KEY_3][set_.right_tape - 1])
	check(set_.tape == set_.right_tape, "a number key puts the tape in")
	var way := KEY_D if set_.right_channel > set_.tuned else KEY_A
	var presses := 0
	while set_.tuned != set_.right_channel and presses < 250:
		await _key(way)
		presses += 1
	check(set_.tuned == set_.right_channel and set_.clearness() == 1.0, "the dial goes there in %d clicks" % presses)
	check(player.global_position.distance_to(at) < 0.01, "and he does not walk off meanwhile")
	await _key(KEY_E)
	check(set_.solved and set_.line == 0 and case_file.solved.has(2), "the message plays")
	check("SOLVED" in (frame.get_node("%Step") as Label).text, "solved")
	await _key(KEY_ESCAPE)
	check(not frame.is_open() and not player.frozen and not paused, "Escape steps back and does not pause")
	await _wait(60 * 12)
	check("soda machine" in _message(), "the message goes on without him")
	await _go([Vector2(-15.2, -9.7), Vector2(-18.0, -8.4), Vector2(-18.5, -7.1)])
	await _look(set_.key.global_position)
	check(player.interaction_target() == set_.key, "now the key is in the coin return")
	await _use()
	check(player.items == (["key_pharmacy"] as Array[String]), "he takes it")
	await _go([Vector2(-18.3, -6.2)])
	await _look(Vector3(-20, 1.2, -6))
	await _use()
	await _wait(90)
	check(door.is_open and player.items.is_empty(), "it opens the corridor and stays in the lock")


## The same with a finger.
func _test_touch() -> void:
	_put_jose_away()
	player.hud.touch.switch_on(true)
	player.global_position = RIGHT
	await _look(set_.global_position)
	set_.interact(player)
	await _wait(20)
	check(not player.hud.touch.visible and not player.hud.touch.is_processing_input(), "the walking buttons are gone")
	var facing := player.rotation.y
	var tuner: Control = frame.get_node("%Work").get_child(0)
	await _tap(tuner.get_node("%Tapes").get_child(1))
	check(set_.tape == 2, "a tap puts tape 2 in")
	var knob: Control = tuner.get_node("%Knob")
	var before := set_.tuned
	var middle := knob.get_global_rect().get_center()
	await _finger(true, middle + Vector2(0, -70))
	for i in 30:
		var drag := InputEventScreenDrag.new()
		drag.position = middle + Vector2(0, -70).rotated((i + 1) * PI / 30.0)
		drag.relative = Vector2(5, 0)
		Input.parse_input_event(_scaled(drag))
		await process_frame
	await _finger(false, middle + Vector2(0, 70))
	check(absi(set_.tuned - before - DialKnob.STEPS / 2) <= 1, "half a turn of the dial is %.1f MHz" % ((set_.tuned - before) / 10.0))
	check(is_equal_approx(player.rotation.y, facing), "and does not turn his head")
	for button: Control in [frame.get_node("%StepBack"), tuner.get_node("%Play")] + tuner.get_node("%Tapes").get_children():
		var rect: Rect2 = button.touch_rect() if button is TallTouchButton else Rect2(Vector2.ZERO, button.size)
		check(rect.size.x >= 85.0 and rect.size.y >= 85.0, "%s is big enough for a thumb: %s" % [button.name, rect.size])
	await _tap(frame.get_node("%StepBack"))
	check(not player.frozen and player.hud.touch.visible, "STEP BACK, and the walking buttons are back")
	await _wait(20)
	check(not frame.visible, "the frame is gone")
	set_.interact(player)
	await _wait(20)
	check(set_.tape == 2 and frame.visible, "it is as he left it")
	# The app goes to the back.
	(player.get_node("PauseMenu") as PauseMenu)._on_app_left()
	check(paused and not frame.is_open(), "leaving the app steps back and pauses")
	(player.get_node("PauseMenu") as PauseMenu).resume()


## Wrong tape, wrong channel, no tape.
func _test_wrong() -> void:
	jose.visits.stay()
	player.global_position = RIGHT
	jose.global_position = Vector3(5.4, 0.02, -2.9)
	await _look(set_.global_position)
	set_.interact(player)
	set_.play()
	check(set_.said != "" and not set_.is_busy(), "without a tape nothing happens")
	set_.insert(set_.right_tape)
	set_.tune(set_.right_channel - 20)
	check(set_.clearness() == 0.0, "2 MHz off there is only static")
	set_.tune(set_.right_channel - 5)
	check(set_.clearness() > 0.3 and set_.clearness() < 0.8, "half a MHz off it comes through")
	check(jose.state == Jose.State.PATROL, "Dr. Jose has heard nothing so far")
	set_.play()
	check(not set_.solved and set_.is_busy() and set_.tape == 0, "PLAY now howls and throws the tape out")
	await _wait(3)
	check(jose.state != Jose.State.PATROL and jose._last_known.distance_to(set_.global_position * Vector3(1, 0, 1)) < 0.1, "he hears it from %.0f m" % jose.global_position.distance_to(set_.global_position))
	set_.insert(1)
	check(set_.tape == 0, "nothing works while it howls")
	await _wait(150)
	var other := set_.right_tape % 3 + 1
	set_.insert(other)
	set_.tune(set_.right_channel)
	check(set_.picture() >= 2 and set_.clearness() == 1.0, "another tape shows something else")
	set_.play()
	check(not set_.solved and set_.is_busy(), "and howls too")


## At the television he can be seen and caught.
func _test_caught() -> void:
	jose.visits.stay()
	(level.get_node("Lobby/Doors/ToWaitingRoom") as DoubleDoor).open(true)
	player.global_position = RIGHT
	await _look(set_.global_position)
	set_.interact(player)
	jose.global_position = Vector3(-14.0, 0.02, -10.4)
	jose.look_at(Vector3(-10.2, 0.02, -10.0))
	await _wait(5)
	check(jose.can_see_player(), "Dr. Jose sees him at the television")
	var ticks := await _until(func() -> bool: return player.puzzle == null, 60 * 15)
	check(not frame.is_open() and player.frozen, "and catches him after %.0f s, which ends the puzzle" % (ticks / 60.0))
	await _until(func() -> bool: return not player.frozen, 60 * 5)
	check(player.hud.touch.is_processing_input() == player.hud.touch.visible and player.global_position.x > 20.0, "he wakes at the ambulance doors")


## Every night has an answer that differs, sits on the scale and is not where the needle waits.
func _test_answers() -> void:
	_put_jose_away()
	var tapes := {}
	var channels := {}
	var good := true
	for night in 3000:
		set_.night = night
		tapes[set_.right_tape] = true
		channels[set_.right_channel] = true
		good = good and set_.right_channel % 2 == 1 and set_.right_channel > Television.LOWEST and set_.right_channel < Television.HIGHEST \
				and absi(set_.right_channel - 900) > Television.COMES_IN
	check(good, "3,000 nights, all on the scale and none solved by chance")
	check(tapes.size() == 3 and channels.size() > 60, "%d tapes, %d frequencies" % [tapes.size(), channels.size()])
	set_.night = 2196
	var first := [set_.right_tape, set_.right_channel]
	set_.night = 5
	set_.night = 2196
	check(first == [set_.right_tape, set_.right_channel], "the same night gives the same answer")
	level.free()
	_load()
	await _wait(5)
	check(set_.night == (level.get_node("BoilerRoom") as BoilerRoom).valves.night, "the level gives it the night of the boiler room")


func _test_saved() -> void:
	_put_jose_away()
	var answer := [set_.right_tape, set_.right_channel]
	set_.tape_note.interact(player)
	set_.insert(3)
	set_.tune(950)
	await _save()
	await _load_again()
	check(answer == [set_.right_tape, set_.right_channel], "the answer is the same after loading")
	check(set_.tape == 3 and set_.tuned == 950 and not set_.solved and "what MHz" in case_file.lines[2], "tape, dial and clue too")
	player.global_position = RIGHT
	await _wait(3)
	set_.insert(set_.right_tape)
	set_.tune(set_.right_channel)
	set_._player = player
	set_.play()
	await _save()
	await _load_again()
	check(set_.solved and case_file.solved.has(2) and set_.key.visible and set_.line < 0, "solved, the key waits, and the message is over")
	set_.key.interact(player)
	await _save()
	await _load_again()
	check(player.items == (["key_pharmacy"] as Array[String]) and not is_instance_valid(set_.key), "the key is taken once")
	# A save from before there was a puzzle, behind the door.
	var data := SaveGame.read()
	data.states.erase("WaitingRoom/Television/Set")
	data.open = ["Pharmacy/CorridorDoor"]
	data.taken = []
	data.items = []
	SaveGame.write(data)
	await _load_again()
	check((level.get_node("Pharmacy/CorridorDoor") as DoubleDoor).is_open and not set_.solved and not case_file.lines.has(2), "an old save still loads, with its door open")


func _save() -> void:
	player.global_position = Vector3(30, 0.02, -5)
	await _wait(5)
	player.global_position = Vector3(14.3, -3.98, -6.4)
	await _wait(10)
	check(SaveGame.exists(), "saved in the laundry")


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
