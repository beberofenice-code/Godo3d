extends SceneTree
## The X-ray booth and the MRI, sheet 06, with real input: the key, the clang, Dr. Jose, and the hiding place.
##   godot --headless --path . --fixed-fps 60 -s tests/radiology.gd -- way
##   (parts: way, clang, hide, walls, saved)

var level: Node
var player: Player
var jose: Jose
var room: Radiology
var laundry: LaundryRoom
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://radiology_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	room = level.get_node("Radiology")
	laundry = level.get_node("LaundryRoom")


func _put_jose_away() -> void:
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	jose.position.y = -20.0


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "clang", "hide", "walls", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## On foot: the hatch is stuck, then the key, then the hatch is not.
func _test_way() -> void:
	_put_jose_away()
	player.global_position = Vector3(17, 0.02, -8.6)
	await _look(Vector3(17, 1.3, -7.4))
	await _use()
	await _wait(20)
	check("Stuck fast" in _message() and not player.frozen, "the hatch in the hallway is stuck")
	(level.get_node("Hallway/Doors/FireDoors") as DoubleDoor).open(true)
	await _go([Vector2(18.6, -8.9), Vector2(22, -9)])
	await _look(Vector3(22, 1.2, -10.8))
	var doors: DoubleDoor = level.get_node("Hallway/Doors/DiagnosticsDoors")
	check(player.interaction_target() == doors, "the doors to Diagnostics")
	await _use()
	check("night pharmacist" in _message() and not doors.is_open, "are locked")
	# tests/compound.gd finds the key.
	player.items.append("key_diagnostics")
	await _use()
	await _wait(90)
	await _go([Vector2(22, -12.2), Vector2(22.9, -13.7)])
	check(Hud.room_at(player.global_position) == "06 X-RAY", "readout says 06 X-RAY")
	await _look(Vector3(23, 1.1, -15))
	var airlock: SwingDoor = room.get_node("AirlockDoor")
	check(player.interaction_target() == airlock, "the lead door")
	await _use()
	check("patient number" in _message() and not airlock.is_open, "is locked")
	# tests/xray.gd finds the number.
	airlock.locked = false
	await _use()
	await _wait(90)
	check(airlock.is_open and not player.frozen, "opens toward him")
	await _go([Vector2(22.95, -15.9), Vector2(20.4, -15.65), Vector2(18.2, -15.65), Vector2(18.2, -16.5)])
	check(Hud.room_at(player.global_position) == "06 MRI", "round the table, to the magnet")
	await _wait(120)
	check(not airlock.is_open, "the lead door shuts by itself")
	var rest: Array = room._tools.map(func(tool: Node3D) -> Vector3: return room._rest[tool.get_index()].origin)
	await _look(room.key.global_position)
	check(player.interaction_target() == room.key, "the key is in reach")
	check((room._tools[0] as Node3D).transform.basis != room._rest[0].basis, "the tools shiver when he is near")
	await _use()
	check(player.items == (["key_cage"] as Array[String]), "he has the key of the pharmacy cage")
	await _wait(18)
	check((room._tools[0] as Node3D).position.y < (rest[0] as Vector3).y - 0.03 and not room.spent, "the tools slip")
	await _wait(30)
	var back := true
	for i in rest.size():
		back = back and (room._tools[i] as Node3D).position.is_equal_approx(rest[i])
	check(back and room.spent and room._clang.playing, "and slam back, with a clang")
	check(laundry.loose and laundry.hatch.may_enter, "the hatch is loose")
	await _go([Vector2(18.2, -15.65), Vector2(20.4, -15.65), Vector2(22.95, -16.0)])
	await _look(Vector3(23, 1.1, -15))
	await _use()
	await _wait(90)
	await _go([Vector2(22.95, -13.4), Vector2(22, -12.2), Vector2(22, -9), Vector2(18.6, -8.9), Vector2(17, -8.6)])
	await _look(Vector3(17, 1.3, -7.4))
	await _use()
	check(player.frozen, "and takes him down")
	await _until(func() -> bool: return laundry.fall == LaundryRoom.Fall.NONE, 600)
	await _wait(5)
	check(laundry.snapped and not laundry.hatch.may_enter and "holds it" in laundry.hatch.refusal, "once")


