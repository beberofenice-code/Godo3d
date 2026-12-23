extends SceneTree
## Mission 06, the heart monitor in room 204, with real input: the trace, the order, the IV chart, the key case.
##   godot --headless --path . --fixed-fps 60 -s tests/vitals.gd -- way
##   (parts: way, touch, wrong, answers, saved)

const AT_BED := Vector3(31.3, 4.02, -4.45)
const AT_MONITOR := Vector3(29.65, 4.02, -5.9)

var level: Node
var player: Player
var jose: Jose
var monitor: HeartMonitor
var ward: Ward
var frame: PuzzleFrame
var case_file: CaseFile
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://vitals_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	monitor = level.get_node("Room204/Bedside/MonitorB")
	ward = level.get_node("Ward")
	frame = level.get_node("PuzzleFrame")
	case_file = level.get_node("CaseFile")
	# The way to the power is in tests/fuse.gd and tests/yard.gd.
	var generator: YardGenerator = level.get_node("Yard/Generator")
	if level.is_node_ready():
		generator.run()
	else:
		level.ready.connect(generator.run)


func _put_jose_away() -> void:
	# The night nurse has tests of its own, tests/nurse.gd.
	level.get_node("Nurse").process_mode = Node.PROCESS_MODE_DISABLED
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


func _set_right() -> void:
	while monitor.pulse != monitor.right_pulse():
		monitor.turn_pulse(1)
	while monitor.drip < monitor.right_drip():
		monitor.turn_drip(1)
	while monitor.drip > monitor.right_drip():
		monitor.turn_drip(-1)


## Counts what the trace shows, as the player does: the squares from one high beat to the next.
func _count_squares() -> int:
	var beats: Array[float] = []
	var beat := float(monitor.first)
	while beat < HeartMonitor.WIDE:
		beats.append(beat)
		beat += monitor.squares
	return roundi(beats[1] - beats[0]) if beats.size() > 1 else 0


## From the station, where the key is locked in, to room 204 and back, on the keyboard.
func _test_way() -> void:
	_put_jose_away()
	ward.doors.open(true)
	player.global_position = Vector3(30, 4.02, -11.4)
	await _go([Vector2(30, -13.2), Vector2(30.7, -14.6)])
	await _look(Vector3(31.76, 5.45, -15.3))
	check(player.interaction_target() == ward.key_case, "the key is behind glass")
	await _use()
	check("ROOM 204" in _message() and not player.items.has("key_3f"), "the case says why: " + _message())
	await _go([Vector2(30.6, -13.3)])
	await _look(ward.iv_chart.global_position)
	check(player.interaction_target() == ward.iv_chart, "the IV chart is in reach")
	await _use()
	check(monitor.knows_chart and "Pulse 75: %d" % monitor.drops[2] in _message(), _message())
	check("IV chart" in case_file.lines[6], "the notebook: " + case_file.lines[6])
	await _go([Vector2(30, -11.4), Vector2(27.4, -10), Vector2(18, -9.9), Vector2(12.4, -9), Vector2(12.4, -4.6), Vector2(24.6, -4.8)])
	await _look(Vector3(26, 5.2, -5))
	await _use()
	await _wait(100)
	await _go([Vector2(27.2, -4.55), Vector2(29.3, -4.3), Vector2(30.6, -4.0)])
	await _look(monitor.order.global_position)
	check(player.interaction_target() == monitor.order, "the order hangs at the foot of bed B")
	await _use()
	check(monitor.knows_order and "300" in case_file.lines[6], "the notebook: " + case_file.lines[6])
	await _go([Vector2(29.4, -4.3), Vector2(29.65, -5.9)])
	await _look(monitor.global_position)
	check(player.interaction_target() == monitor, "the monitor is in reach, %.2f m" % player.head.global_position.distance_to(monitor.global_position))
	await _use()
	check(frame.is_open(), "it opens in the frame")
	var pulse := 300 / _count_squares()
	var drip := monitor.drops[HeartMonitor.PULSES.find(pulse)]
	var presses := 0
	await _key(KEY_1)
	while monitor.pulse != pulse and presses < 10:
		await _key(KEY_D)
		presses += 1
	await _key(KEY_2)
	while monitor.drip != drip and presses < 30:
		await _key(KEY_D)
		presses += 1
	check(monitor.pulse == pulse and monitor.drip == drip, "%d squares, so %d a minute and %d drops, after %d presses" % [monitor.squares, pulse, drip, presses])
	await _key(KEY_E)
	check(monitor.solved and case_file.solved.has(6) and ward.key_case.is_open, "the alarm ends, and the case opens")
	await _key(KEY_ESCAPE)
	await _go([Vector2(29.4, -4.3), Vector2(27.2, -4.55), Vector2(26.8, -5.0)])
	await _look(Vector3(26, 5.2, -5))
	await _use()
	await _wait(100)
	await _go([Vector2(27.0, -4.7), Vector2(24.6, -4.8), Vector2(12.4, -4.6), Vector2(12.4, -9), Vector2(18, -9.9), Vector2(27.4, -10), Vector2(30, -11.4), Vector2(30, -13.2), Vector2(30.7, -14.6)])
	await _look(Vector3(31.76, 5.45, -15.3))
	await _use()
	check(player.items.has("key_3f") and (level.get_node("Landing") as Landing).dark, "he takes the third floor key")


