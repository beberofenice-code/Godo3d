extends SceneTree
## The quarantine shift, sheet SYS 07:
##   godot --headless --path . --fixed-fps 60 -s tests/shift.gd [-- rolls | same | open | reach | chains | spots | haul | ambulance | drain | radio | story]
## Outside of a match, with `ShiftDirector.try_out`. Several phones: tests/coop.gd -- shift.

const ALL: Array[String] = ["rolls", "same", "open", "reach", "chains", "spots", "haul", "ambulance", "drain", "radio", "story"]
## Rooms and the ways between them, on both loops and beyond. A number is one of the six fire doors.
const WAYS: Array[Array] = [
	["03", "04", 0], ["04", "04b", 0], ["04b", "07", 2], ["07", "02", 1], ["02", "01", 0], ["01", "04", 3], ["02", "05", 0], ["04", "06", 0],
	["04", "B1", 0], ["01", "01b", 0], ["01b", "08", 0], ["01b", "2F west", 4], ["2F west", "3F west", 5], ["3F west", "01c", 6], ["01b", "01c", 0], ["01c", "12", 0],
]

var failures := 0
var level: Node3D
var player: Player
var shift: ShiftDirector


func _initialize() -> void:
	# Others play at the same time, and one of them may save.
	SaveGame.path = "user://save_shift_%d.json" % OS.get_process_id()
	await process_frame
	await process_frame
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(ALL):
		print("== ", part)
		await call("_test_" + part)
	print("%d failed" % failures)
	quit(failures)


func check(ok: bool, text: String) -> void:
	print("ok    " if ok else "FAIL  ", text)
	if not ok:
		failures += 1


func _test_rolls() -> void:
	const MANY := 30000
	var exits := {}
	var pairs := {}
	var spots := {}
	var wrong := 0
	var cut_off := 0
	for number in range(1, MANY + 1):
		var roll := ShiftRoll.new(number)
		exits[roll.way_out] = exits.get(roll.way_out, 0) + 1
		pairs[str(roll.chained)] = pairs.get(str(roll.chained), 0) + 1
		var places := {}
		for item in ShiftRoll.ITEMS:
			var where: Array = roll.hidden.get(item, ["", -1])
			places[where[0]] = true
			spots[str(where)] = true
			if where[1] < 0 or where[1] >= ShiftRoll.PLACES.get(where[0], 0) or roll.at(where[0], where[1]) != item:
				wrong += 1
		if places.size() != 4 or roll.chained.size() != 2:
			wrong += 1
	for pair: String in pairs:
		if not _all_reached(str_to_var(pair)):
			cut_off += 1
	check(wrong == 0, "each of the four things lies in another place, %d times" % MANY)
	check(pairs.size() == 9 and cut_off == 0, "9 pairs of chained doors, and every room can be reached with each")
	check(not _all_reached([1, 2]), "(two of one loop would cut rooms off)")
	check(exits.size() == 3 and exits.values().all(func(many: int) -> bool: return absf(many / float(MANY) - 1.0 / 3.0) < 0.012), "each way out comes up one time in three: %s" % exits)
	check(spots.size() == 10 + 3 + 8 + 3, "every drawer, shelf, nightstand and tear is used some time")


func _all_reached(chained: Array) -> bool:
	var seen := {"03": true}
	for i in WAYS.size():
		for way in WAYS:
			if way[2] not in chained and (seen.has(way[0]) or seen.has(way[1])):
				seen[way[0]] = true
				seen[way[1]] = true
	return WAYS.all(func(way: Array) -> bool: return seen.has(way[0]) and seen.has(way[1]))


func _test_same() -> void:
	var one := ShiftRoll.new(1988)
	randi()
	var other := ShiftRoll.new(1988)
	check(one.chained == other.chained and one.hidden == other.hidden and one.way_out == other.way_out and one.dice.randi() == other.dice.randi(), "one number always gives the same shift")
	# Pinned: phones with different builds of Godot have to agree, too.
	check(str([one.chained, one.hidden, one.way_out]) == PINNED, "and shift 1988 is %s" % [[one.chained, one.hidden, one.way_out]])


const PINNED := '[[2, 5], { "quarantine_keycard": ["morgue", 0], "fuse_30a_2": ["cage", 1], "fuse_30a_1": ["ward", 5], "override_code": ["cell", 1] }, "drain"]'


