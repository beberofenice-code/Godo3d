class_name BoneSaw
extends Node3D
## The electric bone saw from the morgue: at work in the growth, or lying in the charger.

## What he carries.
const FULL := "bone_saw"
const EMPTY := "bone_saw_empty"

@export_flags_3d_render var room_layers := 1
## What flies off the blade. Empty: bits of the growth.
@export var dust: Material

var running := false

var _time := 0.0

@onready var _blade: Node3D = $Blade
@onready var _bits: CPUParticles3D = $Bits
@onready var _motor: AudioStreamPlayer3D = $Motor


func _ready() -> void:
	var sound: AudioStreamWAV = _motor.stream
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_end = int(sound.get_length() * sound.mix_rate)
	for part: VisualInstance3D in find_children("*", "VisualInstance3D", true, false):
		part.layers = room_layers
	_bits.material_override = dust


func _process(delta: float) -> void:
	if running:
		_time += delta
		_blade.rotation.y = _time * 40.0


func run(on: bool) -> void:
	running = on
	visible = on
	_bits.emitting = on
	if on:
		_motor.play()
	else:
		_motor.stop()


## How hard it works: 1 is its usual pitch.
func strain(pitch: float) -> void:
	_motor.pitch_scale = pitch
