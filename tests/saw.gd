extends SceneTree
## Mission 10, with real input: the bone saw from the morgue cuts the west door of the laundry free, is charged beside the
## breaker board, and cuts two levers free.
##   godot --headless --path . --fixed-fps 60 -s tests/saw.gd -- way
##   (parts: way, stop, saved, charge, levers, board_saved)

const AT_DOOR := Vector3(9.2, -3.98, -8.3)
const AT_BOARD := Vector3(-22.9, -3.98, -14.7)
const LANTERN := Vector3(14.3, -3.98, -6.4)

var level: Node
var player: Player
var laundry: LaundryRoom
var boilers: BoilerRoom
var door: WestDoor
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://saw_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	laundry = level.get_node("LaundryRoom")
	boilers = level.get_node("BoilerRoom")
	door = laundry.get_node("WestDoor")


func _run() -> void:
	await _wait(10)
	_put_jose_away()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "stop", "saved", "charge", "levers", "board_saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## As it is after mission 5 and the fall from the third floor.
func _after_the_fall() -> void:
	boilers.generator.run()
	boilers.grid.turn_on("2F")
	boilers.grown = true
	boilers._growth = 1.0
	boilers._show_growth()
	boilers._put_barrier()
	laundry._take_sheets_away()
	(level.get_node("Morgue") as Morgue).doors.open(true)
	await _wait(3)


func _test_way() -> void:
	await _after_the_fall()
	player.global_position = AT_DOOR
	await _look(Vector3(7.9, -2.8, -8.0))
	check(player.interaction_target() == door and door.needed_item(player) == "bone_saw", "the west door asks for the saw")
	await _use()
	check("Grown shut" in _message() and door.sawing.cut == 0.0, _message())
	player.global_position = Vector3(38.0, -3.98, -2.4)
	await _look(Vector3(38.2, -3.05, -3.4))
	check(player.interaction_target() is Pickup, "the saw on its tray is in reach")
	await _use()
	check(player.items.has("bone_saw"), _message())
	await _go([Vector2(33, -2.4), Vector2(28.6, -3.0), Vector2(20.0, -3.1), Vector2(18.9, -3.0)])
	await _look(Vector3(18.1, -2.8, -3.0))
	await _use()
	await _wait(130)
	await _go([Vector2(16.4, -3.0), Vector2(14.2, -4.2), Vector2(13.0, -8.0), Vector2(9.2, -8.3)])
	await _look(Vector3(7.9, -2.8, -8.0))
	check(door.get_prompt(player) == "Hold to saw", "with it he can cut")
	Input.action_press("interact")
	await _wait(60)
	check(door.sawing.saw.visible and door.sawing.saw._motor.playing and laundry._steps_left > 0.0, "the saw bites, and steps come overhead")
	check(not player.frozen and door.grown, "the growth still holds")
	var ticks := 60 + await _until(func() -> bool: return not door.grown, 600)
	Input.action_release("interact")
	check(absf(ticks / 60.0 - door.sawing.seconds) < 0.3, "cut in %.1f s" % (ticks / 60.0))
	check(not door.sawing.growth_mesh.visible and not door.sawing.saw.visible and "dies" in _message(), _message())
	check(player.items == (["bone_saw_empty"] as Array[String]) and Items.INFO.has("bone_saw_empty"), "the battery is dead")
	check(boilers.cut and not boilers.grown and not boilers._barrier.disabled, "the growth behind it lets go too")
	await _until(func() -> bool: return boilers._growth == 0.0, 400)
	await _wait(3)
	check(boilers._barrier.disabled and not boilers._growth_mesh.visible, "until the corridor is free")
	await _look(Vector3(7.9, -2.8, -8.0))
	await _use()
	await _wait(100)
	check(door.is_open, "the door opens")
	await _go([Vector2(5.0, -8.2), Vector2(-8.6, -8.2)])
	await _look(Vector3(-9.9, -2.9, -8.2))
	await _use()
	await _wait(200)
	await _go([Vector2(-11.0, -8.1), Vector2(-24.5, -8.2), Vector2(-24.5, -11.9), Vector2(-22.5, -12.6), Vector2(-22.2, -14.6)])
	check(Hud.room_at(player.global_position) == "16 BOILER ROOM", "he is back at the breaker board")
	for lever: BreakerLever in boilers.levers:
		if lever.circuit == "1F":
			lever.interact(player)
	check("if it had power" in _message(), _message())
	boilers.grid.turn_off("2F")
	for circuit: String in ["B1", "2F"]:
		for lever: BreakerLever in boilers.levers:
			if lever.circuit == circuit:
				boilers.valves.solved = true
				lever.interact(player)
	await _wait(60)
	check(boilers.grid.active.size() == 2 and not boilers.grown and not boilers._due, "the same two circuits wake no growth again")


