extends SceneTree
## Makes scenes/craben/stairs_c.scn: stairs C from the first floor of Craben down to the door of the basement. The stairs up
## are full of hair. Needs scenes/craben/1F.scn, for the door:
##     godot --headless --path . -s tools/craben/build_stairs.gd

const OUT := "res://scenes/craben/stairs_c.scn"
const LOOK := "res://assets/craben/"
## The room from wall to wall, X and Z, and the high wall in its middle.
const WEST := 16.1
const EAST := 19.9
const NORTH := -5.9
const SOUTH := -0.2
const MIDDLE := [17.9, 18.1]
## The stairs lie between these, Z.
const FIRST := -4.0
const LAST := -1.4
const HIGH := 3.2
const HALF := -2.0
const DOWN := -4.0
const UNDER := -0.2
## The underside of the stairs up: over the half landing it is so high.
const OVER := 1.5
const STEPS := 12
const DOOR := [16.9, 19.1, 2.2]
## Which picture, and how many m of it.
const WALL := [5, 3.4]
const FLOOR := [12, 4.0]
const CEILING := [15, 4.0]
const HAIRS := 230
## On their own layer, so that the red lamp down there does not shine through the landing.
const BELOW := 1 << 10

var _root := Node3D.new()
var _solid := StaticBody3D.new()
var _shell: SurfaceTool
var _count := 0


func _initialize() -> void:
	_root.name = "StairsC"
	var dark := Image.create(2, 2, false, Image.FORMAT_RGB8)
	var material := ShaderMaterial.new()
	material.shader = load(LOOK + "shell.gdshader")
	material.set_shader_parameter("surfaces", load(LOOK + "surfaces.png"))
	material.set_shader_parameter("light", ImageTexture.create_from_image(dark))
	for below: bool in [false, true]:
		_shell = SurfaceTool.new()
		_shell.begin(Mesh.PRIMITIVE_TRIANGLES)
		_shell.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_HALF)
		if below:
			_walls_below()
			_flight(WEST, MIDDLE[0], LAST, FIRST, HALF, DOWN)
		else:
			_walls()
			_flight(MIDDLE[1], EAST, FIRST, LAST, 0.0, HALF)
			_flight(WEST, MIDDLE[0], LAST, FIRST, 2.0, 0.0)
		var shell: MeshInstance3D = _add(MeshInstance3D.new(), "Below" if below else "Shell")
		_shell.index()
		shell.mesh = _shell.commit()
		shell.mesh.surface_set_material(0, material)
		if below:
			shell.layers = 1 | BELOW
	_add(_solid, "Solid")
	_blocks()
	_rails()
	_hair()
	_lamp()
	_basement_door()
	var scene := PackedScene.new()
	var done := scene.pack(_root)
	if done == OK:
		done = ResourceSaver.save(scene, OUT, ResourceSaver.FLAG_COMPRESS)
	print("%s: %s, %d faces" % [OUT, error_string(done), _count])
	_root.free()
	quit(0 if done == OK else 1)


func _add(node: Node, its_name: String, to: Node = _root) -> Node:
	node.name = its_name
	to.add_child(node, true)
	node.owner = _root
	return node


## A flat face, its corners in order as seen from the room.
func _face(corners: Array[Vector3], look: Array) -> void:
	var n := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	_count += 1
	for i: int in [0, 1, 2, 0, 2, 3]:
		var p := corners[i]
		var flat := Vector2(p.x, p.z) if absf(n.y) > 0.5 else Vector2(p.x if absf(n.z) > 0.5 else p.z, -p.y)
		_shell.set_normal(n)
		_shell.set_uv(flat / look[1])
		_shell.set_uv2(Vector2(0.5, 0.5))
		_shell.set_custom(0, Color(look[0], 0, 0, 0))
		_shell.add_vertex(p)


## Along X at one Z. toward: 1 seen from +Z, -1 from -Z.
func _wall_x(z: float, x0: float, x1: float, y0: float, y1: float, toward: float) -> void:
	var l := x0 if toward > 0.0 else x1
	var r := x1 if toward > 0.0 else x0
	_face([Vector3(l, y1, z), Vector3(r, y1, z), Vector3(r, y0, z), Vector3(l, y0, z)], WALL)


func _wall_z(x: float, z0: float, z1: float, y0: float, y1: float, toward: float) -> void:
	var l := z1 if toward > 0.0 else z0
	var r := z0 if toward > 0.0 else z1
	_face([Vector3(x, y1, l), Vector3(x, y1, r), Vector3(x, y0, r), Vector3(x, y0, l)], WALL)