## From the far end of his round, with the doors on his way shut. The player waits behind the lead door.
func _test_clang() -> void:
	jose.visits.stay()
	(level.get_node("Hallway/Doors/DiagnosticsDoors") as DoubleDoor).open(true)
	player.global_position = Vector3(16.5, 0.02, -16.2)
	player.rotation.y = PI
	await _wait(5)
	room.key.interact(player)
	await _wait(60)
	check(jose.state != Jose.State.PATROL, "he hears it in the lobby")
	var ticks := await _until(func() -> bool: return jose.global_position.distance_to(Vector3(22, 0, -9.3)) < 1.2, 60 * 40)
	check(true, "and is at the doors to Diagnostics %.0f s later" % (ticks / 60.0))
	await _until(func() -> bool: return jose.global_position.z < -11.8, 60 * 20)
	check(true, "he comes into the booth")
	await _until(func() -> bool: return jose.global_position.x < 17.2, 60 * 20)
	check(true, "and searches it to the far end")
	var saw := false
	var deepest := 0.0
	ticks = 0
	while jose.state != Jose.State.PATROL and ticks < 60 * 15:
		await physics_frame
		ticks += 1
		saw = saw or jose.can_see_player()
		deepest = minf(deepest, jose.global_position.z)
	check(jose.state == Jose.State.PATROL and not saw, "then he gives up: he did not see the lamp behind the glass")
	check(deepest > -14.6, "he stays out of the scanner chamber: Z %.1f" % deepest)
	await _until(func() -> bool: return jose.global_position.x < 9.0, 60 * 40)
	check(true, "and walks his round again")


func _test_hide() -> void:
	jose.visits.stay()
	(level.get_node("Hallway/Doors/DiagnosticsDoors") as DoubleDoor).open(true)
	(level.get_node("Hallway/Doors/FireDoors") as DoubleDoor).open(true)
	var place: HidingPlace = room.get_node("Console/Hiding")
	jose.reset()
	# He hunts, and sees him: no use.
	jose.global_position = Vector3(16, 0.02, -12.4)
	jose.rotation.y = -PI / 2.0
	player.global_position = Vector3(20.1, 0.02, -13.3)
	await _look(Vector3(20.1, 0.4, -14.1))
	check(player.interaction_target() == place, "the space under the console")
	await _until(func() -> bool: return jose.state == Jose.State.HUNT, 200)
	await _use()
	check(player.hidden_in == null and "chased" in _message() and not player.frozen, "no hiding while he hunts")
	jose.reset()
	jose._ignoring = 0.0
	player.global_position = Vector3(20.1, 0.02, -13.3)
	await _look(Vector3(20.1, 0.4, -14.1))
	await _use()
	await _wait(60)
	check(player.hidden_in == place and not player.flashlight.visible and player.crouched, "he crawls in, and the lamp goes out")
	check(absf(player.head.global_position.y - 0.54) < 0.05 and player.global_position.z < -14.2, "low, under the top")
	Input.action_press("move_forward")
	Input.action_press("run")
	await _wait(60)
	Input.action_release("move_forward")
	Input.action_release("run")
	check(player.global_position.z < -14.2 and player.noise() == 0.0, "in there he does not move, and makes no sound")
	player.look(Vector2(3000, 3000))
	check(absf(angle_difference(player.rotation.y, PI)) < 1.01 and absf(player.head.rotation.x) < 0.41, "he can look about, but not through the console")
	player.look(Vector2(-3000, -3000))
	check(absf(angle_difference(player.rotation.y, PI)) < 1.01 and absf(player.head.rotation.x) < 0.41, "to both sides")
	# Dr. Jose comes to look, right in front of it.
	jose.global_position = Vector3(22, 0.02, -9.3)
	var caught := [false]
	jose.caught_player.connect(func() -> void: caught[0] = true)
	jose.lure([Vector3(20.1, 0, -13.2)])
	await _until(func() -> bool: return jose.global_position.distance_to(Vector3(20.1, 0, -13.2)) < 0.8, 60 * 15)
	await _use()
	check(player.hidden_in == place and "right there" in _message(), "he stays in while Dr. Jose stands before it")
	var hunted := false
	for i in 60 * 5:
		await physics_frame
		hunted = hunted or jose.state == Jose.State.HUNT
	check(not hunted and not caught[0], "he is not found")
	await _until(func() -> bool: return jose.global_position.x < 18.0 and jose.global_position.z > -11.0, 60 * 30)
	check(true, "Dr. Jose leaves")
	await _use()
	await _wait(60)
	check(player.hidden_in == null and not player.frozen and player.flashlight.visible and player.crouched, "he crawls out, still low, with the lamp on")
	await _push(Vector2(20.1, -11.5), 60)
	check(player.global_position.z > -12.9, "and can walk")


