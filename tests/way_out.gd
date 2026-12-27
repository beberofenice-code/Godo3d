extends SceneTree
## The ending, sheet 01d, with real input: the five boards, what the saw wakes, the patients, and the ambulance.
##   godot --headless --path . --fixed-fps 60 -s tests/way_out.gd -- way
##   (parts: way, three, free, grabbed, turnstiles, fetch_touch, old_save, touch, slips, empty, caught, away, short, saved)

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
var patients: Patients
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
	patients = level.get_node("Patients")
	boilers = level.get_node("BoilerRoom")
	case_file = level.get_node("CaseFile")
	nurse.caught_player.connect(func() -> void: caught += 1)


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["way", "three", "free", "grabbed", "turnstiles", "fetch_touch", "old_save", "touch", "slips", "empty", "caught", "away", "short", "saved"]):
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
	for id: String in ["santos", "cruz", "vidal"]:
		patients.of(id).wait_in_lobby()
	# Pedro has called already.
	patients.has_called = true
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
	await _wait(190)
	check(exterior.visible, "the doors stand open")
	# Row by row: turn and size, with the middle in the fourth place.
	var rows := (exterior.get_node("Boarding") as MultiMeshInstance3D).multimesh.buffer
	var boards_out := range(0, rows.size(), 12).filter(func(i: int) -> bool: return absf(rows[i + 3]) > 9.9 or rows[i + 11] > 0.3)
	check(boards_out.size() == 22 and rows.size() == 22 * 12, "no board of the front hangs inside")
	check(exterior.walking and exterior.ambulance.here and exterior.pedro.visible and "PEDRO: There you are" in _message(), _message())
	check("(0 of 3)" in player.hud.goal.goal, player.hud.goal.goal)
	var gone := nurse.global_position
	var jose: Jose = level.get_node("Jose")
	jose.process_mode = Node.PROCESS_MODE_INHERIT
	jose.sleep(true)
	jose.caught_player.connect(func() -> void: caught += 1)
	for id: String in ["santos", "cruz", "vidal"]:
		await _fetch(id)
	check(nurse.global_position == gone, "the nurse has not moved")
	check(exterior.hunted and caught == 0, "Dr. Jose walked round in there, and did not get him")
	check(patients.all_aboard() and exterior.windows_lit == 9 and "Get into" in player.hud.goal.goal, "everybody is in: " + player.hud.goal.goal)
	await _get_in()
	check(exterior.ended and not exterior.walking and player.frozen, "off they go")
	await _wait(200)
	check(not jose.away and jose.still and jose.global_position.distance_to(Exterior.LOOKS_AFTER) < 0.1 and jose._lamp.visible, "Dr. Jose stands in the doors and looks after them")
	check(player.global_position.distance_to(exterior.ambulance.global_position) < 1.0 and player.rotation.y == 0.0, "he sits in the back and sees it")
	check(patients.of("santos").global_position.distance_to(exterior.ambulance.global_position) < 2.0, "the patients ride along")
	check(exterior.windows_lit == exterior._order.size(), "all the windows are lit")
	await _until(func() -> bool: return ending.visible, 500)
	check(exterior.ambulance.position.z > Exterior.GATE + 3.0, "through the gate, to %.0f m" % exterior.ambulance.position.z)
	check(case_file.solved.has(10), "mission 10 is solved")
	await _key(KEY_ESCAPE)
	check(not paused, "no pause menu any more")
	await _until(func() -> bool: return ending.clip != null and ending.clip.running, 600)
	check(Progress.has_finished("lukas") and ending.clip.teller == "cruz", "the clip plays, and Cruz tells it")
	await _key(KEY_ESCAPE)
	check(ending.clip.skipped and not paused, "he does not want to see it again")
	await _until(func() -> bool: return ending.over, 1900)
	check(ending.rows == PackedStringArray(["R. SANTOS", "L. CRUZ", "E. VIDAL"]) and ending.get_node("%Names").text == "R. SANTOS\nL. CRUZ\nE. VIDAL\n", "the log says " + ", ".join(ending.rows))
	check(ending.get_node("%Name").text == "LUKAS", "brought out by " + ending.name_shown)
	check(ending.get_node("%Black").visible and Progress.has_finished("lukas"), "black, and finished as Lukas")
	await _until(func() -> bool: return ending.get_node("%End").visible, 300)
	await _key(KEY_SPACE)
	await _wait(20)
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/ui/main_menu.tscn", "back at the main menu")


