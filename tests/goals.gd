extends SceneTree
## The goal line: plays the whole story in steps and checks that it always says the right thing, that hint and answer come
## when they should, and that every text fits on a phone.
##   godot --headless --path . --fixed-fps 60 -s tests/goals.gd -- mission_1
##   (parts: mission_1, first_floor, second_floor, third_floor, morgue, ending, hints, puzzles, other_order, saved, basement, places)

## A phone, and the narrowest screen.
const SCREENS: Array[Vector2i] = [Vector2i(1600, 720), Vector2i(1280, 720)]
## No hint is longer than this one.
const LONGEST := "Through the steel doors on the third floor, across from the bars. If the bars are shut: down the stairs by the padded cell, through the red doors, up the main stairs."

var level: Node
var player: Player
var goals: Goals
var line: GoalLine
var frame: PuzzleFrame
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://goals_test_%d.json" % OS.get_process_id()
	Progress.path = "user://goals_test_%d.cfg" % OS.get_process_id()
	SaveGame.erase()
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["mission_1", "first_floor", "second_floor", "third_floor", "morgue", "ending", "hints", "puzzles", "other_order", "saved", "basement", "places"]):
		await _load()
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	Progress.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _load() -> void:
	if level:
		level.queue_free()
		await process_frame
	_find(load("res://scenes/greybox.tscn").instantiate())
	root.add_child(level)
	current_scene = level
	await _wait(10)
	_put_enemies_away()


func _find(new_level: Node) -> void:
	level = new_level
	player = level.get_node("Player")
	goals = level.get_node("Goals")
	frame = level.get_node("PuzzleFrame")


func _put_enemies_away() -> void:
	line = player.hud.goal
	for enemy: String in ["Jose", "Nurse", "Stalker"]:
		level.get_node(enemy).process_mode = Node.PROCESS_MODE_DISABLED
		level.get_node(enemy).position.y = -30.0


func _test_mission_1() -> void:
	var lock: TimeLock = level.get_node("Emergency/TriageBooth/Cabinet")
	var color := TimeLock.COLORS[lock.right_color]
	await _expect("log", "ambulance log")
	check(line.mission == 1 and line.visible and (line.get_node("Goal/Row/Mission") as Label).text == "M01", "it is there from the start")
	lock.tags[(lock.right_color + 1) % 4].interact(player)
	await _expect("log")
	lock.log_note.interact(player)
	await _expect("tag_and_clock", color + " tag")
	check(goals.step.hint.contains(color + " is the " + Goals.TAG_PLACES[lock.right_color]), goals.step.hint)
	lock.ward_clock.interact(player)
	await _expect("tag", color)
	lock.tags[lock.right_color].interact(player)
	await _expect("lock")
	check(str(lock.right_minute) in goals.step.hint and str(lock.hours[lock.right_color]) in goals.step.hint, goals.step.hint)
	player.global_position = Vector3(34.3, 0.02, -9.05)
	await _wait(5)
	lock.interact(player)
	await _wait(20)
	check(frame.is_open() and not line.visible, "at the lock the line of the HUD is gone")
	check((frame.get_node("%Goal") as Label).text == line.goal, "the frame has it: " + (frame.get_node("%Goal") as Label).text)
	Goals.waited["lock"] = Difficulty.of("hint")
	await _wait(5)
	check((frame.get_node("%Goal") as Label).text.begins_with("HINT: Hour hand"), (frame.get_node("%Goal") as Label).text)
	lock.set_hour(lock.hours[lock.right_color])
	lock.set_minute(lock.right_minute)
	lock.try_time()
	await _expect("cutters")
	check((frame.get_node("%Goal") as Label).text == line.goal and line.help == "", "solved: the next goal, and no hint")
	await _leave_puzzle()
	check(line.visible, "back on the HUD")
	await _take("Emergency/TriageBooth/BoltCutters")
	await _expect("chain", "red EXIT doors")
	await _open("Emergency/Quarantine/Doors")
	await _expect("lobby")