func _test_walls() -> void:
	_put_jose_away()
	for from: Vector3 in [Vector3(15.5, 0.02, -13), Vector3(18.2, 0.02, -12), Vector3(22.9, 0.02, -13), Vector3(15.6, 0.02, -16.5), Vector3(22.5, 0.02, -17), Vector3(22, 0.02, -21.5), Vector3(16, 0.02, -21.8), Vector3(18.1, 0.02, -15.65)]:
		for turn in 8:
			player.global_position = from
			await _push(Vector2(from.x, from.z) + Vector2.from_angle(turn * TAU / 8.0) * 14.0, 130)
			var at := player.global_position
			var south := -10.6 if from.z > -15.0 else -15.0
			if absf(at.y) > 0.1 or at.x < 14.4 or at.x > 23.6 or at.z > south or at.z < (-15.0 if from.z > -15.0 else -22.6):
				check(false, "from %s, turn %d, he is at %s" % [from, turn, at])
	check(true, "the walls hold")
	# Once round the magnet.
	player.global_position = Vector3(22.5, 0.02, -16.5)
	await _go([Vector2(22, -21.6), Vector2(16, -21.6), Vector2(16, -16.0), Vector2(18.2, -15.65), Vector2(20.4, -15.65), Vector2(22.5, -16.5)])
	check(true, "and there is a way round the magnet")


func _test_saved() -> void:
	_put_jose_away()
	player.global_position = Vector3(18.2, 0.02, -16.4)
	await _wait(3)
	room.key.interact(player)
	await _wait(60)
	laundry.snapped = true
	player.global_position = Vector3(14.3, -3.98, -6.4)
	await _wait(10)
	check(SaveGame.exists(), "saved in the laundry")
	await _load_again()
	_put_jose_away()
	check(player.items.has("key_cage") and room.get_node_or_null("Key") == null, "the key is taken")
	check(room.spent and laundry.loose and laundry.snapped and not laundry.hatch.may_enter, "the clang is over, and the hatch shut")
	await _wait(60)
	check(not room._clang.playing, "without a second clang")
	# A save from before this room was built.
	var data := SaveGame.read()
	data.states.erase("Radiology")
	data.states.LaundryRoom.erase("loose")
	data.states.LaundryRoom.snapped = false
	data.items = []
	data.taken = []
	SaveGame.write(data)
	await _load_again()
	_put_jose_away()
	check(laundry.hatch.may_enter and not room.spent and room.key != null, "an old save still loads, with its hatch open")
	SaveGame.erase()
	await _start_over()
	check(not laundry.loose and not laundry.hatch.may_enter, "in a new game it is stuck")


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
