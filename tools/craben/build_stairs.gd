extends SceneTree
## Makes the stairwells of Craben: scenes/craben/stairs_a.scn, with the main stairs, and stairs_c.scn, with the south stairs.
## Both are built alike, seen from their doors: down on one side to the half landing, and back on the other side to the floor
## below. An iron grille shuts the way from the second floor to the third, see scripts/craben/free_ward.gd. Needs scenes/craben/1F.scn for the doors:
##     godot --headless --path . -s tools/craben/build_stairs.gd

const LOOK := "res://assets/craben/"
## From the wall of the doors to the wall behind the half landing, and the stairs between, Z in m.
const DEEP := 5.7
const FIRST := 1.9
const LAST := 4.5
const STEPS := 12
const THICK := 0.2
## The underside of a flight, below its edges.
const UNDER := 0.35
const DOOR := [1.1, 2.2]
const CLEAR := 3.2
## Which picture, and how many m of it.
const WALL := [5, 3.4]
const FLOOR := [12, 4.0]
const CEILING := [15, 4.0]
const HAIRS := 230
## Each floor on its own layer, so that its red lamp does not shine through the landings.
const LAYERS := 1 << 10
## name, where its corner is, turned, wide, the wall in its middle, the floors in m, the floor with hair on its way up, and the doors' middle.
const WELLS := [
	{"title": "stairs_a", "at": Vector3(-10.1, 0, -14.1), "turn": PI, "wide": 5.8, "middle": [2.8, 3.0], "levels": [-4.0, 0.0, 4.0, 8.0], "gate": 4.0, "hair": INF, "door": 2.9, "signs": ["B1  BASEMENT", "1F", "2F  WARDS", "3F  FREE WARDS"]},
	{"title": "stairs_c", "at": Vector3(16.1, 0, -5.9), "turn": 0.0, "wide": 3.8, "middle": [1.8, 2.0], "levels": [-4.0, 0.0, 4.0, 8.0], "gate": 4.0, "hair": 0.0, "door": 1.9, "signs": ["B1  BASEMENT", "1F", "2F  WARDS", "3F  FREE WARDS"]},
]

var _root: Node3D
var _solid: StaticBody3D
var _shell: SurfaceTool
var _count := 0
var _well: Dictionary
var _place: Transform3D
var _wide := 0.0
var _mid: Array


func _initialize() -> void:
	var done := true
	for well: Dictionary in WELLS:
		done = _build(well) and done
	quit(0 if done else 1)


func _build(well: Dictionary) -> bool:
	_well = well
	_root = Node3D.new()
	_root.name = (well.title as String).to_pascal_case()
	_place = Transform3D(Basis(Vector3.UP, well.turn), well.at)
	_wide = well.wide
	_mid = well.middle
	_count = 0
	_solid = StaticBody3D.new()
	var dark := Image.create(2, 2, false, Image.FORMAT_RGB8)
	var material := ShaderMaterial.new()
	material.shader = load(LOOK + "shell.gdshader")
	material.set_shader_parameter("surfaces", load(LOOK + "surfaces.png"))
	material.set_shader_parameter("light", ImageTexture.create_from_image(dark))
	_add(_solid, "Solid")
	var levels: Array = well.levels
	for i in levels.size():
		_shell = SurfaceTool.new()
		_shell.begin(Mesh.PRIMITIVE_TRIANGLES)
		_shell.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_HALF)
		_story(levels[i], i == 0, i == levels.size() - 1)
		var shell: MeshInstance3D = _add(MeshInstance3D.new(), "Shell%d" % (i + 1))
		_shell.index()
		shell.mesh = _shell.commit()
		shell.mesh.surface_set_material(0, material)
		shell.layers = 1 | LAYERS << i
		_lamp(levels[i], i)
	_blocks()
	_rails()
	_gate(well.gate)
	if is_finite(well.hair):
		_hair(well.hair)
	var scene := PackedScene.new()
	var out := "res://scenes/craben/%s.scn" % well.title
	var done := scene.pack(_root)
	if done == OK:
		done = ResourceSaver.save(scene, out, ResourceSaver.FLAG_COMPRESS)
	print("%s: %s, %d faces" % [out, error_string(done), _count])
	_root.free()
	return done == OK


