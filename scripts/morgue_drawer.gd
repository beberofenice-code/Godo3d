class_name MorgueDrawer
extends HidingPlace
## Drawer 04 in the morgue: he lies down in it, and it slides in with him, all but a hand's width.

const SLIDES := 1.75

@export var tray: Node3D

var _holding := false
var _lies := false
var _player: Player

@onready var _out := tray.position.z
@onready var _roll: AudioStreamPlayer3D = $Roll


## From the moment he climbs in until he is out again.
func holds() -> bool:
	return _holding


func interact(player: Player) -> void:
	if player.frozen:
		return
	super(player)
	if player.frozen:
		_player = player
		_holding = true
		_slide(_out - SLIDES)


func _physics_process(_delta: float) -> void:
	if not _holding:
		return
	if _player.hidden_in == self:
		_lies = true
	elif _lies:
		_lies = false
		_holding = false
		_slide(_out)


func _slide(to: float) -> void:
	_roll.play()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	tween.tween_property(tray, "position:z", to, SECONDS)
