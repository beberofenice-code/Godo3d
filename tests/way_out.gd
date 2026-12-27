extends SceneTree
## The ending, sheet 01d, with real input: the five boards, what the saw wakes, and the walk to the gate.
##   godot --headless --path . --fixed-fps 60 -s tests/way_out.gd -- way
##   (parts: way, touch, slips, empty, caught, away, short, saved, chase, chase_touch, breaks_free)

const AT_DOORS := Vector3(0, 0.02, -0.75)
const IN_CAR := Vector3(-1.1, 0.02, -10.9)

var level: Node
var player: Player
var nurse: NightNurse
var tuner: MriTuner
var doors: FrontDoors
var way_out: WayOut
var exterior: Exterior
var ending: EndingScreen
var boilers: BoilerRoom
var case_file: CaseFile
var caught := 0
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://way_out_test_%d.json" % OS.get_process_id()
	Progress.path = "user://way_out_test_%d.cfg" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	nurse = level.get_node("Nurse")
	tuner = level.get_node("Radiology/Console/Tuner")
	doors = level.get_node("Lobby/Doors/MainDoors")
	way_out = level.get_node("Lobby/WayOut")
	exterior = level.get_node("Exterior")
	ending = level.get_node("Ending")
	boilers = level.get_node("BoilerRoom")
	case_file = level.get_node("CaseFile")
	nurse.caught_player.connect(func() -> void: caught += 1)


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "touch", "slips", "empty", "caught", "away", "short", "saved", "chase", "chase_touch", "breaks_free"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	Progress.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## At the front doors with a full saw, the tone on, and the growth asleep.
func _at_doors() -> void:
	_put_jose_away()
	boilers.generator.run()
	boilers.valves.solved = true
	boilers.grid.turn_on("B1")
	boilers.crawl.seal()
	boilers.crawl.escaped.emit()
	boilers.grid.turn_on("1F")
	for door in way_out.side_doors:
		door.open(true)
	boilers.elevator.load_state({"moved": true, "spent": true, "lobby": true})
	if not player.items.has(BoneSaw.FULL):
		player.items.append(BoneSaw.FULL)
	tuner.frequency = tuner.right_frequency
	tuner.strength = tuner.right_strength
	tuner.send()
	player.global_position = AT_DOORS
	await _look(Vector3(0, 1.4, 0.05))
	await _until(doors.is_free, 400)


## Holds USE until the next board is down.
func _board() -> void:
	var before := doors.down
	Input.action_press("interact")
	await _until(func() -> bool: return doors.down > before or not doors.is_sawing() and doors.used >= FrontDoors.BATTERY, 700)
	Input.action_release("interact")
	await _wait(3)