func _test_first_floor() -> void:
	await _through_1()
	await _expect("lobby")
	check(line.mission == 2, "mission 2 begins")
	await _open("Hallway/Doors/FireDoors")
	await _expect("lobby")
	await _open("Lobby/Doors/ToHallway")
	await _expect("waiting_room")
	await _open("Lobby/Doors/ToWaitingRoom")
	await _expect("tv_notes")
	var television: Television = level.get_node("WaitingRoom/Television/Set")
	television.tape_note.interact(player)
	await _expect("channel_note")
	television.channel_note.interact(player)
	await _expect("tv", "tape %d on the TV at %.1f" % [television.right_tape, television.right_channel / 10.0])
	television.insert(television.right_tape)
	television.tune(television.right_channel)
	television.play()
	await _expect("coin_return")
	await _take("WaitingRoom/CoinReturnKey")
	await _expect("corridor")
	await _open("Pharmacy/CorridorDoor")
	await _expect("shutter")
	check(line.mission == 3, "mission 3 begins")
	player.global_position = Vector3(-29.5, 0.02, -10.5)
	await _expect("rx_and_code")
	var scale: Compound = level.get_node("Pharmacy/Counter/Compound")
	scale.word_note.interact(player)
	await _expect("rx")
	scale.weight_note.interact(player)
	await _expect("scale")
	check(str(scale.right_weight) in goals.step.answer and not str(scale.right_weight) in goals.step.hint, goals.step.hint + " / " + goals.step.answer)
	_weigh(scale)
	await _wait(5)
	scale.use_drawer()
	await _expect("drawer")
	await _wait(60)
	await _take("Pharmacy/Counter/Compound/Drawer/Key")
	await _expect("staff_door")
	player.global_position = (level.get_node("Pharmacy/StaffDoor") as Node3D).to_global(Vector3(0, 0, -1.2)) + Vector3.UP * 0.02
	await _open("Pharmacy/StaffDoor")
	await _expect("diagnostics")
	await _open("Hallway/Doors/DiagnosticsDoors")
	await _expect("lightbox")
	check(line.mission == 4, "mission 4 begins")
	var films: XrayFilms = level.get_node("Radiology/Lightboxes/Puzzle")
	player.global_position = Vector3(16.8, 0.02, -13.6)
	await _wait(3)
	films.interact(player)
	await _leave_puzzle()
	await _expect("film_4")
	await _take("Radiology/Film4")
	await _expect("film_back")
	films.interact(player)
	await _leave_puzzle()
	await _expect("films")
	for film in XrayFilms.FILMS:
		films.choose(film)
		films.move_film(-films.places[film])
		films.let_go()
	await _expect("number")
	for digit: String in "%03d" % films.right_number:
		films.type_digit(int(digit))
	films.call_number()
	await _expect("magnet")
	await _take("Radiology/Key")
	await _expect("cage")
	await _wait(120)
	await _open("Pharmacy/Cage/Gate")
	await _expect("keycard")
	await _take("Pharmacy/Cage/Keycard")
	await _expect("hatch", "laundry hatch")
	(level.get_node("LaundryRoom") as LaundryRoom).hatch.interact(player)
	await _until(func() -> bool: return (level.get_node("LaundryRoom") as LaundryRoom).snapped, "he has fallen")
	await _expect("generator")


