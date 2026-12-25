extends SceneTree
## The rear corridor and the cafeteria, sheets 04b and 07, with real input: the way round to the fuse and out by the chained
## doors, the fire doors, the puddle, the tables as cover, Dr. Jose, the walls and saving.
##   godot --headless --path . --fixed-fps 60 -s tests/cafeteria.gd -- way
##   (parts: way, fire_doors, noise, cover, round, chase, rear_walls, walls, saved)

var level: Node
var player: Player
var jose: Jose
var rear: RearCorridor
var room: Cafeteria
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://cafeteria_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	rear = level.get_node("RearCorridor")
	room = level.get_node("Cafeteria")


func _put_jose_away() -> void:
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	jose.position.y = -20.0


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "fire_doors", "noise", "cover", "round", "chase", "rear_walls", "walls", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## On foot from the hallway round to the waiting room.
func _test_way() -> void:
	_put_jose_away()
	player.global_position = Vector3(-13, 0.02, -10.6)
	await _look(Vector3(-13, 1.2, -12))
	await _use()
	check("Chained" in _message() and not room.chained_doors.is_open, "from the waiting room the doors are chained")
	player.global_position = Vector3(11.4, 0.02, -9.4)
	await _look(Vector3(11.4, 1.2, -10.8))
	check(player.interaction_target() == rear.service_door, "the service door")
	await _use()
	await _wait(90)
	await _go([Vector2(11.5, -11.4), Vector2(11.8, -14.2), Vector2(10.2, -16.6)])
	check(Hud.room_at(player.global_position) == "04b REAR CORRIDOR", "readout says 04b REAR CORRIDOR")
	await _go([Vector2(7, -17.1), Vector2(5.4, -16.2), Vector2(3.4, -16)])
	await _look(Vector3(2, 1.2, -15.7))
	check(player.interaction_target() == rear.fire_doors, "the fire doors")
	await _use()
	await _wait(90)
	await _go([Vector2(0, -16), Vector2(-7.4, -16.4), Vector2(-8, -19.8), Vector2(-8.6, -20)])
	await _look(Vector3(-10, 1.2, -19.7))
	check(player.interaction_target() == room.fire_doors, "the doors to the cafeteria")
	await _use()
	await _wait(90)
	await _go([Vector2(-11.6, -20), Vector2(-12.2, -22), Vector2(-14.2, -23.3), Vector2(-22, -23.4), Vector2(-24.2, -23.6)])
	check(Hud.room_at(player.global_position) == "07 CAFETERIA", "readout says 07 CAFETERIA")
	await _push(Vector2(-23.75, -27), 90)
	check(player.global_position.z > -24.9, "the gap of the freezer door is too narrow, he stands at %s" % player.global_position)
	player.global_position = Vector3(-23.9, 0.02, -23.9)
	await _look(Vector3(-24.2, 1.2, -24.9))
	check(player.interaction_target() == room.freezer, "the freezer door")
	await _use()
	await _wait(120)
	check(room.freezer.is_open and not player.frozen, "opens wide")
	await _go([Vector2(-24.1, -24.2), Vector2(-24.15, -26.0), Vector2(-23.4, -26.5)])
	await _look(Vector3(-23.1, 1.2, -27.12))
	await _use()
	check(player.items.has("generator_fuse") and "YARD GENERATOR" in _message(), "the fuse")
	check(Items.info("generator_fuse").icon != null, "it has a picture in the pause menu")
	await _go([Vector2(-24.15, -26.0), Vector2(-24.15, -23.6), Vector2(-22, -23.4), Vector2(-14.2, -23.3), Vector2(-11.7, -21.5), Vector2(-11.5, -18), Vector2(-12.2, -17.2)])
	await _look(Vector3(-12.6, 1.2, -16))
	check(player.interaction_target() == room.to_waiting_room, "the doors to the short corridor")
	await _use()
	await _wait(100)
	await _go([Vector2(-13, -13.6)])
	await _look(Vector3(-13.3, 1.2, -12))
	await _use()
	await _wait(100)
	check(room.chained_doors.is_open and "unhook" in _message(), "the chain comes off from this side")
	check(level.get_node_or_null("WaitingRoom/CafeteriaChain") == null, "and is gone")
	await _go([Vector2(-13, -13.6), Vector2(-13, -10.6)])
	check(Hud.room_at(player.global_position) == "02 WAITING ROOM", "back in the waiting room: the loop is closed")