func _add(node: Node, its_name: String, to: Node = _root) -> Node:
	node.name = its_name
	to.add_child(node, true)
	node.owner = _root
	return node


## A flat face, its corners in order as seen from the room.
func _face(corners: Array[Vector3], look: Array) -> void:
	for i in 4:
		corners[i] = _place * corners[i]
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


## The wall of the doors, with the doorway of this floor.
func _doorway(level: float) -> void:
	var x0: float = _well.door - DOOR[0]
	var x1: float = _well.door + DOOR[0]
	_wall_x(0, 0, x0, level, level + DOOR[1], 1.0)
	_wall_x(0, x1, _wide, level, level + DOOR[1], 1.0)
	_wall_z(x0, -0.1, 0, level, level + DOOR[1], 1.0)
	_wall_z(x1, -0.1, 0, level, level + DOOR[1], -1.0)
	_ceiling(x0, x1, -0.1, 0, level + DOOR[1])
	_floor(x0, x1, -0.1, 0, level)


## Everything between this floor and the next: up on the left side, back over the half landing, and up on the right.
func _story(level: float, lowest: bool, highest: bool) -> void:
	var top := level + (CLEAR if highest else 4.0 - THICK)
	var half := level + 2.0
	_doorway(level)
	_wall_x(0, 0, _wide, level + DOOR[1], top + THICK, 1.0)
	_floor(0, _wide, 0, FIRST, level)
	_ceiling(0, _wide, 0, FIRST, top)
	_wall_z(0, 0, DEEP, level - THICK, top + THICK, 1.0)
	_wall_z(_wide, 0, DEEP, level - THICK, top + THICK, -1.0)
	_wall_x(DEEP, 0, _wide, level - THICK, top + THICK, -1.0)
	_wall_z(_mid[0], FIRST, LAST, level - THICK, top + THICK, -1.0)
	_wall_z(_mid[1], FIRST, LAST, level - THICK, top + THICK, 1.0)
	_wall_x(FIRST, _mid[0], _mid[1], level - THICK, top + THICK, -1.0)
	_wall_x(LAST, _mid[0], _mid[1], level - THICK, top + THICK, 1.0)
	if lowest:
		# Nothing goes down from here.
		_wall_x(FIRST, _mid[1], _wide, level, level + 4.0 - THICK, -1.0)
	if highest:
		# Nothing goes up from here.
		_wall_x(FIRST, 0, _mid[0], level, top, -1.0)
		_wall_x(FIRST, 0, _mid[0], level - THICK, top, 1.0)
		_ceiling(0, _wide, FIRST, DEEP, top)
		return
	_flight(0, _mid[0], LAST, FIRST, half, level)
	_under(0, _mid[0], LAST, FIRST, half, level)
	_floor(0, _wide, LAST, DEEP, half)
	_ceiling(0, _wide, LAST, DEEP, half - THICK)
	_flight(_mid[1], _wide, FIRST, LAST, level + 4.0, half)
	_under(_mid[1], _wide, FIRST, LAST, level + 4.0, half)
	# The edge of the floor above, over the stairs.
	_wall_x(FIRST, _mid[1], _wide, level + 4.0 - UNDER, level + 4.0 - THICK, -1.0)