func _test_second_floor() -> void:
	await _through_1()
	var laundry: LaundryRoom = level.get_node("LaundryRoom")
	laundry.loose = true
	laundry.snapped = true
	player.global_position = Vector3(14.0, -3.98, -7.0)
	await _expect("generator")
	check(line.mission == 5, "mission 5")
	var room: BoilerRoom = level.get_node("BoilerRoom")
	room.generator.run()
	await _expect("valves", "200 PSI")
	for i in 3:
		while room.valves.turns[i] < room.valves.answer[i]:
			room.valves.turn(i)
			await _wait(5)
	await _expect("board")
	room.grid.turn_on("2F")
	await _expect("board")
	room.grid.turn_on("B1")
	await _expect("elevator")
	room.elevator.call_button.pressed.emit(player)
	await _until(func() -> bool: return room.elevator.place == Elevator.At.BASEMENT and not room.elevator.moving, "the elevator comes")
	player.global_position = Elevator.MIDDLE + Vector3(0, -3.98, 0)
	await _wait(10)
	room.elevator.car_button.pressed.emit(player)
	await _until(func() -> bool: return room.elevator.place == Elevator.At.UPSTAIRS and not room.elevator.moving, "the elevator goes up")
	await _expect("room_204")
	check(line.mission == 6, "mission 6")
	player.global_position = Vector3(5.6, 4.02, -5.6)
	await _until(func() -> bool: return room.elevator.spent and not room.elevator.moving, "the elevator sinks back")
	await _expect("room_204")
	var monitor: HeartMonitor = level.get_node("Room204/Bedside/MonitorB")
	monitor.interact(player)
	await _expect("fuse_box")
	# All the way down there he still knows what he is looking for.
	player.global_position = Vector3(40.0, 0.02, -7.5)
	var box: FuseBox = level.get_node("Emergency/FuseBox")
	box.interact(player)
	await _expect("fuse", "cafeteria freezer")
	await _take("Cafeteria/Fuse")
	await _expect("fuse_in")
	box.interact(player)
	await _expect("yard")
	(level.get_node("Yard") as Yard).generator.run()
	await _expect("order")
	monitor.order.interact(player)
	await _expect("iv_chart")
	monitor.chart.interact(player)
	await _expect("monitor")
	check(goals.step.answer.begins_with("Pulse %d, drip %d" % [monitor.right_pulse(), monitor.right_drip()]), goals.step.answer)
	_end_alarm(monitor)
	await _expect("free_santos", "room 204")
	_free("santos")
	await _expect("key_3f")
	await _wait(90)
	await _take("Ward/ThirdFloorKey")
	await _expect("stairs")
	await _open("Landing/ThirdFloorGate")
	await _expect("lever")
	check(line.mission == 7, "mission 7")


func _test_third_floor() -> void:
	await _to_third_floor()
	await _expect("lever")
	var floor_3: ThirdFloor = level.get_node("ThirdFloor")
	floor_3.lever.interact(player)
	await _until(func() -> bool: return floor_3.doors.is_open and floor_3.gate.is_open, "the chair gives way")
	await _expect("childrens_room")
	player.global_position = Vector3(-14.0, 8.02, -9.0)
	floor_3.gate.close()
	await _expect("childrens_room")
	player.global_position = Vector3(2.0, 8.02, -6.0)
	await _expect("lever")
	floor_3.gate.open(true)
	var tape: CassettePlayer = level.get_node("ChildrensRoom/Tray/Cassette")
	player.global_position = Vector3(-24.0, 4.02, -9.3)
	await _expect("childrens_room")
	player.global_position = Vector3(-26.6, 4.02, -9.3)
	await _expect("chalk")
	tape.marks.interact(player)
	await _expect("lullaby")
	check("%+d %%" % (tape.right_speed * 2) in goals.step.answer and CassettePlayer.ANIMALS[tape.song[3]] in goals.step.answer, goals.step.answer)
	_play_lullaby(tape)
	await _expect("drawing")
	await _wait(200)
	tape.niche.interact(player)
	await _expect("cell")
	check(line.mission == 8, "mission 8")
	var cell: PaddedCell = level.get_node("PaddedCell")
	cell.torn = true
	cell._show_wall()
	await _expect("marks")
	cell.marks.interact(player)
	await _expect("free_vidal", "padded cell")
	_free("vidal")
	await _expect("rose")
	var rose: RoseWindow = level.get_node("Chapel/Window/Rose")
	check("Outer ring %d stops, middle %d, inner %d" % rose.right in goals.step.answer, goals.step.answer)
	_turn_rose(rose)
	await _expect("free_cruz", "chapel")
	_free("cruz")
	await _expect("surgery")
	check(line.mission == 9, "mission 9")
	var suite: SurgerySuite = level.get_node("SurgerySuite")
	player.global_position = Vector3(20.4, 8.02, -8.4)
	await _until(func() -> bool: return suite.holds, "it wakes")
	await _expect("chute")
	player.global_position = Vector3(17.0, 8.02, -8.2)
	await _wait(5)
	suite.hatch.interact(player)
	await _until(func() -> bool: return (level.get_node("LaundryRoom") as LaundryRoom).clear and not player.frozen, "he has fallen")
	await _expect("morgue")


