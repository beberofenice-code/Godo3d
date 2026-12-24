class_name ShiftDirector
extends Node
## Co-op: the quarantine shift, sheet docs/sketches/systems/07. The locks of the story stand open. The host rolls a number,
## and from it every phone makes the same shift by itself: two fire doors are chained, four things lie somewhere, and one
## of three ways out can be used. In the story, alone or in co-op, this node does nothing.

const ORDERS := ["finish"]
## The hospital with missions 1 to 6 done, see tools/build_third_floor_start.gd. The rest is opened here.
const START := "res://maps/third_floor_start.json"
const ALSO_OPEN: Array[String] = ["LaundryRoom/Stair/Gate", "Morgue/Doors", "Chapel/Doors", "Lobby/GrandStair/FlightEast/CardGate", "Lobby/GrandStair/FlightWest/CardGate", "RearCorridor/ServiceDoor", "RearCorridor/FireDoors", "Cafeteria/FireDoors", "Cafeteria/ToWaitingRoom", "WaitingRoom/CafeteriaDoors", "Lobby/Doors/ToHallway"]
const STATES := {
	"LaundryRoom": {"clear": true, "snapped": true, "loose": true, "cut": 1.0},
	"ChildrensRoom": {"tray": true},
	"ChildrensRoom/Tray/Cassette": {"solved": true, "marks": true, "drawing": true},
	"Chapel/Window/Rose": {"solved": true, "marks": true},
	"PaddedCell": {"torn": true},
	"SurgerySuite": {"awake": true, "tape": true},
	"Morgue": {"over": true},
	"Morgue/Report": {"solved": true},
}
## The fire doors: [the doors that are there anyway, room, middle of the doorway, turn, width, render layer]
const DOORS: Dictionary[int, Array] = {
	1: ["Cafeteria/ToWaitingRoom", "Cafeteria", Vector3(-13, 0, -16), 0.0, 2.2, 4096 | 262144],
	2: ["RearCorridor/FireDoors", "RearCorridor", Vector3(2, 0, -16), PI / 2.0, 2.2, 4096],
	3: ["Lobby/Doors/ToHallway", "Lobby", Vector3(8.1, 0, -9), PI / 2.0, 2.2, 1 | 65536],
	4: ["", "Landing", Vector3(-10.1, 4, -9), PI / 2.0, 2.2, 16 | 64],
	5: ["", "WestWing", Vector3(-18.5, 8, -7.25), 0.0, 1.4, 64],
	6: ["", "ThirdFloor", Vector3(-6.1, 8, -6.95), PI / 2.0, 2.2, 32 | 64],
}
const DOOR_NAMES: Dictionary[int, String] = {
	1: "cafeteria to waiting room", 2: "rear corridor", 3: "lobby to hallway", 4: "second floor to west wing", 5: "west stair", 6: "third floor to west wing",
}
## The numbers of the drawers that can be searched.
const DRAWERS: Array[int] = [1, 2, 3, 6, 7, 8, 11, 12, 13, 15]
const NIGHTSTANDS_NORTH: Array[float] = [16.78, 20.78, 24.78, 26.78]
const NIGHTSTANDS_SOUTH: Array[float] = [20.78, 22.78, 24.78, 26.78]
const TEARS: Array[Array] = [[Vector3(-12.17, 9.05, -5.3), -PI / 2.0], [Vector3(-16.33, 9.1, -4.6), PI / 2.0], [Vector3(-13.3, 9.15, -3.07), PI]]
const WHERE: Dictionary[String, String] = {
	ShiftRoll.MORGUE: "a drawer in the morgue (basement, circuit B1 has to be off)",
	ShiftRoll.CAGE: "the wire cage of the pharmacy",
	ShiftRoll.WARD: "a nightstand in the second floor ward",
	ShiftRoll.CELL: "a tear in the padded cell on the third floor",
}
## Things that are carried through many rooms: lit by the lamps of each, but not on the layers of the people.
const EVERY_ROOM := 0xFFFFF & ~0b1010

