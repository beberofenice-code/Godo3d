class_name ValveChain
extends StaticBody3D
## The chain of a valve that sits too high to reach. Each pull is one more turn; after the last the valve is shut again.

signal pulled(player: Player)

const PULL := 0.16
const TURN_TIME := 0.45

@export var letter := "A"

var _tween: Tween

@onready var _wheel: Node3D = $Wheel
@onready var _chain: Node3D = $Chain
@onready var _marks: Array[Node] = $Marks.get_children()
@onready var _sound: AudioStreamPlayer3D = $Sound


func _ready() -> void:
	show_turns(0, true)


func get_prompt(_player: Player) -> String:
	return "Pull the chain of valve %s" % letter


func interact(player: Player) -> void:
	_sound.play()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_chain, "position:y", -PULL, 0.15)
	tween.tween_property(_chain, "position:y", 0.0, 0.3)
	pulled.emit(player)


## Turns the wheel, and lights one mark for each turn.
func show_turns(turns: int, at_once := false) -> void:
	for i in _marks.size():
		(_marks[i] as Node3D).visible = i < turns
	var angle := -TAU / 3.0 * turns
	if _tween:
		_tween.kill()
	if at_once:
		_wheel.rotation.z = angle
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_wheel, "rotation:z", angle, TURN_TIME)
