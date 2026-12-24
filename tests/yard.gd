extends SceneTree
## The yard outside the ambulance doors, with real input: the door, the way to the generator, the shut gate, the ambulance.
##   godot --headless --path . --fixed-fps 60 -s tests/yard.gd -- way
##   (parts: way, east, light, jose, heard, lantern, glass, saved)

const AT_DOOR := Vector3(38.3, 0.02, -7.4)

var level: Node
var player: Player
var jose: Jose
var box: FuseBox
var yard: Yard
var exterior: Exterior
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://yard_test_%d.json" % OS.get_process_id()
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
	yard = level.get_node("Yard")
	exterior = level.get_node("Exterior")
	level.get_node("Nurse").process_mode = Node.PROCESS_MODE_DISABLED
	jose.process_mode = Node.PROCESS_MODE_DISABLED


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "east", "light", "jose", "heard", "lantern", "glass", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## From where the game starts to the generator.
func _test_way() -> void:
	check(not yard.visible and not exterior.visible, "nothing outside while the doors are shut")
	await _go([Vector2(AT_DOOR.x, AT_DOOR.z)])
	await _look(Vector3(38.3, 1.4, -6.0))
	check(player.interaction_target() == yard.doors, "the door is in reach")
	await _use()
	check(yard.doors.is_open and "scrapes" in _message(), "it opens: " + _message())
	await _wait(100)
	check(yard.visible, "and he sees the yard")
	await _go([Vector2(38.3, -4), Vector2(38.3, 3), Vector2(30, 7), Vector2(0, 7.5), Vector2(-20, 6), Vector2(-36.5, 2), Vector2(-36.5, -9.3), Vector2(-39.5, -9.3)])
	check(player.global_position.distance_to(yard.generator.global_position) < 3.5, "on foot to the generator")
	await _look(Vector3(-39.5, 1.4, -10.4))
	check(player.interaction_target() == yard.generator, "it is in reach")
	await _use()
	check("FUSE BOX" in _message() and not yard.generator.running, "without the fuse: " + _message())
	box.switch_on()
	await _wait(5)
	check(not yard.generator.running and "Hold" in yard.generator.get_prompt(player), "with the fuse in it wants to be cranked")
	Input.action_press("interact")
	await _wait(180)
	Input.action_release("interact")
	await _wait(60)
	check(not yard.generator.running and not player.frozen and not (level.get_node("Ward") as Ward).powered, "3 s are not enough: " + _message())
	await _look(yard.generator.get_node("Crank").global_position)
	Input.action_press("interact")
	await _wait(345)
	Input.action_release("interact")
	await _wait(60)
	check(yard.generator.running and yard.generator.get_node("Engine").playing and not player.frozen, "5 s start it: " + _message())
	check((level.get_node("Ward") as Ward).powered and box.feeding, "and the ward has power")
	check(jose.is_guarding(), "Dr. Jose has heard it")
	check((yard.get_node("Lantern") as Lantern).lit and SaveGame.read().get("lantern") == "the yard lantern", "the lantern burns, and saves")
	await _look(yard.generator.get_node("Crank").global_position)
	await _use()
	check("roars" in _message(), _message())
	await _go([Vector2(-36.5, -9.3), Vector2(-36.5, 2), Vector2(-20, 6), Vector2(0, 7.5), Vector2(30, 7), Vector2(38.3, 3), Vector2(38.3, -4), Vector2(38.3, -8)])
	check(not yard.outside, "and back in")


func _test_east() -> void:
	yard.doors.open(true)
	player.global_position = Vector3(39.5, 0.02, 20)
	await _go([Vector2(39.2, 18.4), Vector2(38.75, 17.4)])
	var battery: Pickup = yard.get_node("Ambulance/Battery")
	await _look(battery.global_position + Vector3.UP * 0.05)
	check(player.interaction_target() == battery, "the battery in the ambulance is in reach")
	await _use()
	check(not is_instance_valid(battery) or battery.is_queued_for_deletion(), "he takes it: " + _message())
	player.global_position = Vector3(46.8, 0.02, 19)
	await _look(Vector3(48.3, 1.5, 19))
	await _use()
	check("drops" in _message(), "the fallen fence: " + _message())
	player.global_position = Vector3(0, 0.02, 44.6)
	await _look(Vector3(0, 1.5, 46))
	await _use()
	check("chain" in _message(), "the south gate: " + _message())
	check(not (exterior.get_node("OpenGate") as Node3D).visible, "it is shut")
	# Nowhere through: he runs against each side for 2 s.
	for run: Array in [[Vector3(0, 0.02, 44), PI, "the gate"], [Vector3(46, 0.02, 19), -PI / 2, "the fallen fence"], [Vector3(46, 0.02, 30), -PI / 2, "the east fence"], [Vector3(-46, 0.02, 30), PI / 2, "the west fence"], [Vector3(-34, 0.02, -15), 0.0, "the north fence"], [Vector3(47, 0.02, -4), 0.0, "the corner by Emergency"], [Vector3(0, 0.02, 2), 0.0, "the front doors"], [Vector3(20, 0.02, 1), 0.0, "the front"]]:
		player.global_position = run[0]
		player.rotation.y = run[1]
		Input.action_press("move_forward")
		await _wait(120)
		Input.action_release("move_forward")
		var at := player.global_position
		check(absf(at.y) < 0.1 and yard.outside and absf(at.x) < 48 and at.z < 46 and at.z > -17, "%s holds: %.1v" % [run[2], at])