func _floor(x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	_face([Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)], FLOOR)


func _ceiling(x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	_face([Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0)], CEILING)


func _doorway(level: float) -> void:
	_wall_x(NORTH, WEST, DOOR[0], level, level + DOOR[2], 1.0)
	_wall_x(NORTH, DOOR[1], EAST, level, level + DOOR[2], 1.0)
	# As deep as half the wall.
	_wall_z(DOOR[0], NORTH - 0.1, NORTH, level, level + DOOR[2], 1.0)
	_wall_z(DOOR[1], NORTH - 0.1, NORTH, level, level + DOOR[2], -1.0)
	_ceiling(DOOR[0], DOOR[1], NORTH - 0.1, NORTH, level + DOOR[2])
	_floor(DOOR[0], DOOR[1], NORTH - 0.1, NORTH, level)


func _walls_below() -> void:
	_doorway(DOWN)
	_wall_x(NORTH, WEST, EAST, DOWN + DOOR[2], UNDER, 1.0)
	_wall_x(SOUTH, WEST, MIDDLE[1], HALF, OVER, -1.0)
	_wall_z(WEST, NORTH, FIRST, DOWN, UNDER, 1.0)
	_wall_z(WEST, FIRST, SOUTH, DOWN, OVER, 1.0)
	_wall_z(EAST, NORTH, FIRST, DOWN, UNDER, -1.0)
	_wall_z(MIDDLE[0], FIRST, LAST, DOWN, OVER, -1.0)
	_wall_x(FIRST, MIDDLE[0], EAST, DOWN, UNDER, -1.0)
	_floor(WEST, MIDDLE[1], LAST, SOUTH, HALF)
	_floor(WEST, EAST, NORTH, FIRST, DOWN)
	_ceiling(WEST, EAST, NORTH, FIRST, UNDER)
	_ceiling(WEST, MIDDLE[1], LAST, SOUTH, OVER)
	_face([Vector3(WEST, OVER, LAST), Vector3(MIDDLE[0], OVER, LAST), Vector3(MIDDLE[0], UNDER, FIRST), Vector3(WEST, UNDER, FIRST)], CEILING)


func _walls() -> void:
	_doorway(0.0)
	_wall_x(NORTH, WEST, EAST, DOOR[2], HIGH, 1.0)
	_wall_x(SOUTH, MIDDLE[1], EAST, HALF, HIGH, -1.0)
	_wall_x(SOUTH, WEST, MIDDLE[1], OVER, HIGH, -1.0)
	_wall_z(WEST, NORTH, SOUTH, 0.0, HIGH, 1.0)
	_wall_z(EAST, NORTH, FIRST, 0.0, HIGH, -1.0)
	_wall_z(EAST, FIRST, SOUTH, HALF - 0.2, HIGH, -1.0)
	_wall_z(MIDDLE[0], FIRST, LAST, 0.0, HIGH, -1.0)
	_wall_z(MIDDLE[1], FIRST, LAST, HALF - 0.2, HIGH, 1.0)
	_wall_z(MIDDLE[1], LAST, SOUTH, OVER, HIGH, 1.0)
	_wall_x(FIRST, MIDDLE[0], MIDDLE[1], 0.0, HIGH, -1.0)
	_wall_x(LAST, MIDDLE[0], MIDDLE[1], HALF, OVER, 1.0)
	_floor(WEST, EAST, NORTH, FIRST, 0.0)
	_floor(MIDDLE[1], EAST, LAST, SOUTH, HALF)
	_ceiling(WEST, EAST, NORTH, FIRST, HIGH)
	_ceiling(WEST, EAST, FIRST, SOUTH, HIGH)


