class_name Pharmacy
extends Node3D
## The ransacked pharmacy, sheet 05, and the corridor that leads to it. In by the bent shutter, out by the staff door.
## The keycard for the upper floors lies in the cage.

const KEY := "key_cage"
## East of this X nobody can see the spotlight. Its shadows cost the most here, so it is off.
const LAMP_FROM := -18.0

@export var player: Player

var _time := 0.0

@onready var cage: Gate = $Cage/Gate
@onready var staff_door: DoubleDoor = $StaffDoor
@onready var _tube: OmniLight3D = $Corridor/TubeLight
@onready var _tube_full := _tube.light_energy
@onready var _terminal: OmniLight3D = $Desk/Glow
@onready var _terminal_full := _terminal.light_energy
@onready var _beam: SpotLight3D = $Spotlight/Beam
@onready var _padlock: Node3D = $Cage/Gate/Padlock
@onready var _click: AudioStreamPlayer3D = $Cage/Gate/Click


func _ready() -> void:
	cage.opened.connect(_on_cage_opened)


func _physics_process(delta: float) -> void:
	_time += delta
	_beam.visible = player.global_position.x < LAMP_FROM and absf(player.global_position.y) < 3.0
	_padlock.visible = not cage.is_open
	_terminal.light_energy = _terminal_full * (0.9 + 0.1 * sin(_time * 9.0))
	var beat := fmod(_time, 7.0)
	_tube.light_energy = _tube_full * (0.25 if beat > 5.2 and fmod(beat, 0.22) < 0.1 else 1.0)


## The padlock keeps the key.
func _on_cage_opened() -> void:
	_click.play()
	player.items.erase(KEY)