func _test_morgue() -> void:
	await _to_the_morgue()
	await _expect("morgue", "drawer 14")
	player.global_position = Vector3(33.0, -3.98, -3.0)
	await _expect("facts")
	var morgue: Morgue = level.get_node("Morgue")
	var report := morgue.report
	report.board.interact(player)
	await _expect("", "time of death and the heart weight")
	report.organ_scale.interact(player)
	await _expect("", "find the time of death")
	check(not "case log" in goals.step.hint and "toe tag" in goals.step.hint, goals.step.hint)
	report.tag.interact(player)
	await _expect("report")
	for gap in 3:
		for digit: String in report.right[gap]:
			report.type(gap, int(digit))
	report.file()
	await _expect("note")
	await _wait(60)
	report.note.interact(player)
	await _expect("saw")
	await _take("Morgue/BoneSaw")
	await _expect("stair_key")
	await _take("Morgue/StairKey")
	await _expect("hide")
	check(line.tag == "HINT" and line.help != "", "no time to lose: the hint is there at once")
	morgue.drawer.interact(player)
	await _until(func() -> bool: return player.hidden_in != null, "in the drawer")
	await _expect("stay")
	morgue.visitor.go()
	morgue.visitor.state = MorgueVisitor.State.AWAY
	await _expect("west_door")
	check(line.mission == 10 and line.help == "", "mission 10")


func _free(id: String) -> void:
	(level.get_node("Patients") as Patients).of(id).wait_in_lobby()


func _test_ending() -> void:
	await _to_the_morgue()
	var room: BoilerRoom = level.get_node("BoilerRoom")
	var laundry: LaundryRoom = level.get_node("LaundryRoom")
	laundry.west_door.sawing.done.emit(player)
	player.items.assign([BoneSaw.EMPTY])
	await _expect("charger")
	room.charger.interact(player)
	await _expect("charging")
	await _until(func() -> bool: return room.charger.charge == 1.0, "the saw is full")
	await _expect("charged")
	room.charger.interact(player)
	await _expect("levers_2", "levers 1F and 3F")
	var levers := {}
	for lever: BreakerLever in room.levers:
		levers[lever.circuit] = lever
	levers["1F"].cut_to(1.0)
	await _expect("levers_1", "lever 3F")
	levers["3F"].cut_to(1.0)
	await _expect("throw", "B1 and 1F")
	player.global_position = Vector3(-10.9, -3.98, -8.2)
	room.valves.solved = true
	room.grid.turn_on("B1")
	room.grid.turn_on("1F")
	room.crawl.start()
	await _expect("run", "RUN")
	check(line.tag == "HINT", "the way is there at once")
	room.crawl.seal()
	room.crawl.escaped.emit()
	player.global_position = Vector3(-5.0, -3.98, -8.2)
	await _expect("ride")
	room.elevator.load_state({"moved": true, "spent": true, "lobby": true})
	player.global_position = Vector3(-1.1, 0.02, -10.9)
	await _expect("tone")
	room.grid.turn_off("1F")
	await _expect("circuit")
	room.grid.turn_on("1F")
	await _expect("tone")
	var tuner: MriTuner = level.get_node("Radiology/Console/Tuner")
	check("%.1f Hz" % (tuner.right_frequency / 10.0) in goals.step.answer, goals.step.answer)
	tuner.frequency = tuner.right_frequency
	tuner.strength = tuner.right_strength
	tuner.send()
	await _expect("boards")
	check("60 seconds" in line.help, line.help)
	tuner.stop()
	await _expect("tone")
	tuner.send()
	var doors: FrontDoors = level.get_node("Lobby/Doors/MainDoors")
	await _until(doors.is_free, "the growth lets go")
	player.global_position = Vector3(0, 0.02, -0.75)
	player.rotation.y = PI
	await _wait(20)
	Input.action_press("interact")
	doors.interact(player)
	await _wait(60)
	await _expect("boards")
	doors.cut = 0.99
	for i in 4:
		await _until(func() -> bool: return doors.down == i + 1, "board %d" % (i + 1))
		doors.cut = 0.99
	await _until(func() -> bool: return doors.is_open, "the doors")
	Input.action_release("interact")
	await _wait(150)
	await _expect("evacuate", "(0 of 3)")
	var patients: Patients = level.get_node("Patients")
	var exterior: Exterior = level.get_node("Exterior")
	for id: String in ["santos", "cruz", "vidal"]:
		patients.follow(id, 1)
		await _expect("lead", patients.of(id).title)
		player.global_position = Vector3(0, 0.02, 5.2)
		await _until(func() -> bool: return patients.of(id).state == Patient.State.ABOARD, id + " is in")
	await _expect("get_in", "Get into")
	exterior.drive()
	await _wait(30)
	check(goals.step == null and line.goal == "" and not (line.get_node("Goal") as Control).visible, "once they drive it is over")


