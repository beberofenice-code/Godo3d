class_name LaundryCart
extends Node3D
## The loose cart. It rolls, loudly, in front of the east door and back again.

const ROLLS := 1.5
## His lane beside its path, and how near the path he must not stand.
const LANE_Z := -5.1
const CLEAR := 1.0

@export var by_the_door: Node3D

var blocks := false

var _busy := false

@onready var _rest := transform
@onready var _rattle: AudioStreamPlayer3D = $Rattle


func get_prompt(_player: Player) -> String:
	return "" if _busy else "Push the cart away" if blocks else "Push the cart to the door"


func interact(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var at := player.global_position
	if at.z > LANE_Z + 0.3:
		await player.step_back(Vector3(clampf(at.x, 11.6, 14.3), at.y, LANE_Z), 0.5)
	player.frozen = true
	await _move()
	player.frozen = false
	blocks = not blocks
	_busy = false


## In co-op somebody else pushes it to its other place.
func roll() -> void:
	_busy = true
	blocks = not blocks
	await _move(not blocks)
	_busy = false


func _move(back := blocks) -> void:
	_rattle.play()
	var to := _rest if back else by_the_door.transform
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position", to.origin, ROLLS)
	tween.tween_property(self, "quaternion", to.basis.get_rotation_quaternion(), ROLLS)
	await tween.finished


func put_by_the_door() -> void:
	blocks = true
	transform = by_the_door.transform
