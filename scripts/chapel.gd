extends Node3D
## The chapel, sheet 13. Two lamps burn behind its window, out of step: violet, then amber, then nearly dark.
## They light the glass, the painted ceiling, the floor, and leak under the doors.

const VIOLET := Color("8a5cb0")
const AMBER := Color("c28438")
const PERIOD := 9.0
## What is left of each lamp between its turns. In the corridor nothing is.
const REST := 0.3
## While the glass shrieks, mission 08.
const OUT := 0.04

## The shaders that follow the lamps.
@export var materials: Array[ShaderMaterial] = []

var _time := 0.0

@onready var _rose: RoseWindow = $Window/Rose
@onready var _violet: OmniLight3D = $Window/Violet
@onready var _amber: OmniLight3D = $Window/Amber
@onready var _violet_energy := _violet.light_energy
@onready var _amber_energy := _amber.light_energy
@onready var _leak: OmniLight3D = $Leak
@onready var _leak_energy := _leak.light_energy


func _process(delta: float) -> void:
	_time = fmod(_time + delta, PERIOD)
	var part := _time / PERIOD
	var violet := _pulse(part)
	var amber := _pulse(part - 1.0 / 3.0)
	_leak.light_color = VIOLET if violet > amber else AMBER
	_leak.light_energy = _leak_energy * maxf(violet, amber)
	violet = lerpf(REST, 1.0, violet)
	amber = lerpf(REST, 1.0, amber)
	if _rose.is_busy():
		_leak.light_energy = 0.0
		violet = OUT
		amber = OUT
	_violet.light_energy = _violet_energy * violet
	_amber.light_energy = _amber_energy * amber
	for material in materials:
		material.set_shader_parameter("violet_glow", violet)
		material.set_shader_parameter("amber_glow", amber)


## Up and down again in a third of the round.
static func _pulse(part: float) -> float:
	return sin(part * 3.0 * PI) if part > 0.0 and part < 1.0 / 3.0 else 0.0
