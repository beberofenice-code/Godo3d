extends SceneTree
## Merges the pieces that never change into scenes/baked/look.scn, see scripts/static_look.gd.
##   godot --headless --path . -s tools/bake_static.gd
## tools/moving_parts.txt lists the pieces that move, hide or change color somewhere in the game.

const OUT := "res://scenes/baked/look.scn"
const MOVING := "res://tools/moving_parts.txt"
const PLACE := "res://scenes/greybox.tscn"
## Larger rooms are cut into pieces of this size, in m, so that the part behind the player is not drawn.
const CELL := 14.0
## Hidden until he is out there. Seen from far, so the pieces are larger.
const OUTSIDE: PackedStringArray = ["Yard", "Exterior"]
const CELL_OUTSIDE := 32.0
## Groups that scripts hold only to find something in them.
const SAFE: PackedStringArray = ["Lobby/Reception", "IsolationSuite/Airlock"]
## Anything loose that is smaller than this, in m, throws no shadow, except where the shadow itself is part of a puzzle.
const SMALL := 0.3
const NEEDS_SHADOW: PackedStringArray = ["ChildrensRoom/CribMobile", "Chapel/Window", "Player", "Jose", "Nurse", "Landing/Pedro"]
const KNOWN: PackedStringArray = ["albedo_color", "albedo_texture", "roughness", "metallic", "uv1_scale", "uv1_offset", "uv1_triplanar", "uv1_world_triplanar", "texture_filter", "resource_name", "resource_local_to_scene"]

var plain := StandardMaterial3D.new()
## By room, layers, material and cell.
var groups := {}
var shadows := {}
var pictures := {}
var skipped := {}
var held := {}
## Whole groups that scripts hold. They stay as they are, except for the rooms (the merged meshes hide with them) and SAFE.
var groups_held := {}


func _initialize() -> void:
	await process_frame
	var level: Node3D = (load(PLACE) as PackedScene).instantiate()
	if level.has_node("Look"):
		level.get_node("Look").free()
	var pieces := StaticLook.count(level)
	# Rooms he cannot see are not to be left out.
	for keeper: String in ["RoomKeeper", "LampKeeper"]:
		level.get_node(keeper).free()
	root.add_child(level)
	current_scene = level
	for i in 3:
		await process_frame
	# Their scripts have hidden them by now.
	for name in OUTSIDE:
		level.get_node(name).set_process(false)
		level.get_node(name).visible = true
	var moving := {}
	for line in FileAccess.get_file_as_string(MOVING).split("\n", false):
		moving[line] = true
	_held(level)
	var look := StaticLook.new()
	look.pieces_then = pieces
	look.name = "Look"
	var prints := []
	for piece: GeometryInstance3D in level.find_children("*", "GeometryInstance3D", true, false):
		var why := _why_not(level, piece, moving)
		if why:
			skipped[why] = skipped.get(why, 0) + 1
			if _small(level, piece):
				look.no_shadow.append(str(level.get_path_to(piece)))
			continue
		if _take(level, piece):
			look.replaced.append(str(level.get_path_to(piece)))
			prints.append(StaticLook.fingerprint(piece))
	look.fingerprint_then = str(prints).hash()
	var triangles := _write(look)
	var scene := PackedScene.new()
	scene.pack(look)
	DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
	print("saved: ", ResourceSaver.save(scene, OUT, ResourceSaver.FLAG_COMPRESS))
	print("%d pieces became %d meshes, %d triangles, %d small ones lost their shadow. Left alone: %s" % [look.replaced.size(), look.find_children("*", "MeshInstance3D", true, false).size(), triangles, look.no_shadow.size(), skipped])
	quit()


## The pieces and materials that scripts have in their variables: they may change in a way that no test shows.
func _held(level: Node) -> void:
	for node: Node in level.find_children("*", "", true, false):
		var script: Script = node.get_script()
		if script == null:
			continue
		for property in script.get_script_property_list():
			if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				_hold(level, node.get(property.name))


func _hold(level: Node, value: Variant) -> void:
	if typeof(value) == TYPE_OBJECT and not is_instance_valid(value):
		# Nothing, or one of the keepers that are gone here.
		return
	if value is Array:
		for one: Variant in value:
			_hold(level, one)
	elif value is Dictionary:
		_hold(level, value.keys() + value.values())
	elif value is GeometryInstance3D or value is Material:
		held[value] = true
	elif value is Node3D and is_instance_valid(value) and level.is_ancestor_of(value) and not value is Light3D and not value is CollisionObject3D:
		if value.get_parent() != level and str(level.get_path_to(value)) not in SAFE:
			groups_held[value] = true