## The sloping ceiling below a flight that goes down from z0 to z1.
func _under(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var a := [Vector3(x0, y0 - UNDER, z0), Vector3(x1, y0 - UNDER, z0), Vector3(x1, y1 - UNDER, z1), Vector3(x0, y1 - UNDER, z1)]
	var corners: Array[Vector3] = []
	corners.assign(a if z1 < z0 else [a[1], a[0], a[3], a[2]])
	_face(corners, CEILING)


## From z0 at y0 to z1 at y1, downward.
func _flight(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var step := Vector3(0, (y1 - y0) / STEPS, (z1 - z0) / STEPS)
	var way := signf(z1 - z0)
	for i in STEPS:
		var y := y0 + step.y * (i + 1)
		var a := z0 + step.z * i
		_wall_x(a, x0, x1, y, y - step.y, way)
		_floor(x0, x1, minf(a, a + step.z), maxf(a, a + step.z), y)


func _box(at: Vector3, size: Vector3, tilt := 0.0, to: Node = _solid) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var solid: CollisionShape3D = _add(CollisionShape3D.new(), "Box", to)
	solid.shape = shape
	solid.transform = _place * Transform3D(Basis(Vector3.RIGHT, tilt), at)


func _from(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, to: Node = _solid) -> void:
	_box(Vector3(x0 + x1, y0 + y1, z0 + z1) / 2.0, Vector3(x1 - x0, y1 - y0, z1 - z0), 0.0, to)


## A slope over the edges of the steps.
func _slope(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var from := Vector3(0, y0, z0)
	var to := Vector3(0, y1, z1)
	var way := to - from
	var tilt := -atan2(way.y, absf(way.z)) * signf(way.z)
	var down := Vector3(0, -0.15, 0).rotated(Vector3.RIGHT, tilt)
	_box(Vector3((x0 + x1) / 2.0, 0, 0) + (from + to) / 2.0 + down, Vector3(x1 - x0, 0.3, way.length()), tilt)


func _blocks() -> void:
	var low: float = _well.levels[0]
	var high: float = _well.levels[-1] + CLEAR
	_from(-0.3, 0, low - 0.2, high, -0.2, DEEP + 0.2)
	_from(_wide, _wide + 0.3, low - 0.2, high, -0.2, DEEP + 0.2)
	_from(0, _wide, low - 0.2, high, DEEP, DEEP + 0.3)
	_from(_mid[0], _mid[1], low, high, FIRST, LAST)
	_from(_mid[1] - 0.1, _wide, low, low + 4.0 - THICK, FIRST, FIRST + 0.1)
	for level: float in _well.levels:
		var highest: bool = level == _well.levels[-1]
		var x0: float = _well.door - DOOR[0]
		var x1: float = _well.door + DOOR[0]
		_from(0, _wide, level - 0.25, level, -0.2, FIRST)
		_from(0, x0, level, level + 4.0, -0.2, 0)
		_from(x1, _wide, level, level + 4.0, -0.2, 0)
		_from(x0, x1, level + DOOR[1], level + 4.0, -0.2, 0)
		if highest:
			_from(0, _mid[0], level - 0.25, high, FIRST, FIRST + 0.1)
			_from(0, _wide, high, high + 0.2, 0, DEEP)
			continue
		_from(0, _wide, level + 2.0 - 0.25, level + 2.0, LAST, DEEP)
		_slope(-0.05, _mid[0] + 0.05, LAST, FIRST, level + 2.0, level)
		_slope(_mid[1] - 0.05, _wide + 0.05, FIRST, LAST, level + 4.0, level + 2.0)


func _paint(color: Color, rough := 0.6) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = rough
	return paint


func _bar(from: Vector3, to: Vector3, wide: float, paint: Material, its_name: String) -> void:
	from = _place * from
	to = _place * to
	var bar := CylinderMesh.new()
	bar.top_radius = wide
	bar.bottom_radius = wide
	bar.height = from.distance_to(to)
	bar.radial_segments = 6
	bar.rings = 1
	bar.material = paint
	var shown: MeshInstance3D = _add(MeshInstance3D.new(), its_name)
	shown.mesh = bar
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var along := (to - from).normalized()
	var side := Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.BACK
	side = (side - along * side.dot(along)).normalized()
	shown.transform = Transform3D(Basis(side, along, side.cross(along)), (from + to) / 2.0)


func _rails() -> void:
	var paint := _paint(Color("5a1f1a"))
	for i in _well.levels.size() - 1:
		var y: float = _well.levels[i]
		for x: float in [0.07, _mid[0] - 0.07]:
			_bar(Vector3(x, y + 2.92, LAST + 0.1), Vector3(x, y + 0.92, FIRST - 0.1), 0.024, paint, "Rail")
		for x: float in [_mid[1] + 0.07, _wide - 0.07]:
			_bar(Vector3(x, y + 4.92, FIRST - 0.1), Vector3(x, y + 2.92, LAST + 0.1), 0.024, paint, "Rail")


## Over the way up from here. A node of its own: it opens with the key of Doctor Bella.
func _gate(level: float) -> void:
	var here: StaticBody3D = _add(StaticBody3D.new(), "Gate")
	_from(0, _mid[0], level, level + CLEAR, FIRST - 0.06, FIRST + 0.06, here)
	var bars := SurfaceTool.new()
	bars.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = Vector3(0.03, CLEAR, 0.03)
	var many := int(_mid[0] / 0.13)
	for i in many:
		bars.append_from(box, 0, _place * Transform3D(Basis.IDENTITY, Vector3((i + 0.5) * _mid[0] / many, level + CLEAR / 2.0, FIRST)))
	box = BoxMesh.new()
	box.size = Vector3(_mid[0], 0.06, 0.05)
	for y: float in [0.05, 1.1, 2.2]:
		bars.append_from(box, 0, _place * Transform3D(Basis.IDENTITY, Vector3(_mid[0] / 2.0, level + y, FIRST)))
	box = BoxMesh.new()
	box.size = Vector3(0.16, 0.24, 0.09)
	bars.append_from(box, 0, _place * Transform3D(Basis.IDENTITY, Vector3(_mid[0] - 0.25, level + 1.12, FIRST - 0.02)))
	var shown: MeshInstance3D = _add(MeshInstance3D.new(), "Mesh", here)
	shown.mesh = bars.commit()
	shown.mesh.surface_set_material(0, _paint(Color("2d3236"), 0.5))


## Black hair, from the ceiling to the floor, and out of the steps. A node of its own: the steam burns it away.
func _hair(level: float) -> void:
	var here: StaticBody3D = _add(StaticBody3D.new(), "Hair")
	_from(0, _mid[1], level, level + 4.0, FIRST - 0.12, FIRST + 0.1, here)
	var shown: MeshInstance3D = _add(MeshInstance3D.new(), "Mesh", here)
	shown.mesh = Hair.curtain(_mid[0], 3.8, true)
	shown.transform = _place * Transform3D(Basis.IDENTITY, Vector3(_mid[0] / 2.0, level, FIRST))
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The only lamp that still burns: it has a battery.
func _lamp(level: float, i: int) -> void:
	var glows := StandardMaterial3D.new()
	glows.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glows.albedo_color = Color("ff5236")
	var box := BoxMesh.new()
	box.size = Vector3(0.34, 0.10, 0.07)
	box.material = glows
	var lamp: MeshInstance3D = _add(MeshInstance3D.new(), "Lamp%d" % (i + 1))
	lamp.mesh = box
	lamp.transform = _place * Transform3D(Basis.IDENTITY, Vector3(_well.door, level + DOOR[1] + 0.18, 0.05))
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light: OmniLight3D = _add(OmniLight3D.new(), "Light", lamp)
	light.position = Vector3(0, -0.05, 0.35)
	light.light_color = Color(1.0, 0.33, 0.2)
	light.light_energy = 1.1
	light.omni_range = 6.0
	light.light_cull_mask = LAYERS << i | 2 | 4 | 8
	light.distance_fade_enabled = true
	light.distance_fade_begin = 12.0
	light.distance_fade_length = 4.0
	# On the wall over the half landing below: which floor comes next.
	var sign: Label3D = _add(Label3D.new(), "Sign%d" % (i + 1))
	sign.font = preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
	sign.text = _well.signs[i]
	sign.font_size = 96
	sign.outline_size = 0
	sign.pixel_size = 0.003
	sign.modulate = Color("8a1f16")
	sign.shaded = true
	sign.double_sided = false
	var up := level < 0.0
	sign.transform = _place * Transform3D(Basis(Vector3.UP, PI), Vector3((_mid[1] + _wide) / 2.0 if up else _mid[0] / 2.0, level + (3.7 if up else -0.35), DEEP - 0.012))
