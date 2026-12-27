extends SceneTree
## Mission 10 at the MRI, with real input: the two dials, the tone, and what sleeps while it lasts.
##   godot --headless --path . --fixed-fps 60 -s tests/tone.gd -- way
##   (parts: way, touch, wrong, sleep, hunted, answers, saved)

const AT_CONSOLE := Vector3(18.4, 0.02, -13.35)
const SCREEN := Vector3(18.4, 1.2, -14.6)
const IN_CAR := Vector3(-1.1, 0.02, -10.9)

var level: Node
var player: Player
var jose: Jose
var nurse: NightNurse
var tuner: MriTuner
var doors: FrontDoors
var boilers: BoilerRoom
var frame: PuzzleFrame
var case_file: CaseFile
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://tone_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	nurse = level.get_node("Nurse")
	tuner = level.get_node("Radiology/Console/Tuner")
	doors = level.get_node("Lobby/Doors/MainDoors")
	boilers = level.get_node("BoilerRoom")
	frame = level.get_node("PuzzleFrame")
	case_file = level.get_node("CaseFile")


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "touch", "wrong", "sleep", "hunted", "answers", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## As it is when the car has brought him to the lobby.
func _after_the_run() -> void:
	boilers.generator.run()
	boilers.valves.solved = true
	boilers.grid.turn_on("B1")
	boilers.crawl.seal()
	boilers.crawl.escaped.emit()
	# He has freed them on the way.
	for id: String in ["santos", "cruz", "vidal"]:
		(level.get_node("Patients") as Patients).of(id).wait_in_lobby()
	boilers.grid.turn_on("1F")
	for path: String in ["Hallway/Doors/DiagnosticsDoors", "Hallway/Doors/FireDoors", "Lobby/Doors/ToHallway"]:
		(level.get_node(path) as DoubleDoor).open(true)
	await _wait(5)


func _at_console() -> void:
	await _after_the_run()
	player.global_position = AT_CONSOLE
	await _look(SCREEN)


func _set_right() -> void:
	tuner.frequency = tuner.right_frequency
	tuner.strength = tuner.right_strength


## On the keyboard, from the dead console to the front doors, on foot.
func _test_way() -> void:
	_put_jose_away()
	player.global_position = AT_CONSOLE
	await _look(SCREEN)
	check(player.interaction_target() == tuner, "the console is in reach")
	await _use()
	check(not frame.is_open() and "CIRCUIT 1F" in _message(), _message())
	check(not doors.mesh.visible, "no growth on the front doors before the run")
	await _after_the_run()
	check(tuner.powered and doors.mesh.visible and not doors.is_free(), "after the run the console has power, and the growth is on the front doors")
	await _use()
	check(frame.is_open() and "CHAIN" in (frame.get_node("%Live") as Label).text, "opens in the frame")
	for i in absi(tuner.right_frequency - tuner.frequency):
		await _key(KEY_D if tuner.right_frequency > tuner.frequency else KEY_A)
	for i in absi(tuner.right_strength - tuner.strength):
		await _key(KEY_W if tuner.right_strength > tuner.strength else KEY_S)
	check(tuner.match_percent() == 100, "the keys turn both dials: %.1f Hz, %.2f" % [tuner.frequency / 10.0, tuner.strength / 100.0])
	await _key(KEY_E)
	check(tuner.sounding > 59.0 and tuner._tone.playing and "goes through the walls" in tuner.said, tuner.said)
	check("Hz at the MRI" in case_file.lines[10] and not case_file.solved.has(10), "the notebook: " + case_file.lines[10])
	await _key(KEY_ESCAPE)
	await _wait(20)
	check(not player.frozen, "he steps back")
	await _go([Vector2(18.6, -12.2), Vector2(19.9, -12.4), Vector2(20.4, -13.4), Vector2(22.2, -13.5), Vector2(22.1, -12.0), Vector2(22, -9), Vector2(18.2, -8.6), Vector2(16.2, -7.95), Vector2(12.4, -7.95), Vector2(9.4, -9), Vector2(6.2, -9), Vector2(5.6, -2.8), Vector2(0, -2.75), Vector2(0, -1.8)])
	await _look(Vector3(0, 1.4, 0.05))
	check(player.interaction_target() == doors and doors.is_free(), "at the front doors with %.0f s left, and the growth has let go" % tuner.sounding)
	await _use()
	check("let go" in _message(), _message())
	await _until(func() -> bool: return tuner.sounding < 9.9, 3600)
	await _wait(2)
	check("fail" in _message(), "a warning: " + _message())
	await _until(func() -> bool: return tuner.sounding == 0.0, 700)
	await _wait(3)
	check("wake" in _message() and not tuner._tone.playing, _message())
	await _wait(400)
	check(not doors.is_free(), "the growth is back on the boards")
	await _use()
	check("too many" in _message(), _message())