func _test_light() -> void:
	jose.visits.stay()
	var sky: Environment = (level.get_node("WorldEnvironment") as WorldEnvironment).environment
	var ambient := sky.ambient_light_energy
	var fog := sky.fog_density
	var color := sky.background_color
	yard.doors.open(true)
	player.global_position = Vector3(38.3, 0.02, 2)
	await _wait(5)
	check(yard.outside and is_equal_approx(sky.fog_density, Exterior.FOG), "in the open the fog is thin")
	check(not (level.get_node("Hallway") as Node3D).visible and not (level.get_node("Lobby") as Node3D).visible and (level.get_node("Emergency") as Node3D).visible, "the rooms behind the walls are not drawn")
	player.global_position = Vector3(38.3, 0.02, 16)
	await _wait(5)
	check(not (level.get_node("Emergency") as Node3D).visible and not (level.get_node("Look/Emergency") as Node3D).visible and (yard.get_node("DoorwayFar") as Node3D).visible, "from far away there is only a picture in the doors")
	check(not jose.visible, "and Dr. Jose is far off")
	var stood := jose.global_position
	jose.global_position = Vector3(38.5, 0.02, -8)
	await _wait(5)
	check(jose.visible and (level.get_node("Emergency") as Node3D).visible and not (yard.get_node("DoorwayFar") as Node3D).visible, "but when they come to the doors he sees them and their lamp")
	jose.global_position = stood
	await _wait(5)
	player.global_position = Vector3(38.3, 0.02, 5)
	await _wait(5)
	check((level.get_node("Emergency") as Node3D).visible and not (yard.get_node("DoorwayFar") as Node3D).visible, "from near he looks in")
	player.global_position = Vector3(38.3, 0.02, -9)
	await _wait(5)
	check(is_equal_approx(sky.ambient_light_energy, ambient) and is_equal_approx(sky.fog_density, fog), "indoors it is as dark as before")
	check((level.get_node("Hallway") as Node3D).visible and (level.get_node("Lobby") as Node3D).visible and (level.get_node("Emergency") as Node3D).visible, "and the rooms are back")
	check(jose.visible, "and Dr. Jose too")
	player.global_position = Vector3(16, 0.02, -9)
	await _wait(5)
	check(not yard.visible and not exterior.visible and sky.background_color == color, "from the hallway nothing is left of it")
	var wrong := []
	for at: Vector3 in [Vector3(0, 0, -0.8), Vector3(9, 0, -3), Vector3(-26, 0, -6), Vector3(29, 4, -3), Vector3(35, -4, -4), Vector3(-15, 0, -20), Vector3(12, 0, -20), Vector3(39, 0, -7)]:
		if Yard.how_far_out(at) > 0.0:
			wrong.append(at)
	check(wrong.is_empty(), "no room counts as outside %s" % [wrong])


## He comes as far as the doors.
func _test_jose() -> void:
	jose.visits.stay()
	yard.doors.open(true)
	(level.get_node("Emergency/Quarantine/Doors") as DoubleDoor).open(true)
	jose.process_mode = Node.PROCESS_MODE_INHERIT
	jose.global_position = Vector3(38.5, 0.02, -11)
	jose.rotation.y = PI
	player.global_position = Vector3(38.3, 0.02, 0.5)
	player.rotation.y = 0.0
	var hunted := false
	var farthest := -99.0
	for i in 900:
		await physics_frame
		hunted = hunted or jose.state == Hunter.State.HUNT
		farthest = maxf(farthest, jose.global_position.z)
	check(hunted, "he sees him through the open door")
	check(farthest < -5.6, "but he does not come out: %.2f" % farthest)
	player.global_position = Vector3(0, 0.02, 30)
	await _until(func() -> bool: return jose.state == Hunter.State.PATROL, 900)
	check(jose.state == Hunter.State.PATROL, "and goes back to his round")