func _at_the_board() -> void:
	await _after_the_fall()
	door.sawing.held = false
	door.sawing.cut = 1.0
	door.grown = false
	boilers._wither()
	boilers._growth = 0.0
	boilers.valves.solved = true
	player.global_position = AT_BOARD
	await _wait(5)


func _lever(circuit: String) -> BreakerLever:
	for lever: BreakerLever in boilers.levers:
		if lever.circuit == circuit:
			return lever
	return null


func _test_charge() -> void:
	await _at_the_board()
	var charger := boilers.charger
	await _look(charger.global_position + Vector3(0, 0, 0.1))
	check(player.interaction_target() == charger, "the charger is in reach beside the board")
	await _use()
	check("Nothing is in it" in _message() and not charger.plugged, _message())
	player.items.append("bone_saw_empty")
	boilers.generator.running = false
	await _use()
	check("Dead" in _message() and not charger.plugged, "nothing without the generator")
	boilers.generator.running = true
	check(charger.get_prompt(player) == "Plug the saw in", "the empty saw goes in")
	await _use()
	check(charger.plugged and charger._saw.visible and player.items.is_empty() and charger._hum.playing, _message())
	await _wait(120)
	await _use()
	check("Not yet" in _message() and player.items.is_empty(), charger.get_prompt(player))
	await _go([Vector2(-24.5, -11.9), Vector2(-24.5, -8.2)])
	var ticks := await _until(func() -> bool: return charger.charge == 1.0, 1300)
	check(ticks > 500, "it charges while he walks about")
	await _wait(3)
	check(charger._bulb.material_override == charger.green and not charger._hum.playing and charger._full.playing, "three beeps and a green bulb")
	await _go([Vector2(-24.5, -11.9), Vector2(AT_BOARD.x, AT_BOARD.z)])
	await _look(charger.global_position + Vector3(0, 0, 0.1))
	await _use()
	check(player.items == (["bone_saw"] as Array[String]) and not charger._saw.visible, _message())


func _test_levers() -> void:
	await _at_the_board()
	player.items.append("bone_saw")
	for circuit: String in ["1F", "3F"]:
		var lever := _lever(circuit)
		await _look(lever.global_position)
		check(player.interaction_target() == lever and lever.get_prompt(player) == "Hold to saw", "the saw reaches lever %s" % circuit)
		Input.action_press("interact")
		await _wait(60)
		check(lever.overgrown and lever.sawing.saw.visible and not player.frozen, "it takes a while")
		if circuit == "1F":
			Input.action_release("interact")
			await _wait(5)
			check(lever.overgrown and not lever.sawing.saw.visible and lever.sawing.cut > 0.2, "letting go keeps the cut")
			Input.action_press("interact")
		await _until(func() -> bool: return not lever.overgrown, 300)
		await _wait(20)
		check(not lever.overgrown and not lever.sawing.growth_mesh.visible and not lever.sawing.saw.visible, _message())
		check(not boilers.grid.is_on(circuit), "holding on does not pull the lever")
		Input.action_release("interact")
		await _wait(5)
	check(boilers.stirred and player.items == (["bone_saw"] as Array[String]), "both free, and the saw is still full")
	await _look(_lever("B1").global_position)
	await _use()
	await _look(_lever("1F").global_position)
	await _use()
	await _wait(20)
	check(boilers.grid.active == (["B1", "1F"] as Array[String]), "B1 and 1F are on, and 2F has tripped")
	check(not boilers.grown and not boilers._due, "and nothing grows back")


