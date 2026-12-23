class_name GrowthDoor
extends AnimatableBody3D
## The door into the scrub alcove. It stands open until the growth slams it, and stays shut as long as that holds it.

const SLAM := 0.35

@export_range(0.0, 170.0) var open_degrees := 110.0

var is_open := true

var _tween: Tween

@onready var _slam: AudioStreamPlayer3D = $Slam
@onready var _creak: AudioStreamPlayer3D = $Creak


func _ready() -> void:
	rotation.y = _open_angle()


func get_prompt(_player: Player) -> String:
	return "" if is_open else "Pull at the door"


func interact(player: Player) -> void:
	if not is_open:
		_creak.play()
		player.hud.show_message("The growth holds it shut. There must be another way out.")


func slam() -> void:
	is_open = false
	_turn(0.0, SLAM)
	await _tween.finished
	_slam.play()
	Settings.buzz(120)


## At once and in silence: he is not there to see it.
func let_go() -> void:
	is_open = true
	if _tween:
		_tween.kill()
	rotation.y = _open_angle()


func _open_angle() -> float:
	return deg_to_rad(-open_degrees)


func _turn(to: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "rotation:y", to, seconds)