func _why_not(level: Node, piece: GeometryInstance3D, moving: Dictionary) -> String:
	var path := str(level.get_path_to(piece))
	if not (piece is MeshInstance3D or piece is MultiMeshInstance3D or piece is CSGShape3D):
		return "text and particles"
	if piece is CSGShape3D and not piece.is_root_shape():
		return "part of another"
	if not piece.is_inside_tree():
		print("not in the tree: ", path)
		return "hidden"
	if moving.has(path):
		return "changes"
	if not piece.is_visible_in_tree() or piece.layers == 0:
		return "hidden"
	if held.has(piece) or StaticLook.materials(piece).any(func(thing: Variant) -> bool: return held.has(thing)):
		return "held by a script"
	if piece is CSGShape3D:
		if piece.find_children("*", "CSGShape3D", true, false).any(func(thing: Variant) -> bool: return held.has(thing)) or held.has(piece.get("material")):
			return "held by a script"
		for part in piece.find_children("*", "CSGShape3D", true, false):
			if moving.has(str(level.get_path_to(part))):
				return "changes"
	if piece.material_overlay or piece.transparency > 0.0 or piece.visibility_range_end > 0.0:
		return "special"
	if piece is MeshInstance3D and (piece.mesh == null or piece.skin or not piece.skeleton.is_empty() and piece.get_node_or_null(piece.skeleton) is Skeleton3D):
		return "special"
	if piece is MultiMeshInstance3D and (piece.multimesh == null or piece.multimesh.mesh == null or piece.multimesh.use_colors or piece.multimesh.visible_instance_count >= 0):
		return "special"
	if piece.get_script():
		return "has a script"
	var above := piece.get_parent()
	while above != level:
		if above is AnimatableBody3D or above is RigidBody3D or above is CharacterBody3D or above is Skeleton3D:
			return "on a moving body"
		if above is Pickup or above is BoneSaw or groups_held.has(above):
			return "held by a script"
		above = above.get_parent()
	return ""


func _small(level: Node, piece: GeometryInstance3D) -> bool:
	if not piece.is_inside_tree() or piece is Label3D or piece is CPUParticles3D or piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
		return false
	if piece is CSGShape3D and not piece.is_root_shape() or piece is MultiMeshInstance3D and piece.multimesh == null or piece is MeshInstance3D and piece.mesh == null:
		return false
	var path := str(level.get_path_to(piece))
	for keep in NEEDS_SHADOW:
		if path.begins_with(keep):
			return false
	return StaticLook.bounds(piece).get_longest_axis_size() < SMALL


## The kind of a material: "" cannot be merged.
func _kind(material: Material) -> String:
	if material == null:
		return ""
	if not material is StandardMaterial3D or material.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS, BaseMaterial3D.TRANSPARENCY_ALPHA_HASH]:
		return ""
	if material.vertex_color_use_as_albedo or material.next_pass or material.grow or material.billboard_mode or material.normal_enabled:
		return ""
	var simple := true
	for property in material.get_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE and property.name not in KNOWN and material.get(property.name) != plain.get(property.name):
			simple = false
	if simple:
		return "picture " + material.albedo_texture.resource_path if material.albedo_texture else "paint"
	if material.uv1_triplanar and not material.uv1_world_triplanar:
		return ""
	return "own " + StaticLook.material_print(material) + str(material.emission_texture.resource_path if material.emission_texture else "", material.texture_filter, material.render_priority, material.blend_mode)


func _take(level: Node, piece: GeometryInstance3D) -> bool:
	# Each entry: transform, arrays, material.
	var parts: Array = []
	if piece is CSGShape3D:
		var made: Array = piece.get_meshes()
		if made.size() < 2 or made[1] == null:
			return false
		for i in made[1].get_surface_count():
			parts.append([piece.global_transform * made[0], made[1].surface_get_arrays(i), piece.material_override if piece.material_override else made[1].surface_get_material(i)])
	elif piece is MeshInstance3D:
		for i in piece.mesh.get_surface_count():
			parts.append([piece.global_transform, piece.mesh.surface_get_arrays(i), piece.get_active_material(i)])
	else:
		for i in piece.multimesh.mesh.get_surface_count():
			for place in StaticLook.places(piece.multimesh):
				parts.append([piece.global_transform * place, piece.multimesh.mesh.surface_get_arrays(i), piece.material_override if piece.material_override else piece.multimesh.mesh.surface_get_material(i)])
	for part in parts:
		if _kind(part[2]) == "":
			skipped["glass, water and the like"] = skipped.get("glass, water and the like", 0) + 1
			return false
	var room := str(level.get_path_to(piece)).get_slice("/", 0)
	for part in parts:
		_add(room, piece, part[0], part[1], part[2])
	return true


