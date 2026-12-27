extends SceneTree
## Plays missions 1 to 6 without walking, up to the lantern on the third floor, and keeps what the lantern saves:
##   godot --headless --path . --fixed-fps 60 -s tools/build_third_floor_start.gd
## The main menu of a test build starts from it, see scripts/ui/main_menu.gd. Run it again after changing what the level saves.

const OUT := "res://maps/third_floor_start.json"
## Beside the lantern, looking at the doors of the west wing.
const WAKES := Vector3(-7.9, 8.02, -7.0)
const FACING := PI / 4.0

var level: Node3D
var player: Player
var failed := 0


func _initialize() -> void:
	change_scene_to_file("res://scenes/greybox.tscn")
	await _wait(60)
	level = current_scene
	player = level.get_node("Player")
	for enemy: String in ["Jose", "Nurse", "Stalker"]:
		level.get_node(enemy).process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("Jose").position.y = -20.0
	await _mission_1_to_4()
	await _mission_5()
	await _power()
	await _mission_6()
	await _third_floor()
	if failed == 0:
		var save := SaveGame.read()
		var file := FileAccess.open(OUT, FileAccess.WRITE)
		file.store_string(JSON.stringify(save, "\t", true) + "\n")
		file.close()
		print("wrote %s: %s" % [OUT, save.items])
	quit(failed)


func _mission_1_to_4() -> void:
	var lock: TimeLock = level.get_node("Emergency/TriageBooth/Cabinet")
	lock.set_hour(lock.hours[lock.right_color])
	lock.set_minute(lock.right_minute)
	lock.try_time()
	_expect(lock.solved, "mission 1")
	await _take("Emergency/TriageBooth/BoltCutters")
	await _open("Emergency/Quarantine/Doors")
	await _open("Hallway/Doors/FireDoors")
	await _open("Lobby/Doors/ToHallway")
	await _open("Lobby/Doors/ToWaitingRoom")
	var television: Television = level.get_node("WaitingRoom/Television/Set")
	television.insert(television.right_tape)
	television.tune(television.right_channel)
	television.play()
	_expect(television.solved, "mission 2")
	await _wait(60 * 12)
	await _take("WaitingRoom/CoinReturnKey")
	await _open("Pharmacy/CorridorDoor")
	var scale: Compound = level.get_node("Pharmacy/Counter/Compound")
	var left := scale.right_weight
	for i in Compound.WEIGHTS.size():
		if Compound.WEIGHTS[i] <= left:
			left -= Compound.WEIGHTS[i]
			scale.move_weight(i)
	scale.pour(scale.right_weight / Compound.PINCH)
	await _wait(5)
	scale.use_drawer()
	_expect(scale.solved, "mission 3")
	await _wait(60)
	await _take("Pharmacy/Counter/Compound/Drawer/Key")
	# Bolted from the inside.
	var staff_door: Node3D = level.get_node("Pharmacy/StaffDoor")
	player.global_position = staff_door.to_global(Vector3(0, 0, -1.2)) + Vector3.UP * 0.02
	await _open("Pharmacy/StaffDoor")
	await _open("Hallway/Doors/DiagnosticsDoors")
	await _take("Radiology/Film4")
	var films: XrayFilms = level.get_node("Radiology/Lightboxes/Puzzle")
	films.interact(player)
	await _leave_puzzle()
	for film in XrayFilms.FILMS:
		films.choose(film)
		films.move_film(-films.places[film])
		films.let_go()
	for digit: String in "%03d" % films.right_number:
		films.type_digit(int(digit))
	films.call_number()
	_expect(films.solved, "mission 4")
	await _take("Radiology/Key")
	await _wait(120)
	await _open("Pharmacy/Cage/Gate")
	await _take("Pharmacy/Cage/Keycard")


