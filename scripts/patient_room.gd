class_name PatientRoom
extends Node3D
## A room for two, sheet 08, built around its own north-west corner so that it can be placed again. The red neon sign
## outside shines in through the bars, and stutters.

const STUTTER := [1.0, 0.25, 0.9, 0.15, 1.0]
const STEP := 0.07

@export var neon: StandardMaterial3D
## Only for room 204: its mission belongs to the ward.
@export var ward: Ward

var _wait := 2.0
var _step := -1

@onready var monitor: HeartMonitor = $Bedside/MonitorB
@onready var _light: SpotLight3D = $Neon
@onready var _full := _light.light_energy
@onready var _glow := neon.albedo_color


func _ready() -> void:
	if ward:
		monitor.set_up(ward, $Bedside/Order)


## The monitors. The one over bed A only ever shows a flat line.
func power(on: bool) -> void:
	monitor.power(on)
	($Bedside/MonitorA as FlatMonitor).power(on)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_step += 1
	if _step >= STUTTER.size():
		_step = -1
		_wait = randf_range(2.0, 7.0)
		return
	_wait = STEP
	_light.light_energy = _full * STUTTER[_step]
	neon.albedo_color = _glow * STUTTER[_step]