## The first number with this way out, and with none or all of these doors chained.
func _number(way_out: String, chained := []) -> int:
	for number in range(1, 9999):
		var roll := ShiftRoll.new(number)
		if roll.way_out == way_out and chained.all(func(door: int) -> bool: return door in roll.chained):
			return number
	return 0


func _start(number: int) -> void:
	ShiftDirector.try_out = number
	change_scene_to_file("res://scenes/greybox.tscn")
	await process_frame
	await _wait(0.6)
	level = current_scene
	player = level.get_node("Player")
	shift = level.get_node("Shift")


func _wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await physics_frame


func _until(done: Callable, seconds: float) -> bool:
	for i in ceili(seconds * 60.0):
		if done.call():
			return true
		await physics_frame
	return done.call()


func _no_hunters() -> void:
	for one: String in ["Jose", "Nurse", "Stalker"]:
		level.get_node(one).sleep(true)
	level.get_node("Stalker/Director").process_mode = Node.PROCESS_MODE_DISABLED


## Stands before it, looks at it, and presses or holds INTERACT.
func _use(what: Node3D, from: Vector3, seconds := 0.1) -> void:
	await _look_at(what, from)
	Input.action_press("interact")
	await _wait(seconds)
	Input.action_release("interact")
	await _wait(0.1)


func _look_at(what: Node3D, from: Vector3, crouched := false) -> void:
	player.crouched = crouched
	player.global_position = from
	player.velocity = Vector3.ZERO
	await _wait(0.1)
	var eye := player.head.global_position
	var to := what.global_position - eye
	player.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	player.ray.force_raycast_update()
	await _wait(0.1)


func _give_all() -> void:
	for spot in shift.spots:
		if spot.item:
			spot.search(Network.it.my_id())
	for item in ShiftRoll.ITEMS:
		shift.way.lock.feed(item, Network.it.my_id())


func _test_open() -> void:
	await _start(_number("radio", [2, 5]))
	check(shift.roll.chained == [2, 5] and shift.way is ExitRadio, "shift %d: %s" % [shift.roll.number, shift.roll.chained])
	_no_hunters()
	for path: String in ["Emergency/Quarantine/Doors", "Hallway/Doors/FireDoors", "Hallway/Doors/DiagnosticsDoors", "Lobby/Doors/ToHallway", "Lobby/Doors/ToWaitingRoom", "Pharmacy/CorridorDoor", "Pharmacy/StaffDoor", "Pharmacy/Cage/Gate", "Cafeteria/ToWaitingRoom", "Cafeteria/FireDoors", "WaitingRoom/CafeteriaDoors", "RearCorridor/ServiceDoor", "Lobby/GrandStair/FlightWest/CardGate", "Lobby/GrandStair/FlightEast/CardGate", "Landing/ThirdFloorGate", "Landing/Doors/ToWestWing", "Ward/Doors", "ThirdFloor/Gate", "ThirdFloor/SurgeryDoors", "Chapel/Doors", "Morgue/Doors", "LaundryRoom/Stair/Gate"]:
		if not level.get_node(path).is_open:
			check(false, path + " stands open")
	check(true, "the locks of the story stand open")
	check(player.items.is_empty() and level.find_children("*", "Pickup", true, false).all(func(one: Pickup) -> bool: return one.item == "battery"), "only spare batteries lie about")
	check(not (level.get_node("Landing/Pedro") as Node3D).visible and (level.get_node("Landing/GuardDesk/Lantern") as Lantern).lit, "Pedro's desk is empty, and his lantern burns")
	var grid: PowerGrid = level.get_node("BoilerRoom/Grid")
	check(str(grid.active) == str(["2F", "1F"]), "1F and 2F are on")
	var boilers: BoilerRoom = level.get_node("BoilerRoom")
	check(boilers.switch_from_desk("B1").begins_with("B1 is on") and grid.is_on("1F") and boilers.crawl.state == VeinCrawl.State.ASLEEP, "B1 and 1F together wake nothing")
	check(boilers.switch_from_desk("3F").begins_with("3F is on") and grid.active.size() == 2, "and 3F trips the oldest")
	var basement: OneWayDoor = level.get_node("LaundryRoom/HallwayDoor")
	player.global_position = Vector3(23.3, 0.05, -8.3)
	await _wait(0.1)
	basement.interact(player)
	await _until(func() -> bool: return basement.is_open, 2.0)
	check(basement.is_open, "the basement stair opens from the hallway")
	var goals: Goals = level.get_node("Goals")
	await _wait(0.4)
	check(goals.step.mission == 0 and goals.step.goal.contains("(0 of 4)") and player.hud.goal._mission.text == "SHIFT", "the goal line: %s" % goals.step.goal)


