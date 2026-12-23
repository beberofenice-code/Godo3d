class_name NoisyFloor
extends Area3D
## Pill bottles on the floor. Dr. Jose hears every step on them, the soft ones from less far.

## How far a step carries, in m. Crouched it is less than half.
const CARRIES := 15.0
const EVERY := 0.42

var _player: Player
var _wait := 0.0

@onready var _sound: AudioStreamPlayer3D = $Sound


func _ready() -> void:
	body_entered.connect(_on_entered)
	body_exited.connect(_on_left)


func _on_entered(body: Node3D) -> void:
	if body is Player:
		_player = body
		_player.loud_floor = CARRIES


func _on_left(body: Node3D) -> void:
	if body == _player:
		_player.loud_floor = 0.0
		_player = null


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _player == null or _wait > 0.0 or _player.frozen or _player.get_real_velocity().length() < 0.3:
		return
	_wait = EVERY * (1.6 if _player.crouched else 1.0)
	_sound.global_position = _player.global_position
	_sound.volume_db = -14.0 if _player.crouched else 0.0
	_sound.pitch_scale = randf_range(0.85, 1.15)
	_sound.play()