## Down the chute, and up again in the elevator.
func _mission_5() -> void:
	var laundry: LaundryRoom = level.get_node("LaundryRoom")
	laundry.hatch.interact(player)
	await _until(func() -> bool: return laundry.snapped and laundry.is_inside() and not player.frozen, "the fall into the laundry")
	var room: BoilerRoom = level.get_node("BoilerRoom")
	await _crank(room.generator)
	room.valves.read_plate()
	for i in 3:
		while room.valves.turns[i] < room.valves.answer[i]:
			room.valves.turn(i)
			await _wait(5)
	await _wait(60 * 6)
	_expect(room.valves.solved, "mission 5")
	for circuit: String in ["2F", "B1"]:
		room.grid.turn_on(circuit)
	room.elevator.call_button.pressed.emit(player)
	await _until(func() -> bool: return room.elevator.place == Elevator.At.BASEMENT and not room.elevator.moving, "the elevator comes")
	player.global_position = Elevator.MIDDLE + Vector3(0, -3.98, 0)
	await _wait(10)
	room.elevator.car_button.pressed.emit(player)
	await _until(func() -> bool: return room.elevator.place == Elevator.At.UPSTAIRS and not room.elevator.moving, "the elevator goes up")
	player.global_position = Vector3(5.6, 4.02, -5.6)
	await _until(func() -> bool: return room.elevator.spent and not room.elevator.moving, "the elevator sinks back")


## From the landing down through the card gate, for the fuse and the generator in the yard.
func _power() -> void:
	await _open("Lobby/GrandStair/FlightWest/CardGate")
	for door: String in ["Cafeteria/ToWaitingRoom", "Cafeteria/Kitchen/SwingDoors", "Cafeteria/Freezer/Door"]:
		await _open(door)
	await _take("Cafeteria/Fuse")
	(level.get_node("Emergency/FuseBox") as FuseBox).interact(player)
	await _wait(10)
	var yard: Yard = level.get_node("Yard")
	yard.doors.open(true)
	await _crank(yard.generator)
	_expect((level.get_node("Ward") as Ward).powered, "the ward has power")


func _mission_6() -> void:
	player.global_position = Vector3(5.6, 4.02, -5.6)
	await _open("Ward/Doors")
	var monitor: HeartMonitor = level.get_node("Room204/Bedside/MonitorB")
	while monitor.pulse != monitor.right_pulse():
		monitor.turn_pulse(1)
	while monitor.drip < monitor.right_drip():
		monitor.turn_drip(1)
	while monitor.drip > monitor.right_drip():
		monitor.turn_drip(-1)
	monitor.end_alarm()
	_expect(monitor.solved, "mission 6")
	var patients: Patients = level.get_node("Patients")
	patients.of("santos").wait_in_lobby()
	_expect(patients.safe() == 1, "the patient of room 204 is free")
	await _wait(90)
	await _take("Ward/ThirdFloorKey")
	_expect((level.get_node("Landing") as Landing).dark, "the landing is dark")
	await _open("Landing/ThirdFloorGate")


func _third_floor() -> void:
	var floor_3: ThirdFloor = level.get_node("ThirdFloor")
	player.global_position = Vector3(-5.0, 8.02, -4.0)
	floor_3.lever.interact(player)
	await _until(func() -> bool: return floor_3.doors.is_open and floor_3.gate.is_open, "the chair gives way")
	(level.get_node("Player/Lamp") as Lamp).charge = 1.0
	SaveGame.erase()
	player.global_position = WAKES
	player.rotation.y = FACING
	await _until(SaveGame.exists, "the lantern saves")


func _take(path: String) -> void:
	var thing: Pickup = level.get_node(path)
	_expect(thing.visible, path + " can be seen")
	thing.interact(player)
	await _wait(5)


## A Gate or a DoubleDoor, with what he carries.
func _open(path: String) -> void:
	var door := level.get_node(path)
	door.interact(player)
	await _wait(90)
	_expect(door.is_open, path + " opens")


func _crank(generator: Generator) -> void:
	Input.action_press("interact")
	generator.interact(player)
	await _until(func() -> bool: return generator.running, "%s runs" % level.get_path_to(generator))
	Input.action_release("interact")
	await _wait(60)


func _leave_puzzle() -> void:
	await _wait(10)
	if player.puzzle:
		(get_first_node_in_group("puzzle_frame") as PuzzleFrame).step_back()
	await _wait(10)


func _expect(true_now: bool, what: String) -> void:
	if not true_now:
		failed += 1
		printerr("FAIL  ", what)


func _until(done: Callable, what: String) -> void:
	for i in 60 * 40:
		if done.call():
			return
		await physics_frame
	_expect(false, what)


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame
