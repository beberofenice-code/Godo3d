extends SceneTree
## Walks through the east wing of the second floor with real input: the ward, sheet 08b, and room 204, sheet 08:
##   godot --headless --path . --fixed-fps 60 -s tests/ward.gd -- key
##   (parts: way, key, hide, hatch, room, walls, seen, saved)

var level: Node
var player: Player
var ward: Ward
var landing: Landing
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
	ward = level.get_node("Ward")
	landing = level.get_node("Landing")
	# The way to the power is in tests/fuse.gd and tests/yard.gd.
	var generator: YardGenerator = level.get_node("Yard/Generator")
	if level.is_node_ready():
		generator.run()
	else:
		level.ready.connect(generator.run)


func _run() -> void:
	await _wait(10)
	_put_jose_away()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "key", "hide", "hatch", "room", "walls", "seen", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## From the landing to the doors, and by the passage south of the ward to room 204.
func _test_way() -> void:
	player.global_position = Vector3(8.6, 4.02, -9)
	await _go([Vector2(12.4, -9)])
	check(Hud.room_at(player.global_position) == "04 EAST WING", "nothing holds him on the landing")
	await _push(Vector2(16, -9), 60)
	check(player.global_position.x < 13.7, "the ward doors are shut")
	await _look(Vector3(14, 5.2, -9))
	await _use()
	await _wait(80)
	check(ward.doors.is_open, "but not locked")
	await _go([Vector2(17, -9)])
	check(Hud.room_at(player.global_position) == "08b EAST WARD", "he is in the ward")
	await _go([Vector2(12.4, -9), Vector2(12.4, -4.6), Vector2(24.6, -4.8)])
	check(Hud.room_at(player.global_position) == "04 EAST WING", "the passage goes round the ward")
	await _open_204()
	await _go([Vector2(27.0, -4.8)])
	check(Hud.room_at(player.global_position) == "08 ROOM 204", "and ends in room 204")


## Through the ward to the nurses' station, and back out with the key.
func _test_key() -> void:
	ward.doors.open(true)
	player.global_position = Vector3(12.4, 4.02, -9)
	check(not landing.dark, "Pedro still has his light")
	await _go([Vector2(18, -9.9), Vector2(27.4, -10), Vector2(30, -11.4), Vector2(30, -13.2), Vector2(30.7, -14.6)])
	await _look(Vector3(31.8, 5.5, -14.2))
	check(player.interaction_target() == ward.get_node("CallPanel"), "the call panel")
	await _use()
	check("number 7" in _message(), "shows bed 7")
	# tests/vitals.gd opens the case the hard way.
	ward.key_case.open(true)
	await _look(Vector3(31.76, 5.45, -15.3))
	await _use()
	check(player.items.has("key_3f") and landing.dark, "he has the key, and the landing goes dark")
	await _go([Vector2(30, -13.2), Vector2(30, -11.4), Vector2(27.4, -10), Vector2(18, -9.9), Vector2(12.4, -9), Vector2(9.2, -9)])
	check(not landing.get_node("Pedro").is_visible_in_tree(), "Pedro is gone")
	var lit := 0
	var changes := 0
	var before := false
	var lamp: Node3D = ward.get_node("CallLamp")
	for i in 384:
		await process_frame
		lit += int(lamp.visible)
		changes += int(lamp.visible != before)
		before = lamp.visible
	check(changes in [7, 8, 9] and lit > 60 and lit < 110, "bed 7 calls: %d changes in 6.4 s, lit %d of 384" % [changes, lit])


## Under beds 3 and 9.
func _test_hide() -> void:
	for bed: Array in [["Under3", Vector3(20, 4.02, -12.75), Vector3(20, 4.5, -13.7)], ["Under9", Vector3(24, 4.02, -10.2), Vector3(24, 4.5, -9.3)]]:
		var place: HidingPlace = ward.get_node("Beds/%s/Hiding" % bed[0])
		player.global_position = bed[1]
		await _look(bed[2])
		check(player.interaction_target() == place, "%s can be used" % bed[0])
		await _use()
		await _wait(60)
		check(player.hidden_in == place and player.is_away() and not player.flashlight.visible, "he lies under it")
		var eye := player.head.global_position.y - 4.0
		check(eye > 0.2 and eye < 0.42, "his eyes are below the frame, at %.2f m" % eye)
		await _use()
		await _wait(60)
		check(player.hidden_in == null and not player.frozen, "and crawls out")
		var at := player.global_position
		await _go([Vector2(at.x + 1.1, at.z)])
	player._set_crouched(false, true)