static var it: ShiftDirector
## For tests and pictures: the number of a shift outside of a match.
static var try_out := 0

@export var player: Player
@export var third_floor_link: NavigationLink3D

var roll: ShiftRoll
var way: ShiftExit
var spots: Array[ShiftSpot] = []
var chains: Array[ChainedDoors] = []
var over := false

var _began := 0


func _enter_tree() -> void:
	it = self


func _exit_tree() -> void:
	if it == self:
		it = null


## 0: the story. The network may be gone already when they are out.
static func number() -> int:
	if it and it.roll:
		return it.roll.number
	return Network.it.shift if Network.in_match() else try_out


static func is_on() -> bool:
	return number() != 0


## The level calls it instead of loading a save.
func prepare() -> void:
	roll = ShiftRoll.new(number())
	_began = Time.get_ticks_msec()
	_open_the_hospital()
	for door in roll.chained:
		_chain(door)
	_hide_things()
	match roll.way_out:
		ShiftRoll.AMBULANCE:
			way = ExitAmbulance.new()
		ShiftRoll.DRAIN:
			way = ExitDrain.new()
		_:
			way = ExitRadio.new()
	way.name = "WayOut"
	way.level = owner
	way.player = player
	way.roll = roll
	add_child(way)
	way.set_up(0)
	player.hud.show_message.call_deferred("QUARANTINE SHIFT %d. Exit %s. Chained: %s." % [roll.number, way.title, " and ".join(roll.chained.map(func(door: int) -> String: return DOOR_NAMES[door]))])


## All locks of the story are open, its things are gone, and its puzzles are done. Spare batteries stay.
func _open_the_hospital() -> void:
	var start: Dictionary = (load(START) as JSON).data
	var states: Dictionary = start.states.duplicate(true)
	states.erase("Player/Lamp")
	states.merge(STATES, true)
	states["Landing"] = {"dark": false, "west_open": not roll.chained.has(4)}
	states["ThirdFloor"] = {"released": true, "gate_open": not roll.chained.has(6)}
	var boilers: BoilerRoom = owner.get_node("BoilerRoom")
	boilers.calm = true
	states["BoilerRoom"] = {"running": true, "cut": true, "grown": false, "levers": {"1F": 1.0, "3F": 1.0}, "sealed": false, "on": ["2F"]}
	var shut := roll.chained.map(func(door: int) -> String: return DOORS[door][0])
	var open := {}
	for path: String in start.open + ALSO_OPEN:
		if not shut.has(path):
			open[path] = true
	(owner.get_node("Saving") as LevelSave).put_back(open.keys(), states)
	boilers.grid.turn_on("1F")
	(owner.get_node("LaundryRoom/HallwayDoor") as OneWayDoor).bolted_message = ""
	for thing: Pickup in owner.find_children("*", "Pickup", true, false):
		if thing.item != "battery":
			thing.queue_free()


func _chain(door: int) -> void:
	var one := DOORS[door]
	var room: Node3D = owner.get_node(one[1])
	chains.append(ChainedDoors.make(room, "Chained%d" % door, one[2], one[3], one[4], one[5], door == 5))
	var behind := owner.get_node_or_null(one[0] if one[0] else "Landing/Doors/ToWestWing") as DoubleDoor
	if behind and (one[0] or door == 4):
		# Not a hand on them from the other side either.
		for leaf: CollisionObject3D in behind.find_children("*", "CollisionObject3D", true, false):
			leaf.collision_layer = 0
	if door <= 3:
		ChainedDoors.cut(owner.get_node("Navigation"), one[2], one[3], one[4])
	elif door == 6:
		third_floor_link.navigation_layers = 0
		(owner.get_node("ThirdFloor/Lever") as CollisionObject3D).collision_layer = 0