## They shut from both sides, never on him, and he cannot be seen through them.
func _test_fire_doors() -> void:
	_put_jose_away()
	var doors := rear.fire_doors
	doors.open(true)
	for from: Vector3 in [Vector3(2.7, 0.02, -16), Vector3(1.6, 0.02, -16), Vector3(0.6, 0.02, -15.8), Vector3(0.2, 0.02, -16.3)]:
		player.global_position = from
		await _look(Vector3(minf(from.x - 0.7, 1.6) if from.x > 2.0 else 1.1, 1.3, -14.92 if from.z > -16.1 else -17.08))
		check(player.interaction_target() == doors, "from %s he reaches a leaf" % from)
		check(doors.get_prompt(player) == "Shut the fire doors", "and can shut them")
		await _use()
		await _wait(110)
		check(not doors.is_open and not player.frozen, "shut")
		check(signf(player.global_position.x - 2.0) == signf(from.x - 2.0) and absf(player.global_position.x - 2.0) > 0.4, "he is still on his side, at %.2f" % player.global_position.x)
		check(not jose._clear(Vector3(8, 1.93, -16), Vector3(-4, 1.5, -16)), "nobody sees through them")
		var side := signf(player.global_position.x - 2.0)
		player.global_position = Vector3(2.0 + side * 1.4, 0.02, -16)
		await _look(Vector3(2, 1.2, -15.6))
		await _use()
		await _wait(110)
		check(doors.is_open, "and open again")
	# Shut in the face of Dr. Jose. He pushes them open and comes through.
	jose.process_mode = Node.PROCESS_MODE_INHERIT
	await doors.shut(0.2)
	jose.visits.stay()
	await _wait(20)
	jose.global_position = Vector3(6.5, 0.02, -17)
	player.global_position = Vector3(-1.5, 0.02, -16)
	jose.lure(PackedVector3Array([Vector3(-8, 0, -16)]))
	await _until(func() -> bool: return doors.is_open, 60 * 10)
	check(true, "he pushes them open")
	await _until(func() -> bool: return jose.state == Hunter.State.HUNT, 60 * 10)
	check(true, "sees him, and hunts")
	doors.shut(0.1)
	await _wait(5)


func _test_noise() -> void:
	_put_jose_away()
	player.global_position = Vector3(9.4, 0.02, -16)
	await _wait(5)
	var loudest := 0.0
	Input.action_press("move_forward")
	for i in 60 * 3:
		_face(Vector3(0, 1.6, -16))
		await physics_frame
		loudest = maxf(loudest, player.noise())
		if player.global_position.x < 5.0:
			break
	Input.action_release("move_forward")
	check(is_equal_approx(loudest, 15.0), "walking through the puddle carries %.1f m" % loudest)
	player.global_position = Vector3(9.4, 0.02, -17.2)
	await _wait(5)
	loudest = 0.0
	Input.action_press("move_forward")
	for i in 60 * 3:
		_face(Vector3(0, 1.6, -17.2))
		await physics_frame
		loudest = maxf(loudest, player.noise())
		if player.global_position.x < 5.2:
			break
	Input.action_release("move_forward")
	check(loudest < 6.0 and player.global_position.x < 5.5, "along the wall he goes round it, %.1f m" % loudest)