func _test_way() -> void:
	await _at_doors()
	check(player.interaction_target() == doors and doors.get_prompt(player) == "Hold to saw", "at the doors: " + doors.get_prompt(player))
	check(not exterior.visible and not way_out._crt_light.visible, "nothing outside yet, and the monitors are dark")
	Input.action_press("interact")
	await _wait(30)
	check(doors.is_sawing() and doors.saw.visible and "Keep holding" in doors.get_prompt(player), doors.get_prompt(player))
	check("slam" in _message(), _message())
	await _wait(40)
	check(way_out.side_doors.all(func(d: DoubleDoor) -> bool: return not d.is_open and d.slammed and not d.opens_by_hand), "both side doors are shut for good")
	check(tuner.holding, "the tone does not run out any more")
	check(not nurse.coming, "the nurse is not there yet")
	Input.action_release("interact")
	await _wait(5)
	check(not doors.is_sawing() and doors.cut > 0.1, "let go, and the cut stays: %.2f" % doors.cut)
	await _board()
	check(doors.down == 1 and (level.get_node("Lobby/Doors/Board5") as CSGBox3D).size.x < 0.6, "one board down, the stubs stay")
	check(way_out._crt_light.visible, "the monitors have lit up")
	await _board()
	await _wait(120)
	check(not boilers.elevator.lantern.lit and boilers.elevator.car.position.y == -4.0, "the elevator and its lantern have fallen")
	check(not way_out.gate.is_open, "the east gate is still shut")
	await _board()
	await _wait(5)
	check(way_out.gate.is_open and not (level.get_node("Lobby/GrandStair/FlightWest/CardGate") as Gate).is_open, "the east gate has opened, the west one not")
	check(nurse.coming, "the nurse is on the stairs")
	var at := nurse.global_position
	await _wait(120)
	check(nurse.global_position == at and nurse.threat() < 1.0, "it stands still while the saw is quiet")
	await _board()
	check(nurse.global_position.distance_to(at) > 2.0, "and has walked %.1f m meanwhile" % nurse.global_position.distance_to(at))
	await _wait(30)
	var shutter: CSGBox3D = way_out.reception.get_node("Shutter")
	check(shutter.size.y > 1.5, "the shutter is down")
	check(absf(shutter.get_node("ShutterBar").position.y + shutter.size.y / 2.0) < 0.05, "and its bar with it")
	await _board()
	check(doors.is_open and doors.down == 5 and caught == 0, "five boards after %.1f s, with the nurse %.1f m from the turnstile" % [doors.used, nurse.way_left()])
	check(player.items.has(BoneSaw.EMPTY) and not player.items.has(BoneSaw.FULL), "the saw is dead")
	await _wait(150)
	check(exterior.visible, "the doors stand open")
	# Row by row: turn and size, with the middle in the fourth place.
	var rows := (exterior.get_node("Boarding") as MultiMeshInstance3D).multimesh.buffer
	var boards_out := range(0, rows.size(), 12).filter(func(i: int) -> bool: return absf(rows[i + 3]) > 9.9 or rows[i + 11] > 0.3)
	check(boards_out.size() == 22 and rows.size() == 22 * 12, "no board of the front hangs inside")
	var gone := nurse.global_position
	await _go([Vector2(0, 1.5), Vector2(0, 5.0)])
	await _wait(40)
	check(not doors.leaves.get_node("Left").rotation.y and doors.use_collision, "the doors have shut behind him")
	check(exterior.windows_lit == 0, "all windows dark")
	await _go([Vector2(0, 9)])
	check(exterior.windows_lit == 2 and exterior.lit_window >= 0, "%d windows have lit, one after another" % exterior.windows_lit)
	check("slams" in _message() and not exterior.chased, _message())
	await _go([Vector2(0, 12)])
	check(exterior.chased and exterior.lit_window < 0 and not exterior._glow.visible, "the doors burst, and no single window stands out any more")
	await _go([Vector2(2, 25), Vector2(0, 40)])
	check(exterior.walking and nurse.global_position == gone, "the nurse does not come after him")
	Input.action_press("move_forward")
	_face(Vector3(0, 1.6, 60))
	await _until(func() -> bool: return not exterior.walking, 400)
	Input.action_release("move_forward")
	await _wait(5)
	check(ending.visible and player.frozen, "at the gate he looks at the tag")
	check(case_file.solved.has(10), "mission 10 is solved")
	check(ending.name_shown == "", "the name is still blank")
	await _key(KEY_ESCAPE)
	check(not paused, "no pause menu any more")
	await _until(func() -> bool: return ending.over, 900)
	check(ending.name_shown == "LUKAS", "the tag says " + ending.name_shown)
	check(ending.get_node("%Black").visible and Progress.has_finished("lukas"), "black, and finished as Lukas")
	await _until(func() -> bool: return ending.get_node("%End").visible, 300)
	await _key(KEY_SPACE)
	await _wait(20)
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/ui/main_menu.tscn", "back at the main menu")


## The doors are open, and he stands in them. Dr. Jose is himself again.
func _outside() -> Jose:
	var jose: Jose = level.get_node("Jose")
	jose.position = jose._start.origin
	jose.process_mode = Node.PROCESS_MODE_INHERIT
	player.global_position = AT_DOORS
	jose.sleep(true)
	doors._open()
	await _wait(150)
	return jose


func _run_out(to: float, run: bool) -> float:
	var jose: Jose = level.get_node("Jose")
	var near := INF
	_face(Vector3(0, 1.6, 60))
	Input.action_press("move_forward")
	var left := 1500
	while player.global_position.z < to and not player.frozen and exterior.walking and left > 0:
		if exterior.chased:
			near = minf(near, jose._flat_distance(player.global_position))
			if run:
				Input.action_press("run")
		await physics_frame
		left -= 1
	Input.action_release("move_forward")
	Input.action_release("run")
	check(left > 0, "in time")
	return near


