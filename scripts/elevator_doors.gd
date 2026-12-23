class_name ElevatorDoors
extends Node3D
## A pair of sliding leaves. Until they are all the way open nobody gets through. Looked at, they say `message`.

const SLIDE := 1.0
## What is left of a leaf that stands open.
const LEFT_OVER := 0.12

@export var prompt := "Elevator"
@export_multiline var message := ""
## 0 is shut, 1 is open. Some were forced a little long ago.
@export_range(0.0, 1.0) var gap := 0.0

var _tween: Tween

@onready var _leaves: Array[Node] = $Leaves.get_children()
@onready var _shape: CollisionShape3D = $Body/Collision
@onready var _sound: AudioStreamPlayer3D = $Sound


func _ready() -> void:
	_show(gap)
	_shape.disabled = gap >= 1.0


func get_prompt(_player: Player) -> String:
	return prompt


func interact(player: Player) -> void:
	if message:
		player.hud.show_message(message)


func is_open() -> bool:
	return gap >= 1.0


## Shutting, they are in the way at once. Opening, only until they are open.
func slide(to: float, at_once := false) -> void:
	if _tween:
		_tween.kill()
	if to < 1.0:
		_shape.set_deferred("disabled", false)
	if at_once or gap == to:
		_show(to)
	else:
		_sound.play()
		_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
		_tween.tween_method(_show, gap, to, SLIDE)
		await _tween.finished
	if to >= 1.0:
		_shape.set_deferred("disabled", true)


## Each leaf hangs on its outer edge and folds into it.
func _show(open: float) -> void:
	gap = open
	for leaf: Node3D in _leaves:
		leaf.scale.x = lerpf(1.0, LEFT_OVER, open)
