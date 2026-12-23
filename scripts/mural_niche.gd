class_name MuralNiche
extends StaticBody3D
## The small case in the forest mural, behind sealed glass. Mission 07 slides the glass down. The drawing in it is the
## first clue for mission 08.

signal read

const DROP := 0.4
const SLIDE := 1.4

var is_open := false

@onready var _pane: Node3D = $Pane
@onready var _slide: AudioStreamPlayer3D = $Slide


func get_prompt(_player: Player) -> String:
	return "Look at the drawing" if is_open else "Sealed glass"


func interact(player: Player) -> void:
	if not is_open:
		player.hud.show_message("Painted over and sealed. There is a drawing behind it.")
		return
	player.hud.show_message("A round church window in chalk. Three rings, and beside them: \"count the rings\".")
	read.emit()


func open(at_once := false) -> void:
	if is_open:
		return
	is_open = true
	if at_once:
		_pane.position.y -= DROP
		_pane.hide()
		return
	_slide.play()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_pane, "position:y", _pane.position.y - DROP, SLIDE)
	tween.tween_callback(_pane.hide)
