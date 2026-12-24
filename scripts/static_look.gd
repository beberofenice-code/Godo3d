class_name StaticLook
extends Node3D
## The pieces of the hospital that never move or change, merged into a few large meshes by tools/bake_static.gd, because
## a phone is slow at drawing thousands of small things. The pieces themselves stay for their solids and for the scripts,
## only the camera no longer sees them. After any change to a room the tool has to run again: tests/baked.gd says when.

## The pieces that are in the merged meshes.
@export var replaced: PackedStringArray = []
## Small things that lie about loose. Their shadows cost as much as a wall's.
@export var no_shadow: PackedStringArray = []
## What they looked like, see fingerprint().
@export var fingerprint_then := 0
## How many pieces the hospital had, merged or not.
@export var pieces_then := 0


func _ready() -> void:
	for path in replaced:
		(get_parent().get_node(path) as VisualInstance3D).layers = 0
	for path in no_shadow:
		(get_parent().get_node(path) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Out in the yard, and for the ending, whole rooms are hidden.
	for part: Node3D in get_children():
		var room: Node3D = get_parent().get_node(NodePath(part.name))
		room.visibility_changed.connect(func() -> void: part.visible = room.visible)
		part.visible = room.visible


func fingerprint_now() -> int:
	var prints := []
	for path in replaced:
		prints.append(fingerprint(get_parent().get_node(path) as GeometryInstance3D))
	return str(prints).hash()


## In the scene files, without what scripts add.
static func count(level: Node) -> int:
	return level.find_children("*", "GeometryInstance3D", true, true).filter(func(piece: Node) -> bool: return not str(level.get_path_to(piece)).begins_with("Look/")).size()


## Changes with every change of the look or the place of a piece. Call it before the pieces are hidden, or give the layers.
static func fingerprint(piece: GeometryInstance3D) -> int:
	var parts: Array = [str(piece.global_transform.origin.snapped(Vector3.ONE * 0.001)), str(piece.global_basis.x.snapped(Vector3.ONE * 0.001)), str(piece.global_basis.z.snapped(Vector3.ONE * 0.001)), piece.cast_shadow]
	if piece is MultiMeshInstance3D:
		parts.append(str(places(piece.multimesh)))
		parts.append(mesh_print(piece.multimesh.mesh))
	elif piece is MeshInstance3D:
		parts.append(mesh_print(piece.mesh))
	elif piece is CSGShape3D:
		for shape: Node in [piece] + piece.find_children("*", "CSGShape3D", true, false):
			for key: String in ["operation", "size", "radius", "height", "sides", "transform", "polygon", "depth", "inner_radius", "outer_radius", "radial_segments", "rings"]:
				parts.append(str(shape.get(key)))
			parts.append(material_print(shape.get("material")))
	for i in materials(piece).size():
		parts.append(material_print(materials(piece)[i]))
	return ",".join(parts.map(func(part: Variant) -> String: return str(part))).hash()


## Where the copies are. From the stored numbers: get_instance_transform() knows nothing when there is no screen.
static func places(copies: MultiMesh) -> Array[Transform3D]:
	var found: Array[Transform3D] = []
	var numbers := copies.buffer
	var step := 12 + (4 if copies.use_colors else 0) + (4 if copies.use_custom_data else 0)
	assert(numbers.size() == step * copies.instance_count)
	for i in range(0, numbers.size(), step):
		found.append(Transform3D(
			Vector3(numbers[i], numbers[i + 4], numbers[i + 8]), Vector3(numbers[i + 1], numbers[i + 5], numbers[i + 9]),
			Vector3(numbers[i + 2], numbers[i + 6], numbers[i + 10]), Vector3(numbers[i + 3], numbers[i + 7], numbers[i + 11])))
	return found


## The box round a piece in the hospital, all copies together.
static func bounds(piece: GeometryInstance3D) -> AABB:
	if not piece is MultiMeshInstance3D:
		return piece.global_transform * piece.get_aabb()
	var box := AABB()
	for place in places(piece.multimesh):
		var one: AABB = piece.global_transform * place * piece.multimesh.mesh.get_aabb()
		box = one if box.size == Vector3.ZERO else box.merge(one)
	return box


static func mesh_print(mesh: Mesh) -> String:
	return "%s %s %d" % [mesh.get_class(), str(mesh.get_aabb()), mesh.surface_get_array_len(0) if mesh is ArrayMesh else 0]


static func materials(piece: GeometryInstance3D) -> Array[Material]:
	var found: Array[Material] = []
	if piece is MultiMeshInstance3D:
		for i in piece.multimesh.mesh.get_surface_count():
			found.append(piece.material_override if piece.material_override else piece.multimesh.mesh.surface_get_material(i))
	elif piece is MeshInstance3D:
		for i in piece.mesh.get_surface_count():
			found.append(piece.get_active_material(i))
	return found


static func material_print(material: Material) -> String:
	if not material is BaseMaterial3D:
		return material.resource_path if material else "none"
	var parts: PackedStringArray = []
	for key: String in ["albedo_color", "metallic", "metallic_specular", "roughness", "emission_enabled", "emission", "emission_energy_multiplier", "transparency", "alpha_scissor_threshold", "cull_mode", "shading_mode", "uv1_scale", "uv1_offset", "uv1_triplanar", "uv1_world_triplanar", "specular_mode"]:
		parts.append(str(material.get(key)))
	parts.append(material.albedo_texture.resource_path if material.albedo_texture else "")
	return " ".join(parts)
