class_name SwingDoor
extends AnimatableBody3D
## A door that opens from both sides and shuts by itself, or sooner by hand. It never shuts on him, and he steps back when it opens
## toward him. The night nurse opens it too. The hinge is the origin and the leaf runs along +X, 1.2 m.

signal shut

const ORDERS := ["open_by_mate", "open_by_hunter", "shut_by_hand"]

const SWING := 1.3
## Shut by hand it goes faster.
const PUSHED := 0.6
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
## Whoever opened it last, and everybody who ever did: it does not shut on any of them.
var _opener: Node3D
var _people: Array[Node3D] = []
var _tween: Tween

@onready var _closed := transform
@onready var _turn: AudioStreamPlayer3D = $Turn
@onready var _seal: AudioStreamPlayer3D = $Seal


func get_prompt(_by: Player) -> String:
	return prompt if not is_open else "Shut the door" if _may_shut() else ""


func interact(player: Player) -> void:
	if is_open:
		if _may_shut():
			SharedWorld.order(self, "shut_by_hand")
		return
	_comes(player)
	var why_not := _refusal()
	if why_not:
		player.hud.show_message(why_not)
		Sounds.at(self, "door_locked", Vector3(1, 1.1, 0), -3.0)
		return
	await _make_room(player)
	open()
	if Network.in_match():
		SharedWorld.tell(self, "open_by_mate", [Network.it.my_id()])


func _may_shut() -> bool:
	return not _closing and not _tween.is_running() and not _in_the_way()


func shut_by_hand() -> void:
	if not is_open:
		return
	_closing = true
	_swing(0.0, PUSHED)


## In co-op a teammate opens it.
func open_by_mate(id: int) -> void:
	var mate := SharedWorld.who(id)
	if mate and not is_open:
		open_for(mate, SharedWorld.it.player)


## What hunts a teammate opens it.
func open_by_hunter(path: String) -> void:
	var hunter := SharedWorld.it.owner.get_node_or_null(path) as Hunter
	if hunter and not is_open:
		open_for(hunter, SharedWorld.it.player)


## Somebody else opens it. A player who stands behind it steps back.
func open_for(who: Node3D, player: Player) -> void:
	_comes(player)
	_comes(who)
	if not player.frozen:
		await _make_room(player)
	if not is_open:
		open()


## Nobody is there. It opens, waits and shuts again. Not when he stands close to it.
func open_by_itself(player: Player) -> bool:
	if is_open or locked or _blocks(player):
		return false
	_comes(player)
	_opener = self
	open()
	return true


func _comes(who: Node3D) -> void:
	_opener = who
	if not _people.has(who):
		_people.append(who)


func _make_room(player: Player) -> void:
	var at := _from_hinge(player)
	if _blocks(player) and -at.z * signf(degrees) > 0.0:
		_turn.play()
		var clear := Vector3(clampf(at.x, stand.x, stand.y), 0.0, -signf(degrees) * CLEAR)
		await player.step_back(_closed_in_world() * clear + Vector3.UP * (player.global_position.y - global_position.y), 0.5)


func open() -> void:
	is_open = true
	_closing = false
	_since = 0.0
	_side = signf(_from_hinge(_opener).z)
	_turn.play()
	_swing(degrees, SWING)


## What he reads when it stays shut. Empty: it opens.
func _refusal() -> String:
	return locked_message if locked else ""


func _physics_process(delta: float) -> void:
	if not is_open:
		return
	if not is_instance_valid(_opener):
		# A teammate who has left the match.
		_people.assign(_people.filter(func(who: Variant) -> bool: return is_instance_valid(who)))
		_opener = _people.back() if _people else self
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
	if _in_the_way() or (signf(_from_hinge(_opener).z) == _side and _since < WAIT):
		return
	_closing = true
	_swing(0.0, SWING)


## Where somebody is, seen from the hinge of the closed door.
func _from_hinge(who: Node3D) -> Vector3:
	var at := _closed_in_world().affine_inverse() * who.global_position
	at.y = 0.0
	return at


func _closed_in_world() -> Transform3D:
	return get_parent_node_3d().global_transform * _closed


func _in_the_way() -> bool:
	return _people.any(func(who: Variant) -> bool: return is_instance_valid(who) and _blocks(who)) or Team.others().any(_blocks)


func _blocks(who: Node3D) -> bool:
	var at := _from_hinge(who)
	return at.length() < SWEEP and -at.z * signf(degrees) > -DOORWAY and not (is_open and _is_behind_leaf(at))


## Between the open leaf and the wall. It swings away from him then, and only shutting it lets him out.
func _is_behind_leaf(at: Vector3) -> bool:
	var turned := absf((_closed.basis.inverse() * basis).get_euler().y)
	return atan2(-at.z * signf(degrees), at.x) > turned


func _swing(to: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	var from := (_closed.basis.inverse() * basis).get_euler().y
	_tween.tween_method(func(angle: float) -> void: basis = _closed.basis * Basis(Vector3.UP, angle), from, deg_to_rad(to), seconds)
