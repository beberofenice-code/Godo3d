class_name RoomKeeper
extends Node
## Switches off the rooms the player cannot see from where he is, doors open or not. Behind a wall the engine leaves
## them out by itself, but every lamp with shadows still draws them again, through floors and walls.

## Heights of his feet, in m: too far down or up to see the floor.
const FIRST: Array[AABB] = [AABB(Vector3(-60, -2.5, -60), Vector3(120, 5.8, 120))]
const SECOND: Array[AABB] = [AABB(Vector3(-60, 2.5, -60), Vector3(120, 5.0, 120))]
const THIRD: Array[AABB] = [AABB(Vector3(-60, 5.5, -60), Vector3(120, 10, 120))]
const BASEMENT: Array[AABB] = [AABB(Vector3(-60, -9, -60), Vector3(120, 8.0, 120))]
## The second floor without the east wing: from the ward the west wing is more than 20 m off, and the fog hides it.
const SECOND_WEST: Array[AABB] = [AABB(Vector3(-60, 2.5, -60), Vector3(74, 5.0, 120))]
## He falls past every floor in here.
const CHUTE := AABB(Vector3(15.5, -5, -8), Vector3(3, 16, 3))

## Where each is seen from. What is not listed here stays on.
static var seen_from: Dictionary[NodePath, Array] = {
	^"Emergency": FIRST, ^"WaitingRoom": FIRST, ^"Pharmacy": FIRST, ^"Radiology": FIRST, ^"RearCorridor": FIRST, ^"Cafeteria": FIRST,
	^"Hallway": FIRST + BASEMENT + [CHUTE],
	# Nor is it seen from the far end of the ward.
	^"Lobby": [AABB(Vector3(-60, -2.5, -60), Vector3(80, 11, 120)), AABB(Vector3(20, -2.5, -60), Vector3(40, 5, 120))],
	# Dr. Jose never leaves the first floor. From the ward nobody sees them or their lamp.
	^"Jose": [AABB(Vector3(-60, -2.5, -60), Vector3(80, 11, 120)), AABB(Vector3(20, -2.5, -60), Vector3(40, 5, 120))],
	^"Landing": [AABB(Vector3(-60, -2.5, -60), Vector3(120, 13, 120))],
	^"Ward": SECOND + [CHUTE],
	# Behind the solid south wall of the ward.
	^"Room204": SECOND_WEST + [AABB(Vector3(14, 2.5, -7.2), Vector3(46, 5, 67))],
	# Down the west stair too.
	^"IsolationSuite": [AABB(Vector3(-60, 2.5, -60), Vector3(74, 6.5, 120))],
	^"ChildrensRoom": [AABB(Vector3(-60, 2.5, -60), Vector3(74, 6.5, 120))],
	^"WestWing": SECOND_WEST + THIRD,
	# Its floor hangs over the grand stair.
	^"ThirdFloor": [AABB(Vector3(-60, 0.3, -60), Vector3(80, 15, 120)), AABB(Vector3(20, 7.0, -60), Vector3(40, 9, 120))],
	^"Stalker": THIRD,
	^"Chapel": THIRD, ^"PaddedCell": THIRD, ^"SurgerySuite": THIRD + [CHUTE],
	^"LaundryRoom": FIRST + BASEMENT + [CHUTE],
	^"Morgue": BASEMENT,
	# Not all of it: the elevator goes to every floor.
	^"Look/BoilerRoom": BASEMENT, ^"BoilerRoom/Valves": BASEMENT, ^"BoilerRoom/BulkheadDoor": BASEMENT,
	^"BoilerRoom/Generator": BASEMENT, ^"BoilerRoom/Board": BASEMENT, ^"BoilerRoom/Corridor": BASEMENT,
	^"BoilerRoom/Shell": BASEMENT, ^"BoilerRoom/BoilerCentral": BASEMENT, ^"BoilerRoom/BoilerEast": BASEMENT,
	^"BoilerRoom/DayTank": BASEMENT, ^"BoilerRoom/CorridorTube": BASEMENT,
}

@export var player: Player
## They hide all rooms themselves.
@export var exterior: Exterior
@export var yard: Yard

## Where the camera hangs that he watches on the security desk. Meanwhile nothing else is drawn.
var watched := Vector3.INF

var _rooms: Dictionary[Node3D, Array] = {}


func _ready() -> void:
	for path in seen_from:
		_rooms[get_parent().get_node(path) as Node3D] = seen_from[path]


func _process(_delta: float) -> void:
	if exterior.walking:
		# The ending, from here on it decides.
		set_process(false)
	elif not yard.rooms_hidden():
		apply(watched if watched.is_finite() else player.global_position)


func apply(at: Vector3) -> void:
	for room in _rooms:
		room.visible = _rooms[room].any(func(place: AABB) -> bool: return place.has_point(at))


func show_all() -> void:
	for room in _rooms:
		room.visible = true
