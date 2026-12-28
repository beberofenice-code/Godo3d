class_name DoubleDoor
extends Node3D
## A 2.2 x 2.2 m door pair, or one leaf of it, left or right. Swings toward its own -Z. He can shut it again behind him:
## nobody sees through it then, and what hunts him has to push it open. Once unlocked it stays unlocked.

signal opened
signal closed

@export var prompt := "Open the doors"
## Empty: "Shut the doors".
@export var shut_prompt := ""
## Item the player must carry. Empty means the doors are not locked.
@export var required_item := ""
@export var item_prompt := ""
@export var locked_message := "Locked."
## Off: only a script opens them. Using them says the locked message.
@export var opens_by_hand := true
## The item is used up when the doors open.
@export var item_breaks := false
@export var opened_message := ""
## Hidden when the doors open, such as a chain.
@export var remove_on_open: Node3D
@export_range(0.0, 170.0) var open_degrees := 95.0
## The left leaf swings the other way, toward +Z, as doors in hospitals often do.
@export var left_swings_back := false
## Both leaves swing away from whoever opens them, to either side.
@export var swings_away := false

## Bolted: only opens for somebody on its -Z side. After that it is open for all.
@export var bolted := false
@export var bolted_message := ""
## -1: it opens for somebody on its +Z side.
@export var bolt_side := 1.0
## Shut, it keeps out whatever hunts him. For him it opens.
var holds_them := false
## Where he steps back to when it swings toward him, seen from the door. Zero: he stays where he is.
@export var step_to := Vector3.ZERO

## Nearer than this on its -Z side he is in its way.
const SWEEP := 1.8
## The hinge of the left leaf, and from hinge to edge plus his shoulders.
const LEFT_HINGE := Vector2(-1.1, 0)
const LEFT_SWEEP := 1.55

## How long he takes to shut them, in s.
const SECONDS := 0.8
## How far from the doors he has to stand while they shut, on the side they swing to and on the other.
const CLEAR := 1.7
const CLEAR_BEHIND := 0.6
## Farther to the side than this he stands behind an open leaf.
const BEHIND_LEAF := 1.15
## Nearer than this somebody holds them open.
const TOO_NEAR := 2.0
## Where they sound from.
const MIDDLE := Vector3(0, 1.1, 0)

## Empty: steel.
@export var leaf_material: Material

var is_open := false
## Open now, or shut again since. No lock and no bolt holds it any more.
var was_opened := false
## Shut for good by slam_shut().
var slammed := false

var _tween: Tween
var _busy := false
## 1: they stand open toward -Z, -1: toward +Z.
var _way := 1.0

@onready var _left: Node3D = get_node_or_null("LeafLeft")
@onready var _right: Node3D = get_node_or_null("LeafRight")
@onready var _occluder: OccluderInstance3D = $Occluder


func _ready() -> void:
	for leaf: Node3D in [_left, _right]:
		if leaf:
			(leaf.get_node("Mesh") as MeshInstance3D).material_override = leaf_material


func get_prompt(player: Player) -> String:
	if _busy:
		return ""
	if is_open:
		if not shuts_by_hand():
			return ""
		return shut_prompt if shut_prompt else "Shut the doors" if _left and _right else "Shut the door"
	return item_prompt if is_locked() and player.items.has(required_item) else prompt


func is_locked() -> bool:
	return required_item != "" and not was_opened


## What only a script opens, only a script shuts.
func shuts_by_hand() -> bool:
	return opens_by_hand


## The bolt keeps this one out.
func bars(who: Node3D) -> bool:
	return holds_them and not is_open and who is Hunter or bolted and not was_opened and to_local(who.global_position).z * bolt_side > 0.0


## For the HUD: what it takes to open this.
func needed_item(_player: Player) -> String:
	return required_item if is_locked() else ""


func interact(player: Player) -> void:
	if _busy:
		return
	_busy = true
	if not is_open:
		await _open_by(player)
	elif shuts_by_hand():
		await _shut_by(player)
	_busy = false


func _open_by(player: Player) -> void:
	if not opens_by_hand:
		_stay_shut(player, locked_message)
		return
	if bars(player):
		_stay_shut(player, bolted_message)
		return
	if is_locked():
		if not player.items.has(required_item):
			_stay_shut(player, locked_message)
			return
		Sounds.on(player, "chain_cut" if remove_on_open else "key_turn")
		if item_breaks:
			player.items.erase(required_item)
	var at := to_local(player.global_position)
	if swings_away:
		_way = 1.0 if at.z > 0.0 else -1.0
	if step_to and at.z < 0.0 and Vector2(at.x, at.z).length() < SWEEP:
		await player.step_back(to_global(step_to) + Vector3.UP * at.y, 0.5)
		if is_open:
			return
	elif left_swings_back and at.z > 0.0 and Vector2(at.x, at.z).distance_to(LEFT_HINGE) < LEFT_SWEEP:
		await player.step_back(to_global(Vector3(at.x, at.y, LEFT_SWEEP + 0.1)), 0.5)
		if is_open:
			return
	var first := not was_opened
	if first and bolted and not remove_on_open:
		Sounds.at(self, "bolt", MIDDLE)
	open()
	if opened_message and first:
		player.hud.show_message(opened_message)


