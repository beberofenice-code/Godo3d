class_name ChuteHatch
extends StaticBody3D
## The flap of the laundry chute in the scrub alcove. Room 15, where it ends, is not built yet.

signal tried

const LIFT := deg_to_rad(70.0)

var _tween: Tween

@onready var _flap: Node3D = $Flap
@onready var _creak: AudioStreamPlayer3D = $Creak


func get_prompt(_player: Player) -> String:
	return "Look down the laundry chute"


func interact(player: Player) -> void:
	if _tween and _tween.is_running():
		return
	_creak.play()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_flap, "rotation:x", LIFT, 0.5)
	_tween.tween_interval(1.6)
	_tween.tween_property(_flap, "rotation:x", 0.0, 0.35)
	player.hud.show_message("It falls all the way down to the laundry, 15. Not built yet.")
	tried.emit()
