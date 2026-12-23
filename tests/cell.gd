extends SceneTree
## Goes into the padded cell with real input, and gets out of it:
##   godot --headless --path . --fixed-fps 60 -s tests/cell.gd -- enter
##   (parts: enter, close, bolt, change, saved)

const INSIDE := Vector3(-14.25, 8.02, -6.6)

var level: Node
var player: Player
var cell: PaddedCell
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
	cell = level.get_node("PaddedCell")


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["enter", "close", "bolt", "change", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## In from the corridor. The door shuts behind him.
func _test_enter() -> void:
	_put_jose_away()
	player.global_position = Vector3(-14.25, 8.02, -9.4)
	await _push(Vector2(-14.25, -3), 90)
	check(player.global_position.z < -7.4, "the door is shut")
	await _look(Vector3(-14.25, 9.4, -7.35))
	await _use()
	await _wait(90)
	check(cell.door.is_open and cell.door.rotation.y > 1.7, "it opens from the corridor, outward")
	await _go([Vector2(-14.25, -8.2)])
	await _wait(60 * 5)
	check(cell.door.is_open, "it does not shut on him while he stands in its way")
	await _go([Vector2(-14.25, -10.0)])
	await _wait(60 * 4)
	check(not cell.door.is_open and cell.door.rotation.y == 0.0, "it shuts by itself if he stays out")
	check(not cell.torn, "nothing has changed: he was not inside")

	await _go([Vector2(-14.25, -8.4)])
	await _look(Vector3(-14.25, 9.4, -7.35))
	await _use()
	await _wait(80)
	await _go([Vector2(-14.25, -6.62)])
	await _wait(60)
	check(not cell.door.is_open, "once he is in, it shuts behind him")
	check(Hud.room_at(player.global_position) == "11 PADDED CELL", "readout says 11 PADDED CELL")
	await _push(Vector2(-14.25, -12), 60)
	check(player.global_position.z > -7.2, "and holds")
	await _go([Vector2(-15.5, -6.5), Vector2(-15.5, -3.8), Vector2(-14.25, -3.55), Vector2(-13.0, -3.8), Vector2(-13.0, -6.4)])
	check(true, "he can walk round the bed")
	for to: Vector2 in [Vector2(-8, -5), Vector2(-20, -5), Vector2(-13, 2)]:
		await _push(to, 120)
	var at := player.global_position
	check(at.x > -16.4 and at.x < -12.1 and at.z < -3.0 and at.y > 7.95, "the walls hold")


## No handle: 3 s with his back to the room.
func _test_bolt() -> void:
	_put_jose_away()
	player.global_position = INSIDE
	await _wait(5)
	await _look(Vector3(-14.25, 9.5, -7.3))
	await _use()
	check(not cell.door.is_open and "No handle" in _message(), "there is no handle inside")
	await _look(Vector3(-14.25, 8.57, -7.3))
	check("slot" in cell.door.get_prompt(player), "the tray slot is in reach")
	var ticks := await _hold(100)
	check(not cell.door.is_open and ticks < 160, "letting go early leaves the door shut")
	check(not player.frozen and absf(player.head.position.y - 1.66) < 0.01, "and he stands up again")
	check(absf(cell.door.get_node("Bolt").position.x - 0.9) < 0.001, "the bolt falls back")

	var heard := [false]
	cell.door.back_turned.connect(func() -> void: heard[0] = true)
	await _look(Vector3(-14.25, 8.57, -7.3))
	await _hold(400)
	check(cell.door.is_open, "holding on draws the bolt")
	check(heard[0], "meanwhile something moves behind him")
	check(not player.frozen and absf(player.head.position.y - 1.66) < 0.01, "he stands up")
	await _wait(150)
	check(cell.door.is_open, "the door gives him time to get out")
	await _go([Vector2(-14.0, -9.2)])
	check(player.global_position.z < -9.0, "he gets out")

	# The same crouched, pressed for exactly how long?
	await _wait(60 * 5)
	check(not cell.door.is_open, "the door shuts behind him")
	player.global_position = INSIDE
	await _tap("crouch")
	await _look(Vector3(-14.25, 8.57, -7.3))
	Input.action_press("interact")
	var held := 0
	while not cell.door.is_open and held < 600:
		await physics_frame
		held += 1
	Input.action_release("interact")
	check(held > 195 and held < 210, "bending down and 3 s of holding (%.2f s)" % (held / 60.0))
	await _wait(40)
	check(player.crouched and absf(player.head.position.y - 0.98) < 0.01, "crouched he stays crouched")


## Opened from right in front of it, the door does not pin him to the wall.
func _test_close() -> void:
	_put_jose_away()
	for x: float in [-14.7, -14.25, -13.8]:
		player.global_position = Vector3(-14.25, 8.02, -10)
		while cell.door.is_open:
			await physics_frame
		player.global_position = Vector3(x, 8.02, -7.8)
		await _wait(5)
		cell.door.interact(player)
		await _wait(110)
		check(cell.door.is_open and not player.frozen, "it opens from X %.2f" % x)
		await _go([Vector2(-14.25, -6.7)])
		check(player.global_position.z > -7.0, "and he walks in")


## The wall is whole, tears behind the shut door, and the rings turn.
func _test_change() -> void:
	_put_jose_away()
	player.global_position = INSIDE
	await _wait(5)
	await _look(Vector3(-14.25, 9.6, -3.05))
	check(not cell.torn and not cell.get_node("Flaps").visible, "first visit: the back wall is whole")
	cell.door._player = player
	cell.door.open()
	await _wait(70)
	await _wait(60 * 5)
	check(not cell.door.is_open and not cell.torn, "still whole while he is inside")
	cell.door.open()
	await _wait(70)
	await _go([Vector2(-14.0, -9.6)])
	check(not cell.torn, "still whole while the door is open")
	await _wait(60 * 6)
	check(not cell.door.is_open and cell.torn and cell.get_node("Flaps").visible, "when the door has shut, it tears")

	player.global_position = INSIDE
	await _look(Vector3(-14.25, 9.6, -3.05))
	await _wait(120)
	check(cell.turned == 0.0, "the rings keep still while he looks")
	await _look(Vector3(-14.25, 9.6, -12))
	await _wait(120)
	check(is_equal_approx(cell.turned, deg_to_rad(10.0)), "they turn 10 degrees when he looks away, once")
	await _look(Vector3(-14.25, 9.6, -3.05))
	await _look(Vector3(-14.25, 9.6, -12))
	check(is_equal_approx(cell.turned, deg_to_rad(20.0)), "and again the next time")
	var shown: ShaderMaterial = (cell.get_node("Shell/PadBack") as MeshInstance3D).mesh.surface_get_material(0)
	check(shown.get_shader_parameter("torn") == true and is_equal_approx(shown.get_shader_parameter("turn"), deg_to_rad(20.0)), "the wall shows it")


func _test_saved() -> void:
	_put_jose_away()
	cell.torn = true
	cell.turned = deg_to_rad(30.0)
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(5)
	check(SaveGame.exists(), "saved at the psychiatry lantern")
	level.free()
	SaveGame.resuming = true
	_load()
	_put_jose_away()
	await _wait(10)
	check(cell.torn and cell.get_node("Flaps").visible and is_equal_approx(cell.turned, deg_to_rad(30.0)), "the wall is still torn, the rings as they were")
	check(not cell.door.is_open, "the door is shut")
	level.free()
	SaveGame.erase()
	_load()
	await _wait(10)
	check(not cell.torn and cell.wall.get_shader_parameter("torn") == false, "a new game starts with a whole wall")


## Holds USE for so many ticks, or until he is free again. Returns how long he was busy.
func _hold(most: int) -> int:
	Input.action_press("interact")
	var ticks := 0
	await physics_frame
	await physics_frame
	while player.frozen and ticks < 600:
		if ticks == most:
			Input.action_release("interact")
		await physics_frame
		ticks += 1
	Input.action_release("interact")
	await _wait(5)
	return ticks


func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	await physics_frame
	Input.action_release(action)
	await _wait(5)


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
