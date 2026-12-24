extends SceneTree
## The waiting room and the pharmacy, sheets 02 and 05, with real input: the way to the keycard and back, the noise, the
## walls, Dr. Jose and saving.
##   godot --headless --path . --fixed-fps 60 -s tests/pharmacy.gd -- way
##   (parts: way, noise, round, chase, waiting_walls, walls, saved)

var level: Node
var player: Player
var jose: Jose
var room: Pharmacy
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://pharmacy_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	room = level.get_node("Pharmacy")


func _put_jose_away() -> void:
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	jose.position.y = -20.0


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "noise", "round", "chase", "waiting_walls", "walls", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## On foot from the lobby to the keycard and out by the staff door.
func _test_way() -> void:
	_put_jose_away()
	player.global_position = Vector3(-6.6, 0.02, -9)
	await _look(Vector3(-8.15, 1.2, -8.6))
	check(player.interaction_target() == level.get_node("Lobby/Doors/ToWaitingRoom"), "the doors to the waiting room")
	await _use()
	await _wait(90)
	await _go([Vector2(-9.4, -9), Vector2(-9.6, -9.7), Vector2(-13, -10.6)])
	check(Hud.room_at(player.global_position) == "02 WAITING ROOM", "readout says 02 WAITING ROOM")
	await _look(Vector3(-13, 1.2, -12))
	await _use()
	check("Chained" in _message(), "the cafeteria is chained from the other side")
	await _go([Vector2(-15.2, -9.7), Vector2(-17.6, -8.6), Vector2(-18.3, -6.2)])
	await _look(Vector3(-20, 1.2, -6))
	var door: DoubleDoor = room.get_node("CorridorDoor")
	check(player.interaction_target() == door, "the door to the pharmacy corridor")
	# tests/television.gd finds the key.
	player.items.append("key_pharmacy")
	await _use()
	await _wait(90)
	check(door.is_open and not player.frozen, "opens")
	await _go([Vector2(-21, -6), Vector2(-26.4, -6.4)])
	check(Hud.room_at(player.global_position) == "04 WEST CORRIDOR", "readout says 04 WEST CORRIDOR")
	await _look(Vector3(-26.4, 1.2, -8))
	check(player.interaction_target() == room.staff_door, "the staff door")
	await _use()
	await _wait(80)
	check("bolted" in _message() and not room.staff_door.is_open, "is bolted from the inside")
	await _go([Vector2(-30.3, -6.6)])
	await _look(Vector3(-30.3, 0.6, -8))
	check(player.interaction_target() is CrawlGap, "the gap under the shutter")
	await _use()
	await _wait(150)
	check(player.global_position.z < -8.5 and not player.frozen and Hud.room_at(player.global_position) == "05 PHARMACY", "he crawls in")
	await _go([Vector2(-30.0, -10), Vector2(-29.8, -12.9), Vector2(-29.3, -13.4), Vector2(-26.2, -14.4)])
	await _look(Vector3(-25, 1.2, -14.7))
	check(player.interaction_target() == room.cage, "round the shelves to the cage")
	await _use()
	check("Padlocked" in _message() and not room.cage.is_open, "it is padlocked")
	player.items.append("key_cage")
	await _wait(4)
	await _use()
	await _wait(100)
	check(room.cage.is_open and player.items.is_empty() and not room._padlock.visible, "the key opens it and stays in the lock")
	await _go([Vector2(-24.4, -14.8)])
	var card: Pickup = room.get_node("Cage/Keycard")
	await _look(card.global_position)
	check(player.interaction_target() == card, "the keycard is in reach")
	await _use()
	check(player.items == (["keycard"] as Array[String]), "he has it")
	await _go([Vector2(-26, -14.7), Vector2(-25.4, -13), Vector2(-25.3, -10), Vector2(-26.4, -9)])
	await _look(Vector3(-26.4, 1.2, -8))
	await _use()
	await _wait(120)
	check(room.staff_door.is_open and not player.frozen, "from the inside the staff door opens")
	await _go([Vector2(-26.4, -9.2), Vector2(-26.4, -6.5), Vector2(-21, -6), Vector2(-18.4, -6)])
	check(true, "and he is back in the waiting room")
	await _look(Vector3(-30, 1, -6))
	check(player.interaction_target() == null, "the open door is not in his way")


## Bottles give him away, less so when he crouches.
func _test_noise() -> void:
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = Vector3(-26.2, 0.02, -13.3)
	await _wait(5)
	Input.action_press("move_forward")
	_face(Vector3(-31, player.head.global_position.y, -13.3))
	await _wait(40)
	check(is_equal_approx(player.noise(), NoisyFloor.CARRIES), "a step on the bottles carries %.0f m" % player.noise())
	Input.action_press("crouch")
	await _wait(6)
	Input.action_release("crouch")
	await _wait(10)
	check(player.crouched and is_equal_approx(player.noise(), NoisyFloor.CARRIES * 0.4), "crouched %.0f m" % player.noise())
	Input.action_release("move_forward")
	await _wait(30)
	check(player.noise() == 0.0, "standing still nothing")
	Input.action_press("move_forward")
	await _wait(200)
	check(player.loud_floor == 0.0 and player.noise() < 2.0, "off the bottles he is quiet again")
	Input.action_release("move_forward")