## Back down by the chute after the boiler run, with or without the key of the stair.
func _test_basement() -> void:
	await _to_the_morgue()
	var room: BoilerRoom = level.get_node("BoilerRoom")
	var morgue: Morgue = level.get_node("Morgue")
	room.grid.turn_on("B1")
	room.crawl.seal()
	room.crawl.escaped.emit()
	room.elevator.load_state({"moved": true, "spent": true, "lobby": true})
	player.items.assign(["keycard", "key_3f", BoneSaw.FULL, "battery"])
	player.global_position = Vector3(32.4, -3.98, -4.3)
	await _expect("stair_key_10", "stair key from drawer 14")
	check("drawer 04" in goals.step.hint, goals.step.hint)
	await _take("Morgue/StairKey")
	await _expect("hide", "drawer 04")
	morgue.visitor._enter(MorgueVisitor.State.AWAY)
	await _expect("stairs_up", "stairs")
	player.global_position = Vector3(12, 0.02, -9)
	await _expect("circuit", "1F")
	player.global_position = Vector3(23.2, -3.98, -3.1)
	player.items.erase("key_stair")
	(level.get_node("LaundryRoom/Stair/Gate") as Gate).open(true)
	await _expect("stairs_up", "stairs")


## Every step that says to go somewhere has a place on the map, and he can stand near it.
func _test_places() -> void:
	var ids := {}
	var says := RegEx.create_from_string("Step\\.new\\(\"([^\"]+)\"")
	for found in says.search_all(FileAccess.get_file_as_string("res://scripts/goals.gd")):
		ids[found.get_string(1)] = true
	check(ids.size() > 70, "%d steps" % ids.size())
	var none := ids.keys().filter(func(id: String) -> bool: return GoalPlaces.of(id + ("room" if id == "facts_" else "")).is_empty())
	none.sort()
	check(none == ["get_in", "lead"], "only outside there is no map: %s" % [none])
	check(GoalPlaces.of("facts_room_heart weight").size() == 2 and GoalPlaces.of("levers_2").size() == 1, "two facts, two places")
	var space := player.get_world_3d().direct_space_state
	for id: String in GoalPlaces.PLACES:
		for at: Vector3 in GoalPlaces.PLACES[id]:
			check(Hud.room_at(at + Vector3.UP * 0.1) != "OUTSIDE" or id == "yard", "%s is in a room: %s" % [id, Hud.room_at(at + Vector3.UP * 0.1)])
			var stands := false
			for ring: float in [0.0, 0.6, 1.0, 1.4]:
				for i in 8:
					var foot := at + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0) * ring
					var body := PhysicsShapeQueryParameters3D.new()
					body.shape = CapsuleShape3D.new()
					(body.shape as CapsuleShape3D).radius = 0.28
					(body.shape as CapsuleShape3D).height = 1.05
					body.transform.origin = foot + Vector3.UP * 0.62
					body.collision_mask = 1
					stands = stands or space.intersect_shape(body, 1).is_empty()
			check(stands, "and he can stand beside it")
	for view_floor in 4:
		check(MapView.FLOORS[view_floor].get_size() == MapView.AREA.size * 10.0, "the picture of floor %d has the right size" % view_floor)