## Who walks is caught, and tries again from the doors. Who runs is not.
func _test_chase() -> void:
	var jose := await _outside()
	check(jose.away or jose.asleep, "he is not there yet")
	await _run_out(11.0, false)
	check(exterior.chased and not jose.asleep and not jose.away and jose.global_position.z < 1.5, "he stands in the doorway")
	check(jose.state == Hunter.State.LISTEN and "RUN" in player.hud.goal.goal, "and stares for a moment: " + player.hud.goal.goal)
	check(not doors.use_collision and doors.leaves.visible, "the doors are open again")
	await _wait(70)
	check(jose.state == Hunter.State.HUNT and jose.global_position.z > 1.5 and player.heart.hunted, "then he runs")
	await _run_out(44.0, false)
	check(player.frozen and jose.holds, "who walks is caught, at %.0f m" % player.global_position.z)
	var id := level.get_instance_id()
	await _until(func() -> bool: return not player.frozen, 500)
	check(is_instance_valid(level) and level.get_instance_id() == id and exterior.walking and not exterior.chased, "he does not have to saw again")
	check(player.global_position.distance_to(Exterior.BEGINS_AGAIN) < 0.5 and absf(angle_difference(player.rotation.y, PI)) < 0.01 and jose.away, "he stands outside the doors, and they are shut: " + _message())
	check(doors.use_collision and not doors.leaves.get_node("Left").rotation.y, "really shut")
	for i in 3:
		_push_against_doors()
		await physics_frame
	var near := await _run_out(60.0, true)
	check(near > 4.0 and near < 11.0 and not player.frozen or exterior.ended, "who runs is not, %.1f m ahead of him" % near)
	check(exterior.ended and jose.away and not exterior.chased, "and through the gate it is over")
	check(ending.visible, "with the tag")


func _push_against_doors() -> void:
	check(player.global_position.z > 0.6, "nobody gets back in")


## The same with thumbs: the stick, and SPRINT.
func _test_chase_touch() -> void:
	player.hud.touch.switch_on(true)
	var jose := await _outside()
	_face(Vector3(0, 1.6, 60))
	player.touch_move = Vector2(0, -1)
	await _until(func() -> bool: return exterior.chased, 900)
	var sprint := player.hud.touch.button_position("run")
	await _finger(true, sprint)
	var near := INF
	while exterior.walking and not player.frozen:
		near = minf(near, jose._flat_distance(player.global_position))
		player.touch_move = Vector2(0, -1)
		await physics_frame
	await _finger(false, sprint)
	check(exterior.ended and near > 4.0, "a thumb on SPRINT is enough, %.1f m ahead" % near)


## With a knife he gets a second chance out there too.
func _test_breaks_free() -> void:
	var jose := await _outside()
	player.fight.take("knife", 5)
	await _run_out(44.0, false)
	check(player.frozen, "he has him")
	var scene: CatchScene = level.get_children().filter(func(node: Node) -> bool: return node is CatchScene)[0]
	await _until(func() -> bool: return scene.struggling, 60)
	for i in 12:
		scene.push()
		await _wait(4)
		if not is_instance_valid(scene) or not scene.struggling:
			break
	await _wait(30)
	check(not player.frozen and jose.state == Hunter.State.HURT, "free, and he only staggers: " + _message())
	check(absf(angle_difference(player.rotation.y, PI)) < 0.05, "he looks at the gate again")
	await _run_out(60.0, true)
	check(exterior.ended, "and gets out")


func _test_touch() -> void:
	player.hud.touch.switch_on(true)
	await _at_doors()
	await _wait(5)
	var use := player.hud.touch.button_position("interact")
	await _finger(true, use)
	await _wait(120)
	check(doors.is_sawing() and doors.cut > 0.2, "a thumb held on it saws: %.2f" % doors.cut)
	await _finger(false, use)
	await _wait(5)
	check(not doors.is_sawing(), "let go, and it stops")


## Many starts cost battery.
func _test_slips() -> void:
	await _at_doors()
	for i in 6:
		Input.action_press("interact")
		await _wait(30)
		Input.action_release("interact")
		await _wait(5)
	check(doors.used > 2.7 and doors.cut * FrontDoors.PER_BOARD < 0.9, "%.1f s of battery for %.1f s of cutting" % [doors.used, doors.cut * FrontDoors.PER_BOARD])
	for i in 5:
		await _board()
	check(doors.is_open and caught == 0, "still out, after %.1f s, with the nurse %.1f m from the turnstile" % [doors.used, nurse.way_left()])


