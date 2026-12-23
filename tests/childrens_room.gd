extends SceneTree
## Uses everything in the children's room with real input:
##   godot --headless --path . --fixed-fps 60 -s tests/childrens_room.gd -- door
##   (parts: door, tray, shoes, toys, saved)

const CORRIDOR := Vector3(-23.6, 4.02, -9.6)
const INSIDE := Vector3(-27.4, 4.02, -8.4)
const PANE := Vector3(-25.1, 4.7, -9.9)

var level: Node
var player: Player
var room: ChildrensRoom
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
	room = level.get_node("ChildrensRoom")


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["door", "tray", "shoes", "toys", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_door() -> void:
	_put_jose_away()
	player.global_position = CORRIDOR
	await _wait(5)
	await _push(Vector2(-40, -9.9), 60)
	check(player.global_position.x > -25.0, "the door is shut")
	await _look(Vector3(-25.1, 5.3, -9.9))
	check(player.interaction_target() == room.door, "he can use it")
	await _use()
	await _wait(100)
	check(room.door.is_open and _angle() > 1.5, "it opens")
	await _go([Vector2(-24.4, -9.9), Vector2(-26.0, -9.75), Vector2(-27.0, -8.6)])
	check(Hud.room_at(player.global_position) == "09 CHILDREN'S ROOM", "readout says 09 CHILDREN'S ROOM")
	check(room.is_inside(), "he is inside")
	await _wait(200)
	check(not room.door.is_open and _angle() < 0.01, "it shuts behind him")
	for to: Vector2 in [Vector2(-40, -8), Vector2(-28, 5), Vector2(-20, -7.6), Vector2(-27.5, -30), Vector2(-29.6, -30), Vector2(-25.6, -30), Vector2(-40, -11.5)]:
		player.global_position = INSIDE
		await _push(to, 110)
		var at := player.global_position
		check(at.x > -32.0 and at.x < -25.1 and at.z > -12.0 and at.z < -7.0 and at.y > 3.95, "walls hold toward %s" % to)

	# From right in front of it, on both sides and at both edges.
	for at: Vector3 in [Vector3(-25.65, 4.02, -9.9), Vector3(-25.65, 4.02, -10.3), Vector3(-25.65, 4.02, -9.5), Vector3(-24.5, 4.02, -9.9)]:
		player.global_position = INSIDE
		while room.door.is_open:
			await physics_frame
		player.global_position = at
		await _wait(5)
		await _look(Vector3(-25.1, 5.3, at.z))
		await _use()
		await _wait(125)
		check(_angle() > 1.5 and not player.frozen and absf(player.global_position.y - 4.0) < 0.1, "opens with him at %s" % at)
		if at.x < -25.1:
			await _go([Vector2(-26.0, -9.85), Vector2(-24.2, -9.9)])
		else:
			await _go([Vector2(-26.0, -9.85), Vector2(-27.0, -8.6)])
		check((player.global_position.x > -25.0) == (at.x < -25.1), "and he walks through")


func _test_tray() -> void:
	_put_jose_away()
	player.global_position = Vector3(-27.5, 4.02, -9.6)
	await _wait(5)
	await _push(Vector2(-27.5, -30), 90)
	check(player.global_position.z > -10.4, "the tray fills the gap")
	check(_spots_in_reach() == 0, "the battery behind it is out of reach from everywhere")
	await _look(Vector3(-27.5, 4.4, -10.7))
	check(player.interaction_target() == room.tray, "he can use it from close by")
	await _use()
	await _wait(150)
	check(room.tray.is_aside and not player.frozen, "it rolls aside")
	check(player.global_position.z > -9.4, "he stepped out of its way")
	check(player.interaction_target() != room.tray or room.tray.get_prompt(player) == "", "it is done")
	await _go([Vector2(-27.5, -9.2), Vector2(-27.5, -11.1)])
	check(player.global_position.z < -10.9, "he gets between the crib and the bed")
	await _go([Vector2(-27.5, -10.9)])
	await _look(_battery().global_position + Vector3(0, 0.08, 0))
	check(player.interaction_target() == _battery(), "there is a battery on the floor")
	await _use()
	check(player.items.count("battery") == 1 and not level.has_node("Batteries/Children"), "he takes it")
	await _go([Vector2(-27.5, -9.2)])
	await _go([Vector2(-29.6, -9.0), Vector2(-29.6, -11.0)])
	check(true, "and still gets between the cribs")


func _test_shoes() -> void:
	_put_jose_away()
	var shoes: Node3D = room.get_node("Shoes")
	player.global_position = Vector3(-27.5, 4.02, -9.2)
	await _look(PANE)
	await _wait(300)
	check(room.visitor == ChildrensRoom.Visitor.NONE and not shoes.visible, "nobody before the tray")
	await _look(Vector3(-27.5, 4.4, -10.7))
	await _use()
	await _wait(110)
	check(room.visitor == ChildrensRoom.Visitor.COMING, "someone heard it")
	await _look(PANE)
	await _wait(240)
	check(not shoes.visible, "nobody appears while he looks at the glass")
	await _look(Vector3(-32, 5, -9))
	await _wait(10)
	check(shoes.visible and (shoes.get_node("Steps") as AudioStreamPlayer3D).playing, "steps outside when he looks away")
	await _look(PANE)
	await _wait(60)
	await _look(Vector3(-32, 5, -9))
	await _wait(10)
	check(shoes.visible, "standing, he has not seen them: they stay")
	player.global_position = Vector3(-26.6, 4.02, -9.7)
	Input.action_press("crouch")
	await _wait(2)
	Input.action_release("crouch")
	await _wait(40)
	check(player.crouched, "he crouches")
	await _look(PANE)
	await _wait(60)
	check(shoes.visible, "they stand there as long as he looks")
	await _look(Vector3(-32, 5, -9))
	await _wait(10)
	check(not shoes.visible and room.visitor == ChildrensRoom.Visitor.GONE, "gone when he looks again")


func _test_toys() -> void:
	_put_jose_away()
	var crib: Crib = room.get_node("CribMobile")
	player.global_position = Vector3(-28.5, 4.02, -9.6)
	await _wait(60)
	var before := crib._turning.rotation.y
	await _wait(60)
	check(absf(rad_to_deg(angle_difference(before, crib._turning.rotation.y)) - 4.0) < 0.3, "the mobile turns 4 degrees a second")
	await _look(Vector3(-28.5, 5.0, -10.5))
	check(player.interaction_target() == crib, "he can nudge the crib")
	await _use()
	await _wait(20)
	check(crib.swing > 0.8 and crib._mobile.rotation.length() > 0.01, "the mobile swings")
	await _wait(60 * 15)
	check(crib.swing < 0.01, "and comes to rest")

	var tape: CassettePlayer = room.get_node("Tray/Cassette")
	player.global_position = Vector3(-27.5, 4.02, -9.6)
	await _look(tape.global_position + Vector3(0, 0.12, 0))
	check(player.interaction_target() == tape, "he can use the cassette player")
	tape.solved = true
	await _use()
	check(tape._tape.playing and tape.get_prompt(player) == "Stop the tape", "it plays")
	await _use()
	check(not tape._tape.playing, "and stops")

	var chair: Node3D = room.get_node("Chair")
	var rest := room._chair_rest
	player.global_position = INSIDE
	await _look(chair.global_position + Vector3.UP * 0.6)
	await _wait(400)
	check(chair.transform == rest, "the chair is still while he looks")
	await _look(Vector3(-25, 5, -8.4))
	var most := 0.0
	for i in 600:
		await physics_frame
		most = maxf(most, chair.basis.get_rotation_quaternion().angle_to(rest.basis.get_rotation_quaternion()))
	check(most > deg_to_rad(5.0), "it rocks behind his back")
	await _look(chair.global_position + Vector3.UP * 0.6)
	await _wait(30)
	check(chair.transform == rest, "and is still again when he turns around")


func _test_saved() -> void:
	_put_jose_away()
	room.tray.put_aside()
	_battery().interact(player)
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(5)
	check(SaveGame.exists(), "saved at the psychiatry lantern")
	level.free()
	SaveGame.resuming = true
	_load()
	await _wait(10)
	check(room.tray.is_aside and room.tray.position.distance_to((room.get_node("TrayAside") as Node3D).position) < 0.01, "the tray is still aside")
	check(player.items.has("battery") and not level.has_node("Batteries/Children"), "and the battery is still his")
	check(room.visitor == ChildrensRoom.Visitor.GONE, "and the visitor does not come twice")
	level.free()
	SaveGame.erase()
	_load()
	await _wait(10)
	check(not room.tray.is_aside, "a new game starts with it in the gap")
	check(level.has_node("Batteries/Children"), "and the battery behind it")


func _battery() -> Pickup:
	return level.get_node("Batteries/Children")


## From how many places in the room he could take the battery, standing or crouched.
func _spots_in_reach() -> int:
	var space := player.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 0.8
	var aim := _battery().global_position
	var stands := 0
	var found := 0
	for x in range(-318, -252, 2):
		for z in range(-118, -71, 2):
			# The closed pocket behind the tray, where he cannot get to.
			if x > -281 and x < -269 and z < -109:
				continue
			var body := PhysicsShapeQueryParameters3D.new()
			body.shape = shape
			body.transform.origin = Vector3(x / 10.0, 4.45, z / 10.0)
			body.exclude = [player.get_rid()]
			if space.intersect_shape(body, 1):
				continue
			stands += 1
			for eye: float in [5.0, 5.6, 5.7]:
				for at: Vector3 in [Vector3(0, 0.03, 0), Vector3(0, 0.18, 0), Vector3(0.09, 0.1, 0), Vector3(-0.09, 0.1, 0), Vector3(0, 0.1, 0.09)]:
					var from := Vector3(x / 10.0, eye, z / 10.0)
					var to := from + (aim + at - from).normalized() * player.ray.target_position.length()
					var ray := PhysicsRayQueryParameters3D.create(from, to, player.ray.collision_mask, [player.get_rid()])
					var hit := space.intersect_ray(ray)
					if hit and hit.collider == _battery():
						found += 1
	check(stands > 200, "looked from %d places" % stands)
	return found


func _angle() -> float:
	return room.door.basis.get_rotation_quaternion().angle_to(room.door._closed.basis.get_rotation_quaternion())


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
