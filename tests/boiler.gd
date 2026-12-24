extends SceneTree
## Mission 5 with real input: from the hatch on the first floor through the boiler room to the second floor.
##   godot --headless --path . --fixed-fps 60 -s tests/boiler.gd -- trip
##   (parts: trip, order, valves, valves_touch, whistle, amounts, ride, gates, walls, saved, old)

const PLATFORM := Vector3(-24.5, -3.98, -12.0)
const CAR := Vector3(-1.1, -3.98, -10.9)

var level: Node
var player: Player
var laundry: LaundryRoom
var room: BoilerRoom
var car: Elevator:
	get:
		return room.elevator
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://boiler_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	laundry = level.get_node("LaundryRoom")
	room = level.get_node("BoilerRoom")
	level.get_node("Jose").process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("Jose").position.y = -20.0


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["trip", "order", "valves", "valves_touch", "whistle", "amounts", "ride", "gates", "walls", "saved", "old"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## The whole way, on foot.
func _test_trip() -> void:
	laundry.shake_loose()
	await _wait(140)
	player.global_position = Vector3(17, 0.02, -8.6)
	await _look(Vector3(17, 1.3, -7.4))
	await _use()
	check(player.frozen, "the first floor hatch, once the clang has shaken it loose")
	await _until(func() -> bool: return laundry.fall == LaundryRoom.Fall.NONE, 600)
	check(absf(player.global_position.y + 4.0) < 0.1 and laundry.snapped and not laundry.clear, "down in the laundry, and the hatch snaps shut")
	check((laundry._bundles[0] as Node3D).visible and not laundry.suite.hatch.may_enter, "the sheets still jam the chute higher up")
	await _wait(10)
	check(not laundry.hatch.may_enter, "no second time from the hallway")
	check(SaveGame.read().get("floor") == "basement", "the lantern saves")

	await _go([Vector2(14.2, -4.2), Vector2(16.6, -3.1)])
	await _look(Vector3(18.1, -2.8, -3.0))
	await _use()
	await _wait(100)
	await _go([Vector2(18.4, -3.1), Vector2(28.8, -2.6)])
	await _look(Vector3(29.0, -2.65, -1.86))
	check(player.interaction_target() is not Pickup, "no stair key yet: he cannot pass the boilers by")
	await _go([Vector2(23.2, -3.3)])
	await _look(Vector3(23.2, -2.9, -4.3))
	await _use()
	check(not (laundry.get_node("Stair/Gate") as Gate).is_open, "the stair is locked")
	await _go([Vector2(18.9, -3.0)])
	await _look(Vector3(18.1, -2.8, -3.0))
	await _use()
	await _wait(130)
	await _go([Vector2(16.4, -3.0), Vector2(14.2, -4.2), Vector2(13.0, -8.0), Vector2(9.0, -8.0)])
	await _look(Vector3(7.9, -2.8, -8.0))
	check(player.interaction_target() == laundry.west_door, "the west door")
	await _use()
	await _wait(100)
	await _go([Vector2(5.0, -8.2)])
	check(Hud.room_at(player.global_position) == "04 BASEMENT WEST", "readout says 04 BASEMENT WEST")
	await _go([Vector2(-0.4, -8.8)])
	await _look(car.call_button.global_position)
	check(player.interaction_target() == car.call_button, "the elevator's button")
	await _use()
	check("Dead" in _message() and car.place == Elevator.At.STUCK, "is dead")
	await _go([Vector2(-8.6, -8.2)])
	await _look(Vector3(-9.9, -2.9, -8.2))
	await _use()
	await _wait(200)
	var walked := player.global_position
	await _go([Vector2(-11.0, -8.1), Vector2(-24.5, -8.2), Vector2(-24.5, -12.0)])
	check(Hud.room_at(player.global_position) == "16 BOILER ROOM" and absf(player.global_position.y + 4.0) < 0.1, "over the catwalks to the platform")
	check(walked.x > -9.0, "the bulkhead door did not push him")

	await _go([Vector2(-24.6, -12.5)])
	await _look(room.generator._crank.global_position)
	check(player.interaction_target() == room.generator, "the generator")
	Input.action_press("interact")
	await _wait(200)
	Input.action_release("interact")
	await _wait(40)
	check(not room.generator.running and not player.frozen, "letting go after 3 s is not enough")
	await _look(room.generator._crank.global_position)
	Input.action_press("interact")
	await _wait(60 * 6)
	Input.action_release("interact")
	await _wait(30)
	check(room.generator.running and not player.frozen, "5 s start it")
	check(_readers() == [true, true], "the card readers in the lobby wake")

	await _go([Vector2(-24.5, -11.0), Vector2(-24.5, -8.2)])
	await _solve()
	check(room.valves.solved and room.valves.pressure() == 200, "200 PSI, and it holds")
	await _go([Vector2(-24.5, -8.2), Vector2(-24.5, -11.9), Vector2(-22.5, -12.6), Vector2(-22.2, -14.6)])
	await _pull("2F")
	await _pull("B1")
	check(room.grid.is_on("B1") and room.grid.is_on("2F") and room.grid.active.size() == 2, "B1 and 2F are on")
	await _wait(10)
	check(room.grown and laundry.west_door.grown and not room._barrier.disabled, "the growth shuts the way back")
	Input.action_press("run")
	await _go([Vector2(-22.5, -12.6), Vector2(-24.5, -11.9), Vector2(-24.5, -8.2), Vector2(-9.0, -8.2), Vector2(-0.4, -8.8)])
	Input.action_release("run")
	await _push(Vector2(8, -8.2), 160)
	check(player.global_position.x < 3.0, "nobody gets past it: X %.1f" % player.global_position.x)
	await _go([Vector2(-0.4, -8.8)])
	await _look(car.call_button.global_position)
	await _use()
	var ticks := await _until(func() -> bool: return not car.moving, 900)
	check(car.place == Elevator.At.BASEMENT and car.basement_doors.is_open(), "the car comes down in %.1f s" % (ticks / 60.0))
	await _go([Vector2(-1.1, -9.0), Vector2(-1.1, -10.9)])
	check(Hud.room_at(player.global_position) == "07 WEST ELEVATOR", "readout says 07 WEST ELEVATOR")
	await _ride_up()
	await _go([Vector2(-1.1, -9.0), Vector2(-1.1, -7.6)])
	check(Hud.room_at(player.global_position) == "01b LANDING", "he walks out on the second floor")
	await _wait(5)
	check(not room.grid.is_on("B1") and room.grid.is_on("2F") and car.spent, "B1 trips behind him")
	await _push(Vector2(-1.1, -12), 90)
	check(player.global_position.z > -9.8 and player.global_position.y > 3.9, "the doors keep him out of the shaft")
	await _until(func() -> bool: return not car.moving, 900)
	check(is_equal_approx(car.car.position.y, -4.0), "and the car is back in the basement")

	# Down again by the stairs, without a card.
	var gate: Gate = level.get_node("Lobby/GrandStair/FlightEast/CardGate")
	await _go([Vector2(2.85, -8.0), Vector2(2.85, -13), Vector2(4.0, -13)])
	await _look(Vector3(4.15, 3.2, -12))
	check(player.interaction_target() == gate, "the card gate, from above")
	await _use()
	await _wait(100)
	check(gate.is_open and player.items.is_empty(), "opens with a push")
	await _go([Vector2(4.15, -12.9), Vector2(4.15, -8.0)])
	check(absf(player.global_position.y) < 0.1, "and he is in the lobby")


## Nothing works before its turn, and each thing says why.
func _test_order() -> void:
	await _start_over()
	player.global_position = Vector3(-13.9, -3.98, -8.2)
	await _look(_chain(1))
	check(player.interaction_target() == room.valves._chains[1], "valve B, by its chain")
	await _use()
	check("cold" in _message() and room.valves.turns == ([0, 0, 0] as Array[int]), "no fire, no pressure")
	player.global_position = Vector3(-22.4, -3.98, -14.6)
	await _pull("B1")
	check("Dead" in _message(), "the board is dead without the generator")
	check(_bulb("B1") == (room.levers[3] as BreakerLever).dark, "and its bulbs are dark")
	room.generator.run()
	await _wait(5)
	check(_bulb("B1") == (room.levers[3] as BreakerLever).red, "with it they are red")
	await _pull("B1")
	check("200 PSI" in _message() and room.grid.active.is_empty(), "the lever falls back without pressure")
	await _pull("1F")
	check("Veins" in _message(), "veins hold 1F")
	await _pull("3F")
	check("Veins" in _message(), "and 3F")
	room.valves.solved = true
	await _pull("B1")
	check(room.grid.active == (["B1"] as Array[String]) and _bulb("B1") == (room.levers[3] as BreakerLever).green, "now B1 holds, in green")
	await _wait(10)
	check(not room.grown, "one circuit wakes no growth")
	player.global_position = Vector3(-0.4, -3.98, -8.8)
	await _look(car.call_button.global_position)
	await _use()
	await _until(func() -> bool: return not car.moving, 900)
	player.global_position = CAR
	await _look(car.car_button.global_position)
	check(player.interaction_target() == car.car_button, "the button in the car")
	await _use()
	check("2F" in _message() and not car.moving, "does not go up without 2F")
	player.global_position = Vector3(-22.4, -3.98, -14.6)
	await _pull("B1")
	check(room.grid.active.is_empty(), "a lever goes down again")
	# The board's own rule, for when the veins are cut.
	for circuit: String in ["2F", "B1", "1F"]:
		room.grid.turn_on(circuit)
	check(room.grid.active == (["B1", "1F"] as Array[String]), "a third circuit trips the oldest")


func _test_valves() -> void:
	await _start_over()
	room.generator.run()
	var valves := room.valves
	var frame: PuzzleFrame = level.get_node("PuzzleFrame")
	var book: CaseFile = level.get_node("CaseFile")
	valves.night = 2196
	check(not book.lines.has(5), "the notebook knows nothing yet")
	await _open_valves(1)
	check(frame.is_open() and player.puzzle == frame, "a chain opens the puzzle")
	check("never 220" in book.lines[5], "the notebook: " + book.lines[5])
	check(valves.pressure() == valves.base, "shut valves leave %d PSI" % valves.base)
	await _wait(30)
	var to := valves.place() - player.head.global_position
	check(absf(angle_difference(player.rotation.y, atan2(-to.x, -to.z))) < 0.02, "he looks at the gauge")
	await _key(KEY_2)
	check(valves.turns == ([0, 1, 0] as Array[int]) and "A ?  B +55  C ?" in book.lines[5], "one turn shows what B adds: " + book.lines[5])
	for i in 3:
		await _key(KEY_2)
	check(valves.turns[1] == 0 or valves.is_busy(), "after its last turn it is shut")
	await _until(func() -> bool: return not valves.is_busy(), 300)
	var heard := [0]
	valves.alarmed.connect(func() -> void: heard[0] += 1)
	var presses := 0
	while not valves.is_busy() and presses < 9:
		await _key((KEY_1 + presses % 3) as Key)
		presses += 1
	check(not valves.solved and valves.turns == ([0, 0, 0] as Array[int]) and valves.pressure() == valves.base and heard[0] == 1, "too much, and all three fall shut")
	check(valves._whistle.playing and valves._steam.emitting and "whistle" in valves.said, "with a whistle and steam")
	await _key(KEY_1)
	check(valves.turns[0] == 0, "not while it blows")
	await _wait(150)
	check(not valves._steam.emitting, "then it is over")
	await _turn_to_answer()
	check(valves.solved and book.solved.has(5), "it can still be solved")
	var turns := valves.turns.duplicate()
	await _key(KEY_1)
	check(valves.turns == turns, "and then it stays")
	await _wait(200)
	check(absf(rad_to_deg(valves._needle.rotation.z) + 70.0) < 0.5, "the needle stands at 200")
	await _key(KEY_ESCAPE)
	check(not player.frozen, "STEP BACK")
	await _use()
	check("Leave it" in _message() and not frame.is_open(), "nothing more to do there")


func _test_valves_touch() -> void:
	await _start_over()
	room.generator.run()
	room.valves.night = 2196
	player.hud.touch.switch_on(true)
	await _open_valves(0)
	await _wait(20)
	var work: Control = level.get_node("PuzzleFrame").get_node("%Work").get_child(0)
	for i in 3:
		var button: Button = work.get_node("%Wheels").get_child(i).get_node("Turn")
		check(button.size.x >= 85.0 and button.size.y >= 85.0 and root.get_visible_rect().encloses(button.get_global_rect()), "valve %s is big enough for a thumb: %s" % ["ABC"[i], button.size])
		await _tap(button)
	check(room.valves.turns == ([1, 1, 1] as Array[int]), "a tap is one turn")
	check(room.valves.pressure() == 160, "65 + 10 + 55 + 30")


## The whistle goes through the ceiling, and the chain and the hall upstairs are where Dr. Jose looks.
func _test_whistle() -> void:
	await _start_over()
	room.generator.run()
	room.valves.night = 2196
	var jose: Jose = level.get_node("Jose")
	jose.visits.stay()
	jose.process_mode = Node.PROCESS_MODE_INHERIT
	jose.global_position = Vector3(0, 0.02, -8)
	await _wait(5)
	await _open_valves(1)
	check(jose.state == Jose.State.PATROL, "Dr. Jose has heard nothing so far")
	for i in 3:
		room.valves.turn(1)
	await _wait(3)
	check(room.valves.is_busy() and jose.state != Jose.State.PATROL, "he hears the whistle upstairs")
	await _wait(60 * 12)
	check(jose.global_position.y > -0.5 and player.puzzle != null, "but he cannot come down here")


## Every night has one answer. The amounts are the same as the night before about once in 1,000 nights.
func _test_amounts() -> void:
	var valves := room.valves
	var bad := 0
	var same := 0
	var before := []
	var nights := 3000
	var lazy := 0
	for night in nights:
		valves.night = 5000 + night
		var answer := _answer()
		bad += int(answer.size() != 1 or valves.base < 20 or valves.base > 90)
		for order: Array in [[0, 1, 2], [2, 1, 0]]:
			var sum := valves.base
			for i in 9:
				sum += valves.amounts[order[i % 3]]
				if sum > 220:
					break
				lazy += int(sum == 200)
		var amounts := [valves.base] + valves.amounts
		same += int(amounts == before)
		before = amounts
	check(bad == 0, "%d nights, always exactly one answer" % nights)
	check(lazy == 0, "pulling them in a row, from either end, never solves it")
	check(same <= 5, "the same amounts twice in a row on %d nights" % same)
	valves.night = 2196
	check(valves.base == 65 and valves.amounts == ([10, 55, 30] as Array[int]) and _answer() == [[2, 1, 2]] and valves.answer == ([2, 1, 2] as Array[int]), "night 2196 is the one on sheet SYS 08")
	var first := room.valves.night
	await _start_over()
	check(room.valves.night != first, "a new game has its own night")


## Stands anywhere in the car, walks about, and stays in it.
func _test_ride() -> void:
	await _start_over()
	_power()
	for spot: Vector2 in [Vector2(-1.1, -10.2), Vector2(-0.6, -11.3), Vector2(-1.55, -11.4)]:
		car._put_car(-4.0)
		car.place = Elevator.At.BASEMENT
		car.car_doors.slide(1.0, true)
		car.basement_doors.slide(1.0, true)
		player.global_position = Vector3(spot.x, -3.98, spot.y)
		await _wait(5)
		car.car_button.interact(player)
		await _wait(80)
		check(player.global_position.z < Elevator.DEPTH + 0.05, "from %s he stands inside when it shuts" % spot)
		var worst := 0.0
		var last := player.global_position.y
		var jump := 0.0
		var ticks := 0
		Input.action_press("move_forward")
		while car.moving and ticks < 900:
			player.rotation.y += 0.03
			await physics_frame
			ticks += 1
			worst = maxf(worst, absf(player.global_position.y - car.car.position.y))
			jump = maxf(jump, absf(player.global_position.y - last))
			last = player.global_position.y
			if ticks > 420:
				Input.action_release("move_forward")
		Input.action_release("move_forward")
		check(car.place == Elevator.At.UPSTAIRS and car.is_inside(), "walking round in it he arrives, %.1f s" % (ticks / 60.0))
		check(worst < 0.09 and jump < 0.05, "his feet stay on its floor: %.3f m off, %.3f m a tick" % [worst, jump])
		check(room.grid.is_on("B1") and not car.spent, "nothing trips while he is in it")
		car.car_button.interact(player)
		await _until(func() -> bool: return not car.moving, 900)
		check(car.place == Elevator.At.BASEMENT and absf(player.global_position.y + 4.0) < 0.1, "and it takes him down again")


## The readers, and both sides of a gate.
func _test_gates() -> void:
	await _start_over()
	var west: Gate = level.get_node("Lobby/GrandStair/FlightWest/CardGate")
	player.global_position = Vector3(-4.15, 2.02, -11.45)
	await _look(Vector3(-4.15, 3.2, -12))
	check(player.interaction_target() == west and not west.reader_light.visible, "the reader is dark")
	player.items.append("keycard")
	await _use()
	check(not west.is_open and "dead" in _message(), "a dead reader takes no card")
	check(player.hud.satchel.wanted == "", "and marks none")
	room.generator.run()
	await _wait(3)
	check(west.reader_light.visible and west.reader_light.light_color == Gate.RED, "red with the generator")
	await _use()
	check(west.is_open and west.reader_light.light_color == Gate.GREEN, "green, and open, with the card")
	var lobby: ElevatorDoors = level.get_node("Lobby/Elevators/WestDoors")
	player.global_position = Vector3(-1.1, 0.02, -9.0)
	await _look(Vector3(-1.1, 1.2, -9.88))
	await _use()
	check("1.35" in _message(), "the car hangs in the lobby")
	await _push(Vector2(-1.1, -12), 60)
	check(player.global_position.z > -9.8 and player.global_position.y > -0.1, "nobody falls in under it")
	_power()
	car.call_button.interact(player)
	await _until(func() -> bool: return not car.moving, 900)
	check(lobby.gap == 0.0, "its lobby doors are shut once it is gone")
	await _push(Vector2(-1.1, -12), 60)
	check(player.global_position.z > -9.8 and player.global_position.y > -0.1, "and keep him out")


func _test_walls() -> void:
	await _start_over()
	(room.get_node("BulkheadDoor") as Gate).open(true)
	await _wait(5)
	# Every catwalk, against every rail.
	for from: Vector3 in [Vector3(-11.0, -3.98, -8.2), Vector3(-19, -3.98, -6.7), Vector3(-26, -3.98, -8.2), Vector3(-24.5, -3.98, -10), Vector3(-22.5, -3.98, -12.4), Vector3(-17, -3.98, -14.3), Vector3(-12.4, -3.98, -11.5), Vector3(-12.4, -3.98, -14.3)]:
		for turn in 8:
			player.global_position = from
			var way := Vector2.from_angle(turn * TAU / 8.0) * 12.0
			await _push(Vector2(from.x, from.z) + way, 100)
			var at := player.global_position
			if at.y < -4.1 or at.x < -28.0 or at.z < -16.0 or at.z > -5.8:
				check(false, "from %s, turn %d, he is at %s" % [from, turn, at])
	check(true, "no way off the catwalks")
	await _start_over()
	(room.get_node("BulkheadDoor") as Gate).open(true)
	# The loop on the north side.
	player.global_position = Vector3(-12.4, -3.98, -8.2)
	await _go([Vector2(-12.4, -14.3), Vector2(-21.0, -14.3), Vector2(-22.6, -13.0), Vector2(-24.5, -11.9), Vector2(-24.5, -8.2), Vector2(-19, -8.2), Vector2(-19, -6.7)])
	check(player.global_position.z > -6.9, "the north loop leads round, and the spur to the furnace door")
	for from: Vector3 in [Vector3(-8.5, -3.98, -8.2), Vector3(-4, -3.98, -8.2), Vector3(4, -3.98, -8.2)]:
		for to: Vector2 in [Vector2(from.x, 0), Vector2(from.x, -20), Vector2(from.x + 3, -20), Vector2(from.x - 3, 0)]:
			player.global_position = from
			await _push(to, 70)
			var at := player.global_position
			check(at.z < -6.6 and at.z > -9.8 and absf(at.y + 4.0) < 0.1, "the corridor holds from %.0f toward %s" % [from.x, to])
	player.global_position = Vector3(-1.1, -3.98, -8.8)
	await _push(Vector2(-1.1, -12), 60)
	check(player.global_position.z > -9.8, "nobody gets under the car")


func _test_saved() -> void:
	await _start_over()
	room.generator.run()
	_answer_now()
	laundry.snapped = true
	player.global_position = Vector3(14.3, -3.98, -6.4)
	await _wait(10)
	check(SaveGame.exists(), "saved in the laundry, with the generator running")
	var night := room.valves.night
	await _load_again()
	check(room.generator.running and _readers() == [true, true], "it still runs, and the readers glow")
	check(room.valves.night == night and room.valves.solved and room.valves.pressure() == 200, "the valves still hold 200 PSI")
	check((level.get_node("CaseFile") as CaseFile).solved.has(5), "and the notebook has it")
	# A save from before the amounts changed: the same night, turned to what was right then.
	var data := SaveGame.read()
	data.states["BoilerRoom/Valves"].turns = [1, 1, 1]
	SaveGame.write(data)
	await _load_again()
	check(room.valves.solved and room.valves.pressure() == 200, "an old save with 200 PSI still has it")
	check(laundry.snapped and not laundry.hatch.may_enter and not room.grown, "the hatch is still shut, the way west still open")

	# Power on while he is in the laundry: the growth waits, or he could never leave.
	room.grid.turn_on("2F")
	room.grid.turn_on("B1")
	room._due = true
	await _wait(60)
	check(not room.grown and not laundry.west_door.grown, "it does not shut him in the laundry")
	player.global_position = Vector3(-2, -3.98, -8.2)
	await _wait(10)
	check(room.grown, "but closes behind him")
	car.call_button.interact(player)
	await _until(func() -> bool: return not car.moving, 900)
	player.global_position = CAR
	await _wait(5)
	await _ride_up()
	player.global_position = Vector3(5.6, 4.02, -5.6)
	await _wait(10)
	check(SaveGame.read().get("lantern") == "Pedro's lantern", "saved upstairs while the car still sinks")
	await _load_again()
	check(car.spent and car.place == Elevator.At.BASEMENT and is_equal_approx(car.car.position.y, -4.0), "the car is down")
	check(room.grid.active == (["2F"] as Array[String]) and room.grown and laundry.west_door.grown and laundry.west_door.sawing.growth_mesh.visible, "only 2F is on, and the growth is there")
	check((level.get_node("Landing/Elevators/WestDoors") as ElevatorDoors).gap == 0.0, "its doors upstairs are shut")

	# The fall from the third floor, after all this: he must find the way out.
	player.global_position = Vector3(17, 8.02, -8.2)
	laundry.suite.holds = true
	await _wait(3)
	laundry.suite.hatch.interact(player)
	await _until(func() -> bool: return laundry.fall == LaundryRoom.Fall.DOWN, 700)
	await _until(func() -> bool: return laundry.fall == LaundryRoom.Fall.NONE, 300)
	await _go([Vector2(9.0, -8.0)])
	await _look(Vector3(7.9, -2.8, -8.0))
	await _use()
	check("Grown shut" in _message() and not laundry.west_door.is_open, "the west door is grown shut")
	player.global_position = Vector3(28.8, -3.98, -2.6)
	await _look(Vector3(29.0, -2.65, -1.86))
	check((level.get_node("Morgue") as Morgue).doors.opens_by_hand, "but now the morgue can be opened")
	check(laundry.hatch.may_enter, "and the hatch in the hallway is free")


## A save from before this room was built, made after the fall: cards were used, the chute is clear.
func _test_old() -> void:
	await _start_over()
	(level.get_node("Lobby/GrandStair/FlightEast/CardGate") as Gate).open(true)
	laundry._take_sheets_away()
	player.items.append("keycard")
	player.global_position = Vector3(14.3, -3.98, -6.4)
	await _wait(10)
	var data := SaveGame.read()
	for path: String in data.states.keys():
		if path.begins_with("BoilerRoom"):
			data.states.erase(path)
	data.states.LaundryRoom.erase("snapped")
	SaveGame.write(data)
	await _load_again()
	var east: Gate = level.get_node("Lobby/GrandStair/FlightEast/CardGate")
	check(east.is_open and laundry.clear and laundry.hatch.may_enter, "an old save still loads")
	check(not room.generator.running and car.place == Elevator.At.STUCK, "with the boilers cold")
	check((level.get_node("Morgue") as Morgue).doors.opens_by_hand and not laundry.west_door.grown, "and both ways out of the laundry open")


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _start_over() -> void:
	SaveGame.erase()
	level.free()
	_load()
	await _wait(10)


func _load_again() -> void:
	level.free()
	SaveGame.resuming = true
	_load()
	await _wait(10)


## Generator, valves and board, done.
func _power() -> void:
	room.generator.run()
	_answer_now()
	room.grid.turn_on("2F")
	room.grid.turn_on("B1")


func _answer_now() -> void:
	room.valves.turns.assign(_answer()[0])
	room.valves.solved = true


## Every way to 200 PSI.
func _answer() -> Array:
	var valves := room.valves
	var ways := []
	for a in 4:
		for b in 4:
			for c in 4:
				if valves.base + valves.amounts[0] * a + valves.amounts[1] * b + valves.amounts[2] * c == 200:
					ways.append([a, b, c])
	return ways


## Through the puzzle frame, on the keyboard.
func _solve() -> void:
	await _open_valves(1)
	await _turn_to_answer()
	await _key(KEY_ESCAPE)
	await _wait(20)


## Each valve only goes up to its answer, so it never blows.
func _turn_to_answer() -> void:
	var goal: Array = _answer()[0]
	for i in 3:
		while room.valves.turns[i] != goal[i] and not room.valves.solved:
			await _key((KEY_1 + i) as Key)


func _open_valves(i: int) -> void:
	if player.global_position.x > -10.0 or player.global_position.y > -3.0:
		player.global_position = Vector3(-13.9, -3.98, -8.2)
	await _go([Vector2(room.valves._chains[i].global_position.x, -8.2)])
	await _look(_chain(i))
	await _use()


func _chain(i: int) -> Vector3:
	return (room.valves._chains[i] as Node3D).global_position + Vector3.UP * 1.8


func _pull(circuit: String) -> void:
	for lever: BreakerLever in room.levers:
		if lever.circuit == circuit:
			await _look(lever.global_position)
			check(player.interaction_target() == lever, "lever %s is in reach" % circuit)
			await _use()
			await _wait(20)


func _bulb(circuit: String) -> Material:
	for lever: BreakerLever in room.levers:
		if lever.circuit == circuit:
			return lever._bulb.material_override
	return null


func _readers() -> Array:
	return ["FlightWest", "FlightEast"].map(func(flight: String) -> bool:
		return (level.get_node("Lobby/GrandStair/%s/CardGate" % flight) as Gate).reader_light.visible)


func _ride_up() -> void:
	await _look(car.car_button.global_position)
	await _use()
	var ticks := await _until(func() -> bool: return not car.moving, 1200)
	check(car.place == Elevator.At.UPSTAIRS and absf(player.global_position.y - 4.0) < 0.1, "up to the second floor in %.1f s" % (ticks / 60.0))


func _message() -> String:
	return (player.get_node("Hud/Message") as Label).text


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _until(done: Callable, most: int) -> int:
	var ticks := 0
	while ticks < most and not done.call():
		await physics_frame
		ticks += 1
	if ticks == most:
		check(false, "waited %d ticks for nothing" % most)
	return ticks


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
			check(false, "reach %s, stuck at %s" % [point, player.global_position])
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


func _finger(down: bool, at: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = down
	touch.position = root.get_final_transform() * at
	Input.parse_input_event(touch)
	await process_frame
	await process_frame


func _scaled(event: InputEvent) -> InputEvent:
	return event.xformed_by(root.get_final_transform())


func _tap(button: Control) -> void:
	await _finger(true, button.get_global_rect().get_center())
	await _finger(false, button.get_global_rect().get_center())
	await _wait(3)
