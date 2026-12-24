class_name DoubleDoor
extends Node3D
## A 2.2 x 2.2 m door pair, or one leaf of it, left or right. Swings toward its own -Z. Opens once and stays open, but
## see fire_doors.gd.

signal opened

@export var prompt := "Open the doors"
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

## Bolted: only opens for somebody on its -Z side. After that it is open for all.
@export var bolted := false
@export var bolted_message := ""
## Where he steps back to when it swings toward him, seen from the door. Zero: he stays where he is.
@export var step_to := Vector3.ZERO

## Nearer than this on its -Z side he is in its way.
const SWEEP := 1.8
## The hinge of the left leaf, and from hinge to edge plus his shoulders.
const LEFT_HINGE := Vector2(-1.1, 0)
const LEFT_SWEEP := 1.55

## Empty: steel.
@export var leaf_material: Material

var is_open := false
## Shut for good by slam_shut().
var slammed := false

var _tween: Tween

@onready var _left: Node3D = get_node_or_null("LeafLeft")
@onready var _right: Node3D = get_node_or_null("LeafRight")
@onready var _occluder: OccluderInstance3D = $Occluder


func _ready() -> void:
	for leaf: Node3D in [_left, _right]:
		if leaf:
			(leaf.get_node("Mesh") as MeshInstance3D).material_override = leaf_material


func get_prompt(player: Player) -> String:
	if is_open:
		return ""
	return item_prompt if required_item and player.items.has(required_item) else prompt


## The bolt keeps this one out.
func bars(who: Node3D) -> bool:
	return bolted and not is_open and to_local(who.global_position).z > 0.0


## For the HUD: what it takes to open this.
func needed_item(_player: Player) -> String:
	return "" if is_open else required_item


func interact(player: Player) -> void:
	if is_open:
		return
	if not opens_by_hand:
		player.hud.show_message(locked_message)
		return
	if bars(player):
		player.hud.show_message(bolted_message)
		return
	if required_item:
		if not player.items.has(required_item):
			player.hud.show_message(locked_message)
			return
		if item_breaks:
			player.items.erase(required_item)
	var at := to_local(player.global_position)
	if step_to and at.z < 0.0 and Vector2(at.x, at.z).length() < SWEEP:
		await player.step_back(to_global(step_to) + Vector3.UP * at.y, 0.5)
		if is_open:
			return
	elif left_swings_back and at.z > 0.0 and Vector2(at.x, at.z).distance_to(LEFT_HINGE) < LEFT_SWEEP:
		await player.step_back(to_global(Vector3(at.x, at.y, LEFT_SWEEP + 0.1)), 0.5)
		if is_open:
			return
	open()
	if opened_message:
		player.hud.show_message(opened_message)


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
	var tween := _swing()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for leaf: Node3D in [_left, _right]:
		if leaf:
			tween.tween_property(leaf, "rotation:y", 0.0, seconds)
	# Not tween.finished: whoever opens them meanwhile stops this one.
	await get_tree().create_timer(seconds, false, true).timeout
	_occluder.visible = not is_open


## In co-op somebody else has opened or shut them.
func take_open(now: bool) -> void:
	if now:
		open()
	else:
		shut(0.8)


func _left_turned() -> float:
	return deg_to_rad(-open_degrees if left_swings_back else open_degrees)


## A new swing stops the one before it.
func _swing() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	return _tween


## At once: no swing and no noise, for a loaded save.
func open(at_once := false) -> void:
	is_open = true
	if slammed:
		slammed = false
		opens_by_hand = true
	_occluder.visible = false
	if remove_on_open:
		remove_on_open.queue_free()
	if at_once:
		if _left:
			_left.rotation.y = _left_turned()
		if _right:
			_right.rotation.y = deg_to_rad(-open_degrees)
		return
	var tween := _swing()
	tween.set_trans(Tween.TRANS_SINE)
	if _left:
		tween.tween_property(_left, "rotation:y", _left_turned(), 1.2)
	if _right:
		tween.tween_property(_right, "rotation:y", deg_to_rad(-open_degrees), 1.2)
	opened.emit()