## Jammed until he falls from the third floor. Then it is a way down.
func _test_hatch() -> void:
	player.global_position = Vector3(17, 4.02, -8.4)
	await _look(Vector3(17, 5.3, -7.2))
	check(player.interaction_target() == ward.hatch, "the hatch")
	await _use()
	check("Jammed" in _message() and not player.frozen, "is jammed with sheets")
	await _wait(150)
	var laundry: LaundryRoom = level.get_node("LaundryRoom")
	laundry._take_sheets_away()
	await _wait(5)
	await _look(Vector3(17, 5.3, -7.2))
	await _use()
	check(laundry.fall == LaundryRoom.Fall.CLIMBING, "once the sheets are gone he climbs in")
	var ticks := 0
	while laundry.fall != LaundryRoom.Fall.NONE and ticks < 900:
		await physics_frame
		ticks += 1
	check(player.global_position.y < -3.5 and not player.frozen, "and lands in the laundry")
	check(not laundry.snapped, "the hatch in the hallway stays as it was")


func _test_room() -> void:
	player.global_position = Vector3(24.6, 4.02, -4.8)
	await _push(Vector2(28, -5), 60)
	check(player.global_position.x < 25.7, "the door of 204 is shut")
	await _open_204()
	await _go([Vector2(27.0, -4.6), Vector2(27.45, -4.2), Vector2(27.45, -3.35)])
	check(player.global_position.x < 28 and player.global_position.z > -3.6, "into the bathroom")
	await _go([Vector2(27.45, -4.4), Vector2(29.2, -4.3)])
	check(player.global_position.x > 29, "past the foot of bed A")
	check(is_equal_approx(player.loud_floor, NoisyFloor.CARRIES), "the loose tiles creak")
	await _go([Vector2(29.2, -5.9)])
	check(player.global_position.z < -5.7, "between the beds")
	await _go([Vector2(29.2, -4.2), Vector2(31.4, -4.0)])
	await _look(Vector3(31.4, 5.75, -6.67))
	await _go([Vector2(28.9, -4.2), Vector2(27, -4.7)])
	check(is_zero_approx(player.loud_floor), "it is quiet off the tiles")
	await _look(Vector3(27.2, 5.75, -6.67))
	await _use()
	check("flat line" in _message(), "the monitor over bed A shows a flat line")
	await _go([Vector2(26.8, -5.0)])
	await _open_204()
	check(player.global_position.x > 27.5 and player.global_position.z > -4.6, "the door swings in, and he steps back past the bed")
	await _go([Vector2(27.0, -4.7), Vector2(24.6, -4.9)])
	check(Hud.room_at(player.global_position) == "04 EAST WING", "and out again")


## Pushes against every wall from the inside.
func _test_walls() -> void:
	ward.doors.open(true)
	var kept := true
	for at: Array in [
		[Vector3(15, 4.02, -11.5), Vector2(10, -11.5)], [Vector3(18, 4.02, -13), Vector2(17.8, -20)], [Vector3(23.2, 4.02, -13), Vector2(23.2, -20)],
		[Vector3(27.2, 4.02, -13), Vector2(27.2, -20)], [Vector3(30, 4.02, -14.9), Vector2(30, -20)], [Vector3(31, 4.02, -13.4), Vector2(36, -13.4)],
		[Vector3(31, 4.02, -10), Vector2(36, -10)], [Vector3(28, 4.02, -8.5), Vector2(28, -2)], [Vector3(18.6, 4.02, -8.5), Vector2(18.6, -2)],
		[Vector3(27, 4.02, -13.6), Vector2(31, -13.6)], [Vector3(28.9, 4.02, -11.4), Vector2(28.9, -15)], [Vector3(17, 4.02, -8.5), Vector2(17, -2)],
	]:
		if not await _is_kept(at[0], at[1], AABB(Vector3(14.1, 3.9, -15.9), Vector3(17.8, 1, 8.8))):
			kept = false
	check(kept, "the ward has no holes")
	var in_station := AABB(Vector3(28, 3.9, -16), Vector3(4, 1, 3.6))
	check(not in_station.has_point(await _pushed(Vector3(27, 4.02, -13.6), Vector2(31, -13.6))), "the station is only open at its door")
	kept = true
	for at: Array in [
		[Vector3(12, 4.02, -9.6), Vector2(12, -14)], [Vector3(12, 4.02, -4), Vector2(12, 2)], [Vector3(12, 4.02, -5), Vector2(6, -5)],
		[Vector3(13, 4.02, -6.6), Vector2(18, -6.6)], [Vector3(20, 4.02, -5), Vector2(20, -9)], [Vector3(21, 4.02, -4), Vector2(21, 2)],
		[Vector3(25, 4.02, -3.4), Vector2(30, -3.4)],
	]:
		if not await _is_kept(at[0], at[1], AABB(Vector3(10.2, 3.9, -10.7), Vector3(15.7, 1, 8))):
			kept = false
	check(kept, "nor has the passage")
	kept = true
	for at: Array in [
		[Vector3(27, 4.02, -5.6), Vector2(27, -10)], [Vector3(29.3, 4.02, -5.8), Vector2(29.6, -10)], [Vector3(31, 4.02, -3.9), Vector2(36, -4)],
		[Vector3(29, 4.02, -3), Vector2(29, 2)], [Vector3(29, 4.02, -3), Vector2(24, -3)], [Vector3(31, 4.02, -2.8), Vector2(36, -2.8)],
		[Vector3(27.45, 4.02, -3.2), Vector2(27.4, 2)],
	]:
		if not await _is_kept(at[0], at[1], AABB(Vector3(26, 3.9, -7), Vector3(6, 1, 5))):
			kept = false
	check(kept, "nor has room 204")
	check((await _pushed(Vector3(29, 4.02, -3), Vector2(24, -3))).x > 28, "the bathroom is only open at its door")


