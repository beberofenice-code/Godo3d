extends SceneTree
## Makes scenes/craben/<floor>.scn of what tools/craben/floor.py has written.
##     godot --headless --path . -s tools/craben/build_floor.gd -- 1F

const FROM := "res://tools/craben/build/%s.bin"
const TO := "res://scenes/craben/%s.scn"
const LOOK := "res://assets/craben/"
## On its own layer, so that a failing tube in the corridor does not shine through the walls of the rooms.
const WAYS := 1 << 9
const HANDS := 1 << 1
## No floor and no ceiling here: the stairs, tools/craben/build_stairs.gd.
const HOLES := [Rect2(16, -6, 4, 6), Rect2(-16, -20, 6, 6)]
const NO_FLOOR := "B1"
const NO_CEILING := "2F"
## So thick is what one bumps against up there. No thicker than the gap to the floor above.
const CEILING := 0.4

var _data: PackedByteArray
var _root := Node3D.new()
var _materials := {}


func _initialize() -> void:
	var floor: String = OS.get_cmdline_user_args()[0]
	var file := FileAccess.open(FROM % floor, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(file.get_buffer(file.get_32()).get_string_from_utf8())
	_data = file.get_buffer(file.get_length() - file.get_position())
	_root.name = "Floor" + floor
	_materials = {
		"shell": _material("shell", {"surfaces": "surfaces.png", "light": floor.to_lower() + "_light.png"}),
		"things": _material("things", {"things": "things.png"}),
		"marks": _material("marks", {"marks": "marks.png"}),
	}
	_materials.marks.render_priority = 1
	_materials.leaf = _materials.things
	var meshes := {}
	for part: Dictionary in head.meshes:
		meshes[part.name + " " + part.kind] = _mesh(part)
	var rooms := _add(Node3D.new(), "Rooms", _root)
	for room: Dictionary in head.rooms:
		var here := _add(Node3D.new(), "%s %s" % [room.number, (room.name as String).validate_node_name()], rooms)
		here.set_meta("number", room.number)
		here.set_meta("title", room.name)
		here.set_meta("label", room.label)
		here.set_meta("named", room.kind != "way")
		here.set_meta("box", Rect2(room.box[0], room.box[1], room.box[2] - room.box[0], room.box[3] - room.box[1]))
		for kind: String in ["shell", "things", "marks"]:
			var mesh: ArrayMesh = meshes.get("%s %s" % [room.number, kind])
			if mesh == null:
				continue
			var shown: MeshInstance3D = _add(MeshInstance3D.new(), kind.capitalize(), here)
			shown.mesh = mesh
			if room.kind == "way":
				shown.layers = 1 | WAYS
			if kind == "marks":
				shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var doors := _add(Node3D.new(), "Doors", _root)
	for i in head.doors.size():
		_door(head.doors[i], i, meshes, doors)
	_solid(_floats(head.solid), head)
	_hides(_floats(head.hides))
	for at: Array in head.fails:
		_failing(Vector3(at[0], head.high, at[1]), at[2] == "z")
	var scene := PackedScene.new()
	_check(scene.pack(_root))
	_check(ResourceSaver.save(scene, TO % floor, ResourceSaver.FLAG_COMPRESS))
	print("%s: %d meshes, %d doors, %d boxes" % [TO % floor, meshes.size(), head.doors.size(), head.solid[1] / 24])
	_root.free()
	quit()


func _check(result: Error) -> void:
	if result != OK:
		push_error(error_string(result))
		quit(1)


func _add(node: Node, its_name: String, to: Node) -> Node:
	node.name = its_name
	to.add_child(node, true)
	node.owner = _root
	return node


func _material(shader: String, pictures: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(LOOK + shader + ".gdshader")
	for its_name: String in pictures:
		material.set_shader_parameter(its_name, load(LOOK + pictures[its_name]))
	return material


func _floats(where: Array) -> PackedFloat32Array:
	return _data.slice(where[0], where[0] + where[1]).to_float32_array()


func _mesh(part: Dictionary) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vectors(part.pos)
	arrays[Mesh.ARRAY_NORMAL] = _vectors(part.nor)
	arrays[Mesh.ARRAY_TEX_UV] = _pairs(part.uv)
	arrays[Mesh.ARRAY_TEX_UV2] = _pairs(part.uv2)
	var tones := _data.slice(part.color[0], part.color[0] + part.color[1])
	var colors := PackedColorArray()
	colors.resize(tones.size() / 4)
	for i in colors.size():
		colors[i] = Color8(tones[i * 4], tones[i * 4 + 1], tones[i * 4 + 2])
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_CUSTOM0] = _data.slice(part.extra[0], part.extra[0] + part.extra[1])
	arrays[Mesh.ARRAY_INDEX] = _data.slice(part.index[0], part.index[0] + part.index[1]).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.surface_set_material(0, _materials[part.kind])
	return mesh


func _vectors(where: Array) -> PackedVector3Array:
	return _data.slice(where[0], where[0] + where[1]).to_vector3_array()


func _pairs(where: Array) -> PackedVector2Array:
	return _data.slice(where[0], where[0] + where[1]).to_vector2_array()


func _door(door: Dictionary, i: int, meshes: Dictionary, to: Node) -> void:
	var doors: DoubleDoor = _add(DoubleDoor.new(), (door.name as String).validate_node_name(), to)
	doors.position = Vector3(door.x, 0, door.z)
	doors.rotation.y = door.yaw
	doors.swings_away = true
	doors.opens_by_hand = not door.shut
	doors.prompt = "Open the door" if door.single else "Open the doors"
	if door.shut:
		doors.locked_message = door.message
	if door.hair:
		# On which side it hangs, for scripts/craben/steam_room.gd.
		doors.set_meta("hair", int(door.hair))
	for leaf: Array in door.leaves:
		var side: float = leaf[0]
		var body: AnimatableBody3D = _add(AnimatableBody3D.new(), "LeafLeft" if side < 0.0 else "LeafRight", doors)
		body.sync_to_physics = false
		body.position = Vector3(leaf[1], 0.01, 0)
		var shown: MeshInstance3D = _add(MeshInstance3D.new(), "Mesh", body)
		shown.mesh = meshes["door %d %d leaf" % [i, side]]
		var solid: CollisionShape3D = _add(CollisionShape3D.new(), "Collision", body)
		var box := BoxShape3D.new()
		var width: float = door.width / door.leaves.size()
		box.size = Vector3(width, 2.18, 0.06)
		solid.shape = box
		solid.position = Vector3(-side * width / 2.0, 1.09, 0)
	var occluder: OccluderInstance3D = _add(OccluderInstance3D.new(), "Occluder", doors)
	var shape := BoxOccluder3D.new()
	shape.size = Vector3(door.width, 2.18, 0.05)
	occluder.occluder = shape
	occluder.position.y = 1.09


func _solid(boxes: PackedFloat32Array, head: Dictionary) -> void:
	var body := _add(StaticBody3D.new(), "Solid", _root)
	var area := Rect2()
	for i in range(0, boxes.size(), 6):
		var shape := BoxShape3D.new()
		shape.size = Vector3(boxes[i + 3], boxes[i + 4], boxes[i + 5])
		var solid: CollisionShape3D = _add(CollisionShape3D.new(), "Box", body)
		solid.shape = shape
		solid.position = Vector3(boxes[i], boxes[i + 1], boxes[i + 2])
		area = area.expand(Vector2(boxes[i], boxes[i + 2]))
	area = area.grow(1.0)
	var title := OS.get_cmdline_user_args()[0]
	for part: Array in [["Ceiling", head.high + CEILING / 2.0, NO_CEILING, CEILING], ["Floor", -0.5, NO_FLOOR, 1.0]]:
		var parts: Array[Rect2] = [area]
		if part[2] != title:
			for hole: Rect2 in HOLES:
				var left: Array[Rect2] = []
				for one in parts:
					left.append_array(_without(one, hole))
				parts = left
		for one in parts:
			_slab(one, part[1], part[0], body, part[3])


## What is left of it round the hole.
func _without(all: Rect2, hole: Rect2) -> Array[Rect2]:
	hole = hole.intersection(all)
	if not hole.has_area():
		return [all]
	var parts: Array[Rect2] = [Rect2(all.position, Vector2(all.size.x, hole.position.y - all.position.y)), Rect2(all.position.x, hole.end.y, all.size.x, all.end.y - hole.end.y),
			Rect2(all.position.x, hole.position.y, hole.position.x - all.position.x, hole.size.y), Rect2(hole.end.x, hole.position.y, all.end.x - hole.end.x, hole.size.y)]
	return parts.filter(func(one: Rect2) -> bool: return one.size.x > 0.01 and one.size.y > 0.01)


func _slab(area: Rect2, y: float, its_name: String, body: Node, thick: float) -> void:
	var slab := BoxShape3D.new()
	slab.size = Vector3(area.size.x, thick, area.size.y)
	var solid: CollisionShape3D = _add(CollisionShape3D.new(), its_name, body)
	solid.shape = slab
	solid.position = Vector3(area.get_center().x, y, area.get_center().y)


## Walls, for the engine: it leaves out what is behind them.
func _hides(corners: PackedFloat32Array) -> void:
	var occluder := ArrayOccluder3D.new()
	var points := PackedVector3Array()
	var index := PackedInt32Array()
	for i in range(0, corners.size(), 12):
		var first := points.size()
		for k in 4:
			points.append(Vector3(corners[i + k * 3], corners[i + k * 3 + 1], corners[i + k * 3 + 2]))
		index.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	occluder.set_arrays(points, index)
	var hides: OccluderInstance3D = _add(OccluderInstance3D.new(), "Hides", _root)
	hides.occluder = occluder


func _failing(at: Vector3, turned: bool) -> void:
	var tube: MeshInstance3D = _add(MeshInstance3D.new(), "FailingTube", _root)
	var box := BoxMesh.new()
	box.size = Vector3(1.17, 0.045, 0.17)
	var bright := StandardMaterial3D.new()
	bright.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bright.albedo_color = Color(1.0, 0.98, 0.9)
	box.material = bright
	tube.mesh = box
	tube.position = at + Vector3.DOWN * 0.1
	tube.rotation.y = PI / 2.0 if turned else 0.0
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light: OmniLight3D = _add(OmniLight3D.new(), "Light", tube)
	light.position.y = -0.2
	light.light_color = Color(1.0, 0.97, 0.86)
	light.light_energy = 1.4
	light.omni_range = 7.0
	light.light_cull_mask = WAYS | HANDS
	light.distance_fade_enabled = true
	light.distance_fade_begin = 22.0
	light.distance_fade_length = 6.0
	var fails: FailingTube = _add(FailingTube.new(), "Fails", tube)
	fails.tube = tube
	fails.light = light
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.45, 0.45, 0.42)
	fails.dark_glass = dark
