class_name RearCorridor
extends Node3D
## The staff corridor behind the lobby, sheet 04b: from the hallway to the cafeteria. One tube works, west of the fire doors.

const DRIP_EVERY := 1.9

var _time := 0.0
var _next_drip := 1.0

@onready var service_door: DoubleDoor = $ServiceDoor
@onready var fire_doors: DoubleDoor = $FireDoors
@onready var _tube: OmniLight3D = $Lights/TubeLight
@onready var _full := _tube.light_energy
@onready var _drip: AudioStreamPlayer3D = $Leak/Drip


func _ready() -> void:
	var hum: AudioStreamPlayer3D = $Lights/Hum
	var loop: AudioStreamWAV = hum.stream
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	hum.play()


func _physics_process(delta: float) -> void:
	_time += delta
	var beat := fmod(_time, 6.3)
	_tube.light_energy = _full * (0.2 if beat > 5.4 and fmod(beat, 0.26) < 0.12 else 1.0)
	_next_drip -= delta
	if _next_drip <= 0.0:
		_next_drip = DRIP_EVERY * randf_range(0.7, 1.4)
		_drip.pitch_scale = randf_range(0.85, 1.2)
		_drip.play()
