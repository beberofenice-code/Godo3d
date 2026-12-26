extends Node
## The "bright outlines" setting: a bold edge on everything the player can use right now.

## Things get a frame of thin bars, people a glowing rim.
const RIM := preload("res://assets/shaders/outline.tres")
const FRAME := preload("res://assets/shaders/outline_frame.tres")
const FRAME_NAME := "OutlineFrame"
## How far away the edges show, in m.
const REACH := 7.0
const PAUSE := 0.2

var _usable: Array[Node] = []
var _wait := 0.0

@onready var _player: Player = owner


func _ready() -> void:
	add_to_group("settings")
	apply_settings()


func apply_settings() -> void:
	var on: bool = Settings.value("outlines")
	if not on:
		for node in _usable:
			if is_instance_valid(node):
				_show_edge(node, false)
		_usable.clear()
	set_process(on)
	_wait = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = PAUSE
	if _usable.is_empty():
		_find(_player.get_parent())
	# What he threw lies somewhere new.
	if LooseThings.it:
		for thing: Node in LooseThings.it.lying.values():
			if not _usable.has(thing):
				_usable.append(thing)
	for node: Variant in _usable:
		# Taken items are gone. Open doors can be shut again, but need no edge for that.
		if is_instance_valid(node):
			_show_edge(node, node.get_prompt(_player) != "" and not _stands_open(node))


func _stands_open(node: Node) -> bool:
	return (node is DoubleDoor or node is SwingDoor or node is AmbulanceDoors or node is Gate and not node is StairGate) and node.is_open


func _find(node: Node) -> void:
	if node.has_method("interact") and node.has_method("get_prompt"):
		_usable.append(node)
	for child in node.get_children():
		_find(child)


func _show_edge(node: Node, on: bool) -> void:
	var frame: MeshInstance3D = node.get_node_or_null(FRAME_NAME)
	if frame:
		frame.visible = on
		return
	if node.find_children("*", "Skeleton3D", true, false):
		for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			if part.skin:
				part.material_overlay = RIM if on else null
	elif on:
		_add_frame(node)


## Twelve bars along the edges of the box round everything in it.
func _add_frame(node: Node3D) -> void:
	var box := AABB()
	for part: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		if part is Label3D or not part.is_visible_in_tree():
			continue
		var its := node.global_transform.affine_inverse() * part.global_transform * part.get_aabb()
		box = its if box.size == Vector3.ZERO else box.merge(its)
	if box.size == Vector3.ZERO:
		return
	var width := clampf(box.get_longest_axis_size() * 0.025, 0.006, 0.03)
	var bars := SurfaceTool.new()
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var bar := BoxMesh.new()
		bar.size = Vector3.ONE * width
		bar.size[axis] = box.size[axis] + width
		for side: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
			var at := box.get_center()
			at[u] += side.x * box.size[u] / 2.0
			at[v] += side.y * box.size[v] / 2.0
			bars.append_from(bar, 0, Transform3D(Basis.IDENTITY, at))
	var frame := MeshInstance3D.new()
	frame.name = FRAME_NAME
	frame.mesh = bars.commit()
	frame.material_override = FRAME
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.visibility_range_end = REACH
	node.add_child(frame)