## With the doors open Dr. Jose looks in on his round, and finds his way out.
func _test_round() -> void:
	jose.visits.stay()
	player.global_position = Vector3(30, 0.02, -2)
	check(not jose.patrol.has(level.WAITING_ROOM), "shut doors: not on his round")
	(level.get_node("Lobby/Doors/ToWaitingRoom") as DoubleDoor).open(true)
	level._widen_round()
	check(jose.patrol.has(level.WAITING_ROOM) and jose.patrol.size() == 9, "open doors: on his round")
	jose.global_position = Vector3(-4, 0.02, -2.9)
	jose._patrol_index = 7
	var ticks := await _until(func() -> bool: return jose.global_position.x < -10.5, 60 * 25)
	check(true, "he is in the waiting room after %.0f s" % (ticks / 60.0))
	await _until(func() -> bool: return jose.global_position.x > -6.0, 60 * 30)
	check(true, "and leaves it again")


## He can follow into the corridor, but not under the shutter. Once the staff door is open he can come in.
func _test_chase() -> void:
	(level.get_node("Lobby/Doors/ToWaitingRoom") as DoubleDoor).open(true)
	player.global_position = Vector3(-30.3, 0.02, -9.2)
	jose.global_position = Vector3(-11, 0.02, -10)
	await _wait(5)
	jose.lure(PackedVector3Array([Vector3(-26.4, 0, -6)]))
	await _wait(60 * 9)
	check(jose.global_position.x > -20.0, "the locked corridor door stops him")
	(room.get_node("CorridorDoor") as DoubleDoor).open(true)
	jose.lure(PackedVector3Array([Vector3(-26.4, 0, -6)]))
	await _until(func() -> bool: return jose.global_position.x < -25.0, 60 * 40)
	check(true, "once it is open he comes into the corridor")
	var inside := false
	for i in 60 * 8:
		jose.hear(player.global_position, 20.0)
		await physics_frame
		inside = inside or Hud.room_at(jose.global_position) == "05 PHARMACY"
	check(not inside and not room.staff_door.is_open, "the bolt and the shutter keep him out")
	room.staff_door.open(true)
	player.global_position = Vector3(-24.0, 0.02, -9.0)
	jose.lure(PackedVector3Array([Vector3(-25.2, 0, -10)]))
	await _until(func() -> bool: return Hud.room_at(jose.global_position) == "05 PHARMACY", 60 * 25)
	check(true, "with the staff door open he comes in")


func _pushed_from(places: Array[Vector3], area: Rect2) -> void:
	for from in places:
		for turn in 8:
			player.global_position = from
			await _push(Vector2(from.x, from.z) + Vector2.from_angle(turn * TAU / 8.0) * 14.0, 130)
			var at := player.global_position
			if absf(at.y) > 0.1 or not area.has_point(Vector2(at.x, at.z)):
				check(false, "from %s, turn %d, he is at %s" % [from, turn, at])


func _test_waiting_walls() -> void:
	_put_jose_away()
	await _pushed_from([Vector3(-9.4, 0.02, -9), Vector3(-9.2, 0.02, -3), Vector3(-18.6, 0.02, -3), Vector3(-18.6, 0.02, -7.5), Vector3(-17, 0.02, -11.2), Vector3(-12.5, 0.02, -10.6)], Rect2(-20, -12, 12, 10))
	check(true, "the walls of the waiting room hold")


func _test_walls() -> void:
	_put_jose_away()
	await _pushed_from([Vector3(-21, 0.02, -6), Vector3(-30.3, 0.02, -6.5)], Rect2(-32, -8, 12, 4))
	await _pushed_from([Vector3(-30.3, 0.02, -9.2), Vector3(-30.4, 0.02, -15), Vector3(-23, 0.02, -9), Vector3(-26, 0.02, -13.2), Vector3(-23.6, 0.02, -14.6)], Rect2(-32, -16, 10, 8))
	check(true, "the walls of the corridor and the pharmacy hold")
	player.global_position = Vector3(-30.3, 0.02, -9.05)
	await _go([Vector2(-30, -10), Vector2(-29.8, -12.9), Vector2(-29.3, -13.5), Vector2(-25.9, -13.5), Vector2(-25.35, -13), Vector2(-25.35, -9.7), Vector2(-25.8, -9.3), Vector2(-30, -9.3)])
	check(true, "and there is a way round the fallen shelves")


func _test_saved() -> void:
	_put_jose_away()
	(level.get_node("Lobby/Doors/ToWaitingRoom") as DoubleDoor).open(true)
	room.staff_door.open(true)
	player.items.append("key_cage")
	room.cage.interact(player)
	room.get_node("Cage/Keycard").interact(player)
	player.global_position = Vector3(14.3, -3.98, -6.4)
	await _wait(60)
	check(SaveGame.exists(), "saved in the laundry")
	await _load_again()
	check(room.cage.is_open and room.staff_door.is_open and room.get_node_or_null("Cage/Keycard") == null, "cage and staff door stay open, the card is taken")
	check(player.items == (["keycard"] as Array[String]) and jose.patrol.has(level.WAITING_ROOM), "he still has it, and Dr. Jose still looks into the waiting room")
	# A save from the time when the card lay in the lobby.
	var data := SaveGame.read()
	data.open = []
	data.taken = ["Lobby/TemporaryKeycard/Keycard"]
	SaveGame.write(data)
	await _load_again()
	check(player.items == (["keycard"] as Array[String]) and not room.cage.is_open and not jose.patrol.has(level.WAITING_ROOM), "an old save still loads")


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