func _test_touch() -> void:
	_put_jose_away()
	player.hud.touch.switch_on(true)
	player.global_position = AT_MONITOR
	await _look(monitor.global_position)
	monitor.interact(player)
	await _wait(20)
	var work: Control = frame.get_node("%Work").get_child(0)
	check((work.get_node("%Chart/Row1/Drops") as Label).text == "?", "without the IV chart its row is empty")
	monitor.knows_chart = true
	monitor.changed.emit()
	check((work.get_node("%Chart/Row5/Drops") as Label).text == str(monitor.drops[4]), "with it the drops are there")
	for i in 7:
		await _tap(work.get_node("%PulseMore"))
	check(monitor.pulse == 150, "the pulse stops at its highest")
	for i in 7:
		await _tap(work.get_node("%PulseLess"))
	check(monitor.pulse == 50, "and at its lowest")
	await _tap(work.get_node("%End"))
	check(not monitor.is_busy() and "first" in monitor.said, "half set it does nothing: " + monitor.said)
	await _tap(work.get_node("%DripMore"))
	await _tap(work.get_node("%DripMore"))
	await _tap(work.get_node("%DripLess"))
	check(monitor.drip == 10, "the drip goes up and down")
	var screen := root.get_visible_rect()
	for button: String in ["PulseLess", "PulseMore", "DripLess", "DripMore", "End"]:
		var at: Control = work.get_node("%" + button)
		check(at.size.x >= 85.0 and at.size.y >= 85.0 and screen.encloses(at.get_global_rect()), "%s is big enough for a thumb: %s" % [button, at.size])
	var trace: Control = work.get_node("%Trace")
	check(trace.size.x >= 330.0 and trace.size.y >= 120.0 and screen.encloses(trace.get_global_rect()), "so is the trace: %s" % trace.size)
	_set_right()
	await _tap(work.get_node("%End"))
	check(monitor.solved, "END ALARM ends it")
	await _tap(frame.get_node("%StepBack"))
	await _wait(20)
	check(not player.frozen and not frame.visible, "STEP BACK")