## Walks everywhere, cell by cell, with two doors chained: every place of the shift can be reached on foot.
func _test_reach() -> void:
	var numbers := [_number("ambulance", [1, 4]), _number("drain", [3, 6]), _number("radio", [2, 5])]
	for number: int in numbers:
		await _start(number)
		_no_hunters()
		for door: SwingDoor in level.find_children("*", "SwingDoor", true, false):
			if not door.locked and (not door is OneWayDoor or door.bolted_message == ""):
				door.collision_layer = 0
		for path: String in ["LaundryRoom/WestDoor", "BoilerRoom/BulkheadDoor"]:
			level.get_node(path).interact(player)
		level.get_node("PaddedCell/Door").collision_layer = 0
		await _wait(3.0)
		var places := {"where the chute ends": Haul.LANDS, "the gallery": Vector3(22, 10.2, -12.3), "the west wing, 3F": Vector3(-18, 8, -10), "the west wing, 2F": Vector3(-15, 4, -9.5), "the yard": Vector3(33, 0, 9.5), "the desk": (level.get_node("Lobby/Reception/SecurityDesk") as Node3D).global_position, shift.way.lock.name: shift.way.lock.global_position}
		for spot in shift.spots:
			places[spot.name] = spot.global_position
		for handle: Node3D in level.find_children("*", "ShiftHandle", true, false):
			places[handle.name] = handle.global_position
		for i in 3 if shift.way is ExitAmbulance else 0:
			places["battery %d" % i] = ExitAmbulance.BATTERIES[i]
			places["can %d" % i] = ExitAmbulance.CANS[i]
		var cells := _walk(shift.owner.get("_start").origin)
		var far := []
		for title: String in places:
			var at: Vector3 = places[title]
			if not cells.any(func(cell: Vector3) -> bool: return at.y - cell.y > -0.3 and at.y - cell.y < 2.4 and (cell + Vector3.UP * clampf(at.y - cell.y, 0.9, 1.6)).distance_to(at) < 1.9):
				far.append(title)
		check(far.is_empty(), "shift %d, doors %s chained: all %d places can be reached on foot %s" % [number, shift.roll.chained, places.size(), far if far else ""])


## Every place on a grid of 0.25 m that he can get to from here.
func _walk(from: Vector3) -> Array[Vector3]:
	const CELL := 0.25
	var space := player.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.05
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = shape
	body.collision_mask = player.collision_mask
	body.exclude = [player.get_rid()]
	var seen := {}
	var open: Array[Vector3] = [from.snappedf(CELL)]
	var cells: Array[Vector3] = []
	while open and cells.size() < 400000:
		var at: Vector3 = open.pop_back()
		for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var to := at + way * CELL
			var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(to + Vector3.UP * 0.6, to + Vector3.DOWN * 0.8, player.collision_mask, [player.get_rid()]))
			if ground.is_empty() or ground.normal.y < 0.6:
				continue
			to.y = ground.position.y
			var key := Vector3i((to / CELL).round())
			if seen.has(key):
				continue
			body.transform = Transform3D(Basis.IDENTITY, to + Vector3.UP * 0.87)
			if space.intersect_shape(body, 1):
				continue
			seen[key] = true
			cells.append(to)
			open.append(to)
	return cells


func _test_chains() -> void:
	for pair: Array in [[1, 4], [3, 6], [2, 5]]:
		var number := 0
		for way in ShiftRoll.EXITS:
			number = maxi(number, _number(way, pair))
		await _start(number)
		_no_hunters()
		var shut := 0
		for chain in shift.chains:
			var at := chain.global_position + Vector3.UP
			var out := chain.global_basis.z * 1.0
			var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + out, at - out, 1))
			var back := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at - out, at + out, 1))
			if hit and back and [hit.collider, back.collider].all(func(what: Node) -> bool: return what == chain or not what.has_method("interact")):
				shut += 1
		check(shut == 2, "doors %s are chained from both sides" % [pair])
		# Dr. Jose has to go round, and gets everywhere.
		var map := player.get_world_3d().navigation_map
		var ends: Array = {1: [Vector3(-12, 0, -11), Vector3(-13, 0, -18)], 2: [Vector3(5, 0, -16), Vector3(-1.5, 0, -16)], 3: [Vector3(5.6, 0, -9), Vector3(10.5, 0, -9)]}[pair[0]]
		# The walk map is put together on another thread, in real time.
		var way := PackedVector3Array()
		for i in 60:
			way = NavigationServer3D.map_get_path(map, ends[0], ends[1], true, 1)
			if way:
				break
			OS.delay_msec(50)
			await _wait(0.05)
		var length := 0.0
		for i in range(1, way.size()):
			length += way[i].distance_to(way[i - 1])
		check(way.size() > 1 and way[-1].distance_to(ends[1]) < 1.0 and length > 25.0, "Dr. Jose walks %.0f m round door %d" % [length, pair[0]])
	check(true, "all six doors")


