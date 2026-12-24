class_name SecurityDesk
extends StaticBody3D
## The camera and power console on the reception desk, sheet docs/sketches/ui/06_cctv_power_console.svg. Its own battery
## keeps the tube and the pager alive. The cameras need the circuit of their floor, and the switches need the boiler room.
## ConsoleScreen shows it.

signal changed
## The bell in the cafeteria.
signal rang

const COOLDOWN := 15.0
const BELL_CARRIES := 24.0

## One for each floor, in the order of PowerGrid.CIRCUITS: where it hangs, what it looks at, how wide, the render
## layers it draws, and how much light it takes in: the lamps in Emergency are bright.
const CAMERAS: Array[Dictionary] = [
	{"circuit": "1F", "name": "CAM 1F: ED", "title": "CAM 01: 1F EMERGENCY", "at": Vector3(45.2, 3.0, -11.0), "to": Vector3(33, 0.4, -11.5), "fov": 78.0, "layers": 1 | 4, "gain": 0.62},
	{"circuit": "2F", "name": "CAM 2F: WARDS", "title": "CAM 02: 2F PATIENT WARD", "at": Vector3(14.7, 6.9, -7.75), "to": Vector3(22, 4.7, -11.9), "fov": 56.0, "layers": 32768 | 512 | 4, "gain": 1.0},
	{"circuit": "3F", "name": "CAM 3F: OR", "title": "CAM 03: 3F SURGICAL CORRIDOR", "at": Vector3(17.75, 10.3, -7.3), "to": Vector3(14.9, 8.9, -9.2), "fov": 78.0, "layers": 4096 | 4, "gain": 1.0},
	{"circuit": "B1", "name": "CAM B1: MORGUE", "title": "CAM 04: B1 MORGUE", "at": Vector3(30.4, -1.3, -5.2), "to": Vector3(37, -3.4, -8), "fov": 72.0, "layers": 128 | 4, "gain": 1.0},
]

@export var boilers: BoilerRoom
## Once he saws at them nothing here answers any more.
@export var front_doors: FrontDoors

## Which of the cameras is on the tube.
var channel := 0
## What came of the last switch, for the console.
var said := ""
## Until the pager rings again, in s.
var recharging := 0.0

@onready var _bulbs: Array[Node] = $Bulbs.get_children()
@onready var _handles: Array[Node] = $Handles.get_children()
@onready var _click: AudioStreamPlayer3D = $Click
@onready var _trip: AudioStreamPlayer3D = $Trip


func _ready() -> void:
	if not boilers.is_node_ready():
		await boilers.ready
	boilers.grid.changed.connect(_changed)
	boilers.generator.started.connect(_changed)
	_changed()


func get_prompt(player: Player) -> String:
	return "" if player.frozen else "Use the security console"


func interact(player: Player) -> void:
	if front_doors.used > 0.0:
		player.hud.show_message("CASE 14, on the tube too. No switch answers.")
		return
	said = ""
	(get_tree().get_first_node_in_group("console_screen") as ConsoleScreen).open(self, player)


## What he turns to.
func place() -> Vector3:
	return ($Tube as Node3D).global_position


func has_feed() -> bool:
	return boilers.generator.running


func is_live(camera: int) -> bool:
	return has_feed() and boilers.grid.is_on(CAMERAS[camera].circuit)


func watch(camera: int) -> void:
	channel = camera
	_click.play()
	changed.emit()


func flip(circuit: String) -> void:
	var before := boilers.grid.active.duplicate()
	var tripped := boilers.grid.trips_next() if not boilers.grid.is_on(circuit) else ""
	said = boilers.switch_from_desk(circuit)
	if boilers.grid.active == before:
		_click.play()
		Settings.buzz(120)
	elif tripped:
		_trip.play()
		Settings.buzz(80)
	else:
		_click.play()
		Settings.buzz(20)
	changed.emit()


func ring() -> void:
	if recharging > 0.0:
		return
	recharging = COOLDOWN
	_click.play()
	said = "The bell rings in the cafeteria."
	Settings.buzz(40)
	changed.emit()
	rang.emit()


func _physics_process(delta: float) -> void:
	recharging = maxf(0.0, recharging - delta)


func _changed() -> void:
	for i in PowerGrid.CIRCUITS.size():
		var on := boilers.grid.is_on(PowerGrid.CIRCUITS[i])
		(_bulbs[i] as MeshInstance3D).material_override = preload("res://materials/dark.tres") if not has_feed() else preload("res://materials/glow_green.tres") if on else preload("res://materials/glow_red.tres")
		(_handles[i] as Node3D).position.x = absf((_handles[i] as Node3D).position.x) * (1.0 if on else -1.0)
	changed.emit()
