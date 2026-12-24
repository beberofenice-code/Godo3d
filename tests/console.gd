extends SceneTree
## The security desk in the lobby, sheet UI 06B, with real input: cameras, switches, the pager, and Dr. Jose behind him.
##   godot --headless --path . --fixed-fps 60 -s tests/console.gd -- battery
##   (parts: battery, switches, growth, after, cameras, figure, pager, touch, sizes, danger, ending)

const AT_DESK := Vector3(0.6, 0.02, -7.05)

var level: Node
var player: Player
var jose: Jose
var boilers: BoilerRoom
var grid: PowerGrid
var desk: SecurityDesk
var screen: ConsoleScreen
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://console_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	boilers = level.get_node("BoilerRoom")
	desk = level.get_node("Lobby/Reception/SecurityDesk")
	screen = level.get_node("ConsoleScreen")


func _run() -> void:
	await _wait(10)
	grid = boilers.grid
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["battery", "switches", "growth", "after", "cameras", "figure", "pager", "touch", "sizes", "danger", "ending"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


# ---------------------------------------------------------------- parts

## Before the boiler room runs: only static and the pager.
func _test_battery() -> void:
	_put_jose_away()
	player.global_position = AT_DESK
	await _look(desk.place())
	check(player.interaction_target() == desk, "the console is in reach from the north side of the desk")
	await _use()
	await _wait(20)
	check(screen.is_open() and player.puzzle == screen and player.frozen, "USE opens it")
	check(root.disable_3d, "the hospital behind it is not drawn")
	check(not screen.watched_from().is_finite() and "NO SIGNAL" in _text("%Live"), "every camera shows static")
	check(_rows().all(func(row: BreakerRow) -> bool: return row.state_text() == "NO FEED"), "all rows are dark")
	check("NONE" in (screen.get_node("%Meter") as LoadMeter).text() and "battery" in _text("%Note"), _text("%Note"))
	for key: Key in [KEY_1, KEY_2, KEY_3, KEY_4]:
		await _key(key)
	check(grid.active.is_empty() and "generator" in _text("%Note"), "no switch does anything: " + _text("%Note"))
	await _key(KEY_E)
	check(desk.recharging > 14.0 and (level.get_node("Cafeteria/Speaker/Bell") as AudioStreamPlayer3D).playing, "but the pager rings")
	await _key(KEY_D)
	check(desk.channel == 1 and "2F" in _text("%Title"), "D: " + _text("%Title"))
	await _key(KEY_A)
	await _key(KEY_A)
	check(desk.channel == 3, "A: " + _text("%Title"))
	var clock := _text("%Clock")
	await _wait(65)
	check(_text("%Clock") != clock, "the clock runs: " + _text("%Clock"))
	await _key(KEY_ESCAPE)
	await _wait(20)
	check(not screen.is_open() and not screen.visible and not player.frozen and not root.disable_3d, "he steps back, and the hospital is drawn again")
	await _use()
	check(screen.is_open(), "and it opens again")
	screen.step_back()
	await _wait(20)


func _test_switches() -> void:
	_put_jose_away()
	boilers.generator.run()
	await _open()
	await _key(KEY_2)
	check(grid.active.is_empty() and "200 PSI" in _text("%Note"), "without steam: " + _text("%Note"))
	boilers.valves.solved = true
	await _key(KEY_1)
	check("holds its lever" in _text("%Note"), "1F: " + _text("%Note"))
	await _key(KEY_3)
	check(grid.active.is_empty() and "holds its lever" in _text("%Note"), "3F: " + _text("%Note"))
	await _key(KEY_2)
	check(grid.active == ["2F"] and _text("%Note") == "2F is on.", _text("%Note"))
	check(_row("2F").on and not _row("2F").oldest and _row("B1").is_hazard(), "its row is green, and B1 is a hazard")
	await _key(KEY_2)
	check(grid.active.is_empty() and _text("%Note") == "2F is off.", _text("%Note"))
	for lever: BreakerLever in boilers.levers:
		lever.cut_to(1.0)
	await _key(KEY_1)
	check(grid.active.is_empty() and "by hand" in _text("%Note"), "before the run: " + _text("%Note"))
	await _key(KEY_3)
	await _key(KEY_2)
	check(grid.active == ["3F", "2F"] and _row("3F").oldest and "OLDEST" in _row("3F").state_text(), "two are on, and 3F would trip first")
	check("200A / 200A" in (screen.get_node("%Meter") as LoadMeter).text(), (screen.get_node("%Meter") as LoadMeter).text())
	check((screen.get_node("%Bus") as BusLine).next_text() == "NEXT TAP: 1F or B1 on, 3F off", (screen.get_node("%Bus") as BusLine).next_text())
	boilers.cut = true
	await _key(KEY_4)
	check(grid.active == ["2F", "B1"] and _text("%Note") == "B1 is on. 3F tripped.", _text("%Note"))
	check(boilers.crawl.state == VeinCrawl.State.ASLEEP, "nothing runs after him")
	await _until(func() -> bool: return "automatically" in _text("%Note"), 60 * 8)
	check("automatically" in _text("%Note"), "then the rule is back: " + _text("%Note"))
	boilers.elevator.moving = true
	await _key(KEY_4)
	check(grid.is_on("B1") and "locked" in _text("%Note"), _text("%Note"))
	boilers.elevator.moving = false
	screen.step_back()
	await _wait(20)


## B1 and 2F from up here wake the growth as the levers do, and he still gets upstairs.
func _test_growth() -> void:
	_put_jose_away()
	boilers.generator.run()
	boilers.valves.solved = true
	await _open()
	await _key(KEY_2)
	await _key(KEY_4)
	check("starts to move" in _text("%Note"), _text("%Note"))
	await _wait(5)
	check(boilers.grown and boilers.save_state().grown == true, "the growth shuts the way to the boiler room")
	screen.step_back()
	check((level.get_node("Lobby/GrandStair/FlightWest/CardGate") as Gate).powered, "the card gates up the stairs have power")


## After the run 1F may be switched here, and the car must not strand him in the basement.
func _test_after() -> void:
	_put_jose_away()
	_after_the_run()
	var tuner: MriTuner = level.get_node("Radiology/Console/Tuner")
	var lights: CircuitLights = level.get_node("Lobby/CeilingLights")
	await _open()
	check(tuner.powered and lights.on, "1F feeds the MRI and the lobby")
	await _key(KEY_1)
	check(not tuner.powered and not lights.on, "1F off: both are dark")
	await _key(KEY_1)
	check(tuner.powered and lights.on and boilers.crawl.state == VeinCrawl.State.SEALED, "1F on again")
	await _key(KEY_3)
	check(grid.active == ["1F", "3F"], "3F trips B1: %s" % [grid.active])
	await _key(KEY_1)
	await _key(KEY_4)
	check(grid.active == ["3F", "B1"], "3F and B1: %s" % [grid.active])
	screen.step_back()
	await _wait(20)
	var elevator := boilers.elevator
	elevator.place = Elevator.At.LOBBY
	elevator._put_car(0.0)
	player.global_position = Vector3(-1.1, 0.02, -10.9)
	await _wait(5)
	elevator._on_car_button(player)
	check(not elevator.moving and "not come up" in _message(), "the car stays: " + _message())
	grid.turn_on("2F")
	grid.turn_on("B1")
	elevator._on_car_button(player)
	check(elevator.moving, "with B1 and 2F it goes, because it can take him up again")


func _test_cameras() -> void:
	_put_jose_away()
	_after_the_run()
	grid.turn_off("1F")
	await _open()
	var ward: Node3D = level.get_node("Ward")
	var lobby: Node3D = level.get_node("Lobby")
	var morgue: Node3D = level.get_node("Morgue")
	check(not ward.visible and lobby.visible, "he is in the lobby")
	for camera: Array in [["1F", 0, "Emergency", 1], ["2F", 1, "Ward", 32768], ["3F", 2, "SurgerySuite", 4096], ["B1", 3, "Morgue", 128]]:
		if not grid.is_on(camera[0]):
			desk.watch(camera[1])
			await _wait(4)
			check(not screen.watched_from().is_finite() and not (screen.get_node("Camera/Eye/NightEye") as Node3D).visible, "%s without its circuit: static" % camera[0])
			desk.flip(camera[0])
		else:
			desk.watch(camera[1])
		await _wait(4)
		var eye: Camera3D = screen.get_node("Camera/Eye")
		var room: Node3D = level.get_node(camera[2] as String)
		check(room.visible and eye.global_position.is_equal_approx(SecurityDesk.CAMERAS[camera[1]].at) and eye.cull_mask & camera[3], "%s: the room is there while he watches" % _text("%Title"))
		check("LIVE" in _text("%Live"), _text("%Live"))
	check(morgue.visible and not ward.visible, "and only that one")
	check(screen._view.render_target_update_mode != SubViewport.UPDATE_ALWAYS, "the picture is not drawn all the time")
	screen.step_back()
	check(not morgue.visible and lobby.visible and not root.disable_3d, "back in the lobby at once")
	await _wait(20)
	# The level goes away while he looks.
	await _open()
	check(root.disable_3d, "open again")
	level.queue_free()
	await _wait(5)
	check(not root.disable_3d and not Input.emulate_mouse_from_touch, "the next screen is drawn as always")


func _test_figure() -> void:
	_put_jose_away()
	_after_the_run()
	await _open()
	var figure: Node3D = screen.get_node("Camera/Figure")
	check(not figure.visible, "nobody yet")
	desk.flip("3F")
	desk.watch(2)
	await _wait(60)
	check(figure.visible, "somebody stands at the sinks")
	desk.watch(3)
	await _wait(5)
	check(not figure.visible, "only on that camera")
	desk.watch(2)
	await _wait(5)
	check(figure.visible, "still there")
	await _until(func() -> bool: return not figure.visible, 60 * 6)
	check(screen._clear < 0.2, "gone, behind a burst of static")
	desk.watch(3)
	desk.watch(2)
	await _wait(30)
	check(not figure.visible, "and it does not come back")
	screen.step_back()


## The bell calls Dr. Jose away from the hallway, but only from within 24 m, and not again for 15 s.
func _test_pager() -> void:
	jose.visits.stay()
	var bell: Vector3 = level.get_node("Cafeteria/Speaker").global_position
	await _until(func() -> bool: return NavigationServer3D.map_get_iteration_id(jose.get_world_3d().navigation_map) > 0, 300)
	await _wait(60)
	# Upstairs, out of his sight.
	player.set_physics_process(false)
	player.global_position = Vector3(0.8, 4.02, -7.0)
	jose.global_position = Vector3(9.4, 0.02, -9.0)
	jose._enter(Hunter.State.PATROL)
	await _wait(20)
	desk.ring()
	check(jose.state == Hunter.State.LISTEN, "from the hallway he hears it, %.0f m off" % jose.global_position.distance_to(bell))
	var ticks := await _until(func() -> bool: return jose.global_position.distance_to(Vector3(-12, 0, -20)) < 1.8, 60 * 30)
	check(ticks < 60 * 25, "in the cafeteria after %.0f s" % (ticks / 60.0))
	desk.recharging = 9.0
	jose._enter(Hunter.State.PATROL)
	desk.ring()
	check(jose.state == Hunter.State.PATROL and desk.recharging > 8.9, "no second ring before it has charged")
	ticks = await _until(func() -> bool: return Rect2(-8, -10, 16, 10).has_point(Vector2(jose.global_position.x, jose.global_position.z)), 60 * 60)
	check(ticks > 60 * 8, "back in the lobby %.0f s after he was there" % (ticks / 60.0))
	await _until(func() -> bool: return desk.recharging == 0.0, 600)
	jose.global_position = Vector3(18.2, 0.02, -9.0)
	jose._enter(Hunter.State.PATROL)
	await _wait(5)
	desk.ring()
	check(jose.state == Hunter.State.PATROL, "at the far end of the hallway he does not, %.0f m off" % jose.global_position.distance_to(bell))


func _test_touch() -> void:
	_put_jose_away()
	boilers.generator.run()
	boilers.valves.solved = true
	player.hud.touch.switch_on(true)
	await _open()
	await _tap(_row("2F"))
	check(grid.active == ["2F"], "a tap on the row: %s" % [grid.active])
	await _tap(screen.get_node("%Cameras").get_child(1))
	check(desk.channel == 1 and "LIVE" in _text("%Live"), "a tap on the camera: " + _text("%Title"))
	await _tap(screen.get_node("%Pager"))
	check(desk.recharging > 14.0, "a tap on the pager")
	await _wait(60)
	check((screen.get_node("%Pager") as PagerButton).charge < 0.12, "it charges slowly")
	var bright: ConsoleKnob = screen.get_node("%Bright")
	await _tap(bright)
	check(bright.notch == 3 and is_equal_approx(screen._tube.get_shader_parameter("bright"), 1.3), "BRIGHT")
	await _tap(screen.get_node("%Hold"))
	await _wait(30)
	check(screen._rolled > 0.0, "HOLD lets the picture roll")
	for i in 4:
		await _tap(screen.get_node("%Hold"))
	check(screen._rolled == 0.0, "and holds it again")
	await _tap(screen.get_node("%StepBack"))
	await _wait(20)
	check(not player.frozen and not screen.visible, "STEP BACK")
	check(grid.is_on("2F") and desk.recharging > 5.0, "what he switched stays, and the pager goes on charging")


## Everything fits and can be hit on wide, normal and nearly square screens.
func _test_sizes() -> void:
	_put_jose_away()
	_after_the_run()
	await _open()
	for shape: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(1280, 960), Vector2i(1720, 720)]:
		root.content_scale_size = shape
		await _wait(4)
		var all := Rect2(Vector2.ZERO, root.get_visible_rect().size)
		var parts := _rows() + screen.get_node("%Cameras").get_children()
		for path: String in ["%Pager", "%Bright", "%Hold", "%StepBack"]:
			parts.append(screen.get_node(path))
		var good := true
		for i in parts.size():
			var one: Rect2 = parts[i].get_global_rect()
			var high: float = parts[i].touch_rect().size.y if parts[i] is TallTouchButton else one.size.y
			if not all.encloses(one) or high < 69.0 or one.size.x < 100.0:
				good = false
				print("  ", parts[i].name, one)
			for j in i:
				if one.intersects(parts[j].get_global_rect()):
					good = false
					print("  ", parts[i].name, " over ", parts[j].name)
		check(good, "%s: every button is on the screen and big enough" % shape)
		var picture: Vector2 = (screen.get_node("%Picture") as Control).size
		check(picture.x > 400.0 and absf(picture.x / picture.y - 4.0 / 3.0) < 0.02, "the picture is %.0f x %.0f" % [picture.x, picture.y])
		check(all.encloses((screen.get_node("%Bus") as Control).get_global_rect()) and all.encloses((screen.get_node("%Meter") as Control).get_global_rect()), "nothing hangs out")
	root.content_scale_size = Vector2i(1280, 720)


