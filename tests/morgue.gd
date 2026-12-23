extends SceneTree
## The morgue, sheet 14, with real input: the frozen doors, the key in drawer 14, who comes for it, and drawer 04.
##   godot --headless --path . --fixed-fps 60 -s tests/morgue.gd -- way
##   (parts: way, caught, flee, cold, walls, saved)

const AT_DRAWERS := Vector3(37.75, -3.98, -9.3)
const LANTERN := Vector3(14.3, -3.98, -6.4)

var level: Node
var player: Player
var room: Morgue
var visitor: MorgueVisitor
var failures := 0
var caught := 0


func _initialize() -> void:
	SaveGame.path = "user://morgue_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	room = level.get_node("Morgue")
	visitor = room.get_node("Visitor")
	visitor.caught_player.connect(func() -> void: caught += 1)


func _run() -> void:
	await _wait(10)
	_put_jose_away()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "caught", "flee", "cold", "walls", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_way() -> void:
	player.global_position = Vector3(26, -3.98, -3)
	await _go([Vector2(28.7, -3)])
	await _look(Vector3(30.1, -2.9, -3.3))
	check(player.interaction_target() == room.doors, "the cold doors")
	await _use()
	check(not room.doors.is_open and "Frozen solid" in _message(), "are frozen shut before the fall")
	room.laundry._take_sheets_away()
	await _wait(3)
	await _use()
	await _wait(130)
	check(room.doors.is_open and "ice cracks" in _message() and not player.frozen, "after it the ice cracks")
	await _go([Vector2(28.7, -3), Vector2(31.5, -3)])
	check(Hud.room_at(player.global_position) == "14 MORGUE", "readout says 14 MORGUE")
	await _go([Vector2(41.6, -2.4), Vector2(42.4, -5.9)])
	await _look(Vector3(44, -2.35, -6))
	check(player.interaction_target() == room.report.board, "the case log")
	await _use()
	check("Stair key is with the case" in _message(), _message())
	var case_file: CaseFile = level.get_node("CaseFile")
	check("key on the toe tag" in case_file.lines[9], "in the notebook: " + case_file.lines[9])
	await _go([Vector2(42, -7.6), Vector2(37.8, -8.9)])
	await _look(Vector3(37.24, -2.8, -9.94))
	check(player.interaction_target() is Pickup, "the key on the toe tag is in reach")
	check((room.get_node("Drawer14/Body") as Node3D).visible and (room.get_node("Lights/Light") as Node3D).visible, "with the body, and the tubes burn")
	await _use()
	check(player.items.has("key_stair") and not (room.get_node("Lights/Light") as Node3D).visible, "he takes it, and the tubes die")
	check(visitor.state == MorgueVisitor.State.COMING, "somebody comes")
	await _wait(150)
	check(visitor.global_position.x > 21.5 and visitor.threat() > 0.6 and player.heart.fear > 0.3, "feet in the corridor, his heart beats faster")
	await _go([Vector2(36.9, -8.4)])
	await _look(Vector3(36.8, -3.75, -9.3))
	check(player.interaction_target() == room.drawer, "drawer 04 below is in reach")
	await _use()
	check(room.drawer.holds() and player.frozen, "he climbs in")
	var ticks := 0
	var nearest := INF
	while visitor.state != MorgueVisitor.State.AWAY and ticks < 1500:
		await physics_frame
		ticks += 1
		nearest = minf(nearest, visitor.global_position.distance_to(player.global_position))
		if ticks == 480:
			check(not room.drawer.way_out_is_clear() and visitor._breath.playing, "it stands right outside and breathes")
			await _use()
			check(player.hidden_in == room.drawer, "he cannot come out now")
	check(absf(ticks / 60.0 - 15.0) < 1.0, "the search takes %.1f s" % (ticks / 60.0))
	check(caught == 0 and player.hidden_in == room.drawer and nearest < 3.6, "it came within %.1f m and did not find him" % nearest)
	await _use()
	await _wait(60)
	check(not player.frozen and not room.drawer.holds() and absf(player.global_position.y + 4.0) < 0.1, "he slides out")
	check("empty" in _message() and not (room.get_node("Drawer14/Body") as Node3D).visible, _message())
	check(room.over and (room.get_node("Footprints") as Node3D).visible, "frost prints lead to the door")
	if player.crouched:
		player._set_crouched(false)
	await _go([Vector2(33, -5), Vector2(31.4, -3), Vector2(28.6, -3), Vector2(23.2, -3.1)])
	var gate: Gate = level.get_node("LaundryRoom/Stair/Gate")
	await _look(Vector3(23.2, -2.9, -4.3))
	await _use()
	await _wait(100)
	check(gate.is_open, "the key opens the stair")