## From z0 at y0 to z1 at y1, downward.
func _flight(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var step := Vector3(0, (y1 - y0) / STEPS, (z1 - z0) / STEPS)
	var way := signf(z1 - z0)
	for i in STEPS:
		var y := y0 + step.y * (i + 1)
		var a := z0 + step.z * i
		_wall_x(a, x0, x1, y, y - step.y, way)
		_floor(x0, x1, minf(a, a + step.z), maxf(a, a + step.z), y)


func _box(at: Vector3, size: Vector3, tilt := 0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var solid: CollisionShape3D = _add(CollisionShape3D.new(), "Box", _solid)
	solid.shape = shape
	solid.position = at
	solid.rotation.x = tilt


func _from(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	_box(Vector3(x0 + x1, y0 + y1, z0 + z1) / 2.0, Vector3(x1 - x0, y1 - y0, z1 - z0))


## A slope over the edges of the steps.
func _slope(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var from := Vector3(0, y0, z0)
	var to := Vector3(0, y1, z1)
	var way := to - from
	var tilt := -atan2(way.y, absf(way.z)) * signf(way.z)
	var down := Vector3(0, -0.15, 0).rotated(Vector3.RIGHT, tilt)
	_box(Vector3((x0 + x1) / 2.0, 0, 0) + (from + to) / 2.0 + down, Vector3(x1 - x0, 0.3, way.length()), tilt)


func _blocks() -> void:
	_from(16, 20, UNDER, 0, -6.1, FIRST)
	_from(16, 20, HALF - 0.25, HALF, LAST, 0)
	_from(16, 20, DOWN - 0.25, DOWN, -6.1, FIRST)
	_slope(18, 20, FIRST, LAST, 0.0, HALF)
	_slope(16, 18, LAST, FIRST, HALF, DOWN)
	_from(WEST - 0.3, WEST, DOWN - 0.2, HIGH, -6.1, 0)
	_from(EAST, EAST + 0.3, DOWN - 0.2, HIGH, -6.1, 0)
	_from(16, 20, HALF - 0.2, HIGH, SOUTH, SOUTH + 0.3)
	_from(MIDDLE[0], MIDDLE[1], DOWN, HIGH, FIRST, LAST)
	_from(MIDDLE[1] - 0.1, EAST, DOWN, UNDER, FIRST, FIRST + 0.1)
	_from(16, DOOR[0], DOWN, 0, NORTH - 0.2, NORTH)
	_from(DOOR[1], 20, DOWN, 0, NORTH - 0.2, NORTH)
	_from(DOOR[0], DOOR[1], DOWN + DOOR[2], 0, NORTH - 0.2, NORTH)
	# The hair, and what is over the half landing.
	_from(16, MIDDLE[1], 0, HIGH, FIRST - 0.12, FIRST + 0.1)
	_from(16, MIDDLE[1], OVER, HIGH, LAST, 0)
	_slope(16, 18, LAST, FIRST, OVER + 0.3, UNDER + 0.3)


func _rails() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("5a1f1a")
	paint.roughness = 0.6
	for flight: Array in [[MIDDLE[1] + 0.07, FIRST, LAST, 0.0, HALF], [EAST - 0.07, FIRST, LAST, 0.0, HALF], [WEST + 0.07, LAST, FIRST, HALF, DOWN], [MIDDLE[0] - 0.07, LAST, FIRST, HALF, DOWN]]:
		var from := Vector3(flight[0], flight[3] + 0.92, flight[1])
		var to := Vector3(flight[0], flight[4] + 0.92, flight[2])
		var bar := CylinderMesh.new()
		bar.top_radius = 0.024
		bar.bottom_radius = 0.024
		bar.height = from.distance_to(to) + 0.2
		bar.radial_segments = 6
		bar.rings = 1
		bar.material = paint
		var rail: MeshInstance3D = _add(MeshInstance3D.new(), "Rail")
		rail.mesh = bar
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var along := (to - from).normalized()
		rail.transform = Transform3D(Basis(Vector3.RIGHT, along, Vector3.RIGHT.cross(along)), (from + to) / 2.0)


## Black hair, from the ceiling to the floor, and out of the steps.
func _hair() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 1988
	var hair := SurfaceTool.new()
	hair.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in HAIRS:
		var x := random.randf_range(WEST - 0.02, MIDDLE[0] + 0.02)
		var z := FIRST + random.randf_range(-0.10, 0.22)
		var top := HIGH + 0.02 if i % 4 else random.randf_range(1.2, 2.6)
		var low := 0.0 if i % 3 else random.randf_range(0.2, 1.2)
		var bend := random.randf_range(-0.45, 0.45)
		var sway := random.randf_range(0.5, 2.0)
		var width := random.randf_range(0.035, 0.10)
		var tone := random.randf_range(0.012, 0.045)
		var before: Array[Vector3] = []
		for k in 8:
			var t := k / 7.0
			var at := Vector3(clampf(x + bend * sin(t * PI * sway) * t, WEST, MIDDLE[0]), lerpf(top, low, t), z + 0.07 * sin(t * 5.0 + i) - (0.28 * t * t if i % 5 == 0 else 0.0))
			var half := Vector3(width * (1.0 - 0.75 * t), 0, 0.03 * sin(i * 1.7))
			var now: Array[Vector3] = [at - half, at + half]
			if before:
				for p: Vector3 in [before[0], before[1], now[1], before[0], now[1], now[0]]:
					hair.set_color(Color(tone, tone * 0.85, tone * 0.8))
					hair.set_normal(Vector3(0.5 * signf(p.x - at.x), 0.15, -1).normalized())
					hair.add_vertex(p)
			before = now
	# Some of it has come down on the landing already.
	for i in 40:
		var from := Vector3(random.randf_range(WEST + 0.05, MIDDLE[0] - 0.05), 0.006 + 0.0004 * i, FIRST - 0.05)
		var way := Vector3(random.randf_range(-0.4, 0.6), 0, -1).normalized()
		var before: Array[Vector3] = []
		for k in 6:
			var t := k / 5.0
			var at := from + way * t * random.randf_range(0.5, 1.0) + way.cross(Vector3.UP) * 0.12 * sin(t * 6.0 + i)
			var half := way.cross(Vector3.UP) * 0.035 * (1.0 - t)
			var now: Array[Vector3] = [at - half, at + half]
			if before:
				for p: Vector3 in [before[0], before[1], now[1], before[0], now[1], now[0]]:
					hair.set_color(Color(0.02, 0.017, 0.016))
					hair.set_normal(Vector3.UP)
					hair.add_vertex(p)
			before = now
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.42
	paint.metallic_specular = 0.6
	hair.index()
	var mesh := hair.commit()
	mesh.surface_set_material(0, paint)
	var shown: MeshInstance3D = _add(MeshInstance3D.new(), "Hair")
	shown.mesh = mesh
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The only lamp that still burns: it has a battery.
func _lamp() -> void:
	var glows := StandardMaterial3D.new()
	glows.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glows.albedo_color = Color("ff5236")
	var box := BoxMesh.new()
	box.size = Vector3(0.34, 0.10, 0.07)
	box.material = glows
	var lamp: MeshInstance3D = _add(MeshInstance3D.new(), "Lamp")
	lamp.mesh = box
	lamp.position = Vector3(18, DOWN + DOOR[2] + 0.18, NORTH + 0.05)
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light: OmniLight3D = _add(OmniLight3D.new(), "Light", lamp)
	light.position = Vector3(0, -0.05, 0.35)
	light.light_color = Color(1.0, 0.33, 0.2)
	light.light_energy = 1.1
	light.omni_range = 6.0
	light.light_cull_mask = BELOW | 2 | 4 | 8
	light.distance_fade_enabled = true
	light.distance_fade_begin = 12.0
	light.distance_fade_length = 4.0
	var sign: Label3D = _add(Label3D.new(), "Sign")
	sign.font = preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
	sign.text = "B1  BASEMENT"
	sign.font_size = 96
	sign.outline_size = 0
	sign.pixel_size = 0.003
	sign.modulate = Color("8a1f16")
	sign.shaded = true
	sign.double_sided = false
	sign.position = Vector3(19.0, HALF + 1.75, SOUTH - 0.012)
	sign.rotation.y = PI


## The same doors as upstairs, right below them.
func _basement_door() -> void:
	var floor: Node3D = load("res://scenes/craben/1F.scn").instantiate()
	var like: DoubleDoor = floor.get_node("Doors/x 18 -6")
	var doors: DoubleDoor = _add(DoubleDoor.new(), "BasementDoor")
	doors.position = Vector3(18, DOWN, -6)
	doors.rotation = like.rotation
	doors.swings_away = true
	doors.opens_by_hand = false
	doors.prompt = like.prompt
	for side: String in ["LeafLeft", "LeafRight"]:
		var from: AnimatableBody3D = like.get_node(side)
		var leaf: AnimatableBody3D = _add(AnimatableBody3D.new(), side, doors)
		leaf.sync_to_physics = false
		leaf.position = from.position
		var shown: MeshInstance3D = _add(MeshInstance3D.new(), "Mesh", leaf)
		shown.mesh = (from.get_node("Mesh") as MeshInstance3D).mesh.duplicate()
		var material := ShaderMaterial.new()
		material.shader = load(LOOK + "things.gdshader")
		material.set_shader_parameter("things", load(LOOK + "things.png"))
		shown.mesh.surface_set_material(0, material)
		var solid: CollisionShape3D = _add(CollisionShape3D.new(), "Collision", leaf)
		shown.layers = 1 | BELOW
		solid.shape = (from.get_node("Collision") as CollisionShape3D).shape.duplicate()
		solid.position = (from.get_node("Collision") as CollisionShape3D).position
	var occluder: OccluderInstance3D = _add(OccluderInstance3D.new(), "Occluder", doors)
	var shape := BoxOccluder3D.new()
	shape.size = Vector3(2.2, 2.18, 0.05)
	occluder.occluder = shape
	occluder.position.y = 1.09
	floor.free()
