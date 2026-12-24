class_name BulkheadDoor
extends Gate
## A steel door on a hand wheel. The wheel turns first, then it swings, and stays open. In mission 10 the veins slam it
## behind him and hold it.

const WHEEL_TIME := 1.4
const SLAM := 0.3

## The veins fill the room behind it.
var held := false

@onready var _wheels: Array[Node] = $Wheels.get_children()
@onready var _turn: AudioStreamPlayer3D = $Turn
@onready var _creak: AudioStreamPlayer3D = $Creak
@onready var _bang: AudioStreamPlayer3D = $Bang


func interact(player: Player) -> void:
	if held:
		_creak.play()
		player.hud.show_message("The wheel will not turn. Something holds it from inside.")
	else:
		super(player)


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


func slam() -> void:
	is_open = false
	held = true
	var tween := _new_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "rotation:y", _shut, SLAM)
	await tween.finished
	_bang.play()
	Settings.buzz(400)


func take_open(now: bool) -> void:
	if now:
		open()
	elif not held:
		slam()


## At once and in silence, for a loaded save.
func hold_shut() -> void:
	is_open = false
	held = true
	rotation.y = _shut