## Three of them wait in the lobby, the doors are open, and he stands in them.
func _open(who := ["santos", "cruz", "vidal"]) -> Jose:
	var jose: Jose = level.get_node("Jose")
	for id: String in who:
		patients.of(id).wait_in_lobby()
	jose.caught_player.connect(func() -> void: caught += 1)
	jose.sleep(true)
	player.global_position = AT_DOORS
	doors._open()
	await _wait(150)
	return jose


## Out of his sight, through the turnstile to the west wall, and back to the ambulance with one of them.
func _fetch(id: String) -> void:
	var one := patients.of(id)
	await _go([Vector2(0, 0.6), Vector2(0, -0.6), Vector2(-1.25, -0.95)])
	if exterior.hunted:
		await _until(_is_clear, 3000)
	await _go([Vector2(-1.25, -2.6), Vector2(-5.9, one.global_position.z)], 1)
	await _look(one.global_position + Vector3.UP * 0.5)
	check(player.interaction_target() == one and "Take" in one.get_prompt(player), "%s: %s" % [id, one.get_prompt(player)])
	await _use()
	check(one.state == Patient.State.FOLLOWING and patients.led_by(player) == one, "%s comes along" % id)
	await _go([Vector2(-3.0, -2.7), Vector2(-1.25, -2.6), Vector2(-1.25, -0.95), Vector2(0, -0.6), Vector2(0, 0.6), Vector2(0, 5.2)], 1)
	await _until(func() -> bool: return one.state == Patient.State.ABOARD, 900)
	check(one.global_position.distance_to(exterior.ambulance.global_position) < 2.5, "%s sits in the ambulance: %s" % [id, _message()])


## Dr. Jose is on the other side of the desk, and looks away.
func _is_clear() -> bool:
	var jose: Jose = level.get_node("Jose")
	return jose.state == Hunter.State.PATROL and jose.global_position.z < -7.0 and jose.global_position.x > 0.5


func _get_in() -> void:
	await _go([Vector2(0, 6.3)])
	await _look(exterior.ambulance.step().origin + Vector3.UP * 0.8)
	check(player.interaction_target() == exterior.ambulance and exterior.ambulance.get_prompt(player) == "Get in", "at the back: " + exterior.ambulance.get_prompt(player))
	await _use()


## Nobody opens the doors for himself alone.
func _test_three() -> void:
	await _at_doors()
	for id: String in ["santos", "cruz", "vidal"]:
		patients.of(id).state = Patient.State.BOUND
	patients.of("cruz").wait_in_lobby()
	check(doors.get_prompt(player) != "Hold to saw", "with one only: " + doors.get_prompt(player))
	await _use()
	check("Not without the patients. 2 more are" in _message() and not doors.is_sawing(), _message())
	await _wait(35)
	check("room 204" in player.hud.goal.goal, player.hud.goal.goal)
	patients.of("santos").wait_in_lobby()
	await _wait(35)
	check("padded cell" in player.hud.goal.goal, player.hud.goal.goal)
	patients.of("vidal").wait_in_lobby()
	check(doors.get_prompt(player) == "Hold to saw", "with three: " + doors.get_prompt(player))
	patients.has_called = false
	await _until(func() -> bool: return "PEDRO: Hello?" in _message(), 400)
	await _until(func() -> bool: return "I am on my way" in _message(), 500)
	await _until(func() -> bool: return "The log said four" in _message(), 500)
	check(patients.has_called, "Pedro has called")