## Each wrong pair sounds the alarm. Dr. Jose, a floor below, hears nothing.
func _test_wrong() -> void:
	jose.global_position = Vector3(20, 0.02, -8.5)
	player.global_position = AT_MONITOR
	await _look(monitor.global_position)
	monitor.interact(player)
	var alarms := [0]
	monitor.alarmed.connect(func() -> void: alarms[0] += 1)
	var opened := 0
	var tried := 0
	for pulse in HeartMonitor.PULSES:
		for drip in range(HeartMonitor.LEAST_DRIP, HeartMonitor.MOST_DRIP + 1, HeartMonitor.DRIP_STEP):
			if pulse == monitor.right_pulse() and drip == monitor.right_drip():
				continue
			monitor.pulse = pulse
			monitor.drip = drip
			monitor.end_alarm()
			tried += 1
			opened += int(monitor.solved)
			if tried == 1:
				check(monitor.is_busy() and monitor.pulse == 0 and monitor.drip == 0, "a wrong pair clears both settings")
				monitor.turn_pulse(1)
				check(monitor.pulse == 0, "nothing works meanwhile")
				await _wait(3)
				check(jose.state == Jose.State.PATROL, "Dr. Jose hears nothing of the second floor")
				await _wait(140)
				check(not monitor.is_busy(), "it works again after the alarm")
			monitor._alarm_left = 0.0
	check(tried == 54 and opened == 0 and alarms[0] == 54, "%d wrong pairs, %d alarms, none opens it" % [tried, alarms[0]])
	check(not ward.key_case.is_open, "the case stays shut")
	_set_right()
	monitor.end_alarm()
	check(monitor.solved and ward.key_case.is_open, "the right pair opens it")


func _test_answers() -> void:
	_put_jose_away()
	var pulses := {}
	var pairs := {}
	var good := true
	for night in 3000:
		monitor.night = night
		pulses[monitor.right_pulse()] = pulses.get(monitor.right_pulse(), 0) + 1
		pairs[[monitor.right_pulse(), monitor.right_drip()]] = true
		var seen := {}
		for drip in monitor.drops:
			seen[drip] = true
			good = good and drip % 5 == 0 and drip >= 10 and drip <= 60
		good = good and seen.size() == 5 and _count_squares() == monitor.squares and 300 / _count_squares() == monitor.right_pulse()
		good = good and "%5d  %5d" % [monitor.right_pulse(), monitor.right_drip()] in ward.iv_chart.text
	check(good, "3,000 nights: two beats always on the trace, five different drips, and the chart has the right one")
	check(pulses.size() == 5 and pulses.values().min() > 450, "every pulse comes up: %s" % pulses)
	check(pairs.size() == 55, "%d answers" % pairs.size())
	var beeps := [0]
	var expected := 0
	monitor.night = 2196
	monitor.beat.connect(func() -> void: beeps[0] += 1)
	for at in range(monitor.first, int(HeartMonitor.WIDE), monitor.squares):
		expected += 1
	# Five times across.
	for i in roundi(5 * 60 * HeartMonitor.WIDE / HeartMonitor.SPEED):
		await process_frame
	check(absi(beeps[0] - 5 * expected) <= 1, "it beeps with each beat on the trace: %d of %d" % [beeps[0], 5 * expected])
	level.free()
	_load()
	await _wait(5)
	check(monitor.night == (level.get_node("BoilerRoom") as BoilerRoom).valves.night, "the level gives it the night of the boiler room")


func _test_saved() -> void:
	_put_jose_away()
	var right := [monitor.squares, monitor.first, monitor.drops.duplicate()]
	ward.iv_chart.interact(player)
	monitor.turn_pulse(1)
	monitor.turn_drip(1)
	await _save()
	await _load_again()
	check(right == [monitor.squares, monitor.first, monitor.drops.duplicate()] and monitor.pulse == 50 and monitor.drip == 10, "trace, chart and settings are the same after loading")
	check(monitor.knows_chart and not monitor.solved and not ward.key_case.is_open, "still on, with the clue: " + case_file.lines[6])
	_set_right()
	monitor.end_alarm()
	await _save()
	await _load_again()
	await _wait(5)
	check(monitor.solved and ward.key_case.is_open and case_file.solved.has(6), "solved, the case stays open")
	check(not (ward.get_node("ThirdFloorKey/Collision") as CollisionShape3D).disabled, "and the key can still be taken")
	(ward.get_node("ThirdFloorKey") as Pickup).interact(player)
	await _save()
	# A save from before the case was there, with the key taken.
	var data := SaveGame.read()
	data.states.erase("Room204/Bedside/MonitorB")
	SaveGame.write(data)
	await _load_again()
	check(monitor.solved and ward.key_case.is_open and player.items.has("key_3f"), "an old save with the key loads, with the case open")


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
