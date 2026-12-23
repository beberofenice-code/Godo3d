extends SceneTree
## Walks the opening with real input and physics:
##   godot --headless --path . --fixed-fps 60 -s tests/walk_opening.gd

var player: Player
var failures := 0


func _initialize() -> void:
	var level: Node = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	player = level.get_node("Player")
	# This checks the rooms. Dr. Jose has his own test.
	level.get_node("Jose").process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("Jose").position.y = -20.0
	_run(level)


func _run(level: Node) -> void:
	await _wait(30)
	var chained: DoubleDoor = level.get_node("Emergency/Quarantine/Doors")
	var fire: DoubleDoor = level.get_node("Hallway/Doors/FireDoors")
	var security: DoubleDoor = level.get_node("Lobby/Doors/ToHallway")

	check(player.is_on_floor(), "player stands on the floor at the ambulance doors")
	await _look(Vector3(34, 1.2, -16))

	# The chain holds without the cutters.
	await _go([Vector2(39, -11.5), Vector2(31, -11.5), Vector2(25.2, -9)])
	await _look(Vector3(24, 1.2, -9))
	await _use()
	check(not chained.is_open, "chained doors stay shut without the cutters")
	await _push(Vector2(22, -9), 60)
	check(player.global_position.x > 24.2, "chained doors block the way")

	# Fetch the cutters from the booth.
	await _go([Vector2(28, -9.15), Vector2(31, -9.15), Vector2(34.3, -9.15)])
	# tests/clock.gd plays the time lock.
	var lock: TimeLock = level.get_node("Emergency/TriageBooth/Cabinet")
	lock.set_hour(lock.hours[lock.right_color])
	lock.set_minute(lock.right_minute)
	lock.try_time()
	await _wait(70)
	await _look(Vector3(35.17, 0.86, -9.05))
	await _use()
	check(player.items.has("bolt_cutters"), "cutters can be taken from the cabinet in the booth")

	await _go([Vector2(31, -9.15), Vector2(25.2, -9)])
	await _look(Vector3(24, 1.2, -9))
	await _use()
	check(chained.is_open, "cutters open the chained doors")
	check(player.items.is_empty(), "cutters break on the chain")
	await _wait(90)

	# Hallway: fire doors, then the 1.1 m gap past the gurneys.
	await _go([Vector2(21.2, -9)])
	await _look(Vector3(20, 1.2, -9))
	await _use()
	check(fire.is_open, "fire doors push open")
	await _wait(90)
	await _go([Vector2(18.2, -8.6)])
	await _look(Vector3(12, 1.0, -9))
	await _go([Vector2(16.2, -7.95), Vector2(12.4, -7.95), Vector2(9.4, -9)])
	check(player.global_position.x < 10.0, "player fits past the gurneys")
	await _look(Vector3(8.15, 1.2, -9))
	await _use()
	check(security.is_open, "security doors open into the lobby")
	await _wait(90)

	# Lobby: turnstile lane, sealed front doors, then the stairs up to the red gate.
	await _go([Vector2(6.2, -9)])
	await _look(Vector3(0, 1.4, -7))
	await _go([Vector2(5.6, -2.8), Vector2(0, -2.75), Vector2(0, -0.6)])
	check(player.global_position.z > -0.9, "player fits through a turnstile lane")
	await _go([Vector2(0, -2.75), Vector2(5.6, -2.8), Vector2(5.8, -7.6), Vector2(4.15, -8.0)])
	await _look(Vector3(4.15, 2.2, -12))
	await _push(Vector2(4.15, -13), 240)
	check(absf(player.global_position.y - 2.0) < 0.35, "stairs climb to the half landing")
	check(player.global_position.z > -11.9, "card gate blocks the way up")

	print("%d failed" % failures)
	quit(1 if failures else 0)


func check(ok: bool, what: String) -> void:
	print("%s  %s   (at %.2v)" % ["ok  " if ok else "FAIL", what, player.global_position])
	if not ok:
		failures += 1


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


## Holds the forward key toward each point; gives up after 12 s so a blocked path fails.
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
			check(false, "reach %s" % point)
	await _wait(15)


func _push(toward: Vector2, ticks: int) -> void:
	Input.action_press("move_forward")
	for i in ticks:
		_face(Vector3(toward.x, player.head.global_position.y, toward.y))
		await physics_frame
	Input.action_release("move_forward")
	await _wait(15)

