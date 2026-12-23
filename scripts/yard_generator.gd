class_name YardGenerator
extends StaticBody3D
## Generator F in the yard, sheet 00. The fuse box beside the ambulance doors starts it, see fuse_box.gd.

const SHAKE := 0.006

var running := false

var _time := 0.0

@onready var _housing: Node3D = $Housing
@onready var _engine: AudioStreamPlayer3D = $Engine


func _ready() -> void:
	var loop: AudioStreamWAV = _engine.stream
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	_housing.position = Vector3(sin(_time * 71.0), absf(sin(_time * 53.0)), sin(_time * 61.0)) * SHAKE


func get_prompt(_player: Player) -> String:
	return "Look at the generator"


func interact(player: Player) -> void:
	player.hud.show_message("It roars and shakes, all on its own. A cable runs up the wall to the second floor." if running
			else "Cold and dead. The plate says: FUSE BOX BY THE AMBULANCE DOORS.")


func run() -> void:
	running = true
	_engine.play()
	$Glow.visible = true
	$Housing/Green.visible = true
	($Smoke as CPUParticles3D).emitting = true
	set_process(true)