## The engine brings him. The player waits in the dark outside until he turns away, and slips in behind the booth.
func _test_heard() -> void:
	yard.doors.open(true)
	(level.get_node("Emergency/Quarantine/Doors") as DoubleDoor).open(true)
	var caught := [0]
	jose.caught_player.connect(func() -> void: caught[0] += 1)
	var own := jose.patrol.duplicate()
	jose.process_mode = Node.PROCESS_MODE_INHERIT
	player.global_position = Vector3(-38.5, 0.02, -9.6)
	player.flashlight.visible = false
	box.switch_on()
	await _look(yard.generator.get_node("Crank").global_position)
	Input.action_press("interact")
	await _wait(345)
	Input.action_release("interact")
	await _wait(60)
	check(yard.generator.running and jose.is_guarding(), "he cranks it: " + _message())
	var there := await _until(func() -> bool: return jose.global_position.distance_to(Vector3(39, 0, -8.6)) < 1.5, 60 * 45)
	check(there < 60 * 45, "Dr. Jose is at the ambulance doors after %.0f s" % (there / 60.0))
	player.global_position = Vector3(38.2, 0.02, 3)
	await _wait(60 * 20)
	check(jose.global_position.x > 24 and jose.state != Hunter.State.HUNT, "he stays in Emergency, and sees nobody in the dark outside")
	await _until(func() -> bool: return jose.global_position.z > -9.5 and jose.global_position.x > 37, 60 * 40)
	await _until(func() -> bool: return jose.global_position.z < -15 and jose.global_position.x > 33, 60 * 30)
	Input.action_press("crouch")
	await _wait(3)
	Input.action_release("crouch")
	await _go([Vector2(38.3, -3), Vector2(38.3, -6.62), Vector2(36.6, -6.6), Vector2(31.2, -6.6), Vector2(25.5, -8.6), Vector2(22.5, -9)])
	check(caught[0] == 0 and jose.state != Hunter.State.HUNT, "crouched and with the lamp off he slips past behind the booth, %.0f m from him" % jose.global_position.distance_to(player.global_position))
	player.global_position = Vector3(14.3, -3.98, -6.4)
	await _until(func() -> bool: return not jose.is_guarding(), 60 * 40)
	check(jose.patrol == own, "then he goes back to his own round")


## Caught on the way back: he wakes beside the generator, and Dr. Jose guards the doors again.
func _test_lantern() -> void:
	yard.doors.open(true)
	player.items.append(FuseBox.FUSE)
	box.interact(player)
	player.global_position = Vector3(-38.5, 0.02, -9.3)
	await _wait(30)
	check(not SaveGame.exists(), "dark, the lantern saves nothing")
	yard.generator.run()
	await _wait(30)
	check(SaveGame.exists(), "burning, it saves")
	player.global_position = Vector3(38.3, 0.02, -8)
	await _wait(5)
	jose.caught_player.emit()
	await _wait(60 * 4)
	level = current_scene
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	yard = level.get_node("Yard")
	check(player.global_position.distance_to(Vector3(-38.5, 0, -9.3)) < 0.5, "he wakes beside it: " + _message())
	check(yard.generator.running and yard.outside and yard.doors.is_open and not player.frozen, "the engine still runs")
	check(jose.is_guarding(), "and Dr. Jose comes to Emergency again")


## The broken vials in front of the trauma bays.
func _test_glass() -> void:
	player.global_position = Vector3(31.75, 0.02, -15.6)
	await _wait(10)
	check(is_equal_approx(player.loud_floor, NoisyFloor.CARRIES), "the glass crunches")
	player.global_position = Vector3(36.5, 0.02, -14.0)
	await _wait(10)
	check(is_zero_approx(player.loud_floor), "it is quiet beside it")


func _test_saved() -> void:
	yard.doors.open(true)
	player.items.append(FuseBox.FUSE)
	box.interact(player)
	yard.generator.run()
	player.global_position = Vector3(14.3, -3.98, -6.4)
	await _wait(60)
	check(SaveGame.exists(), "saved in the laundry")
	await _load_again()
	check(yard.doors.is_open and yard.generator.running, "door and generator are kept")
	check(not jose.is_guarding(), "loading it does not call Dr. Jose")
	check(yard.doors.position.x < 37.0, "the leaf stands in the wall")
	await _start_over()
	check(not yard.doors.is_open and not yard.generator.running, "a new game starts without")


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
