class_name Crib
extends Node3D
## The crib under the nursery mobile. The night lamp on the floor throws the mobile's shadow on the ceiling.
## A nudge sets it swinging, and the shadow walks.

const DRIFT := deg_to_rad(4.0)
const NUDGED := deg_to_rad(75.0)
const TILT := deg_to_rad(9.0)
## Seconds until a nudge has died down to a third.
const FADES := 3.0

## From 1 right after a nudge down to 0.
var swing := 0.0

var _time := 0.0

@onready var _mobile: Node3D = $Mobile
@onready var _turning: Node3D = $Mobile/Turning
@onready var _creak: AudioStreamPlayer3D = $Creak


func get_prompt(_player: Player) -> String:
	return "Nudge the crib"


func interact(_player: Player) -> void:
	swing = 1.0
	_time = 0.0
	_creak.play()


func _physics_process(delta: float) -> void:
	_time += delta
	swing *= exp(-delta / FADES)
	_turning.rotation.y = wrapf(_turning.rotation.y + (DRIFT + NUDGED * swing) * delta, 0.0, TAU)
	_mobile.rotation = Vector3(sin(_time * 5.1), 0.0, sin(_time * 4.3)) * TILT * swing
