extends SceneTree
## Mission 08, the rose in the chapel window, with real input: the marks in the cell, the rings, the lantern, the shadow.
##   godot --headless --path . --fixed-fps 60 -s tests/rose.gd -- way
##   (parts: way, touch, wrong, answers, saved)

const AT_ALTAR := Vector3(-26.0, 8.32, -4.12)

var level: Node
var player: Player
var cell: PaddedCell
var rose: RoseWindow
var frame: PuzzleFrame
var case_file: CaseFile
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://rose_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	cell = level.get_node("PaddedCell")
	rose = level.get_node("Chapel/Window/Rose")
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


## Into the cell twice, then to the window, on the keyboard. Only what he is shown is used.
func _test_way() -> void:
	player.global_position = Vector3(-15.6, 8.02, -4.0)
	await _look(Vector3(-14.5, 9.9, -3.05))
	check(player.interaction_target() != cell.marks, "on the first visit there is only padding")
	# tests/cell.gd walks in and out.
	cell.torn = true
	cell._show_wall()
	await _look(Vector3(-14.5, 9.9, -3.05))
	check(player.interaction_target() == cell.marks, "under it the marks are in reach")
	await _use()
	var counts: Array[int] = []
	for found in RegEx.create_from_string("\\d").search_all(_message()):
		counts.append(int(found.get_string()))
	check(counts.size() == 3, _message())
	check(cell.wall.get_shader_parameter("marks") == Vector3i(counts[0], counts[1], counts[2]), "the wall shows as many")
	check(case_file.lines[8] == "outer %d, middle %d, inner %d" % counts, "the notebook: " + case_file.lines[8])

	player.global_position = Vector3(-26, 8.02, -7.0)
	await _go([Vector2(-26, -5.4)])
	await _push(Vector2(-26, 0), 60)
	await _look(Vector3(-26, 9.95, -2))
	check(player.interaction_target() == rose, "the window is in reach over the altar, from Z %.2f" % player.global_position.z)
	await _look(Vector3(-26.3, 9.3, -3.5))
	check(player.interaction_target() is Notice, "and does not hide the logbook")
	await _go([Vector2(-26, -4.4), Vector2(-28.4, -4.1), Vector2(-28.4, -2.5), Vector2(-26.4, -2.5)])
	await _look(Vector3(-26, 10.0, -2))
	check(player.interaction_target() == rose, "also from behind it")
	await _use()
	check(frame.is_open(), "it opens in the frame")
	var shadow: Node3D = level.get_node("Chapel/RoseShadow")
	check(not shadow.visible, "no shadow yet")
	for ring in 3:
		await _key(RoseWork.RING_KEYS[ring])
		for i in counts[ring]:
			await _key(KEY_D)
	check(rose.turns == counts, "the rings stand at %s" % [rose.turns])
	await _key(KEY_E)
	check(rose.solved and case_file.solved.has(8) and rose._chord.playing, "the lantern shows one shape")
	check(shadow.visible and rose.shadow_material.get_shader_parameter("off") == Vector3.ZERO, "and throws it on the back wall")
	check(case_file.lines[9] == "chapel shadow: 14", "the clue for mission 9: " + case_file.lines[9])
	await _key(KEY_ESCAPE)
	await _wait(20)
	check(not player.frozen, "he steps back")
	await _look(Vector3(-26, 10.0, -2))
	await _use()
	check(not frame.is_open() and "14" in _message(), "afterwards: " + _message())
	(level.get_node("ChildrensRoom/MuralNiche") as MuralNiche).open(true)
	(level.get_node("ChildrensRoom/MuralNiche") as MuralNiche).interact(player)
	check("outer" in case_file.lines[8], "the drawing of mission 7 does not write over it")


func _test_touch() -> void:
	player.hud.touch.switch_on(true)
	player.global_position = AT_ALTAR
	await _look(Vector3(-26, 9.95, -2))
	rose.interact(player)
	await _wait(20)
	var work: Control = frame.get_node("%Work").get_child(0)
	var view: RoseView = work.get_node("%View")
	var middle := view.get_global_rect().get_center()
	var radius := view.size.x / 2.0 * RoseView.RIM
	check(absf(view.size.x - view.size.y) < 1.0 and root.get_visible_rect().encloses(view.get_global_rect()), "the glass is round and on the screen: %s" % view.size)
	var wide: Array[float] = [5.0 / 6.0, 0.5, 1.0 / 6.0]
	for ring in 3:
		await _finger(true, middle + Vector2(0, -radius * wide[ring]))
		await _finger(false, middle + Vector2(0, -radius * wide[ring]))
	check(rose.turns == [1, 1, 1], "a tap on each ring turns it one stop: %s" % [rose.turns])
	# Round with a finger, back to the start and on, both ways.
	await _drag(middle, radius * wide[0], TAU / 8.0 * 3.0)
	await _drag(middle, radius * wide[1], -TAU / 8.0 * 2.0)
	check(rose.turns == [4, 7, 1], "a drag turns it with the finger: %s" % [rose.turns])
	await _finger(true, view.global_position + Vector2(3, 3))
	await _finger(false, view.global_position + Vector2(3, 3))
	check(rose.turns == [4, 7, 1], "beside the glass nothing happens")
	var shine: Button = work.get_node("%Shine")
	check(shine.size.x >= 85.0 and shine.size.y >= 85.0 and root.get_visible_rect().encloses(shine.get_global_rect()), "the lantern is big enough for a thumb: %s" % shine.size)
	for ring in 3:
		while rose.turns[ring] != rose.right[ring]:
			rose.turn(ring, 1)
	await _tap(shine)
	check(rose.solved, "and solves it")
	await _tap(frame.get_node("%StepBack"))
	await _wait(20)
	check(not player.frozen and not frame.visible, "STEP BACK")


