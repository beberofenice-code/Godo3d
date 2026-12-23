extends SceneTree
## Falls down the laundry chute with real input, and finds the way back up:
##   godot --headless --path . --fixed-fps 60 -s tests/laundry.gd -- fall
##   (parts: fall, out, hallway, cart, walls, saved)

const STANDS := Vector3(14.3, -3.98, -6.4)

var level: Node
var player: Player
var room: LaundryRoom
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
	room = level.get_node("LaundryRoom")


func _run() -> void:
	await _wait(10)
	_put_jose_away()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["fall", "out", "hallway", "cart", "walls", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_fall() -> void:
	player.global_position = Vector3(16.8, 8.02, -8.4)
	room.suite.wake()
	await _wait(60)
	await _look(Vector3(17, 8.95, -7.1))
	await _use()
	check(player.frozen and room.fall == LaundryRoom.Fall.CLIMBING, "he climbs in")
	var ticks := 0
	var last := player.global_position.y
	var rose := false
	var slowest := 99.0
	while room.fall != LaundryRoom.Fall.NONE and ticks < 900:
		await physics_frame
		ticks += 1
		if room.fall == LaundryRoom.Fall.FALLING and last < 5.5:
			slowest = minf(slowest, room._speed)
			rose = rose or player.global_position.y > last
		last = player.global_position.y
	check(ticks < 60 * 8, "it takes %.1f s" % (ticks / 60.0))
	check(slowest < 1.0 and not rose, "the jammed sheets slow him down")
	check(room.clear and not (room._bundles[0] as Node3D).visible, "and come down with him")
	await _wait(10)
	check(not player.frozen and not player.crouched and absf(player.global_position.y + 4.0) < 0.1, "he stands in the laundry")
	check(is_zero_approx(player.head.rotation.z), "upright")
	check(Hud.room_at(player.global_position) == "15 LAUNDRY", "readout says 15 LAUNDRY")
	check(SaveGame.read().get("floor") == "basement", "the lantern saves")
	await _wait(150)
	check(room._shaft.playing, "steps cross the hallway above")
	await _wait(60 * 20)
	check(room._steps_left <= 0.0, "for 20 s, then they are gone")


func _test_out() -> void:
	# The key only hangs there after the fall from the third floor.
	room._take_sheets_away()
	player.global_position = STANDS
	await _wait(5)
	await _go([Vector2(14.2, -4.2), Vector2(16.4, -3.1)])
	await _look(Vector3(18.1, -2.8, -3.0))
	check(player.interaction_target() == room.get_node("ServiceDoor"), "the service door is in reach")
	await _use()
	await _wait(100)
	await _go([Vector2(18.4, -3.1), Vector2(20.4, -3.2), Vector2(23.2, -3.3)])
	check(Hud.room_at(player.global_position) == "04 BASEMENT", "readout says 04 BASEMENT")
	var gate: Gate = room.get_node("Stair/Gate")
	await _look(Vector3(23.2, -2.9, -4.3))
	await _use()
	check(not gate.is_open and "Locked" in _message(), "the stair gate is locked")
	await _go([Vector2(28.6, -2.9)])
	await _look(Vector3(30, -2.9, -3.0))
	await _use()
	check("14" in _message(), "the morgue is not built")
	await _go([Vector2(28.8, -2.6)])
	await _look(Vector3(29.0, -2.65, -1.86))
	check(player.interaction_target() is Pickup, "the key hangs beside its doors")
	await _use()
	check(player.items.has("key_stair") and Items.INFO.has("key_stair"), "he takes it")
	await _go([Vector2(23.2, -3.1)])
	await _look(Vector3(23.2, -2.9, -4.3))
	await _use()
	await _wait(110)
	check(gate.is_open and player.items.has("key_stair"), "it opens the gate, and he keeps it")
	await _go([Vector2(23.1, -5.0), Vector2(19.0, -5.0)])
	check(absf(player.global_position.y + 2.0) < 0.1, "half landing at -2 m")
	await _go([Vector2(19.0, -6.3), Vector2(23.2, -6.3)])
	check(absf(player.global_position.y) < 0.1, "the top at 0 m")
	check(Hud.room_at(player.global_position) == "04 BASEMENT STAIR", "readout says 04 BASEMENT STAIR")
	var door: OneWayDoor = room.get_node("HallwayDoor")
	await _look(Vector3(23.2, 1.1, -7.2))
	check(player.interaction_target() == door, "the door to the hallway")
	await _use()
	await _wait(100)
	await _go([Vector2(23.2, -7.6), Vector2(23.0, -9.4)])
	check(Hud.room_at(player.global_position) == "04 HALLWAY", "he is back on the first floor")
	await _wait(240)
	check(not door.is_open, "it shuts behind him")
	await _go([Vector2(23.2, -8.2)])
	await _look(Vector3(23.2, 1.1, -7.2))
	await _use()
	check(not door.is_open and "Bolted" in _message(), "and it is bolted from this side")


func _test_hallway() -> void:
	player.global_position = Vector3(17, 0.02, -8.6)
	await _look(Vector3(17, 1.3, -7.4))
	check(player.interaction_target() == room.hatch, "the hatch in the hallway")
	await _use()
	check("Stuck fast" in _message() and not player.frozen, "is stuck")
	room.shake_loose()
	await _wait(150)
	await _use()
	await _wait(60 * 7)
	check(player.global_position.y < -3.5 and not player.frozen, "takes him down once it is loose")
	check(room.snapped and not room.clear and "snaps shut" in _message(), "and snaps shut behind him")
	check((room._bundles[0] as Node3D).visible and not room.suite.hatch.may_enter, "the sheets above still jam the chute")
	player.global_position = Vector3(17, 0.02, -8.6)
	await _look(Vector3(17, 1.3, -7.4))
	await _use()
	check("Shut tight" in _message() and not player.frozen, "it does not open a second time")
	room._take_sheets_away()
	await _wait(150)
	await _use()
	await _wait(60 * 7)
	check(player.global_position.y < -3.5 and not player.frozen, "after the fall from the third floor he can drop from here again")
	check(room._steps_left <= 0.0, "without the steps above")
	var jose: Jose = level.get_node("Jose")
	jose.position.y = 0.0
	check(jose._other_floor(player.global_position) and jose.threat() == 0.0, "Dr. Jose does not hear or scare him down here")
	check(not jose._other_floor(Vector3(10, 0, -9)), "but does in the hallway")


func _test_cart() -> void:
	var cart := room.cart
	for at: Vector3 in [Vector3(13.3, -3.98, -2.5), Vector3(14.3, -3.98, -3.4), Vector3(12.4, -3.98, -4.9)]:
		player.global_position = at
		await _look(cart.global_position + Vector3.UP * 0.6)
		check(player.interaction_target() == cart, "the loose cart, from %s" % at)
		await _use()
		await _wait(150)
		check(cart.blocks and not player.frozen and cart.position.x > 17.0, "rolls to the door")
		check(absf(player.global_position.y + 4.0) < 0.1, "he is not run over")
		await _go([Vector2(14.0, -4.1), Vector2(15.8, -3.0)])
		await _push(Vector2(20, -3.0), 60)
		check(player.global_position.x < 17.2, "it blocks the way out")
		await _look(cart.global_position + Vector3.UP * 0.6)
		await _use()
		await _wait(150)
		check(not cart.blocks and cart.position.x < 13.1 and not player.frozen, "and rolls back")
	player.global_position = Vector3(9.4, -3.98, -7.2)
	await _push(Vector2(9.4, -4.5), 60)
	check(room._splash.playing, "puddles splash")


func _test_walls() -> void:
	for spot: Array in [[Vector3(11, -3.98, -6), [Vector2(0, -6), Vector2(11, -20), Vector2(9, 5), Vector2(0, -8), Vector2(30, -5.9)]], [STANDS, [Vector2(30, -6.4), Vector2(17, -20), Vector2(14, 5)]]]:
		for to: Vector2 in spot[1]:
			player.global_position = spot[0]
			await _push(to, 170)
			var at := player.global_position
			check(at.x > 8.0 and at.x < 18.0 and at.z > -10.0 and at.z < -2.0 and absf(at.y + 4.0) < 0.1, "holds from %s toward %s" % [spot[0], to])
	for to: Vector2 in [Vector2(40, -3), Vector2(26, 5), Vector2(26, -20), Vector2(23.2, -20)]:
		player.global_position = Vector3(23.2 if to.x < 24 else 26.0, -3.98, -3)
		await _push(to, 130)
		var at := player.global_position
		check(at.x < 30.0 and at.z > -4.4 and at.z < -1.8 and absf(at.y + 4.0) < 0.1, "the corridor holds toward %s" % to)
	await _look(Vector3(8, 0, 0))
	player.global_position = Vector3(9.0, -3.98, -8)
	await _look(Vector3(8, -2.8, -8))
	await _use()
	check(room.west_door.is_open, "the west door opens")
	await _wait(460)
	check(not room.west_door.is_open, "and shuts by itself")
	room.grow_over_west_door()
	await _use()
	check("Grown shut" in _message() and not room.west_door.is_open, "until the growth has it")
	# The top of the stair: no way to fall off it, and none into the hallway wall.
	player.global_position = Vector3(23.2, 0.02, -6.3)
	for to: Vector2 in [Vector2(23.2, 0), Vector2(30, -6.3), Vector2(23.2, -20)]:
		await _push(to, 60)
	check(absf(player.global_position.y) < 0.1 and player.global_position.x < 23.9, "the top landing holds")


func _test_saved() -> void:
	room._take_sheets_away()
	room.cart.put_by_the_door()
	(room.get_node("Stair/Gate") as Gate).open(true)
	(room.get_node("StairKey") as Pickup).interact(player)
	player.global_position = STANDS
	await _wait(5)
	check(SaveGame.exists(), "saved at the laundry lantern")
	level.free()
	SaveGame.resuming = true
	_load()
	_put_jose_away()
	await _wait(10)
	check(player.global_position.distance_to(STANDS) < 0.1, "he wakes in the laundry")
	check(room.clear and room.hatch.may_enter and room.suite.hatch.may_enter and room.ward.hatch.may_enter, "the chute is still clear")
	check(room.cart.blocks and room.cart.position.x > 17.0, "the cart is still by the door")
	check((room.get_node("Stair/Gate") as Gate).is_open and player.items.has("key_stair") and not room.has_node("StairKey"), "so are key and gate")
	level.free()
	SaveGame.erase()
	_load()
	await _wait(10)
	check(not room.clear and not room.hatch.may_enter and not room.suite.hatch.may_enter and not room.ward.hatch.may_enter and not room.cart.blocks, "a new game starts with all hatches jammed")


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