func _test_spots() -> void:
	await _start(_number("radio"))
	_no_hunters()
	check(shift.spots.size() == 24, "24 places to search")
	var hidden := shift.spots.filter(func(spot: ShiftSpot) -> bool: return spot.item != "")
	check(hidden.size() == 4, "four of them hold something")
	var blind := []
	for spot in shift.spots:
		var before := spot.global_position + spot.global_basis.z * (0.75 if spot.name.contains("Cage") else 0.85)
		before.y = floorf((spot.global_position.y + 0.5) / 4.0) * 4.0 + 0.03
		await _look_at(spot, before, spot.position.y - before.y < 0.9)
		if player.interaction_target() != spot:
			blind.append(spot.name)
	player.crouched = false
	check(blind.is_empty(), "all of them can be reached: %s" % [blind])
	var grid: PowerGrid = level.get_node("BoilerRoom/Grid")
	var drawer: ShiftSpot = shift.spots[4]
	grid.turn_on("B1")
	drawer.interact(player)
	check(not drawer.searched and player.hud._message.text.contains("circuit B1"), "with B1 on, magnets hold the drawers")
	grid.turn_off("B1")
	for spot in shift.spots:
		spot.interact(player)
	check(shift.spots.all(func(spot: ShiftSpot) -> bool: return spot.searched and spot.get_prompt(player) == ""), "without it they open")
	check(ShiftRoll.ITEMS.all(func(item: String) -> bool: return player.items.count(item) == 1), "he has all four: %s" % [player.items])
	await _wait(0.4)
	check(shift.next_step().goal.contains("lock box (0 of 4"), "now to the lock box: %s" % shift.next_step().hint)
	var lock := shift.way.lock
	await _look_at(lock, Vector3(19.0, 10.23, -12.15), true)
	check(player.interaction_target() == lock, "the lock box can be reached")
	check(lock.get_prompt(player) == "Put in: 30A fuse 1", "it takes one after the other")
	for i in 4:
		lock.interact(player)
	check(lock.is_full() and player.items.is_empty() and not lock.is_free(), "it has all four, and still no power")
	check(shift.next_step().goal == "Switch circuit 3F on", shift.next_step().goal)
	grid.turn_on("3F")
	check(lock.is_free(), "with 3F it is free")


func _test_haul() -> void:
	await _start(_number("ambulance"))
	for one: Hunter in [level.get_node("Jose"), level.get_node("Nurse")]:
		one.visits.stay()
	_no_hunters()
	var way: ExitAmbulance = shift.way
	var seen := 0
	var space := player.get_world_3d().direct_space_state
	for at: Vector3 in ExitAmbulance.BATTERIES + ExitAmbulance.CANS:
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 0.3, 1, [way.battery.get_rid(), way.fuel.get_rid()]))
		if ground and absf(ground.position.y - at.y) < 0.03:
			seen += 1
	check(seen == 6, "all six places for the heavy things have a floor and nothing above it")
	var can := way.fuel
	await _look_at(can, can.global_position + Vector3(0, 0.05, 1.0))
	check(player.interaction_target() == can and can.get_prompt(player) == "Lift the fuel can", "the can on the second floor can be lifted")
	can.interact(player)
	check(player.hauling == can and can.state == Haul.State.CARRIED, "he has it in his arms")
	player.global_position = Vector3(16, 4.05, -10)
	player.rotation.y = -PI / 2.0
	await _wait(0.2)
	Input.action_press("move_forward")
	Input.action_press("run")
	await _wait(0.8)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	Input.action_release("move_forward")
	Input.action_release("run")
	check(absf(speed - 2.55) < 0.05, "with it he walks 2.55 m/s and cannot run: %.2f" % speed)
	player.head.rotation.x = 0.0
	await _wait(0.3)
	Input.action_press("interact")
	await _wait(0.1)
	Input.action_release("interact")
	check(player.hauling == null and can.state == Haul.State.LIES and absf(can.global_position.y - 4.0) < 0.05, "INTERACT puts it down: %s" % can.global_position)
	can.interact(player)
	var hatch: ChuteHatch = level.get_node("Ward/Hatch")
	await _look_at(hatch, Vector3(17.0, 4.05, -8.2))
	check(player.interaction_target() == hatch and hatch.get_prompt(player) == "Drop the fuel can down the chute", "the hatch takes it")
	var jose: Jose = level.get_node("Jose")
	jose.sleep(false)
	jose.reset()
	jose.global_position = Vector3(18, 0, -9)
	jose._ignoring = 0.0
	hatch.interact(player)
	check(can.state == Haul.State.FALLS and player.hauling == null, "it falls")
	await _wait(1.7)
	check(can.state == Haul.State.FALLS, "for 1.8 s")
	await _wait(0.3)
	var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(can.global_position + Vector3.UP * 0.9, can.global_position + Vector3.DOWN * 0.3, 1, [can.get_rid()]))
	check(can.state == Haul.State.LIES and can.global_position.y == -4.0 and under and absf(under.position.y + 4.0) < 0.02, "and lies in the laundry room")
	check(jose.state == Hunter.State.LISTEN, "Dr. Jose has heard it through the floor")


