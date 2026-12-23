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

## The barricade is out of the way.
var west_open := false

@onready var west_doors: WestStair = $Doors/ToWestWing
@onready var _pedro: Pedro = $Pedro
@onready var _lantern: Lantern = $GuardDesk/Lantern
@onready var _smoke: CPUParticles3D = $GuardDesk/Lantern/Smoke
@onready var _radio: DeskRadio = $GuardDesk/DeskRadio


func _ready() -> void:
	_show_dark()


func open_west() -> void:
	if west_open:
		return
	west_open = true
	west_doors.is_shut = false
	for plank: Node3D in [$Doors/Plank, $Doors/Plank2]:
		plank.queue_free()
	($Doors/Bookcase as Node3D).position = Vector3(-9.6, 4.95, -11.1)
	var bed: Node3D = $Doors/BedFrame
	bed.position = Vector3(-9.85, 4.95, -6.6)
	bed.rotation = Vector3.ZERO
	_show_dark()


func save_state() -> Dictionary:
	return {"dark": dark, "west_open": west_open}


func load_state(state: Dictionary) -> void:
	dark = state.get("dark") == true
	if state.get("west_open") == true:
		open_west()


func _show_dark() -> void:
	_lantern.lit = not dark or west_open
	_smoke.emitting = not _lantern.lit
	_pedro.visible = not dark
	# Also takes his body out of the way.
	_pedro.process_mode = Node.PROCESS_MODE_DISABLED if dark else Node.PROCESS_MODE_INHERIT
	_radio.set_present(dark)