func _test_board_saved() -> void:
	await _at_the_board()
	_lever("1F").cut_to(1.0)
	_lever("3F").cut_to(0.5)
	boilers.charger.put_in(0.5)
	player.global_position = LANTERN
	await _wait(10)
	await _load_again()
	check(not _lever("1F").overgrown and not _lever("1F").sawing.growth_mesh.visible, "1F is still free")
	check(_lever("3F").overgrown and is_equal_approx(_lever("3F").sawing.cut, 0.5) and not boilers.stirred, "3F still half cut")
	check(boilers.charger.plugged and boilers.charger.charge >= 0.5 and boilers.charger.charge < 0.6, "the saw is still charging")
	var data := SaveGame.read()
	data.states.BoilerRoom.erase("levers")
	data.states.BoilerRoom.erase("charge")
	SaveGame.write(data)
	await _load_again()
	check(_lever("1F").overgrown and _lever("3F").overgrown and not boilers.charger.plugged, "an old save has both levers held and an empty shelf")


func _until(done: Callable, most: int) -> int:
	var ticks := 0
	while not done.call() and ticks < most:
		await physics_frame
		ticks += 1
	return ticks


func _test_stop() -> void:
	await _after_the_fall()
	player.items.append("bone_saw")
	player.global_position = AT_DOOR
	await _look(Vector3(7.9, -2.8, -8.0))
	Input.action_press("interact")
	await _wait(120)
	Input.action_release("interact")
	await _wait(5)
	var cut := door.sawing.cut
	check(cut > 0.25 and cut < 0.4 and not door.sawing.saw.visible and not door.sawing.saw._motor.playing, "letting go stops it at %.0f%%" % (cut * 100.0))
	await _wait(60)
	check(door.sawing.cut == cut and door.grown and player.items.has("bone_saw"), "and keeps it there")
	Input.action_press("interact")
	await _wait(30)
	check(door.sawing.cut > cut, "he goes on where he was")
	player.global_position = Vector3(12, -3.98, -8.3)
	await _wait(3)
	check(not door.sawing.saw.visible, "too far away it stops")
	Input.action_release("interact")
	await _wait(3)
	player.global_position = AT_DOOR
	await _look(Vector3(7.9, -2.8, -8.0))
	player.hud.touch.switch_on(true)
	var touch := player.hud.touch
	var at: Vector2 = touch.button_position("interact")
	await _finger(true, at)
	await _wait(60)
	check(door.sawing.saw.visible, "a thumb on USE runs it")
	await _wait(240)
	await _finger(false, at)
	check(not door.grown, "and finishes it")


func _test_saved() -> void:
	await _after_the_fall()
	door.sawing.cut = 0.5
	(level.get_node("Morgue/BoneSaw") as Pickup).interact(player)
	player.global_position = LANTERN
	await _wait(10)
	await _load_again()
	check(door.grown and is_equal_approx(door.sawing.cut, 0.5) and boilers.grown and player.items.has("bone_saw"), "half cut, as he left it")
	player.global_position = AT_DOOR
	await _look(Vector3(7.9, -2.8, -8.0))
	Input.action_press("interact")
	await _until(func() -> bool: return not door.grown, 400)
	Input.action_release("interact")
	player.global_position = LANTERN
	await _wait(10)
	await _load_again()
	check(not door.grown and not door.sawing.growth_mesh.visible and boilers.cut and boilers._barrier.disabled and not boilers._growth_mesh.visible, "cut free, it stays free")
	check(player.items == (["bone_saw_empty"] as Array[String]) and not (level.get_node("Morgue") as Morgue).has_node("BoneSaw"), "with the empty saw, and none on the tray")
	var data := SaveGame.read()
	data.states.LaundryRoom.erase("cut")
	data.states.BoilerRoom.erase("cut")
	data.states.BoilerRoom.grown = true
	data.items = []
	data.taken.erase("Morgue/BoneSaw")
	SaveGame.write(data)
	await _load_again()
	check(door.grown and door.sawing.cut == 0.0 and boilers.grown and not boilers._barrier.disabled, "an old save is still grown shut")
	check((level.get_node("Morgue") as Morgue).has_node("BoneSaw"), "and the saw lies on its tray")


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


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await physics_frame


func _tap(button: Control) -> void:
	await _finger(true, button.get_global_rect().get_center())
	await _finger(false, button.get_global_rect().get_center())
	await _wait(3)


func _finger(down: bool, at: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = down
	touch.position = root.get_final_transform() * at
	Input.parse_input_event(touch)
	await process_frame
	await process_frame
