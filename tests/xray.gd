extends SceneTree
## Mission 04, the films in the X-ray booth, with real input: film 4, lining up, the number, the lead door, the buzzer.
##   godot --headless --path . --fixed-fps 60 -s tests/xray.gd -- way
##   (parts: way, touch, wrong, answers, saved)

const AT_FILMS := Vector3(16.8, 0.02, -13.3)

var level: Node
var player: Player
var jose: Jose
var films: XrayFilms
var door: SwingDoor
var frame: PuzzleFrame
var case_file: CaseFile
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://xray_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	films = level.get_node("Radiology/Lightboxes/Puzzle")
	door = level.get_node("Radiology/AirlockDoor")
	frame = level.get_node("PuzzleFrame")
	case_file = level.get_node("CaseFile")


func _put_jose_away() -> void:
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	jose.position.y = -20.0


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "touch", "wrong", "answers", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## What a player reads off the films that are clipped on: the strokes that lie in their place.
func _read_off() -> int:
	var lit: Array[int] = [0, 0, 0]
	for film in XrayFilms.FILMS:
		if films.is_clipped(film):
			for stroke: Array in films.strokes_of(film):
				lit[stroke[0]] |= 1 << stroke[1]
	var number := 0
	for strokes in lit:
		var digit := XrayFilms.STROKES.find(strokes)
		if digit < 0:
			return -1
		number = number * 10 + digit
	return number


func _bring_film_4() -> void:
	player.items.append(XrayFilms.ITEM)
	films.interact(player)


func _line_up() -> void:
	for film in range(1, XrayFilms.FILMS):
		films.choose(film)
		films.move_film(-films.places[film])
		films.let_go()


## From the hallway doors to the lead door, on the keyboard.
func _test_way() -> void:
	_put_jose_away()
	(level.get_node("Hallway/Doors/DiagnosticsDoors") as DoubleDoor).open(true)
	player.global_position = Vector3(22, 0.02, -12.2)
	await _go([Vector2(22.7, -13.5)])
	await _look(Vector3(23, 1.1, -15))
	await _use()
	check("patient number" in _message() and not door.is_open, "the lead door is locked")
	await _go([Vector2(21.7, -13.5), Vector2(20.2, -13.3), Vector2(19.9, -12.4), Vector2(17.8, -12.4), Vector2(16.8, -13.3)])
	await _look(films.global_position)
	check(player.interaction_target() == films, "the lightbox is in reach")
	await _use()
	check(frame.is_open() and films.clipped() == 1 and "apron" in films.said, "film 1 hangs, film 4 is gone: " + films.said)
	check("apron" in case_file.lines[4], "the notebook: " + case_file.lines[4])
	await _align(1)
	await _align(2)
	check(films.clipped() == 3 and _read_off() != films.right_number, "three films do not show the number yet")
	await _key(KEY_ESCAPE)
	await _go([Vector2(17.8, -12.4), Vector2(19.9, -12.4), Vector2(20.2, -13.3), Vector2(21.65, -13.5)])
	var film: Pickup = level.get_node("Radiology/Film4")
	await _look(film.global_position)
	check(player.interaction_target() == film, "film 4 in the pocket of an apron")
	await _use()
	check(player.items == (["film_4"] as Array[String]), "he takes it")
	await _go([Vector2(20.2, -13.3), Vector2(19.9, -12.4), Vector2(17.8, -12.4), Vector2(16.8, -13.3)])
	await _look(films.global_position)
	await _use()
	check(films.has_film_4 and player.items.is_empty() and films.chosen == 3 and films.clipped() == 3, "it hangs on the lightbox, crooked")
	await _align(3)
	check(films.clipped() == 4 and _read_off() == films.right_number, "all four show %d" % films.right_number)
	check(case_file.lines[4] == "patient #88-%03d" % films.right_number, "the notebook: " + case_file.lines[4])
	for digit in str(films.right_number):
		await _key((KEY_0 + digit.to_int()) as Key)
	check(films.number_entered() == films.right_number, "typed")
	await _key(KEY_E)
	check(films.solved and not door.locked and case_file.solved.has(4), "the lead door is unlocked")
	await _key(KEY_ESCAPE)
	await _go([Vector2(17.8, -12.4), Vector2(19.9, -12.4), Vector2(20.2, -13.3), Vector2(22.7, -13.5)])
	await _look(Vector3(23, 1.1, -15))
	await _use()
	await _wait(90)
	check(door.is_open and not player.frozen, "and opens")


## With the letter keys, until the film clips on.
func _align(film: int) -> void:
	await _key((KEY_1 + film) as Key)
	var presses := 0
	while not films.is_clipped(film) and presses < 60:
		var off := films.places[film]
		if absi(off.x) >= absi(off.y):
			await _key(KEY_A if off.x > 0 else KEY_D)
		else:
			await _key(KEY_W if off.y > 0 else KEY_S)
		presses += 1
	check(films.is_clipped(film), "film %d fits after %d presses" % [film + 1, presses])