func _test_ambulance() -> void:
	await _start(_number("ambulance"))
	_no_hunters()
	var way: ExitAmbulance = shift.way
	var car: Node3D = level.get_node("Yard/Ambulance")
	var hood: ShiftHandle = car.get_node("ShiftHood")
	var filler: ShiftHandle = car.get_node("ShiftFiller")
	var door: ShiftHandle = car.get_node("ShiftDriver")
	var lever: ShiftHandle = level.get_node("Emergency/ShiftGateLever")
	await _use(lever, Vector3(43.35, 0.05, -7.3), 1.8)
	check(not way.gate_open and player.hud._message.text.contains("lock box wants 4"), "the gate is locked: %s" % player.hud._message.text)
	await _look_at(way.lock, Vector3(42.75, 0.05, -7.3))
	check(player.interaction_target() == way.lock, "the lock box in Emergency can be reached")
	await _use(door, car.to_global(Vector3(-2.1, 0.05, -1.9)), 3.3)
	check(not shift.over and player.hud._message.text.contains("no battery"), "the ambulance is dead: %s" % player.hud._message.text)
	way.battery.take_up(Network.it.my_id())
	await _use(hood, car.to_global(Vector3(0, 0.05, -4.2)), 2.3)
	check(way.battery.state == Haul.State.FITTED and player.hauling == null, "the battery is in")
	way.fuel.take_up(Network.it.my_id())
	await _use(filler, car.to_global(Vector3(2.2, 0.05, 0.2)), 3.3)
	check(way.fuel.state == Haul.State.FITTED, "the tank is full")
	_give_all()
	check(way.lock.is_free(), "the lock is free, 1F is on")
	var jose: Jose = level.get_node("Jose")
	jose.sleep(false)
	await _use(lever, Vector3(43.35, 0.05, -7.3), 1.8)
	check(way.gate_open and not level.get_node("Yard/Shut/Leaves").visible and jose._guards_for > 100.0, "the gate opens, and Dr. Jose comes to Emergency")
	jose.sleep(true)
	check(shift.next_step().goal.begins_with("Everybody to the ambulance"), shift.next_step().goal)
	await _use(door, car.to_global(Vector3(-2.1, 0.05, -1.9)), 3.3)
	await _escaped("A")