## The camera skips what cannot be seen from in here, and nothing that can.
func _test_seen() -> void:
	var eyes: Camera3D = player.get_node("Head/Camera")
	for at: Vector3 in [Vector3(20, 4.02, -10), Vector3(20, 4.02, -4.5), Vector3(29, 4.02, -4)]:
		player.global_position = at
		await _wait(4)
		check(eyes.cull_mask & (4096 | 262144) == 0, "no surgery and no waiting room from %s" % at)
	# Most pieces are drawn in the merged meshes of their room.
	var look: StaticLook = level.get_node("Look")
	var parts: Array[Node] = []
	for room: Node in [ward, level.get_node("Room204"), landing, look.get_node("Ward"), look.get_node("Room204"), look.get_node("Landing")]:
		var drawn := room.find_children("*", "VisualInstance3D", true, false).filter(func(part: Node) -> bool: return str(level.get_path_to(part)) not in look.replaced)
		check(not drawn.is_empty(), "%s has parts to draw" % level.get_path_to(room))
		parts.append_array(drawn)
	for part: VisualInstance3D in parts:
		if part.layers & eyes.cull_mask == 0:
			print("      ", level.get_path_to(part), " ", part.layers)
	check(parts.all(func(part: VisualInstance3D) -> bool: return part.layers & eyes.cull_mask != 0), "all %d parts of ward, room and landing are drawn" % parts.size())
	for at: Vector3 in [Vector3(9, 4.02, -9), Vector3(17, 5.2, -6.5), Vector3(20, 0.02, -9), Vector3(20, 8.02, -9)]:
		player.global_position = at
		await _wait(2)
		check(eyes.cull_mask == 0xFFFFF, "everything from %s" % at)


func _test_saved() -> void:
	ward.doors.open(true)
	(ward.get_node("ThirdFloorKey") as Pickup).interact(player)
	await _wait(5)
	# Pedro's lantern is out now, so the save is made at another.
	player.global_position = Vector3(13.7, -3.98, -3.9)
	await _wait(5)
	check(SaveGame.exists(), "saved")
	await _again()
	check(ward.doors.is_open and not ward.has_node("ThirdFloorKey") and landing.dark, "doors, key and the dark landing are kept")
	# A save from before the ward was built: the door gave him the key.
	var data := SaveGame.read()
	data.taken.erase("Ward/ThirdFloorKey")
	data.open.erase("Ward/Doors")
	SaveGame.write(data)
	await _again()
	check(player.items.has("key_3f") and not ward.doors.is_open and ward.has_node("ThirdFloorKey"), "an old save still opens")
	ward.doors.open()
	await _wait(5)
	check(not ward.has_node("ThirdFloorKey"), "and there is no second key")
	level.free()
	SaveGame.erase()
	_load()
	await _wait(10)
	check(ward.has_node("ThirdFloorKey") and not ward.doors.is_open and not landing.dark, "a new game starts with the key on its hook")


func _again() -> void:
	level.free()
	SaveGame.resuming = true
	_load()
	_put_jose_away()
	await _wait(10)


func _open_204() -> void:
	await _look(Vector3(26, 5.2, -5))
	check(player.interaction_target() == level.get_node("Room204/Door"), "the door of 204")
	await _use()
	await _wait(100)


func _is_kept(from: Vector3, toward: Vector2, inside: AABB) -> bool:
	var at := await _pushed(from, toward)
	if not inside.has_point(at):
		print("      out at %s from %s" % [at, from])
	return inside.has_point(at)


func _pushed(from: Vector3, toward: Vector2) -> Vector3:
	player.global_position = from
	player.velocity = Vector3.ZERO
	await _push(toward, 130)
	return player.global_position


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
