class_name DoubleDoor
extends Node3D
## A 2.2 x 2.2 m door pair. Swings toward its own -Z. Opens once and stays open.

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

## Empty: steel.
@export var leaf_material: Material

var is_open := false

@onready var _left: Node3D = $LeafLeft
@onready var _right: Node3D = $LeafRight
@onready var _occluder: OccluderInstance3D = $Occluder


func _ready() -> void:
	for leaf: Node3D in [_left, _right]:
		(leaf.get_node("Mesh") as MeshInstance3D).material_override = leaf_material


func get_prompt(player: Player) -> String:
	if is_open:
		return ""
	return item_prompt if required_item and player.items.has(required_item) else prompt


## For the HUD: what it takes to open this.
func needed_item(_player: Player) -> String:
	return "" if is_open else required_item


func interact(player: Player) -> void:
	if is_open:
		return
	if not opens_by_hand:
		player.hud.show_message(locked_message)
		return
	if required_item:
		if not player.items.has(required_item):
			player.hud.show_message(locked_message)
			return
		if item_breaks:
			player.items.erase(required_item)
	open()
	if opened_message:
		player.hud.show_message(opened_message)


## At once: no swing and no noise, for a loaded save.
func open(at_once := false) -> void:
	is_open = true
	_occluder.visible = false
	if remove_on_open:
		remove_on_open.queue_free()
	if at_once:
		_left.rotation.y = deg_to_rad(open_degrees)
		_right.rotation.y = deg_to_rad(-open_degrees)
		return
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_property(_left, "rotation:y", deg_to_rad(open_degrees), 1.2)
	tween.tween_property(_right, "rotation:y", deg_to_rad(-open_degrees), 1.2)
	opened.emit()
