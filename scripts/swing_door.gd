class_name SwingDoor
extends AnimatableBody3D
## A door that opens from both sides and shuts by itself. It never shuts on him, and he steps back when it opens
## toward him. The hinge is the origin and the leaf runs along +X, 1.2 m.

signal shut

const SWING := 1.3
## Hinge to edge, plus his shoulders. Nearer than this, on the side it swings to, he is in its way.
const SWEEP := 1.62
const DOORWAY := 0.5
## How far he steps back when it opens toward him.
const CLEAR := 1.72
## How long it stands open when he does not go through. When he does, it shuts at once.
const WAIT := 4.0

## How far it opens. Positive swings to its -Z side, negative to its +Z side.
@export var degrees := 105.0
@export var prompt := "Open the door"
## Where he may stand after stepping back: the least and most distance from the hinge, along the shut leaf.
@export var stand := Vector2(0.5, 1.0)

## Stays shut until a script unlocks it.
@export var locked := false
@export_multiline var locked_message := ""

var is_open := false

var _since := 0.0
var _closing := false
var _side := 1.0
var _player: Player
var _tween: Tween

@onready var _closed := transform
@onready var _turn: AudioStreamPlayer3D = $Turn
@onready var _seal: AudioStreamPlayer3D = $Seal


func get_prompt(_by: Player) -> String:
	return "" if is_open else prompt


func interact(player: Player) -> void:
	if is_open:
		return
	_player = player
	var why_not := _refusal()
	if why_not:
		player.hud.show_message(why_not)
		return
	var at := _from_hinge()
	if _in_the_way() and -at.z * signf(degrees) > 0.0:
		_turn.play()
		var clear := Vector3(clampf(at.x, stand.x, stand.y), 0.0, -signf(degrees) * CLEAR)
		await player.step_back(_closed_in_world() * clear + Vector3.UP * (player.global_position.y - global_position.y), 0.5)
	open()


func open() -> void:
	is_open = true
	_closing = false
	_since = 0.0
	_side = signf(_from_hinge().z)
	_turn.play()
	_swing(degrees, SWING)


## What he reads when it stays shut. Empty: it opens.
func _refusal() -> String:
	return locked_message if locked else ""


func _physics_process(delta: float) -> void:
	if not is_open:
		return
	if _closing:
		if _in_the_way():
			open()
		elif not _tween.is_running():
			is_open = false
			_closing = false
			_seal.play()
			shut.emit()
		return
	if _tween.is_running():
		return
	_since += delta
	if _in_the_way() or (signf(_from_hinge().z) == _side and _since < WAIT):
		return
	_closing = true
	_swing(0.0, SWING)


## Where he is, seen from the hinge of the closed door.
func _from_hinge() -> Vector3:
	var at := _closed_in_world().affine_inverse() * _player.global_position
	at.y = 0.0
	return at


func _closed_in_world() -> Transform3D:
	return get_parent_node_3d().global_transform * _closed


func _in_the_way() -> bool:
	var at := _from_hinge()
	return at.length() < SWEEP and -at.z * signf(degrees) > -DOORWAY


func _swing(to: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	var from := (_closed.basis.inverse() * basis).get_euler().y
	_tween.tween_method(func(angle: float) -> void: basis = _closed.basis * Basis(Vector3.UP, angle), from, deg_to_rad(to), seconds)