func _test_touch() -> void:
	_put_jose_away()
	player.hud.touch.switch_on(true)
	player.global_position = AT_FILMS
	await _look(films.global_position)
	_bring_film_4()
	await _wait(20)
	var work: Control = frame.get_node("%Work").get_child(0)
	var view: FilmView = work.get_node("%View")
	var tabs: Array[Node] = work.get_node("%Films").get_children()
	await _tap(tabs[1])
	check(films.chosen == 1, "a tap chooses film 2")
	var before := films.places[1]
	await _drag(view, Vector2(30, 0))
	check(absi(films.places[1].x - clampi(before.x + roundi(30 / view._zoom()), -XrayFilms.FARTHEST, XrayFilms.FARTHEST)) <= 2 and films.places[1].y == before.y, "the film follows the finger: %s to %s" % [before, films.places[1]])
	await _drag(view, -Vector2(films.places[1]) * view._zoom() + Vector2(4, 3))
	check(films.is_clipped(1) and films.chosen == 2, "near its place it clips on, and the next film is up")
	await _tap(tabs[0])
	await _drag(view, Vector2(40, 0))
	check(films.is_clipped(0), "film 1 stays where it is")
	var more: Array[Node] = work.get_node("%More").get_children()
	var less: Array[Node] = work.get_node("%Less").get_children()
	await _tap(more[0])
	await _tap(less[2])
	check(films.number_entered() == 109, "plus and minus turn the digits: %03d" % films.number_entered())
	for button: Control in [work.get_node("%Call")] + tabs + more + less:
		check(button.size.x >= 85.0 and button.size.y >= 85.0 and root.get_visible_rect().encloses(button.get_global_rect()), "%s is big enough for a thumb: %s" % [button.name, button.size])
	var places := films.places.duplicate()
	await _tap(frame.get_node("%StepBack"))
	await _wait(20)
	check(not player.frozen and not frame.visible, "STEP BACK")
	films.interact(player)
	await _wait(5)
	check(films.places == places and films.number_entered() == 109, "the films hang as he left them")


func _drag(view: Control, by: Vector2) -> void:
	var from := view.get_global_rect().get_center()
	await _finger(true, from)
	for i in 10:
		var drag := InputEventScreenDrag.new()
		drag.position = from + by * (i + 1) / 10.0
		drag.relative = by / 10.0
		Input.parse_input_event(_scaled(drag))
		await process_frame
	await _finger(false, from + by)


## A wrong number brings Dr. Jose into the booth.
func _test_wrong() -> void:
	jose.visits.stay()
	(level.get_node("Hallway/Doors/DiagnosticsDoors") as DoubleDoor).open(true)
	(level.get_node("Hallway/Doors/FireDoors") as DoubleDoor).open(true)
	player.global_position = AT_FILMS
	jose.global_position = Vector3(17.0, 0.02, -9)
	await _look(films.global_position)
	_bring_film_4()
	_line_up()
	check(films.clipped() == 4, "all four fit")
	await _wait(3)
	check(jose.state == Jose.State.PATROL, "Dr. Jose has heard nothing so far")
	films.entered.assign([0, 0, 0])
	films.call_number()
	check(not films.solved and door.locked and films.is_busy() and films.clipped() == 3, "a wrong number sounds the buzzer, and film 4 slips")
	films.type_digit(5)
	check(films.number_entered() == 0, "nothing works meanwhile")
	await _wait(3)
	check(jose.state != Jose.State.PATROL, "he hears it")
	var ticks := await _until(func() -> bool: return jose.global_position.z < -11.6, 60 * 25)
	check(true, "and is in the booth after %.0f s" % (ticks / 60.0))
	await _until(func() -> bool: return player.puzzle == null, 60 * 20)
	check(not frame.is_open(), "where he catches him at the films")


func _test_answers() -> void:
	_put_jose_away()
	var numbers := {}
	var good := true
	var hidden := true
	var apart := true
	var home: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO]
	for night in 3000:
		films.night = night
		numbers[films.right_number] = true
		for film in range(1, XrayFilms.FILMS):
			apart = apart and absi(films.places[film].x) >= XrayFilms.NEAREST and absi(films.places[film].y) >= XrayFilms.NEAREST
		films.has_film_4 = true
		films.places.assign(home)
		good = good and _read_off() == films.right_number
		for film in XrayFilms.FILMS:
			films.places[film] = Vector2i(30, 30)
			hidden = hidden and _read_off() != films.right_number
			films.places[film] = Vector2i.ZERO
	check(good, "3,000 nights, and the four films always show the number")
	check(hidden, "never with one of them missing")
	check(apart, "and no film hangs right from the start")
	check(numbers.size() > 800, "%d numbers" % numbers.size())
	level.free()
	_load()
	await _wait(5)
	check(films.night == (level.get_node("BoilerRoom") as BoilerRoom).valves.night, "the level gives it the night of the boiler room")


func _test_saved() -> void:
	_put_jose_away()
	var number := films.right_number
	_bring_film_4()
	films.choose(1)
	films.move_film(-films.places[1])
	films.let_go()
	films.type_digit(7)
	var places := films.places.duplicate()
	frame.step_back()
	await _save()
	await _load_again()
	check(films.right_number == number and films.places == places and films.has_film_4 and films.number_entered() == 7, "number, films and digits are the same after loading")
	check(door.locked and "line up" in case_file.lines[4], "still locked, with the clue")
	_line_up()
	films.entered.assign([number / 100, number / 10 % 10, number % 10])
	films.call_number()
	await _save()
	await _load_again()
	check(films.solved and not door.locked and case_file.solved.has(4), "solved, the lead door stays unlocked")
	# A save from before the films were a puzzle, with the key from the magnet.
	var data := SaveGame.read()
	data.states.erase("Radiology/Lightboxes/Puzzle")
	data.states.Radiology.spent = true
	SaveGame.write(data)
	await _load_again()
	check(not films.solved and not door.locked and not case_file.lines.has(4), "an old save still loads, with that door unlocked")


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