func _test_touch() -> void:
	_put_jose_away()
	player.hud.touch.switch_on(true)
	await _at_console()
	tuner.interact(player)
	await _wait(20)
	var work: Control = frame.get_node("%Work").get_child(0)
	var screen := root.get_visible_rect()
	var good := true
	for control: Control in [work.get_node("%Frequency"), work.get_node("%Strength"), work.get_node("%Send")]:
		good = good and control.size.x >= 85.0 and control.size.y >= 85.0 and screen.encloses(control.get_global_rect())
	check(good, "both dials and SEND are big enough and on the screen")
	check((work.get_node("%Scope") as Control).size.y > 150.0, "the scope is %.0f high" % (work.get_node("%Scope") as Control).size.y)
	await _turn_with_thumb(work.get_node("%Frequency"), func() -> int: return tuner.right_frequency - tuner.frequency)
	await _turn_with_thumb(work.get_node("%Strength"), func() -> int: return tuner.right_strength - tuner.strength)
	check(tuner.match_percent() >= MriTuner.ENOUGH, "turned with a thumb: %d %%" % tuner.match_percent())
	await _tap(work.get_node("%Send"))
	check(tuner.sounding > 0.0 and (work.get_node("%Send") as Button).disabled, "SEND")
	await _wait(5)
	check(" s" in (work.get_node("%Send") as Button).text, "it counts down: " + (work.get_node("%Send") as Button).text)
	await _tap(frame.get_node("%StepBack"))
	await _wait(20)
	check(not player.frozen and not frame.visible and tuner.sounding > 0.0, "STEP BACK, and it holds")


func _test_wrong() -> void:
	jose.visits.stay()
	await _at_console()
	jose.global_position = Vector3(17, 0.02, -9)
	jose.rotation.y = PI / 2.0
	await _wait(3)
	tuner.interact(player)
	_set_right()
	tuner.frequency += 10
	check(tuner.match_percent() == 86, "a whole Hz off: %d %%, as on the sheet" % tuner.match_percent())
	tuner.send()
	check(tuner.is_busy() and not tuner.solved and tuner._howl.playing, tuner.said)
	check(jose.state == Hunter.State.LISTEN, "Dr. Jose heard it")
	tuner.turn_frequency(1)
	tuner.send()
	check(tuner.match_percent() == 86 and tuner.sounding == 0.0, "nothing works meanwhile")
	frame.step_back()
	await _wait(5)
	check(not player.frozen, "he can step back at once")
	_put_jose_away()
	tuner._alarm_left = 0.0
	_set_right()
	tuner.frequency += 2
	tuner.strength -= 1
	tuner.send()
	check(tuner.sounding > 0.0, "a hair off still counts")
	boilers.grid.turn_off("1F")
	check(tuner.sounding == 0.0 and not tuner.powered and not jose.asleep, "without circuit 1F it is over")


func _test_sleep() -> void:
	nurse.visits.stay()
	jose.visits.stay()
	await _at_console()
	nurse.wake()
	_set_right()
	tuner.send()
	await _wait(60)
	var at := jose.global_position
	var there := nurse.global_position
	check(jose.asleep and nurse.asleep, "both sleep")
	player.global_position = at + Vector3(-1.2, 0.02, 0)
	jose.rotation.y = PI / 2.0
	await _wait(120)
	check(jose.global_position.distance_to(at) < 0.05 and nurse.global_position.distance_to(there) < 0.05, "they stand still")
	check(jose.state == Hunter.State.PATROL and jose.threat() == 0.0 and not player.frozen, "in front of him, with the lamp on, and nothing happens")
	jose.hear(player.global_position, 30.0)
	var places: Array[Vector3] = [player.global_position]
	jose.lure(places)
	check(jose.state == Hunter.State.PATROL, "he hears nothing")
	await _go([Vector2(at.x + 1.5, at.z)])
	check(player.global_position.x > at.x + 1.2 and jose.global_position.distance_to(at) < 0.05, "he can be passed, even in a doorway")
	jose.rotation.y = -PI / 2.0
	tuner.sounding = 0.05
	await _wait(10)
	check(not jose.asleep and not nurse.asleep and jose.collision_layer == 4 and jose.collision_mask == 3, "the tone ends, and they wake")
	await _wait(120)
	check(jose.state == Hunter.State.PATROL, "he needs a moment to come round")
	# In his way: his round goes on to the west.
	jose.global_position = Vector3(16, 0.02, -9)
	jose.rotation.y = PI / 2.0
	player.global_position = Vector3(11, 0.02, -9)
	await _until(func() -> bool: return jose.state == Hunter.State.HUNT, 200)
	check(jose.state == Hunter.State.HUNT, "then he hunts again")