func _hide_things() -> void:
	var grid: PowerGrid = owner.get_node("BoilerRoom/Grid")
	for i in DRAWERS.size():
		var n := DRAWERS[i] - 1
		var at := Vector3(34.4 + 0.8 * (n % 5), -3.66 + 0.68 * (n / 5), -11.0)
		var spot := _spot("Morgue", ShiftRoll.MORGUE, i, "drawer %02d" % DRAWERS[i], Transform3D(Basis.IDENTITY, at), Vector2(0.62, 0.5), 128, true, false)
		spot.held_by = "B1"
		spot.grid = grid
	for i in 3:
		_spot("Pharmacy", ShiftRoll.CAGE, i, "the shelf", Transform3D(Basis.IDENTITY, Vector3(-24.05, 0.32 + 0.3 * i, -15.39)), Vector2(0.5, 0.2), 524288, true, true)
	for i in NIGHTSTANDS_NORTH.size() + NIGHTSTANDS_SOUTH.size():
		var north := i < NIGHTSTANDS_NORTH.size()
		var at := Vector3(NIGHTSTANDS_NORTH[i], 4.47, -15.28) if north else Vector3(NIGHTSTANDS_SOUTH[i - NIGHTSTANDS_NORTH.size()], 4.47, -7.72)
		_spot("Ward", ShiftRoll.WARD, i, "the nightstand", Transform3D(Basis(Vector3.UP, 0.0 if north else PI), at), Vector2(0.34, 0.2), 32768, true, true)
	for i in TEARS.size():
		_spot("PaddedCell", ShiftRoll.CELL, i, "the torn padding", Transform3D(Basis(Vector3.UP, TEARS[i][1]), TEARS[i][0]), Vector2(0.42, 0.3), 256, false, true)


func _spot(room: String, place: String, i: int, title: String, at: Transform3D, size: Vector2, layer: int, is_drawer: bool, seen: bool) -> ShiftSpot:
	var spot := ShiftSpot.make(owner.get_node(room), "Shift%s%d" % [place.capitalize(), i], title, at, size, layer, is_drawer, seen)
	spot.item = roll.at(place, i)
	spots.append(spot)
	return spot


## Which of the four things somebody has found.
func found() -> Array:
	return spots.filter(func(spot: ShiftSpot) -> bool: return spot.searched and spot.item != "").map(func(spot: ShiftSpot) -> String: return spot.item)


## For the goal line.
func next_step() -> Goals.Step:
	if over:
		return null
	var have := found()
	if have.size() < ShiftRoll.ITEMS.size():
		var left := roll.hidden.keys().filter(func(item: String) -> bool: return item not in have)
		var hint := "Still out there: %s." % ", ".join(left.map(func(item: String) -> String: return WHERE[roll.hidden[item][0]]))
		if way is ExitAmbulance:
			hint += " The ambulance also wants a car battery (third floor) and a fuel can (second floor)."
		return Goals.Step.new("shift_find_%d" % have.size(), 0, "Find two 30A fuses, a keycard and a code (%d of 4)" % have.size(), hint)
	if not way.lock.is_full():
		return Goals.Step.new("shift_lock", 0, "Take all four to the lock box (%d of 4 in)" % way.lock.inside.size(), "Exit %s. The lock box is %s." % [way.title, _lock_place()])
	if not way.lock.is_free():
		return Goals.Step.new("shift_power", 0, "Switch circuit %s on" % way.lock.circuit, "At the security desk in the lobby, or on the board in the boiler room. Two circuits at most: a third trips the oldest.")
	var step := way.step()
	return Goals.Step.new("shift_way_" + step[0].left(12), 0, step[0], step[1])


func _lock_place() -> String:
	if way is ExitAmbulance:
		return "in Emergency, on the wall beside the ambulance doors"
	if way is ExitDrain:
		return "on the west wall of the boiler room, in the basement"
	return "in the viewing gallery over the operating room, third floor"


## Nobody was left standing.
func calm_down() -> void:
	if way:
		way.reset()


## On all phones: they are out.
func finish() -> void:
	if over:
		return
	over = true
	var report := ShiftReport.new()
	owner.add_child(report)
	report.play(player, roll.number, way.title, (Time.get_ticks_msec() - _began) / 1000)
