extends SceneTree
## Mission 01, the time lock in the triage booth, with real input: log, tags, ward clock, the hands, the bell.
##   godot --headless --path . --fixed-fps 60 -s tests/clock.gd -- way
##   (parts: way, touch, wrong, answers, saved)

const AT_LOCK := Vector3(34.3, 0.02, -9.05)

var level: Node
var player: Player
var jose: Jose
var lock: TimeLock
var cutters: Pickup
var frame: PuzzleFrame
var case_file: CaseFile
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://clock_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	lock = level.get_node("Emergency/TriageBooth/Cabinet")
	cutters = level.get_node_or_null("Emergency/TriageBooth/BoltCutters")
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


func _set_time(hour: int, minute: int) -> void:
	lock.set_hour(hour)
	lock.set_minute(minute)


func _clock_at() -> Vector3:
	return lock.to_global(Vector3(0, 0.62, 0))


## From the ambulance doors to the cut chain, on the keyboard.
func _test_way() -> void:
	_put_jose_away()
	lock.night = 2196
	await _go([Vector2(39, -11.5), Vector2(31, -11.5), Vector2(31, -9.15), Vector2(34.3, -9.05)])
	await _look(cutters.global_position)
	check(player.interaction_target() == lock, "the cutters are behind glass")
	await _go([Vector2(33.6, -8.95), Vector2(33.6, -7.9), Vector2(34.4, -7.85)])
	await _look(lock.log_note.global_position)
	check(player.interaction_target() == lock.log_note, "the log is in reach")
	await _use()
	var color := TimeLock.COLORS[lock.right_color]
	check(color in _message() and color in case_file.lines[1], "the log names a tag: " + case_file.lines[1])
	await _go([Vector2(33.6, -7.9), Vector2(33.6, -8.95), Vector2(31, -9.15), Vector2(27, -10.5), Vector2(25.4, -12.6)])
	await _look(lock.ward_clock.global_position)
	check(player.interaction_target() == lock.ward_clock, "the ward clock is in reach")
	await _use()
	check(("points to %d." % lock.right_minute) in _message(), "it says: " + _message())
	await _go([Vector2(26.4, -15), Vector2(28, -16.1)])
	await _read_tag(0)
	await _go([Vector2(28.4, -16.9), Vector2(28, -16.1)])
	check(true, "a tag on a curtain does not block the way through it")
	await _go([Vector2(30.5, -15.6), Vector2(32.2, -16.2)])
	await _read_tag(1)
	await _go([Vector2(34.6, -16.0), Vector2(36, -16.2)])
	await _read_tag(2)
	await _go([Vector2(38.5, -15.8), Vector2(40.1, -16.2)])
	await _read_tag(3)
	check(lock.knows_all() and "%d:%02d" % [lock.hours[lock.right_color], lock.right_minute] in case_file.lines[1], "the notebook: " + case_file.lines[1])
	await _go([Vector2(39, -12), Vector2(31, -11.5), Vector2(31, -9.15), Vector2(34.3, -9.05)])
	await _look(_clock_at())
	await _use()
	check(frame.is_open(), "the lock opens in the frame")
	await _key(KEY_1)
	var presses := 0
	while lock.hour != lock.hours[lock.right_color] and presses < 13:
		await _key(KEY_D)
		presses += 1
	await _key(KEY_2)
	while lock.minute != lock.right_minute and presses < 30:
		await _key(KEY_A)
		presses += 1
	check(lock.hour == lock.hours[lock.right_color] and lock.minute == lock.right_minute, "set to %s after %d presses" % [lock.time_text(), presses])
	await _key(KEY_E)
	check(lock.solved and case_file.solved.has(1), "it opens")
	await _key(KEY_ESCAPE)
	await _wait(70)
	await _look(cutters.global_position)
	check(player.interaction_target() == cutters, "now the cutters are in reach")
	await _use()
	check(player.items == (["bolt_cutters"] as Array[String]), "he takes them")
	await _go([Vector2(31, -9.15), Vector2(25.2, -9)])
	await _look(Vector3(24, 1.2, -9))
	await _use()
	check((level.get_node("Emergency/Quarantine/Doors") as DoubleDoor).is_open, "and cuts the chain")


func _read_tag(i: int) -> void:
	await _look(lock.tags[i].global_position)
	check(player.interaction_target() == lock.tags[i], "the %s tag is in reach" % TimeLock.COLORS[i])
	await _use()
	check(lock.knows_tags[i] and "at %d o'clock" % lock.hours[i] in _message(), _message())