func _add(room: String, piece: GeometryInstance3D, place: Transform3D, arrays: Array, material: StandardMaterial3D) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if points.is_empty() or absf(place.basis.determinant()) < 1e-12:
		return
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] else PackedVector2Array()
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
	var turn := place.basis.inverse().transposed()
	var kind := _kind(material)
	var middle := place * AABB(points[0], Vector3.ZERO).merge(_bounds(points)).get_center()
	var cell := Vector3i((middle / (CELL_OUTSIDE if room in OUTSIDE else CELL)).floor())
	cell.y = 0 if room in OUTSIDE else roundi(middle.y / 4.0 - 0.4)
	var key := "%s|%d|%s|%s" % [room, piece.layers, kind, cell]
	if not groups.has(key):
		groups[key] = {"room": room, "layers": piece.layers, "kind": kind, "material": material, "tool": _tool()}
	var tool: SurfaceTool = groups[key].tool
	var casts := piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED
	var cut := piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and not casts
	if cut:
		groups[key].casts = true
	var shadow_key := "%s|%d|%s" % [room, piece.layers, cell]
	if casts and not shadows.has(shadow_key):
		shadows[shadow_key] = {"room": room, "layers": piece.layers, "tool": _tool()}
	var flipped := place.basis.determinant() < 0.0
	var own := kind.begins_with("own")
	for t in range(0, order.size(), 3):
		var corners := [order[t], order[t + 1], order[t + 2]]
		if flipped:
			corners = [order[t], order[t + 2], order[t + 1]]
		var facing := Vector3.ZERO
		for c: int in corners:
			facing += (turn * normals[c]).normalized() if material.uv1_world_triplanar else normals[c]
		var axis := facing.abs().max_axis_index()
		for c: int in corners:
			var at := place * points[c]
			var uv := uvs[c] if uvs else Vector2.ZERO
			if material.uv1_triplanar:
				# As in the engine's own shader, but only from the side the face looks to.
				var from := (at if material.uv1_world_triplanar else points[c]) * material.uv1_scale + material.uv1_offset
				from *= Vector3(1, -1, 1)
				uv = [Vector2(-from.z, from.y), Vector2(from.x, from.z), Vector2(from.x, from.y)][axis]
			elif not own:
				uv = uv * Vector2(material.uv1_scale.x, material.uv1_scale.y) + Vector2(material.uv1_offset.x, material.uv1_offset.y)
			tool.set_normal((turn * normals[c]).normalized())
			tool.set_uv(uv)
			if not own:
				tool.set_color(material.albedo_color)
				tool.set_uv2(Vector2(material.roughness, material.metallic))
			tool.add_vertex(at)
			if casts:
				shadows[shadow_key].tool.add_vertex(at)


func _bounds(points: PackedVector3Array) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box


func _tool() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


func _write(look: StaticLook) -> int:
	var triangles := 0
	var paint := ShaderMaterial.new()
	paint.shader = load("res://assets/shaders/static_paint.gdshader")
	var own := {}
	var keys := groups.keys()
	keys.sort()
	for key: String in keys:
		var group: Dictionary = groups[key]
		var material: Material = paint
		if group.kind.begins_with("picture"):
			if not pictures.has(group.kind):
				pictures[group.kind] = ShaderMaterial.new()
				pictures[group.kind].shader = load("res://assets/shaders/static_picture.gdshader")
				pictures[group.kind].set_shader_parameter("picture", group.material.albedo_texture)
			material = pictures[group.kind]
		elif group.kind.begins_with("own"):
			if not own.has(group.kind):
				own[group.kind] = group.material.duplicate() if group.material.resource_path.contains("::") or group.material.resource_path == "" else group.material
			material = own[group.kind]
		triangles += _place(look, group, material, GeometryInstance3D.SHADOW_CASTING_SETTING_ON if group.has("casts") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	keys = shadows.keys()
	keys.sort()
	for key: String in keys:
		_place(look, shadows[key], paint, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	return triangles


func _place(look: StaticLook, group: Dictionary, material: Material, casting: int) -> int:
	var thing := MeshInstance3D.new()
	thing.name = "Shadow1" if casting == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else "Part1"
	group.tool.index()
	thing.mesh = group.tool.commit()
	thing.mesh.surface_set_material(0, material)
	thing.layers = group.layers
	thing.cast_shadow = casting
	var room := look.get_node_or_null(NodePath(group.room))
	if room == null:
		room = Node3D.new()
		room.name = group.room
		look.add_child(room)
		room.owner = look
	room.add_child(thing, true)
	thing.owner = look
	return thing.mesh.surface_get_array_index_len(0) / 3