## Each one where he is tied up: hold, let go, hold on, and once nobody looks he is in the lobby.
func _test_free() -> void:
	_put_jose_away()
	for path: String in ["Nurse", "Stalker"]:
		level.get_node(path).process_mode = Node.PROCESS_MODE_DISABLED
	var spots := {"santos": Vector3(29.4, 4.05, -5.0), "cruz": Vector3(-22.4, 8.05, -4.6), "vidal": Vector3(-13.4, 8.05, -3.7), "ocampo": Vector3(35.6, -3.95, -9.0)}
	for id: String in spots:
		var one := patients.of(id)
		player.global_position = spots[id]
		await _wait(5)
		await _look(one.get_node("Collision").global_position)
		check(player.interaction_target() == one and "Hold" in one.get_prompt(player), "%s: %s" % [id, one.get_prompt(player)])
		if id == "ocampo":
			check(not one._body.visible, "nobody to be seen, only a drawer")
			await _until(func() -> bool: return "Three knocks" in _message() or one._has_knocked, 500)
		Input.action_press("interact")
		await _wait(60)
		Input.action_release("interact")
		await _wait(5)
		check(not one.is_safe() and one.loosened > 0.3 and one.short_name() + ":" in _message(), "%.0f %% loose. %s" % [100.0 * one.loosened, _message()])
		Input.action_press("interact")
		await _until(one.is_safe, 200)
		Input.action_release("interact")
		await _wait(60)
		check(one.state == Patient.State.FREE and one._shape.height > 1.5 and one._body.visible, "%s stands: %s" % [id, _message()])
		check(absf(fposmod(one.global_position.y + 0.02, 4.0)) < 0.05, "on the floor, %.2f" % one.global_position.y)
		await _wait(150)
		check("%d of 3" % patients.safe() in _message() or "three" in _message() or "all four" in _message(), _message())
		player.global_position = Vector3(0, 0.02, 30)
		await _wait(5)
		check(one.state == Patient.State.WAITING and one.global_position.distance_to(one.lobby_at) < 0.01, "%s waits in the lobby" % id)
	check(patients.safe() == 4 and patients.names().size() == 4, "all four")
	player.global_position = Vector3(-5.9, 0.02, -2.7)
	await _look(patients.of("santos").global_position + Vector3.UP * 0.5)
	await _use()
	check("SANTOS:" in _message() and patients.led_by(player) == null, _message())


## He gets him in the lobby. Who is in the ambulance stays there, and the one behind him has run back.
func _test_grabbed() -> void:
	var jose := await _open()
	await _fetch("santos")
	check(not exterior.hunted, "nobody yet")
	await _go([Vector2(0, 0.6), Vector2(0, -0.6), Vector2(-1.25, -0.95), Vector2(-1.25, -2.7), Vector2(-5.9, -3.9)], 1)
	await _until(func() -> bool: return exterior.hunted, 120)
	check(jose.loose and not jose.away and not jose.asleep and jose.hunt_speed < player.walk_speed and "side door" in _message(), _message())
	await _look(patients.of("cruz").global_position + Vector3.UP * 0.5)
	await _use()
	check(patients.led_by(player) == patients.of("cruz"), "he has taken the next one's hand")
	await _look(jose.global_position + Vector3.UP)
	var id := level.get_instance_id()
	await _until(func() -> bool: return player.frozen, 1500)
	check(jose.holds, "and stands there too long")
	await _until(func() -> bool: return not player.frozen, 600)
	check(is_instance_valid(level) and level.get_instance_id() == id and exterior.walking and not exterior.hunted and jose.away, "he does not have to saw again: " + _message())
	check(player.global_position.distance_to(Exterior.BEGINS_AGAIN) < 0.5, "he stands outside")
	check(patients.of("santos").state == Patient.State.ABOARD and patients.of("cruz").state == Patient.State.WAITING and patients.of("cruz").global_position == patients.of("cruz").lobby_at, "one is in, and the other has run back")
	await _wait(150)
	check(jose.away, "nobody comes while he is outside")
	await _go([Vector2(0, 0.6), Vector2(0, -0.6), Vector2(-1.25, -0.95), Vector2(-1.25, -2.7)], 1)
	await _until(func() -> bool: return exterior.hunted, 200)
	check(not jose.away and jose.global_position.distance_to(Exterior.COMES_IN) < 1.0, "and then he is there again")
	for door in way_out.side_doors:
		if door.is_open:
			await _wait(130)
		check(not door.is_open, "%s is shut behind him" % door.name)


