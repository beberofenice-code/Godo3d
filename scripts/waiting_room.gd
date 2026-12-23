class_name WaitingRoom
extends Node3D
## The main waiting room, sheet 02. The television is its main light. What it shows is in television.gd.

const DRIP_EVERY := 2.3

@export var screen: ShaderMaterial

var _time := 0.0
var _next_drip := 1.0
var _drop := 0

@onready var _cone: SpotLight3D = $Television/Cone
@onready var _full := _cone.light_energy
@onready var _hiss: AudioStreamPlayer3D = $Television/Hiss
@onready var _hum: AudioStreamPlayer3D = $Vending/Hum
@onready var _drip: AudioStreamPlayer3D = $Drip
@onready var _puddles: Array[Node] = $Puddles.get_children()


func _ready() -> void:
	for player: AudioStreamPlayer3D in [_hiss, _hum]:
		var loop: AudioStreamWAV = player.stream
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = int(loop.get_length() * loop.mix_rate)
		player.play()


func _physics_process(delta: float) -> void:
	_time += delta
	var lit := 0.86 + 0.08 * sin(_time * 5.1) + 0.06 * sin(_time * 13.7 + 1.0)
	_cone.light_energy = _full * lit
	screen.set_shader_parameter("strength", lit)
	_next_drip -= delta
	if _next_drip <= 0.0:
		_next_drip = DRIP_EVERY * randf_range(0.7, 1.4)
		_drop = (_drop + 1) % _puddles.size()
		_drip.global_position = (_puddles[_drop] as Node3D).global_position
		_drip.pitch_scale = randf_range(0.85, 1.2)
		_drip.play()