func _open() -> void:
	room.laundry._take_sheets_away()
	room.doors.open(true)
	player.global_position = AT_DRAWERS
	await _wait(5)


## He stays, or meets it in the corridor, or comes out too early.
func _test_caught() -> void:
	await _open()
	room._key.interact(player)
	var ticks := 0
	while caught == 0 and ticks < 1800:
		await physics_frame
		ticks += 1
	check(caught == 1 and ticks > 360, "he stays, and it has him after %.1f s" % (ticks / 60.0))
	check(ticks < 1200 and player.frozen, "the screen goes black")


func _test_flee() -> void:
	await _open()
	room._key.interact(player)
	await _look(Vector3(36.8, -3.75, -9.3))
	player.global_position = Vector3(36.8, -3.98, -8.5)
	await _look(Vector3(36.8, -3.75, -9.3))
	await _use()
	await _wait(60 * 12)
	check(visitor.state == MorgueVisitor.State.SEARCHING and room.drawer.way_out_is_clear(), "it turns away")
	await _use()
	await _wait(8)
	check(visitor.state == MorgueVisitor.State.COMING, "too early: it comes back")
	await _wait(50)
	await _look(Vector3(36.8, -3.75, -9.3))
	await _use()
	check(room.drawer.holds(), "but listens first, and he gets back in")
	await _wait(60 * 12)
	await _use()
	var ticks := 0
	while player.lamp.smothered < 0.5 and ticks < 400:
		await physics_frame
		ticks += 1
	check(player.lamp.smothered >= 0.5 and caught == 0, "the second time he waits, and the lamp goes weak near it")
	room.drawer.interact(player)
	check(not room.drawer.holds() and "chased" in _message(), "and he cannot hide in front of it")
	# Up the stair, out of its reach.
	player.frozen = false
	player.global_position = Vector3(19.0, -1.9, -6.2)
	await _wait(5)
	check(visitor.state == MorgueVisitor.State.AWAY and room.over and player.lamp.smothered == 0.0, "whoever gets to the stair has got away")
	check(not (room.get_node("Drawer14/Body") as Node3D).visible, "drawer 14 is empty then too")


func _test_cold() -> void:
	await _open()
	player.global_position = Vector3(36.8, -3.98, -8.5)
	await _look(Vector3(36.8, -3.75, -9.3))
	await _use()
	await _wait(60 * 14)
	check(player.hidden_in == room.drawer and room._frost.visible, "frost creeps in")
	var ticks := 14 * 60
	while player.hidden_in and ticks < 1500:
		await physics_frame
		ticks += 1
	check(absf(ticks / 60.0 - 20.0) < 1.5 and "Too cold" in _message(), "the cold drives him out after %.1f s" % (ticks / 60.0))
	await _wait(400)
	check(not room._frost.visible and not player.frozen, "and wears off")
	check((room.get_node("Drawer14/Body") as Node3D).visible and not room.over, "without the key nobody came")


func _test_walls() -> void:
	await _open()
	for spot: Vector3 in [Vector3(32, -3.98, -6), Vector3(37.7, -3.98, -7.6), Vector3(42.5, -3.98, -6)]:
		for to: Vector2 in [Vector2(spot.x, -30), Vector2(spot.x, 20), Vector2(70, spot.z), Vector2(0, spot.z), Vector2(36.8, -14)]:
			player.global_position = spot
			await _push(to, 130)
			var at := player.global_position
			check(at.x > 30.25 and at.x < 44.0 and at.z > -11.0 and at.z < -1.0 and absf(at.y + 4.0) < 0.1, "holds from %s toward %s" % [spot, to])


func _test_saved() -> void:
	await _open()
	room.report.knows[0] = true
	room._key.interact(player)
	await _wait(5)
	player.global_position = LANTERN
	await _wait(10)
	check(SaveGame.exists() and room.over, "he runs to the laundry lantern with the key")
	await _load_again()
	check(room.over and room.doors.is_open and player.items.count("key_stair") == 1 and not room.has_node("StairKey"), "after loading the key is his and the doors are open")
	check(not (room.get_node("Drawer14/Body") as Node3D).visible and not room.dark and "room" in (level.get_node("CaseFile") as CaseFile).lines[9], "drawer 14 is empty, the notebook knows")
	# From before the morgue was built, with the key from its hook.
	var data := SaveGame.read()
	data.states.erase("Morgue")
	SaveGame.write(data)
	await _load_again()
	check(room.over and not room.has_node("StairKey"), "an old save with the key has no second one")
	data.items = []
	data.taken.erase("Morgue/StairKey")
	SaveGame.write(data)
	await _load_again()
	check(not room.over and room.has_node("StairKey") and room.doors.opens_by_hand, "an old save without it finds it in drawer 14")


func _load_again() -> void:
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