func _test_hints() -> void:
	await _expect("log")
	check(line.help == "", "no hint at first")
	Goals.waited["log"] = Difficulty.of("hint") - 1.0
	await _wait(30)
	check(line.help == "", "none after 119 s")
	await _wait(40)
	check(line.tag == "HINT" and line.help == goals.step.hint and (line.get_node("Help") as Control).visible, "after 2 minutes: " + line.help)
	player.heart.hunted = true
	player.heart.set_process(false)
	player.heart.set_physics_process(false)
	await _wait(3)
	check(line.help == "" and line.goal != "", "not while he is hunted")
	var before: float = Goals.waited["log"]
	await _wait(60)
	check(Goals.waited["log"] == before, "and the time stands still")
	player.heart.hunted = false
	player.heart.set_process(true)
	player.heart.set_physics_process(true)
	await _wait(3)
	check(line.help != "", "then it is back")
	paused = true
	await _wait(60)
	check(Goals.waited["log"] < before + 1.0, "nor does it run in the pause menu")
	paused = false
	var lock: TimeLock = level.get_node("Emergency/TriageBooth/Cabinet")
	lock.log_note.interact(player)
	await _wait(20)
	check(line.help == "" and Goals.waited["tag_and_clock"] < 1.0, "progress puts it away")
	# A step with an answer.
	await _through_1()
	for door: String in ["Hallway/Doors/FireDoors", "Lobby/Doors/ToHallway", "Lobby/Doors/ToWaitingRoom", "Pharmacy/CorridorDoor"]:
		level.get_node(door).open(true)
	var scale: Compound = level.get_node("Pharmacy/Counter/Compound")
	scale.word_note.interact(player)
	scale.weight_note.interact(player)
	await _expect("scale")
	player.global_position = Vector3(-28.8, 0.02, -9.6)
	await _wait(3)
	scale.interact(player)
	await _wait(20)
	Goals.waited["scale"] = Difficulty.of("hint") - 0.5
	await _wait(40)
	check(frame.is_open() and (frame.get_node("%Goal") as Label).text.begins_with("HINT: In " + scale.word), "the time runs at a puzzle: " + (frame.get_node("%Goal") as Label).text)
	Goals.waited["scale"] = Difficulty.of("answer") - 0.5
	await _wait(40)
	check((frame.get_node("%Goal") as Label).text.begins_with("ANSWER: " + scale.code()), (frame.get_node("%Goal") as Label).text)
	await _leave_puzzle()
	check(line.visible and line.tag == "ANSWER", "and on the HUD")


## The longest text there is, over every puzzle: nothing of it may be pushed off the screen.
func _test_puzzles() -> void:
	goals.process_mode = Node.PROCESS_MODE_DISABLED
	line.show_goal(9, "Look at the table in the operating room")
	line.show_help("ANSWER", LONGEST)
	var before := root.size
	for puzzle: Puzzle in level._puzzles:
		frame.open(puzzle, player)
		await _wait(20)
		for screen in SCREENS:
			root.size = screen
			await _wait(4)
			var rows: Control = frame.get_node("Screen/Safe/Rows")
			var top: Control = rows.get_node("Top")
			var text: Label = frame.get_node("%Goal")
			var tall := root.get_visible_rect().size.y
			check(frame.is_open() and rows.get_global_rect().end.y <= tall and rows.get_combined_minimum_size().y <= rows.size.y + 0.5 and text.get_line_count() <= 4,
					"M%02d on %s: %d lines, top row %.0f high, bottom at %.0f of %.0f" % [puzzle.mission(), screen, text.get_line_count(), top.size.y, rows.get_global_rect().end.y, tall])
		frame.step_back()
		await _wait(20)
	root.size = before


