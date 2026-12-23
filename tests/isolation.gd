extends SceneTree
## Goes through the airlock into the isolation suite with real input, and back:
##   godot --headless --path . --fixed-fps 60 -s tests/isolation.gd -- enter
##   (parts: enter, turns, window, saved)

const CORRIDOR := Vector3(-18.8, 4.02, -8.6)
const BETWEEN := Vector3(-18.6, 4.02, -11.0)
const CHAMBER := Vector3(-16.6, 4.02, -11.2)

var level: Node
var player: Player
var suite: IsolationSuite
var airlock: Airlock
var failures := 0


func _initialize() -> void:
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	suite = level.get_node("IsolationSuite")
	airlock = suite.get_node("Airlock")


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["enter", "turns", "window", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## In through both doors, round the bed, and out again.
func _test_enter() -> void:
	_put_jose_away()
	player.global_position = CORRIDOR
	await _wait(5)
	await _push(Vector2(-18.8, -14), 60)
	check(player.global_position.z > -10.0, "the outer door is shut")
	await _look(Vector3(-18.8, 5.2, -10))
	check(player.interaction_target() == airlock.outer, "he can use its wheel")
	await _use()
	await _wait(100)
	check(airlock.outer.is_open and _angle(airlock.outer) > 1.7, "it opens")
	await _go([Vector2(-18.75, -9.4), Vector2(-18.6, -11.0)])
	await _wait(100)
	check(not airlock.outer.is_open and airlock.left > 2.0, "it shuts behind him, and the wait begins")
	check(airlock._light.light_color == Airlock.RED, "in red light")
	check(Hud.room_at(player.global_position) == "10 ISOLATION SUITE", "readout says 10 ISOLATION SUITE")
	check(suite._fan.playing, "the fan runs")
	await _look(Vector3(-17.5, 5.2, -11))
	await _use()
	check(not airlock.inner.is_open and "take turns" in _message(), "the inner door is still sealed")
	await _look(Vector3(-18.8, 5.2, -10.1))
	await _use()
	check(not airlock.outer.is_open, "so is the outer: he is locked in")
	await _wait(60 * 4)
	check(airlock.left <= 0.0 and airlock._light.light_color == Airlock.GREEN, "then the light is green")
	await _look(Vector3(-17.5, 5.2, -11))
	await _use()
	await _wait(100)
	check(airlock.inner.is_open and _angle(airlock.inner) > 1.7, "the inner door opens")
	check(not suite._fan.playing, "and the fan stops")
	await _go([Vector2(-17.0, -11.0), Vector2(-15.5, -11.3)])
	await _wait(60 * 3)
	check(not airlock.inner.is_open and suite.is_inside(), "it shuts behind him")
	check(not suite._fan.playing and suite._pull == 0.0, "still no fan, and the curtains hang straight")
	await _go([Vector2(-15.62, -11.8), Vector2(-15.72, -13.0), Vector2(-15.8, -14.6)])
	check(true, "through the slit to the head of the bed")
	for to: Vector2 in [Vector2(-22, -14.6), Vector2(-15.8, -20)]:
		await _push(to, 60)
	check(player.global_position.x > -16.3 and player.global_position.z > -15.4, "the curtains hold")
	await _go([Vector2(-15.72, -13.0), Vector2(-15.62, -11.6), Vector2(-15.0, -11.0)])
	for to: Vector2 in [Vector2(-15, -5), Vector2(-5, -11)]:
		await _push(to, 90)
	var at := player.global_position
	check(at.x < -12.2 and at.z < -10.2 and at.z > -15.8 and at.y > 3.95, "walls and window hold")
	await _go([Vector2(-14.6, -11.3), Vector2(-16.5, -11.0)])
	await _look(Vector3(-17.4, 5.2, -11))
	await _use()
	await _wait(100)
	check(airlock.inner.is_open, "it opens again from the chamber")
	await _go([Vector2(-16.6, -10.85), Vector2(-18.5, -10.9)])
	await _wait(60 * 6)
	check(not airlock.inner.is_open and suite._fan.playing, "back in the airlock the fan runs again")
	await _look(Vector3(-18.8, 5.2, -10.1))
	await _use()
	await _wait(100)
	await _go([Vector2(-18.75, -10.5), Vector2(-18.75, -8.6)])
	check(player.global_position.z > -9.0, "and he gets out")


## Never both open, and never on him.
func _test_turns() -> void:
	_put_jose_away()
	player.global_position = BETWEEN
	await _wait(5)
	airlock.outer.interact(player)
	await _wait(10)
	airlock.inner.interact(player)
	await _wait(10)
	check(airlock.outer.is_open and not airlock.inner.is_open, "outer open: the inner stays shut")
	check((airlock.get_node("InnerBulbs/Inside") as CSGBox3D).material == airlock.red and (airlock.get_node("OuterBulbs/Inside") as CSGBox3D).material == airlock.green, "and the lamps say so")
	await _wait(60 * 7)
	check(not airlock.outer.is_open, "it shuts by itself if he stays")
	var ticks := 0
	while not airlock.may_open(airlock.inner) and ticks < 600:
		await physics_frame
		ticks += 1
	check(ticks <= 240, "the wait is over in time")

	player.global_position = CORRIDOR
	await _wait(5)
	airlock.outer.interact(player)
	await _wait(90)
	player.global_position = Vector3(-18.8, 4.02, -10.1)
	await _wait(60 * 6)
	check(airlock.outer.is_open, "it does not shut on him in the doorway")
	player.global_position = Vector3(-18.8, 4.02, -11.0)
	await _wait(20)
	player.global_position = Vector3(-18.8, 4.02, -10.1)
	await _wait(120)
	check(airlock.outer.is_open and _angle(airlock.outer) > 1.7, "and opens again if he steps back into it")

	# He uses each door from right in front of it, on the side it swings to, at either edge.
	for spot: Array in [[airlock.outer, Vector3(-18.8, 4.02, -9.5)], [airlock.outer, Vector3(-19.2, 4.02, -9.5)], [airlock.outer, Vector3(-18.4, 4.02, -9.5)],
			[airlock.inner, Vector3(-16.9, 4.02, -11.0)], [airlock.inner, Vector3(-16.9, 4.02, -11.4)], [airlock.inner, Vector3(-16.9, 4.02, -10.65)]]:
		var door: AirlockDoor = spot[0]
		player.global_position = Vector3(-17.0, 4.02, -8.5)
		while airlock.outer.is_open or airlock.inner.is_open or airlock.left > 0.0:
			await physics_frame
		player.global_position = spot[1]
		await _wait(5)
		door.interact(player)
		await _wait(125)
		check(_angle(door) > 1.7 and not player.frozen, "%s opens from right in front of it" % door.name)
		await _go([Vector2(-18.75, -10.9)] as Array[Vector2])
		check(absf(player.global_position.y - 4.0) < 0.1, "and he walks through")


## A new set of scratches each time he looks away.
func _test_window() -> void:
	_put_jose_away()
	player.global_position = Vector3(-15.0, 4.02, -8.4)
	await _look(Vector3(-15, 5.6, -10.1))
	await _wait(300)
	check(suite.scratches == 5, "none comes while he looks")
	await _look(Vector3(-15, 5.6, -2))
	check(suite.scratches == 6 and suite._nails.playing, "one more when he looks away, and he hears it")
	check(suite.window.get_shader_parameter("shown") == 6, "it is on the glass")
	await _look(Vector3(-15, 5.6, -10.1))
	await _wait(40)
	await _look(Vector3(-15, 5.6, -2))
	check(suite.scratches == 6, "not two within 3 s")
	await _wait(200)
	check(suite.scratches == 6, "none while he keeps looking away")
	for i in 12:
		await _look(Vector3(-15, 5.6, -10.1))
		await _wait(200)
		await _look(Vector3(-15, 5.6, -2))
	check(suite.scratches == 14, "14 at the most")
	suite.scratches = 5
	player.global_position = CHAMBER
	await _look(Vector3(-15, 5.6, -10.1))
	await _wait(200)
	await _look(Vector3(-15, 5.0, -14))
	check(suite.scratches == 6, "the same from inside")
	for at: Vector3 in [Vector3(-14.25, 8.02, -8.6), Vector3(-18.6, 4.02, -11.0)]:
		player.global_position = at
		await _look(Vector3(-15, at.y + 1.5, -10.1))
		await _wait(200)
		await _look(at + Vector3(0, 1.5, 5))
	check(suite.scratches == 6, "but not through the ceiling or from the airlock")


func _test_saved() -> void:
	_put_jose_away()
	suite.scratches = 9
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(5)
	check(SaveGame.exists(), "saved at the psychiatry lantern")
	level.free()
	SaveGame.resuming = true
	_load()
	_put_jose_away()
	await _wait(10)
	check(suite.scratches == 9 and suite.window.get_shader_parameter("shown") == 9, "the scratches are still there")
	check(airlock.may_open(airlock.outer) and airlock.may_open(airlock.inner), "both doors are shut and free")
	level.free()
	SaveGame.erase()
	_load()
	await _wait(10)
	check(suite.scratches == 5, "a new game starts with 5")


## How far a door stands open, in radians.
func _angle(door: AirlockDoor) -> float:
	return door.basis.get_rotation_quaternion().angle_to(door._closed.basis.get_rotation_quaternion())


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
			check(false, "reach %s" % point)
	await _wait(15)


func _push(toward: Vector2, ticks: int) -> void:
	Input.action_press("move_forward")
	for i in ticks:
		_face(Vector3(toward.x, player.head.global_position.y, toward.y))
		await physics_frame
	Input.action_release("move_forward")
	await _wait(15)
