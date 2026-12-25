class_name Landing
extends Node3D
## The second floor landing. With the third floor key in hand it is dark: the lantern is out
## and Pedro is gone. Only his radio is left on the desk. Coming back through the west wing doors
## shoves the barricade aside, and the lantern burns again.

@export var dark := false:
	set(value):
		dark = value
		if is_node_ready():
			_show_dark()

## A friend plays Pedro in co-op, so nobody waits at the desk.
var pedro_is_out := false:
	set(value):
		pedro_is_out = value
		_show_dark()

const SHOVE_TIME := 0.8
## Where the barricade ends up: which thing, its place, its turn in degrees.
const PUSHED := [
	["Bookcase", Vector3(-9.6, 4.95, -11.1), Vector3.ZERO],
	["BedFrame", Vector3(-9.85, 4.95, -6.6), Vector3.ZERO],
	["Crate", Vector3(-8.4, 4.425, -6.6), Vector3(0, 20, 0)],
	["Plank", Vector3(-7.9, 4.03, -10.7), Vector3(0, 25, 90)],
	["Plank2", Vector3(-7.4, 4.03, -7.2), Vector3(0, -40, 90)],
]

## The barricade is out of the way.
var west_open := false

@onready var west_doors: BarricadedDoors = $Doors/ToWestWing
@onready var third_floor_gate: StairGate = $ThirdFloorGate
@onready var _doors: Node3D = $Doors
@onready var _pedro: Pedro = $Pedro
@onready var _lantern: Lantern = $GuardDesk/Lantern
@onready var _smoke: CPUParticles3D = $GuardDesk/Lantern/Smoke
@onready var _radio: DeskRadio = $GuardDesk/DeskRadio


func _ready() -> void:
	west_doors.opened.connect(open_west)
	_show_dark()


## Out of the way of the doors, and the lantern burns again.
func open_west(at_once := false) -> void:
	if west_open:
		return
	west_open = true
	if not west_doors.was_opened:
		west_doors.open(true)
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	for thing: Array in PUSHED:
		var node: Node3D = _doors.get_node(thing[0])
		var turn: Vector3 = thing[2] * PI / 180.0
		if thing[0].begins_with("Plank"):
			(node as CollisionObject3D).collision_layer = 0
		if at_once:
			node.position = thing[1]
			node.rotation = turn
		else:
			tween.tween_property(node, "position", thing[1], SHOVE_TIME)
			tween.tween_property(node, "rotation", turn, SHOVE_TIME)
	if at_once:
		tween.kill()
	_show_dark()


func save_state() -> Dictionary:
	return {"dark": dark, "west_open": west_open}


func load_state(state: Dictionary) -> void:
	dark = state.get("dark") == true
	if state.get("west_open") == true:
		open_west(true)


func _show_dark() -> void:
	_lantern.lit = not dark or west_open
	_smoke.emitting = not _lantern.lit
	_pedro.visible = not dark and not pedro_is_out
	# Also takes his body out of the way.
	_pedro.process_mode = Node.PROCESS_MODE_DISABLED if not _pedro.visible else Node.PROCESS_MODE_INHERIT
	_radio.set_present(dark)


## In co-op somebody else has the key, or has come back through the west wing.
func take_state(state: Dictionary) -> void:
	dark = state.dark
	if state.west_open:
		open_west()