## What the story allows, but does not ask for.
func _test_other_order() -> void:
	# Down the hatch without the keycard.
	await _through_1()
	(level.get_node("Pharmacy/CorridorDoor") as DoubleDoor).open(true)
	(level.get_node("Hallway/Doors/DiagnosticsDoors") as DoubleDoor).open(true)
	(level.get_node("Radiology/Lightboxes/Puzzle") as XrayFilms).solved = true
	player.items.append("key_cage")
	await _expect("cage")
	var laundry: LaundryRoom = level.get_node("LaundryRoom")
	laundry.snapped = true
	player.global_position = Vector3(14.0, -3.98, -7.0)
	await _expect("generator")
	# The chart before the order, and the fuse before the dark monitor.
	var room: BoilerRoom = level.get_node("BoilerRoom")
	room.elevator.spent = true
	player.global_position = Vector3(0, 4.02, -6)
	await _expect("room_204")
	await _take("Cafeteria/Fuse")
	await _expect("fuse_in")
	(level.get_node("Emergency/FuseBox") as FuseBox).interact(player)
	(level.get_node("Yard") as Yard).generator.run()
	var monitor: HeartMonitor = level.get_node("Room204/Bedside/MonitorB")
	monitor.chart.interact(player)
	await _expect("order")
	monitor.order.interact(player)
	await _expect("monitor")
	# On the stairs, the gate locked behind him.
	_end_alarm(monitor)
	await _wait(5)
	player.items.append("key_3f")
	await _expect("stairs")
	player.global_position = Vector3(3.5, 6.0, -11.0)
	await _wait(1)
	check((level.get_node("Landing/ThirdFloorGate") as StairGate).is_on_stairs(player), "on the stairs")
	await _expect("lever")
	# The window before the lullaby.
	(level.get_node("ThirdFloor") as ThirdFloor).released = true
	(level.get_node("ThirdFloor") as ThirdFloor).gate.open(true)
	var rose: RoseWindow = level.get_node("Chapel/Window/Rose")
	_turn_rose(rose)
	await _expect("childrens_room")
	_play_lullaby(level.get_node("ChildrensRoom/Tray/Cassette"))
	await _expect("free_cruz", "chapel")
	_free("cruz")
	await _expect("surgery")
	# Out of the morgue without the report.
	laundry._take_sheets_away()
	player.items.append(BoneSaw.FULL)
	player.global_position = Vector3(33.0, -3.98, -3.0)
	await _expect("facts")
	room.cut = true
	await _expect("levers_2")


func _test_saved() -> void:
	# The third floor start of the test builds.
	var start: JSON = load("res://maps/third_floor_start.json")
	SaveGame.write(start.data)
	SaveGame.resuming = true
	Goals.waited["childrens_room"] = 77.0
	reload_current_scene()
	await _wait(30)
	_find(current_scene)
	_put_enemies_away()
	await _expect("childrens_room")
	check(Goals.waited["childrens_room"] >= 77.0, "after a catch the time goes on: %.0f s" % Goals.waited["childrens_room"])
	SaveGame.resuming = false
	reload_current_scene()
	await _wait(30)
	_find(current_scene)
	_put_enemies_away()
	await _expect("log")
	check(not Goals.waited.has("childrens_room"), "a new game begins at zero")


func _through_1() -> void:
	(level.get_node("Emergency/Quarantine/Doors") as DoubleDoor).open(true)
	await _wait(20)