## The way out turns red, and he can be caught here.
func _test_danger() -> void:
	jose.visits.stay()
	await _until(func() -> bool: return NavigationServer3D.map_get_iteration_id(jose.get_world_3d().navigation_map) > 0, 300)
	await _wait(60)
	jose.global_position = Vector3(18.2, 0.02, -9.0)
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	await _open()
	check(not screen.danger and "LISTEN" in _text("%Warning"), "he is far: " + _text("%Warning"))
	jose.global_position = Vector3(-3.5, 0.02, -7.6)
	jose.look_at(AT_DESK)
	await _wait(5)
	check(screen.danger and "NEAR" in _text("%Warning"), "he is near: " + _text("%Warning"))
	var hits: Array[int] = [0]
	jose.caught_player.connect(func() -> void: hits[0] += 1)
	jose.process_mode = Node.PROCESS_MODE_INHERIT
	await _until(func() -> bool: return hits[0] > 0, 60 * 20)
	await _wait(2)
	check(hits[0] == 1 and not screen.is_open() and not root.disable_3d, "caught at the console, and it closes")
	await _wait(60 * 4)
	check(not player.frozen and player.global_position.x > 30.0, "he wakes up at the ambulance doors")


## Once he saws at the front doors the console is dead: without 1F the tone would stop, and he could not get to the MRI.
func _test_ending() -> void:
	_put_jose_away()
	_after_the_run()
	(level.get_node("Lobby/Doors/MainDoors") as FrontDoors).used = 1.0
	player.global_position = AT_DESK
	await _look(desk.place())
	await _use()
	check(not screen.is_open() and "CASE 14" in _message(), _message())