func _drag(middle: Vector2, radius: float, by: float) -> void:
	await _finger(true, middle + Vector2(radius, 0))
	for i in 40:
		var event := InputEventScreenDrag.new()
		event.position = root.get_final_transform() * (middle + Vector2.from_angle(by * (i + 1) / 40.0) * radius)
		event.relative = Vector2(1, 1)
		Input.parse_input_event(event)
		await process_frame
	await _finger(false, middle + Vector2.from_angle(by) * radius)


func _test_wrong() -> void:
	player.global_position = AT_ALTAR
	await _look(Vector3(-26, 9.95, -2))
	rose.interact(player)
	var alarms := [0]
	rose.alarmed.connect(func() -> void: alarms[0] += 1)
	var violet: OmniLight3D = level.get_node("Chapel/Window/Violet")
	rose.turn(0, rose.right[0])
	rose.shine()
	check(rose.is_busy() and rose.turns == [0, 0, 0] and alarms[0] == 1 and rose._shriek.playing, "a wrong try shrieks, and the rings fall back")
	rose.turn(0, 1)
	check(rose.turns == [0, 0, 0], "nothing works meanwhile")
	await _wait(5)
	await process_frame
	check(violet.light_energy < 0.2, "the chapel goes dark")
	check((level.get_node("Chapel/RoseShadow") as Node3D).visible and rose.shadow_off().x == 0.0 and rose.shadow_off().y != 0.0, "the shadow shows broken pieces, the outer one in its place")
	await _wait(150)
	check(not rose.is_busy() and violet.light_energy > 0.5 and not (level.get_node("Chapel/RoseShadow") as Node3D).visible, "and it is over")
	var tried := 0
	for code in 512:
		var guess: Array[int] = [code % 8, code / 8 % 8, code / 64]
		if guess == rose.right:
			continue
		rose.turns = guess
		rose.shine()
		rose._alarm_left = 0.0
		tried += 1
	check(tried == 511 and not rose.solved and alarms[0] == 512, "%d wrong ways, none solves it" % tried)
	rose.turns = rose.right.duplicate()
	rose.shine()
	check(rose.solved, "the right one does")


func _test_answers() -> void:
	var seen := {}
	var good := true
	for night in 3000:
		rose.night = night
		seen[rose.right.duplicate()] = true
		good = good and rose.right.min() >= 1 and rose.right.max() <= 7
		good = good and cell.wall.get_shader_parameter("marks") == Vector3i(rose.right[0], rose.right[1], rose.right[2])
	check(good, "3,000 nights: 1 to 7 stops each, and the wall says the same")
	check(seen.size() > 330, "%d of 343 answers come up" % seen.size())
	rose.night = 2196
	check(rose.right == [4, 4, 3], "night 2196 as on the sheet")
	rose.night = 2197
	check(rose.right == [7, 7, 5], "night 2197 as on the sheet")
	level.free()
	_load()
	await _wait(5)
	check(rose.night == (level.get_node("BoilerRoom") as BoilerRoom).valves.night, "the level gives it the night of the boiler room")


func _test_saved() -> void:
	var right := rose.right.duplicate()
	cell.torn = true
	cell._show_wall()
	cell.marks.interact(player)
	rose.turn(1, 3)
	await _save()
	await _load_again()
	check(rose.right == right and rose.turns == [0, 3, 0], "the same marks and rings after loading")
	check(rose.knows_marks and not rose.solved and not (level.get_node("Chapel/RoseShadow") as Node3D).visible, "with the clue: " + case_file.lines[8])
	rose.turns = rose.right.duplicate()
	rose.shine()
	await _save()
	await _load_again()
	check(rose.solved and case_file.solved.has(8) and case_file.lines[9] == "chapel shadow: 14", "solved, with the clue for mission 9")
	check((level.get_node("Chapel/RoseShadow") as Node3D).visible and rose.shadow_material.get_shader_parameter("off") == Vector3.ZERO, "the shadow still stands on the wall")
	var data := SaveGame.read()
	data.states.erase("Chapel/Window/Rose")
	SaveGame.write(data)
	await _load_again()
	check(not rose.solved and rose.turns == [0, 0, 0] and not case_file.lines.has(8), "an older save loads with the mission still to do")


func _save() -> void:
	player.global_position = Vector3(-14, 8.02, -9.6)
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
