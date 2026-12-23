extends SceneTree
## The fuse box in Emergency and the power of the ward, with real input: dark before, the note, the fuse, light after.
##   godot --headless --path . --fixed-fps 60 -s tests/fuse.gd -- way
##   (parts: way, saved, old)

const AT_BOX := Vector3(41.5, 0.02, -7.4)
const AT_MONITOR := Vector3(29.65, 4.02, -5.9)

var level: Node
var player: Player
var jose: Jose
var box: FuseBox
var ward: Ward
var monitor: HeartMonitor
var case_file: CaseFile
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://fuse_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	box = level.get_node("Emergency/FuseBox")
	ward = level.get_node("Ward")
	monitor = level.get_node("Room204/Bedside/MonitorB")
	case_file = level.get_node("CaseFile")
	level.get_node("Nurse").process_mode = Node.PROCESS_MODE_DISABLED
	jose.process_mode = Node.PROCESS_MODE_DISABLED


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "saved", "old"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _lamps() -> Array:
	return [ward.get_node("Corridor/LightA").visible, ward.get_node("Corridor/LightC").visible, monitor.get_node("Screen").visible, level.get_node("Room204/Bedside/MonitorA/Screen").visible]


func _bed_7_blinks() -> bool:
	for i in 240:
		await process_frame
		if (ward.get_node("CallLamp") as Node3D).visible:
			return true
	return false


func _test_way() -> void:
	check(not _lamps().has(true) and not await _bed_7_blinks(), "without the fuse the ward is dark")
	player.global_position = AT_MONITOR
	await _look(monitor.global_position)
	await _use()
	check("no power" in _message() and not player.frozen, "the monitor: " + _message())
	check("Emergency" in case_file.lines[6], "the notebook: " + case_file.lines[6])
	player.global_position = Vector3(30.7, 4.02, -14.6)
	await _look(Vector3(31.76, 5.45, -15.3))
	await _use()
	check("no power" in _message(), "the key case: " + _message())
	# On foot from where the game starts.
	player.global_position = Vector3(39, 0.02, -7.2)
	await _go([Vector2(40.4, -8.0), Vector2(AT_BOX.x, AT_BOX.z)])
	await _look(box.global_position)
	check(player.interaction_target() == box, "the box is in reach")
	await _wait(5)
	check((player.get_node("Hud/Prompt/Row/Need") as Label).text == "[GENERATOR FUSE REQUIRED]", "it says what it takes")
	await _use()
	check("FREEZER" in _message() and not box.on, "the note: " + _message())
	check("freezer" in case_file.lines[6], "the notebook: " + case_file.lines[6])
	player.items.append(FuseBox.FUSE)
	var heard := [false]
	box.clunked.connect(func() -> void: heard[0] = true)
	await _use()
	check(box.on and not player.items.has(FuseBox.FUSE), "the fuse goes in: " + _message())
	check(heard[0] and not box.feeding and not _lamps().has(true), "it clunks, but the ward stays dark")
	check("crank" in case_file.lines[6], "the notebook: " + case_file.lines[6])
	var generator: YardGenerator = level.get_node("Yard/Generator")
	generator.run()
	check(box.feeding and box.get_prompt(player) == "", "with the generator the box turns green")
	check(not _lamps().has(false) and await _bed_7_blinks(), "the ward has light")
	player.global_position = AT_MONITOR
	await _look(monitor.global_position)
	await _use()
	check((level.get_node("PuzzleFrame") as PuzzleFrame).is_open(), "and mission 6 can be worked on")


func _test_saved() -> void:
	player.items.append(FuseBox.FUSE)
	box.interact(player)
	(level.get_node("Yard/Generator") as YardGenerator).run()
	player.global_position = Vector3(14.3, -3.98, -6.4)
	await _wait(60)
	check(SaveGame.exists(), "saved in the laundry")
	await _load_again()
	check(box.on and not _lamps().has(false) and player.items.is_empty(), "the power stays on")
	check(box.feeding, "and the box is green")
	check(jose.state == Hunter.State.PATROL, "and Dr. Jose did not hear it again")
	await _start_over()
	check(not box.on and not _lamps().has(true), "a new game starts without it")


## Saves from before the fuse box.
func _test_old() -> void:
	player.global_position = Vector3(14.3, -3.98, -6.4)
	await _wait(60)
	for solved: bool in [true, false]:
		var data := SaveGame.read()
		data.states.erase("Emergency/FuseBox")
		data.states["Room204/Bedside/MonitorB"] = {"pulse": 0, "drip": 0, "solved": solved, "order": false, "chart": false}
		SaveGame.write(data)
		await _load_again()
		check(box.on == solved and ward.key_case.is_open == solved, "mission 6 %s: the power is %s" % ["solved" if solved else "open", "on" if box.on else "off"])
	# From the short time when the fuse alone was enough.
	var fuse_only := SaveGame.read()
	fuse_only.states["Emergency/FuseBox"] = {"on": true}
	fuse_only.states.erase("Yard/Generator")
	SaveGame.write(fuse_only)
	await _load_again()
	check(box.feeding and not _lamps().has(false), "with only the fuse in the power is on")
	# The key taken, in a save from before the key case as well.
	var older := SaveGame.read()
	older.states.erase("Emergency/FuseBox")
	older.states.erase("Room204/Bedside/MonitorB")
	older.taken.append("Ward/ThirdFloorKey")
	SaveGame.write(older)
	await _load_again()
	check(box.on and monitor.solved, "with the third floor key taken the power is on")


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
