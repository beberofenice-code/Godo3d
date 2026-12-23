class_name BulkheadDoor
extends Gate
## A steel door on a hand wheel. The wheel turns first, then it swings, and stays open.

const WHEEL_TIME := 1.4

@onready var _wheels: Array[Node] = $Wheels.get_children()
@onready var _turn: AudioStreamPlayer3D = $Turn
@onready var _creak: AudioStreamPlayer3D = $Creak


func open(at_once := false) -> void:
	if at_once:
		super(true)
		return
	is_open = true
	_turn.play()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for wheel: Node3D in _wheels:
		tween.tween_property(wheel, "rotation:x", TAU * 0.9, WHEEL_TIME)
	await tween.finished
	_creak.play()
	super()