func _test_touch() -> void:
	_put_jose_away()
	player.hud.touch.switch_on(true)
	player.global_position = AT_LOCK
	await _look(_clock_at())
	lock.interact(player)
	await _wait(20)
	var work: Control = frame.get_node("%Work").get_child(0)
	var face: ClockFace = work.get_node("%Face")
	var hour: Button = work.get_node("%Hour")
	var minutes: Button = work.get_node("%Minutes")
	var middle := face.get_global_rect().get_center()
	var reach := minf(face.size.x, face.size.y) * 0.35
	await _tap(hour)
	for h in range(1, 13):
		var at := middle + Vector2.from_angle(TAU * h / 12.0 - PI / 2.0) * reach
		await _finger(true, at)
		await _finger(false, at)
		if lock.hour != h or lock.minute != 0:
			check(false, "a tap at %d gave %s" % [h, lock.time_text()])
	check(lock.hour == 12, "a tap on each number sets the hour")
	await _tap(minutes)
	await _finger(true, middle + Vector2(0, -reach))
	for step in range(1, 9):
		var drag := InputEventScreenDrag.new()
		drag.position = middle + Vector2.from_angle(TAU * step / 12.0 - PI / 2.0) * reach
		Input.parse_input_event(_scaled(drag))
		await process_frame
	await _finger(false, middle + Vector2.from_angle(TAU * 8 / 12.0 - PI / 2.0) * reach)
	check(lock.minute == 40 and lock.hour == 12, "the minute hand follows a finger: " + lock.time_text())
	for button: Control in [work.get_node("%Open"), hour, minutes]:
		check(button.size.x >= 85.0 and button.size.y >= 85.0 and root.get_visible_rect().encloses(button.get_global_rect()), "%s is big enough for a thumb: %s" % [button.name, button.size])
	check(face.size.x >= 200.0 and face.size.y >= 200.0, "so is the clock: %s" % face.size)
	await _tap(frame.get_node("%StepBack"))
	await _wait(20)
	check(not player.frozen and not frame.visible, "STEP BACK")
	check(lock.minute == 40, "the hands stay as he left them")


## A wrong time rings, Dr. Jose comes to look, and the chain keeps him out.
func _test_wrong() -> void:
	jose.visits.stay()
	(level.get_node("Hallway/Doors/FireDoors") as DoubleDoor).open(true)
	player.global_position = AT_LOCK
	jose.global_position = Vector3(18, 0.02, -8)
	await _look(_clock_at())
	lock.interact(player)
	_set_time(lock.hours[lock.right_color], (lock.right_minute + 5) % 60)
	await _wait(3)
	check(jose.state == Jose.State.PATROL, "Dr. Jose has heard nothing so far")
	lock.try_time()
	check(not lock.solved and lock.is_busy() and lock.time_text() == "12:00", "a wrong time rings, and the hands spring back")
	lock.set_hour(5)
	check(lock.hour == 12, "nothing works meanwhile")
	await _wait(3)
	check(jose.state != Jose.State.PATROL, "he hears it")
	var nearest := 100.0
	for i in 60 * 15:
		await physics_frame
		nearest = minf(nearest, jose.global_position.x)
	check(nearest > 0 and jose.global_position.x < 24.2 and player.puzzle != null, "but the chain keeps him out, he stands at x %.1f" % jose.global_position.x)
	check(not lock.is_busy(), "the lock works again")
	var right := lock.hours[lock.right_color]
	for h in range(1, 13):
		if h != right:
			_set_time(h, lock.right_minute)
			lock.try_time()
			if lock.solved:
				check(false, "%d opens it too" % h)
			await _wait(140)
	_set_time(right, lock.right_minute)
	lock.try_time()
	check(lock.solved, "only the right hour opens it")


func _test_answers() -> void:
	_put_jose_away()
	var times := {}
	var good := true
	var colors: Array[int] = [0, 0, 0, 0]
	for night in 3000:
		lock.night = night
		times["%d:%d" % [lock.hours[lock.right_color], lock.right_minute]] = true
		colors[lock.right_color] += 1
		var seen := {}
		for hour in lock.hours:
			seen[hour] = true
			good = good and hour >= 1 and hour <= 12
		good = good and seen.size() == 4 and lock.right_minute % 5 == 0 and lock.right_minute > 0 and lock.right_minute < 60
		good = good and TimeLock.COLORS[lock.right_color] in lock.log_note.text and str(lock.hours[2]) in lock.tags[2].text
	check(good, "3,000 nights: four different hours, a minute on a mark, and the log names the right tag")
	check(colors.min() > 500, "every color comes up: %s" % str(colors))
	check(times.size() == 132, "%d times" % times.size())
	level.free()
	_load()
	await _wait(5)
	check(lock.night == (level.get_node("BoilerRoom") as BoilerRoom).valves.night, "the level gives it the night of the boiler room")


func _test_saved() -> void:
	_put_jose_away()
	var hours := lock.hours.duplicate()
	var minute := lock.right_minute
	lock.ward_clock.interact(player)
	_set_time(7, 25)
	await _save()
	await _load_again()
	check(lock.hours == hours and lock.right_minute == minute and lock.time_text() == "7:25", "times and hands are the same after loading")
	check(not lock.solved and str(minute) in case_file.lines[1], "still locked, with the clue: " + case_file.lines[1])
	_set_time(lock.hours[lock.right_color], minute)
	lock.try_time()
	await _save()
	await _load_again()
	check(lock.solved and is_instance_valid(cutters) and case_file.solved.has(1), "solved, the cabinet stays open")
	await _wait(5)
	check(not (cutters.get_node("Collision") as CollisionShape3D).disabled, "and the cutters can still be taken")
	cutters.interact(player)
	await _save()
	# A save from before the cabinet had a lock, with the cutters taken.
	var data := SaveGame.read()
	data.states.erase("Emergency/TriageBooth/Cabinet")
	SaveGame.write(data)
	await _load_again()
	check(lock.solved and not is_instance_valid(cutters) and player.items.has("bolt_cutters"), "an old save with the cutters loads, with the cabinet open")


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