## The tone in the middle of a hunt.
func _test_hunted() -> void:
	jose.visits.stay()
	await _at_console()
	jose.global_position = Vector3(21.5, 0.02, -12.6)
	jose.rotation.y = PI / 2.0
	await _until(func() -> bool: return jose.state == Hunter.State.HUNT, 200)
	_set_right()
	tuner.send()
	await _wait(180)
	check(jose.asleep and not player.frozen and player.global_position.distance_to(AT_CONSOLE) < 0.3, "it stops him %.1f m away" % jose.global_position.distance_to(player.global_position))
	tuner.sounding = 0.0
	tuner.solved = false
	jose.reset()
	check(not jose.asleep, "a new start wakes him")


func _test_answers() -> void:
	var good := true
	var seen := {}
	var report: AutopsyReport = level.get_node("Morgue/Report")
	for night in 3000:
		tuner.night = night
		seen[Vector2i(tuner.right_frequency, tuner.right_strength)] = true
		good = good and tuner.right_frequency >= 120 and tuner.right_frequency <= 300 and tuner.right_strength >= 30 and tuner.right_strength <= 85
		if night % 50 == 0:
			report.night = night
			good = good and "%.1f Hz" % (tuner.right_frequency / 10.0) in report.note.text
	check(good, "3,000 nights: in range, and the note names the frequency")
	check(seen.size() > 2300, "%d different tones" % seen.size())
	tuner.night = 2196
	check(tuner.right_frequency == 190 and tuner.right_strength == 82, "night 2196: 19.0 Hz and 0.82, as on the sheet")
	tuner.night = 2197
	check(tuner.right_frequency == 212, "night 2197: 21.2 Hz, as on the sheet")


func _test_saved() -> void:
	_put_jose_away()
	await _after_the_run()
	boilers.elevator.load_state({"moved": true, "spent": true, "lobby": true})
	_set_right()
	tuner.send()
	var line: String = case_file.lines[10]
	player.global_position = IN_CAR
	await _wait(20)
	check(SaveGame.exists(), "saved in the car")
	await _load_again()
	check(tuner.solved and tuner.sounding == 0.0 and tuner.powered and tuner.match_percent() == 100, "the dials are kept, the tone is not")
	check(case_file.lines[10] == line, "the notebook: " + case_file.lines[10])
	check(doors.grown and not doors.is_free() and not jose.asleep, "the growth is on the doors, and nobody sleeps")
	tuner.send()
	check(tuner.sounding > 0.0, "it can be sent again")
	var data := SaveGame.read()
	data.states.erase("Radiology/Console/Tuner")
	SaveGame.write(data)
	await _load_again()
	check(not tuner.solved and tuner.powered and doors.grown, "a save from before the console works too")


func _turn_with_thumb(knob: Control, left: Callable) -> void:
	var middle := knob.get_global_rect().get_center()
	var angle := 0.0
	await _finger(true, middle + Vector2.from_angle(angle) * 60.0)
	var turns := 0
	while left.call() != 0 and turns < 900:
		var last := middle + Vector2.from_angle(angle) * 60.0
		angle += signi(left.call()) * TAU / 40.0 * 1.02
		var drag := InputEventScreenDrag.new()
		drag.position = root.get_final_transform() * (middle + Vector2.from_angle(angle) * 60.0)
		drag.relative = drag.position - root.get_final_transform() * last
		Input.parse_input_event(drag)
		await process_frame
		turns += 1
	await _finger(false, middle + Vector2.from_angle(angle) * 60.0)


func _until(done: Callable, most: int) -> int:
	var ticks := 0
	while not done.call() and ticks < most:
		await physics_frame
		ticks += 1
	if ticks == most:
		check(false, "waited too long")
	return ticks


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
			check(false, "reach %s, stands at %s" % [point, player.global_position])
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