func _test_drain() -> void:
	await _start(_number("drain"))
	_no_hunters()
	var way: ExitDrain = shift.way
	var grid: PowerGrid = level.get_node("BoilerRoom/Grid")
	var pump: ShiftHandle = level.get_node("BoilerRoom/ShiftPump")
	var wheel: ShiftHandle = level.get_node("BoilerRoom/ShiftTunnel")
	await _look_at(way.lock, Vector3(-26.9, -3.95, -12.75))
	check(player.interaction_target() == way.lock, "the lock box in the boiler room can be reached")
	await _use(wheel, Vector3(-26.8, -3.95, -11.95), 3.3)
	check(not shift.over and player.hud._message.text.contains("water"), "the water holds the bulkhead: %s" % player.hud._message.text)
	_give_all()
	await _use(pump, Vector3(-22.6, -3.95, -12.9), 2.3)
	check(not way.pumping and player.hud._message.text.contains("circuit B1"), "no power yet: %s" % player.hud._message.text)
	grid.turn_on("B1")
	await _use(pump, Vector3(-22.6, -3.95, -12.9), 2.3)
	check(way.pumping, "the pump runs")
	var crawl: VeinCrawl = level.get_node("BoilerRoom/Crawl")
	await _wait(10.0)
	var early := crawl.front
	check(crawl.mesh.visible and early > 0.2 and early < 4.0, "the veins creep: %.1f m after 10 s" % early)
	grid.turn_off("B1")
	var so_far := way.pumped
	await _wait(1.0)
	check(way.pumped - so_far < 0.1 and crawl.front - early < 0.3, "without B1 it stands still")
	grid.turn_on("B1")
	level._calm_down()
	await _wait(0.5)
	check(not way.pumping and way.pumped == 0.0 and crawl.state == VeinCrawl.State.ASLEEP and not crawl.mesh.visible and shift.next_step().goal.begins_with("Start the sump pump"), "all of them caught: the pump stops, the veins sleep, and it starts over")
	await _use(pump, Vector3(-22.6, -3.95, -12.9), 2.3)
	player.global_position = Vector3(-26.9, -3.95, -11.95)
	way.pumped = 50.0
	await _wait(8.0)
	check(crawl.front > 13.0 and Rescue.it.state == Rescue.State.UP and not player.frozen, "by the bulkhead he is safe, with %.1f m of veins" % crawl.front)
	check(VeinCrawl.way_to(Vector3(-24.2, -4, -12.4)) < crawl.front - VeinCrawl.TIPS and VeinCrawl.way_to(Vector3(-18, -4, -8.2)) < crawl.front, "the middle of the platform and the catwalks are lost by then")
	await _until(func() -> bool: return way.dry, 4.0)
	check(way.dry and crawl.state == VeinCrawl.State.ASLEEP and not way._water.visible, "after 60 s the pit is dry, and the veins are gone")
	await _use(wheel, Vector3(-26.8, -3.95, -11.95), 3.3)
	await _escaped("B")


func _test_radio() -> void:
	await _start(_number("radio"))
	_no_hunters()
	var way: ExitRadio = shift.way
	var radio: ShiftHandle = level.get_node("SurgerySuite/ShiftRadio")
	var plug: ShiftHandle = level.get_node("ThirdFloor/ShiftAerial")
	_give_all()
	level.get_node("BoilerRoom/Grid").turn_on("3F")
	await _look_at(radio, Vector3(24.45, 10.23, -12.05), true)
	check(player.interaction_target() == radio, "the transmitter in the gallery can be reached")
	Input.action_press("interact")
	await _wait(1.8)
	Input.action_release("interact")
	check(way.calling, "the call goes out")
	check(way.drops.size() == 3 and way.drops[0] >= 14.0 and way.drops[2] < 75.0, "the signal will be lost at %s s" % [way.drops])
	for i in 3:
		way.called = way.drops[i] - 0.2
		await _until(func() -> bool: return way.signal_lost, 1.0)
		var stood := way.called
		await _wait(0.5)
		check(way.signal_lost and way.called == stood, "signal lost %d, the call waits" % (i + 1))
		await _use(plug, Vector3(2.0, 8.05, -1.1), 2.8)
		check(not way.signal_lost, "plugged in again")
	level._calm_down()
	check(not way.calling and way.called == 0.0 and shift.next_step().goal.begins_with("Call for help"), "all of them caught: the call starts over")
	way.start_call()
	way.called = 89.0
	way._lost = 3
	await _escaped("C")


func _escaped(letter: String) -> void:
	await _until(func() -> bool: return shift.over, 3.0)
	var reports := level.find_children("*", "ShiftReport", true, false)
	check(shift.over and reports.size() == 1 and shift.next_step() == null, "they are out")
	if reports.is_empty():
		return
	var report: ShiftReport = reports[0]
	check(report.lines[1].text == "YOU ARE OUT" and report.lines[2].text.begins_with("EXIT " + letter), "%s, %s" % [report.lines[0].text, report.lines[2].text])
	check(not SaveGame.exists(), "nothing has been saved")


## Without a number everything is as before.
func _test_story() -> void:
	await _start(0)
	check(shift.roll == null and shift.get_child_count() == 0 and shift.spots.is_empty(), "the story has no shift in it")
	check(not level.get_node("Emergency/Quarantine/Doors").is_open and not level.get_node("BoilerRoom").calm, "its doors are locked")