# ---------------------------------------------------------------- helpers

func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _after_the_run() -> void:
	boilers.generator.run()
	boilers.valves.solved = true
	for lever: BreakerLever in boilers.levers:
		lever.cut_to(1.0)
	boilers.cut = true
	grid.turn_on("B1")
	boilers.crawl.seal()
	grid.turn_on("1F")


func _open() -> void:
	player.global_position = AT_DESK
	desk.interact(player)
	await _wait(20)


func _rows() -> Array[Node]:
	return screen.get_node("%Rows").get_children()


func _row(circuit: String) -> BreakerRow:
	return _rows()[PowerGrid.CIRCUITS.find(circuit)]


func _text(path: String) -> String:
	return (screen.get_node(path) as Label).text


func _message() -> String:
	return (player.get_node("Hud/Message") as Label).text


func _put_jose_away() -> void:
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	jose.position.y = -20.0


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _until(done: Callable, most: int) -> int:
	var ticks := 0
	while not done.call() and ticks < most:
		await physics_frame
		ticks += 1
	if ticks == most:
		check(false, "waited too long")
	return ticks


func _look(at: Vector3) -> void:
	await _wait(3)
	var way := at - player.head.global_position
	player.rotation.y = atan2(-way.x, -way.z)
	player.head.rotation.x = atan2(way.y, Vector2(way.x, way.z).length())
	await _wait(4)


func _use() -> void:
	Input.action_press("interact")
	await _wait(2)
	Input.action_release("interact")
	await _wait(4)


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