func _to_third_floor() -> void:
	await _through_1()
	(level.get_node("BoilerRoom") as BoilerRoom).elevator.spent = true
	(level.get_node("Landing/ThirdFloorGate") as StairGate).open(true)
	player.global_position = Vector3(2.0, 8.02, -6.0)
	await _wait(5)


## After the fall from the third floor, with the growth in the west door.
func _to_the_morgue() -> void:
	await _through_1()
	for id: String in ["santos", "cruz", "vidal"]:
		_free(id)
	var room: BoilerRoom = level.get_node("BoilerRoom")
	room.generator.run()
	room.grid.turn_on("2F")
	room.grown = true
	room._put_barrier()
	(level.get_node("ThirdFloor") as ThirdFloor).released = true
	(level.get_node("LaundryRoom") as LaundryRoom)._take_sheets_away()
	player.global_position = Vector3(14.0, -3.98, -4.0)
	await _wait(20)


func _weigh(scale: Compound) -> void:
	var left := scale.right_weight
	for i in Compound.WEIGHTS.size():
		if Compound.WEIGHTS[i] <= left:
			left -= Compound.WEIGHTS[i]
			scale.move_weight(i)
	scale.pour(scale.right_weight / Compound.PINCH)


func _end_alarm(monitor: HeartMonitor) -> void:
	monitor.pulse = monitor.right_pulse()
	monitor.drip = monitor.right_drip()
	monitor.end_alarm()


func _play_lullaby(tape: CassettePlayer) -> void:
	tape.turn(tape.right_speed - tape.speed)
	for animal in tape.song:
		tape.press(animal)


func _turn_rose(rose: RoseWindow) -> void:
	for ring in 3:
		rose.turn(ring, rose.right[ring])
	rose.shine()


## The step, a part of the goal, and that everything of it fits. No id: any.
func _expect(id: String, part := "") -> void:
	await _wait(20)
	var now := goals.step
	if now == null:
		check(false, "%s: there is no goal" % id)
		return
	check((now.id == id or id == "") and (part == "" or part in now.goal) and line.goal == now.goal, "%s: M%02d %s" % [now.id, now.mission, now.goal])
	if now.id != id and id:
		printerr("      not ", id)
	var before := root.size
	for screen in SCREENS:
		root.size = screen
		for help: String in [now.hint, now.answer]:
			if help == "":
				continue
			if help.length() > LONGEST.length():
				check(false, "%s has a longer text: %d" % [now.id, help.length()])
			line.show_goal(now.mission, now.goal)
			line.show_help("ANSWER", help)
			var was := line.visible
			line.visible = true
			await process_frame
			await process_frame
			var goal_text: Label = line.get_node("Goal/Row/Text")
			var help_text: Label = line.get_node("Help/Row/Text")
			var room := line.free_room()
			var box := line.get_rect()
			var fits := goal_text.get_line_count() == 1 and help_text.get_line_count() <= 3 and box.position.x >= room.position.x - 0.5 and box.end.x <= room.end.x + 0.5 and box.end.y < 165.0
			if not fits:
				check(false, "%s fits %s: goal %d, help %d lines, %s in %s" % [now.id, screen, goal_text.get_line_count(), help_text.get_line_count(), box, room])
			line.visible = was
	root.size = before
	line.show_goal(now.mission, now.goal)
	await _wait(2)


func _take(path: String) -> void:
	var thing: Pickup = level.get_node(path)
	check(thing.visible, path + " can be seen")
	thing.interact(player)
	await _wait(5)


func _open(path: String) -> void:
	var door := level.get_node(path)
	door.interact(player)
	await _wait(90)
	check(door.is_open, path + " opens")


func _leave_puzzle() -> void:
	await _wait(10)
	if player.puzzle:
		frame.step_back()
	await _wait(20)


func _until(done: Callable, what: String) -> void:
	for i in 60 * 40:
		if done.call():
			return
		await physics_frame
	check(false, what)


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func check(passed: bool, what: String) -> void:
	print("ok    " if passed else "FAIL  ", what)
	if not passed:
		failures += 1
