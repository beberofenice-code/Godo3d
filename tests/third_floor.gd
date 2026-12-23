extends SceneTree
## Climbs to the third floor arrival with real input, and plays it through:
##   godot --headless --path . --fixed-fps 60 -s tests/third_floor.gd -- climb
##   (parts: climb, lever, west, saved)

var level: Node
var player: Player
var floor3: ThirdFloor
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
	floor3 = level.get_node("ThirdFloor")


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["climb", "lever", "west", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## Key, gate, both flights, and every way out of the hall.
func _test_climb() -> void:
	_put_jose_away()
	var landing: Landing = level.get_node("Landing")
	player.items.append("key_3f")
	landing.dark = true
	player.global_position = Vector3(4.15, 4.02, -7.6)
	await _look(Vector3(4.15, 5.2, -8.7))
	await _use()
	await _wait(120)
	await _go([Vector2(4.15, -13), Vector2(2.85, -13)])
	check(absf(player.global_position.y - 6.0) < 0.1, "half landing is at 6.0 m")
	await _go([Vector2(2.85, -7.8)])
	check(absf(player.global_position.y - 8.0) < 0.1, "the last flight climbs to the third floor at 8.0 m")
	check(Hud.room_at(player.global_position) == "01c PSYCHIATRY", "readout says 01c PSYCHIATRY")
	check(player.is_on_floor(), "he stands on the floor")

	await _go([Vector2(4.15, -7.6)])
	await _push(Vector2(4.15, -12), 60)
	check(player.global_position.z > -8.75, "the stair to the fourth floor is bricked up")
	await _look(Vector3(4.15, 9.5, -8.7))
	await _use()
	check("Bricked" in _message(), "and says so")
	for x: float in [-1.1, 1.1]:
		await _go([Vector2(x, -8.4)])
		await _push(Vector2(x, -13), 90)
		check(player.global_position.z > -9.9 and player.global_position.y > 7.9, "elevator at X %.1f is shut" % x)
	await _go([Vector2(0, -7.6), Vector2(-3.5, -7.6)])
	await _push(Vector2(-3.5, -13), 90)
	check(player.global_position.y > 7.9 and player.global_position.z > -8.7, "cannot fall down the west stairwell")
	await _go([Vector2(-4.8, -7.0)])
	await _push(Vector2(-12, -6.95), 90)
	check(player.global_position.x > -6.0, "the gate is shut")
	await _look(Vector3(-6.09, 9.1, -6.9))
	await _use()
	check("release" in _message(), "the gate says there is a release")
	await _push(Vector2(-12, -10), 90)
	check(player.global_position.x > -6.0, "the bars hold")
	await _go([Vector2(-1, -6.4), Vector2(8.4, -7.6), Vector2(8.6, -9)])
	await _push(Vector2(14, -9), 90)
	check(player.global_position.x < 10.0, "the surgery doors are shut")
	await _go([Vector2(8.4, -6.0), Vector2(6.0, -1.0)])
	await _push(Vector2(6.0, 4), 60)
	check(player.global_position.z < 0.0, "windows hold")
	check(not SaveGame.exists(), "nothing is saved on this side of the bars")

	# And back down.
	await _go([Vector2(5.6, -6.6), Vector2(2.85, -7.6), Vector2(2.85, -13), Vector2(4.15, -13), Vector2(4.15, -7.8)])
	check(absf(player.global_position.y - 4.0) < 0.1, "the same way leads back down")


## One lever, two locks, and the chair.
func _test_lever() -> void:
	_put_jose_away()
	var gate_lamp: LockLamp = floor3.get_node("GateLamp")
	var door_lamp: LockLamp = floor3.get_node("DoorLamp")
	check(not gate_lamp.is_free and not door_lamp.is_free, "both lamps are red")
	player.global_position = Vector3(-3.05, 8.02, -5.0)
	await _go([Vector2(-3.05, -2.6), Vector2(-4.4, -2.6)])
	check(player.global_position.x < -4.0, "the booth can be entered by its north door")
	await _look(Vector3(-5.35, 9.0, -2.9))
	check(player.interaction_target() == floor3.lever, "the lever is in reach")
	await _use()
	check(floor3.lever.is_down and floor3.gate.is_open, "the lever opens the gate")
	check(gate_lamp.is_free and door_lamp.is_free, "both lamps turn green")
	check(floor3.is_holding() and not floor3.doors.is_open, "the chair holds the surgery doors")
	await _use()
	check(floor3.lever.is_down, "the lever is used once")
	var chair: Node3D = floor3.get_node("WedgedChair")
	var chair_x := chair.position.x
	await _wait(17 * 60)
	check(floor3.is_holding() and chair.position.x < chair_x - 0.15, "the chair is pushed back, but holds after 17 s")
	await _wait(4 * 60)
	check(floor3.doors.is_open and not floor3.is_holding(), "after 20 s the doors stand open")
	check(chair.position.distance_to(ThirdFloor.FALLEN_AT) < 0.1, "the chair is thrown aside")
	await _go([Vector2(-3.05, -2.6), Vector2(-3.05, -6.0), Vector2(5.8, -6.8), Vector2(8.4, -9.4), Vector2(11.4, -9.0)])
	check(player.global_position.x > 11.0, "the way into the surgery corridor is free")
	await _go([Vector2(13.0, -8.6), Vector2(15.4, -8.5)])
	check(Hud.room_at(player.global_position) == "12 SURGERY", "and on into the scrub alcove")


## Through the gate, shut it, save, and take the west stair.
func _test_west() -> void:
	_put_jose_away()
	var landing: Landing = level.get_node("Landing")
	if not "key_3f" in player.items:
		player.items.append("key_3f")
	landing.dark = true
	if not floor3.gate.is_open:
		floor3.lever.interact(player)
	player.global_position = Vector3(-4.8, 8.02, -6.95)
	await _wait(90)
	check(floor3.gate.get_prompt(player) == "", "from the hall there is nothing to pull")
	await _go([Vector2(-7.2, -6.95)])
	check(player.global_position.x < -7.0, "the open gate lets him through")
	check(not SaveGame.exists(), "not yet near the lantern")
	await _look(Vector3(-6.09, 9.1, -8.0))
	check(player.interaction_target() == floor3.gate, "the gate can be reached from the west side")
	await _use()
	await _wait(90)
	check(not floor3.gate.is_open and not floor3.lever.is_down, "he pulls the gate shut and the lever comes up")
	await _push(Vector2(0, -6.95), 60)
	check(player.global_position.x < -6.0, "the shut gate blocks the way")
	await _use()
	check("Locked" in _message(), "and it has locked")

	await _go([Vector2(-8.6, -6.4)])
	var save := SaveGame.read()
	check(save.get("floor") == "third floor", "the lantern saves the game")
	check(save.get("states", {}).get("ThirdFloor", {}).get("gate_open") == false, "with the gate shut")

	# The corridor, its corner, and the arm to the chapel.
	await _go([Vector2(-8.6, -9), Vector2(-14.25, -8.6)])
	check(Hud.room_at(player.global_position) == "04 WEST WING", "readout says 04 WEST WING")
	await _look(Vector3(-14.25, 9.5, -7.4))
	check(player.interaction_target() is CellDoor, "the first door on the left is the padded cell")
	await _go([Vector2(-18.4, -9), Vector2(-18.4, -13.6), Vector2(-26, -13.4)])
	await _look(Vector3(-26, 9.3, -12))
	await _use()
	check(level.get_node("Chapel/Doors").is_open, "round the corner is the chapel, and its doors open")
	await _wait(80)
	await _push(Vector2(-26, -5), 60)
	check(player.global_position.z < -12.0, "behind them stands the barricade")
	await _go([Vector2(-26, -13.6)])
	await _push(Vector2(-40, -13.6), 240)
	check(player.global_position.x > -32.0 and player.is_on_floor(), "the corridor ends at a wall")

	# Down the stair.
	await _go([Vector2(-18.4, -13.6), Vector2(-18.5, -9), Vector2(-18.5, -6.75)])
	check(Hud.room_at(player.global_position) == "04 WEST STAIR", "readout says 04 WEST STAIR")
	await _push(Vector2(-19.6, -3), 90)
	check(absf(player.global_position.y - 8.0) < 0.1, "the mesh keeps him from falling down the well")
	await _go([Vector2(-17.7, -6.75), Vector2(-17.7, -2.55)])
	check(absf(player.global_position.y - 6.0) < 0.1, "half landing is at 6.0 m")
	await _go([Vector2(-19.3, -2.55), Vector2(-19.3, -6.75)])
	check(absf(player.global_position.y - 4.0) < 0.1, "the stair ends on the second floor at 4.0 m")
	await _go([Vector2(-18.6, -6.75), Vector2(-18.7, -8.8)])
	await _look(Vector3(-18.8, 5.3, -10.1))
	check(player.interaction_target() is AirlockDoor, "he steps out facing the isolation suite")
	await _go([Vector2(-23.9, -9.4)])
	await _look(Vector3(-25.1, 5.3, -9.9))
	check(player.interaction_target() is SwingDoor, "on the left is the children's room")
	await _push(Vector2(-40, -8.4), 60)
	check(player.global_position.x > -25.0, "that end is closed")
	check(not landing.west_open and not landing.get_node("GuardDesk/Lantern").lit, "the landing is still dark and barricaded")

	# Shove the red doors open from behind.
	await _go([Vector2(-18.5, -8.7), Vector2(-11.3, -9)])
	await _look(Vector3(-10.15, 5.1, -8.7))
	check(landing.west_doors.get_prompt(player) == "Shove the doors open", "the red doors can be shoved from here")
	await _use()
	await _wait(100)
	check(landing.west_open and landing.get_node("GuardDesk/Lantern").lit, "the barricade is pushed aside and the lantern burns again")
	check(not landing.get_node("Pedro").visible, "Pedro is still gone")
	await _go([Vector2(-7.4, -9), Vector2(-6.6, -5.4), Vector2(4.9, -5.4)])
	check(SaveGame.read().get("floor") == "second floor", "Pedro's lantern saves again")

	# And all the way back up.
	await _go([Vector2(-6.6, -5.4), Vector2(-7.4, -9), Vector2(-18.5, -8.7), Vector2(-18.6, -6.75), Vector2(-19.3, -6.75), Vector2(-19.3, -2.55),
			Vector2(-17.7, -2.55), Vector2(-17.7, -6.75), Vector2(-18.5, -6.75), Vector2(-18.5, -9), Vector2(-8.6, -9)])
	check(absf(player.global_position.y - 8.0) < 0.1, "and the same way leads back up to the third floor")


## Everything is as it was after CONTINUE.
func _test_saved() -> void:
	_put_jose_away()
	var landing: Landing = level.get_node("Landing")
	landing.dark = true
	player.items.assign(["keycard", "key_3f"])
	level.get_node("Landing/ThirdFloorGate").open(true)
	floor3.lever.interact(player)
	await _wait(80)
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(5)
	check(SaveGame.read().get("floor") == "third floor", "saved while the chair still holds")
	await _again()
	check(player.global_position.distance_to(Vector3(-8.6, 8.0, -6.4)) < 0.1, "he wakes at the lantern")
	check(Array(player.items) == ["keycard", "key_3f"], "with his things")
	check(floor3.gate.is_open and floor3.lever.is_down and floor3.gate.position.z < -8.2, "the gate is still open")
	check(floor3.doors.is_open and not floor3.is_holding(), "the chair has given way meanwhile")
	landing = level.get_node("Landing")
	check(landing.dark and not landing.west_open and not level.get_node("Landing/GuardDesk/Lantern").lit, "the second floor is still dark")
	check(level.get_node("Landing/ThirdFloorGate").is_open, "the third floor gate is still open")
	var pause: Node = player.find_children("*", "PauseMenu", true, false).front()
	pause.pause()
	check(pause.get_node("%Floor").text == "THIRD FLOOR" and pause.get_node("%Room").text == "PSYCHIATRY", "the pause menu names the place")
	pause.resume()
	player.global_position = Vector3(-14, 4.02, -8.7)
	pause.pause()
	check(pause.get_node("%Floor").text == "SECOND FLOOR" and pause.get_node("%Room").text == "WEST WING", "also in the west wing")
	pause.resume()
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	paused = false

	# Now with the gate shut and the west side open.
	floor3.gate.close()
	landing.west_doors.open()
	player.global_position = Vector3(-8.6, 8.02, -11.0)
	await _wait(80)
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(5)
	await _again()
	check(not floor3.gate.is_open and not floor3.lever.is_down and floor3.released, "the shut gate stays shut")
	var doors: BarricadedDoors = level.get_node("Landing").west_doors
	check(doors.is_open and level.get_node("Landing/Doors/Bookcase").position.z < -11.0, "the red doors too")
	check(level.get_node("Landing").west_open and level.get_node("Landing/GuardDesk/Lantern").lit, "the barricade stays open")


func _again() -> void:
	level.free()
	SaveGame.resuming = true
	_load()
	_put_jose_away()
	await _wait(10)


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _message() -> String:
	return (player.get_node("Hud/Message") as Label).text

func _put_jose_away() -> void:
	# The night nurse has tests of its own, tests/nurse.gd.
	level.get_node("Nurse").process_mode = Node.PROCESS_MODE_DISABLED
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