## The turnstiles stop him, wherever the player stands beyond them, and he goes on with his round.
func _test_turnstiles() -> void:
	var jose := await _open()
	exterior.break_in()
	player.global_position = Vector3(0, 0.02, -1.0)
	var most := -INF
	var went := {}
	for i in 2400:
		await physics_frame
		most = maxf(most, jose.global_position.z)
		went[Vector2i((jose.global_position / 3.0).floor().x, (jose.global_position / 3.0).floor().z)] = true
		if i % 400 == 0:
			player.global_position = Vector3([-1.25, 0.0, 1.15][i / 400 % 3], 0.02, [-1.2, -0.7][i / 400 % 2])
			player.flashlight.visible = i % 800 == 0
	check(most < -1.9 and caught == 0 and not player.frozen, "in 40 s he came no nearer than z %.2f" % most)
	check(went.size() >= 8, "and he walked round, over %d squares of the lobby" % went.size())
	player.global_position = Vector3(0, 0.02, 44.2)
	_face(Vector3(0, 1.6, 60))
	Input.action_press("move_forward")
	await _wait(60)
	Input.action_release("move_forward")
	check(player.global_position.z < Exterior.GATE + 0.2 and "Not on foot" in _message(), "and nobody walks away: " + _message())


## The same with thumbs, and the fourth one too.
func _test_fetch_touch() -> void:
	player.hud.touch.switch_on(true)
	await _open(["santos", "cruz", "vidal", "ocampo"])
	var use := player.hud.touch.button_position("interact")
	for id: String in ["santos", "cruz", "vidal", "ocampo"]:
		var one := patients.of(id)
		player.global_position = Vector3(-5.9, 0.02, one.global_position.z)
		await _look(one.global_position + Vector3.UP * 0.5)
		await _finger(true, use)
		await _finger(false, use)
		await _wait(5)
		check(patients.led_by(player) == one, "a tap, and %s comes along" % id)
		exterior.hunted = true
		player.global_position = Vector3(0, 0.02, 5.2)
		await _until(func() -> bool: return one.state == Patient.State.ABOARD, 900)
	check(patients.all_aboard() and patients.aboard() == 4, "all four are in: " + _message())
	player.global_position = Vector3(0, 0.02, 6.3)
	await _look(exterior.ambulance.step().origin + Vector3.UP * 0.8)
	await _finger(true, use)
	await _finger(false, use)
	await _wait(5)
	check(exterior.ended and not player.hud.touch.visible, "off they go, and the buttons are gone")


## A save of a game from before the patients.
func _test_old_save() -> void:
	patients.catch_up({"santos": true, "vidal": false, "cruz": true})
	check(patients.safe() == 2 and patients.is_safe("cruz") and not patients.is_safe("vidal"), "who he has passed is safe")
	var state := patients.save_state()
	check(state == {"santos": true, "cruz": true, "vidal": false, "ocampo": false, "called": false}, "saved as %s" % state)
	patients.of("ocampo").walk_behind(1)
	check(patients.save_state().ocampo, "on the way counts as free")
	patients.load_state(state)
	patients.catch_up({"vidal": true})
	check(not patients.is_safe("vidal"), "a save that knows them is left alone")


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


## Everybody has their own name on the page, and nothing of the ending is saved.
func _test_saved() -> void:
	for id: String in ["lukas", "pedro", "jose"]:
		GameSession.selected_character = load(SaveGame.character_path(id))
		check(ending._players_name() == id.to_upper(), "the page would say " + ending._players_name())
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

func _go(points: Array[Vector2], rests := 15) -> void:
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
	await _wait(rests)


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
