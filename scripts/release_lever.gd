class_name ReleaseLever
extends StaticBody3D
## The lever in the observation booth. One lever, two locks.

signal released

const UP := deg_to_rad(-28.0)
const DOWN := deg_to_rad(62.0)

var is_down := false

@onready var _handle: Node3D = $Handle
@onready var _sound: AudioStreamPlayer3D = $Sound


func _ready() -> void:
	_handle.rotation.z = UP


func get_prompt(_player: Player) -> String:
	return "" if is_down else "Pull the release lever"


func interact(_player: Player) -> void:
	if is_down:
		return
	set_down(true)
	_sound.play()
	released.emit()


func set_down(down: bool, at_once := false) -> void:
	is_down = down
	var turn := DOWN if down else UP
	if at_once:
		_handle.rotation.z = turn
	else:
		create_tween().set_trans(Tween.TRANS_BACK).tween_property(_handle, "rotation:z", turn, 0.35)