## Sheet 07: crouched behind a table or a linen cart nobody sees him.
func _test_cover() -> void:
	_put_jose_away()
	player.flashlight.visible = false
	for place: Array in [["a table", Vector3(-18.5, 0.02, -18.85), Vector3(-18.3, 0.02, -23.3)], ["a linen cart", Vector3(-5.3, 0.02, -14.95), Vector3(-0.4, 0.02, -15.2)]]:
		player.global_position = place[1]
		jose.global_position = place[2]
		jose.look_at(Vector3(player.global_position.x, 0.02, player.global_position.z))
		player._set_crouched(false, true)
		await _wait(20)
		check(jose.can_see_player(), "standing behind %s he is seen" % place[0])
		player._set_crouched(true, true)
		await _wait(20)
		var eyes := jose.global_position + Vector3.UP * 1.93
		check(not jose._clear(eyes, player.head.global_position) and not jose._clear(eyes, player.global_position + Vector3.UP * 0.7), "crouched he is not")
	player._set_crouched(false, true)


func _test_round() -> void:
	jose.visits.stay()
	player.global_position = Vector3(30, 0.02, -2)
	check(not jose.patrol.has(level.CAFETERIA), "shut doors: not on his round")
	room.fire_doors.open()
	await _wait(5)
	check(jose.patrol.has(level.CAFETERIA) and not jose.patrol.has(level.WAITING_ROOM), "open doors: the cafeteria is on his round")
	jose.global_position = Vector3(9.4, 0.02, -9)
	jose._patrol_index = jose.patrol.find(level.CAFETERIA)
	var ticks := await _until(func() -> bool: return Hud.room_at(jose.global_position) == "07 CAFETERIA", 60 * 40)
	check(rear.service_door.is_open and rear.fire_doors.is_open, "he comes by the rear corridor in %.0f s, and pushes both doors open" % (ticks / 60.0))
	await _until(func() -> bool: return jose._patrol_index != jose.patrol.find(level.CAFETERIA), 60 * 15)
	ticks = await _until(func() -> bool: return Hud.room_at(jose.global_position) == "01 LOBBY", 60 * 50)
	check(not room.chained_doors.is_open and not room.to_waiting_room.is_open, "chained: he goes back the same way, %.0f s to the lobby" % (ticks / 60.0))
	(level.get_node("Lobby/Doors/ToWaitingRoom") as DoubleDoor).open(true)
	room.chained_doors.open(true)
	room.chained_doors.opened.emit()
	await _wait(5)
	jose.global_position = Vector3(-4, 0.02, -8)
	jose._patrol_index = jose.patrol.find(level.CAFETERIA)
	var west := false
	ticks = 0
	while Hud.room_at(jose.global_position) != "07 CAFETERIA" and ticks < 60 * 30 or jose.global_position.z > -16.5 and ticks < 60 * 30:
		await physics_frame
		ticks += 1
		west = west or Hud.room_at(jose.global_position) == "02 WAITING ROOM"
	check(west and jose.global_position.z < -16.0, "without the chain he takes the shorter way, through the waiting room, %.0f s" % (ticks / 60.0))


## He follows round the loop, and a runner keeps ahead of him.
func _test_chase() -> void:
	for door: DoubleDoor in [rear.service_door, rear.fire_doors, room.fire_doors, room.to_waiting_room, level.get_node("Lobby/Doors/ToWaitingRoom"), level.get_node("Lobby/Doors/ToHallway")]:
		door.open(true)
	room.chained_doors.open(true)
	room.settle()
	await _wait(5)
	player.global_position = Vector3(11.6, 0.02, -13.4)
	jose.global_position = Vector3(11.4, 0.02, -9.2)
	jose.lure(PackedVector3Array([player.global_position]))
	await _until(func() -> bool: return jose.state == Hunter.State.HUNT, 60 * 6)
	var caught := [false]
	jose.caught_player.connect(func() -> void: caught[0] = true)
	Input.action_press("run")
	await _go([Vector2(11.4, -16.6), Vector2(6, -17.0), Vector2(3, -16), Vector2(-7, -16.4), Vector2(-8, -20), Vector2(-11.6, -20), Vector2(-11.6, -18), Vector2(-13, -17.4), Vector2(-13, -10.8), Vector2(-9.6, -9.4), Vector2(-6.6, -9)])
	Input.action_release("run")
	check(not caught[0], "he runs from the hallway round to the lobby, and Dr. Jose is %.1f m behind" % jose.global_position.distance_to(player.global_position))
	check(jose.global_position.x < 8.0 and absf(jose.global_position.y) < 0.2, "who did follow, he is at %s" % jose.global_position)


