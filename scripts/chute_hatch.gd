class_name ChuteHatch
extends StaticBody3D
## A flap of the laundry chute. It faces -Z. LaundryRoom does the fall; whoever owns the hatch says when he may go in.

signal entered

const LIFT := deg_to_rad(70.0)

## What he reads as long as he may not go in.
@export_multiline var refusal := ""

var may_enter := false

var _tween: Tween

@onready var _flap: Node3D = $Flap
@onready var _creak: AudioStreamPlayer3D = $Creak


func get_prompt(player: Player) -> String:
	if player.hauling:
		return "Drop the %s down the chute" % player.hauling.title
	return "Climb into the laundry chute" if may_enter else "Laundry chute"


func interact(player: Player) -> void:
	if _tween and _tween.is_running():
		return
	swing()
	if player.hauling:
		SharedWorld.order(player.hauling, "send_down")
	elif may_enter:
		entered.emit()
	else:
		player.hud.show_message(refusal)


## The flap lifts and falls shut.
func swing() -> void:
	_creak.play()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_flap, "rotation:x", LIFT, 0.5)
	_tween.tween_interval(1.4)
	_tween.tween_property(_flap, "rotation:x", 0.0, 0.35)