## He tries the handle, for nothing.
func _stay_shut(player: Player, why: String) -> void:
	player.hud.show_message(why)
	Sounds.at(self, "door_locked", MIDDLE, -3.0)


func _shut_by(player: Player) -> void:
	for threat: Node3D in get_tree().get_nodes_in_group("threats"):
		if threat.global_position.distance_to(global_position) < TOO_NEAR:
			player.hud.show_message("Too late to shut them.")
			return
	if Team.others().any(func(mate: Node3D) -> bool: return _stands_in_it(to_local(mate.global_position))):
		player.hud.show_message("Somebody is in the way.")
		return
	await _step_aside(player)
	await shut(SECONDS)
	closed.emit()


func _stands_in_it(at: Vector3) -> bool:
	return absf(at.y) < 1.0 and absf(at.x) < BEHIND_LEAF and absf(at.z) < _needs(at)


## How far off is out of the way, on the side he stands on.
func _needs(at: Vector3) -> float:
	return CLEAR if at.z * _way < 0.0 or left_swings_back else CLEAR_BEHIND


func _step_aside(player: Player) -> void:
	var at := to_local(player.global_position)
	if _stands_in_it(at) and not player.frozen:
		var to := to_global(Vector3(clampf(at.x, -0.5, 0.5), at.y, signf(at.z) * _needs(at)))
		if swings_away:
			to = _free_place(player, at)
		await player.step_back(to, 0.4)


## Furniture may stand near the doors. Then he steps to the side, or stays.
func _free_place(player: Player, at: Vector3) -> Vector3:
	var side := signf(at.z)
	for off: Vector2 in [Vector2(clampf(at.x, -0.5, 0.5), _needs(at)), Vector2(0, _needs(at)), Vector2(0.6, _needs(at)), Vector2(-0.6, _needs(at)), Vector2(0, 1.35), Vector2(1.6, 1.2), Vector2(-1.6, 1.2)]:
		var to := to_global(Vector3(off.x, at.y, off.y * side))
		if player.has_room(to):
			return to
	return player.global_position


## In the ending. Nobody opens it any more.
func slam_shut(why: String) -> void:
	slammed = true
	opens_by_hand = false
	locked_message = why
	if not is_open:
		return
	await shut(0.4)


func shut(seconds: float) -> void:
	is_open = false
	if seconds >= SECONDS:
		Sounds.at(self, "door_shut", MIDDLE)
	var tween := _swing()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for leaf: Node3D in [_left, _right]:
		if leaf:
			if seconds == 0.0:
				leaf.rotation.y = 0.0
				continue
			tween.tween_property(leaf, "rotation:y", 0.0, seconds)
	if seconds == 0.0:
		# At once, for a loaded save.
		tween.kill()
		_occluder.visible = true
		return
	# Not tween.finished: whoever opens them meanwhile stops this one.
	await get_tree().create_timer(seconds, false, true).timeout
	_occluder.visible = not is_open
	if seconds < SECONDS and not is_open:
		Sounds.at(self, "door_slam", MIDDLE, 0.0, 40.0)


## In co-op somebody else has opened or shut them.
func take_open(now: bool) -> void:
	if now:
		open()
		return
	if SharedWorld.it:
		_step_aside(SharedWorld.it.player)
	await shut(SECONDS)
	closed.emit()


func _left_turned() -> float:
	return deg_to_rad(-open_degrees if left_swings_back else open_degrees * _way)


## A new swing stops the one before it.
func _swing() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	return _tween


## No lock and no bolt any more, but shut: for a loaded save.
func unlock() -> void:
	was_opened = true
	if is_instance_valid(remove_on_open):
		remove_on_open.queue_free()


## At once: no swing and no noise, for a loaded save.
func open(at_once := false) -> void:
	is_open = true
	unlock()
	if slammed:
		slammed = false
		opens_by_hand = true
	_occluder.visible = false
	if at_once:
		if _left:
			_left.rotation.y = _left_turned()
		if _right:
			_right.rotation.y = deg_to_rad(-open_degrees * _way)
		return
	Sounds.at(self, "door_open", MIDDLE)
	var tween := _swing()
	tween.set_trans(Tween.TRANS_SINE)
	if _left:
		tween.tween_property(_left, "rotation:y", _left_turned(), 1.2)
	if _right:
		tween.tween_property(_right, "rotation:y", deg_to_rad(-open_degrees * _way), 1.2)
	opened.emit()