func _pushed_from(places: Array[Vector3], fits: Callable) -> void:
	for from in places:
		for turn in 8:
			player.global_position = from
			await _push(Vector2(from.x, from.z) + Vector2.from_angle(turn * TAU / 8.0) * 14.0, 110)
			var at := player.global_position
			if absf(at.y) > 0.1 or not fits.call(Vector2(at.x, at.z)):
				check(false, "from %s, turn %d, he is at %s" % [from, turn, at])


func _test_rear_walls() -> void:
	_put_jose_away()
	await _pushed_from([Vector3(-8, 0.02, -20), Vector3(-8, 0.02, -16), Vector3(0, 0.02, -16), Vector3(5, 0.02, -15.4), Vector3(10, 0.02, -16), Vector3(12, 0.02, -16), Vector3(12.6, 0.02, -12.4)],
		func(at: Vector2) -> bool: return Rect2(-10, -18, 24, 4).has_point(at) or Rect2(-10, -22, 4, 5).has_point(at) or Rect2(10, -15, 4, 4.1).has_point(at))
	check(true, "the walls of the rear corridor hold")


func _test_walls() -> void:
	_put_jose_away()
	room.to_waiting_room.open(true)
	room.freezer.open(true)
	await _wait(5)
	await _pushed_from([Vector3(-12, 0.02, -18), Vector3(-12, 0.02, -23.3), Vector3(-19, 0.02, -23.3), Vector3(-25, 0.02, -23.6), Vector3(-25.4, 0.02, -18.7), Vector3(-20.8, 0.02, -19), Vector3(-15, 0.02, -25.5), Vector3(-24.2, 0.02, -26.2), Vector3(-13, 0.02, -14)],
		func(at: Vector2) -> bool: return Rect2(-26, -28, 16, 12.2).has_point(at) or Rect2(-14.8, -16.5, 3.6, 4.5).has_point(at))
	check(true, "the walls of the cafeteria hold")
	# Nothing to climb onto, and no way over the counter.
	player.global_position = Vector3(-16, 0.02, -23.3)
	await _push(Vector2(-16, -30), 120)
	check(player.global_position.z > -24.0, "the counter stops him")


func _test_saved() -> void:
	_put_jose_away()
	rear.service_door.open(true)
	room.fire_doors.open(true)
	room.chained_doors.open(true)
	room.freezer.open(true)
	(room.get_node("Fuse") as Pickup).interact(player)
	player.global_position = Vector3(14.3, -3.98, -6.4)
	await _wait(60)
	check(SaveGame.exists(), "saved in the laundry")
	await _load_again()
	check(rear.service_door.is_open and room.fire_doors.is_open and room.chained_doors.is_open and room.freezer.is_open, "the doors stay open")
	check(level.get_node_or_null("WaitingRoom/CafeteriaChain") == null and room._way.enabled, "the chain stays off, for Dr. Jose too")
	check(player.items == (["generator_fuse"] as Array[String]) and room.get_node_or_null("Fuse") == null, "he still has the fuse")
	check(jose.patrol.has(level.CAFETERIA), "and Dr. Jose still looks into the cafeteria")
	await _start_over()
	check(not room._way.enabled and not jose.patrol.has(level.CAFETERIA), "a new game starts with all of it shut")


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