## The battery runs out before the last board.
func _test_empty() -> void:
	await _at_doors()
	while doors.used < 20.0:
		Input.action_press("interact")
		await _wait(26)
		Input.action_release("interact")
		await _wait(3)
	Input.action_press("interact")
	await _until(func() -> bool: return caught > 0, 2400)
	Input.action_release("interact")
	check(not doors.is_open and caught == 1, "too many starts: %d boards, %.1f s" % [doors.down, doors.used])
	await _wait(200)
	check(not player.frozen and doors.used == 0.0 and not nurse.coming, "back at the start, as there was no save")


## With nothing done but standing there, a dead saw still ends it.
func _test_caught() -> void:
	await _at_doors()
	player.global_position = IN_CAR
	await _wait(30)
	check(SaveGame.exists(), "saved in the car")
	player.global_position = AT_DOORS
	await _look(Vector3(0, 1.4, 0.05))
	Input.action_press("interact")
	await _wait(5)
	Input.action_release("interact")
	doors.used = 17.9
	doors.down = 0
	Input.action_press("interact")
	await _wait(60)
	check(nurse.coming, "the nurse comes")
	doors.used = 39.5
	await _until(func() -> bool: return not doors.is_sawing(), 120)
	Input.action_release("interact")
	check(player.items.has(BoneSaw.EMPTY) and "dies" in _message(), _message())
	var id := level.get_instance_id()
	await _until(func() -> bool: return caught > 0, 1800)
	check(caught == 1 and player.frozen, "it walks on without the saw, and has him")
	await _until(func() -> bool: return current_scene != null and current_scene.get_instance_id() != id, 400)
	level = current_scene
	await _wait(20)
	var again: Player = level.get_node("Player")
	var other: FrontDoors = level.get_node("Lobby/Doors/MainDoors")
	check(again.global_position.distance_to(IN_CAR) < 0.5 and again.items.has(BoneSaw.FULL), "back in the car, with a full saw")
	check(other.grown and other.down == 0 and other.used == 0.0 and (level.get_node("Lobby/Doors/ToHallway") as DoubleDoor).is_open, "five boards again, and the way to the MRI is open")
	var again_tuner: MriTuner = level.get_node("Radiology/Console/Tuner")
	check(again_tuner.solved and again_tuner.powered and not again_tuner.holding, "the dials are kept")


## He walks off into the lobby with a dead saw.
func _test_away() -> void:
	await _at_doors()
	Input.action_press("interact")
	await _wait(5)
	doors.used = 17.9
	await _wait(60)
	doors.used = 39.5
	await _wait(60)
	Input.action_release("interact")
	player.global_position = Vector3(-5.5, 0.02, -4.5)
	await _until(func() -> bool: return caught > 0, 3000)
	check(caught == 1 and nurse.global_position.distance_to(Vector3(-5.5, 0, -4.5)) < 2.0, "it finds him there")


func _test_short() -> void:
	await _at_doors()
	player.items.erase(BoneSaw.FULL)
	await _use()
	check("takes a saw" in _message() and not doors.is_sawing(), _message())
	player.items.append(BoneSaw.EMPTY)
	await _use()
	check("no power" in _message(), _message())
	player.items.append(BoneSaw.FULL)
	player.global_position = Vector3(0, 0.02, -1.6)
	await _look(Vector3(0, 1.4, 0.05))
	await _use()
	check("Too far" in _message(), _message())
	tuner.stop()
	await _wait(400)
	player.global_position = AT_DOORS
	await _look(Vector3(0, 1.4, 0.05))
	await _use()
	check("too many" in _message() and not doors.is_sawing(), _message())


## Everybody has their own name on the tag, and nothing of the ending is saved.
func _test_saved() -> void:
	for id: String in ["lukas", "pedro", "jose"]:
		GameSession.selected_character = load(SaveGame.character_path(id))
		check(ending._players_name() == id.to_upper(), "the tag would say " + ending._players_name())
	GameSession.selected_character = null
	await _at_doors()
	player.global_position = IN_CAR
	await _wait(30)
	check(SaveGame.exists(), "saved in the car")
	var data := JSON.stringify(SaveGame.read())
	check(not "WayOut" in data and not "Exterior" in data, "nothing of the ending in the save")


func _until(done: Callable, most: int) -> int:
	var ticks := 0
	while not done.call() and ticks < most:
		await physics_frame
		ticks += 1
	if ticks == most:
		check(false, "waited too long")
	return ticks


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
			check(false, "reach %s, stands at %s" % [point, player.global_position])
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
