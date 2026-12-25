extends SceneTree
## The steel locker he hides in, scenes/props/locker.tscn: the body, and two leaves with slits he looks through.
##   godot --headless --path . -s tools/build_locker.gd

const WIDE := 0.92
const HIGH := 1.94
const DEEP := 0.52
const FEET := 0.08
const SHEET := 0.02
const PAINT := Color("5f7268")
const DARK := Color("28302d")
const EDGE := Color("47554e")
const STEEL := Color("a5aeb0")
## The slits, from and to which height in m, and how many slats stand between them.
const SLITS := Vector2(1.3, 1.72)
const SLATS := 7
const PICTURE := 0.9

var tool: SurfaceTool


func _initialize() -> void:
	_begin()
	var middle := FEET + (HIGH - FEET) / 2.0
	_box(Vector3(0, middle, -DEEP / 2.0 + SHEET / 2.0), Vector3(WIDE, HIGH - FEET, SHEET), PAINT, DARK)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * (WIDE - SHEET) / 2.0, middle, 0), Vector3(SHEET, HIGH - FEET, DEEP), PAINT, DARK if side < 0.0 else PAINT)
		for end: float in [-1.0, 1.0]:
			_box(Vector3(side * (WIDE / 2.0 - 0.05), FEET / 2.0, end * (DEEP / 2.0 - 0.05)), Vector3(0.05, FEET, 0.05), DARK, DARK)
	_box(Vector3(0, HIGH - SHEET / 2.0, 0), Vector3(WIDE + 0.02, SHEET, DEEP + 0.02), EDGE, DARK)
	_box(Vector3(0, FEET + SHEET / 2.0, 0), Vector3(WIDE, SHEET, DEEP), DARK, DARK)
	_end("locker_body")
	for side: float in [1.0, -1.0]:
		_begin()
		_leaf(side)
		_end("locker_leaf_left" if side > 0.0 else "locker_leaf_right")
	quit()


## Its hinge is the origin, and it runs along +X (side 1) or -X.
func _leaf(side: float) -> void:
	var wide := WIDE / 2.0 - 0.012
	var from := FEET + 0.03
	var to := HIGH - 0.035
	var at := func(x: float, y: float, z := 0.0) -> Vector3: return Vector3(side * x, y, z)
	_box(at.call(wide / 2.0, (from + SLITS.x) / 2.0), Vector3(wide, SLITS.x - from, SHEET), PAINT, PAINT)
	_box(at.call(wide / 2.0, (to + SLITS.y) / 2.0), Vector3(wide, to - SLITS.y, SHEET), PAINT, PAINT)
	for x: float in [0.035, wide - 0.035]:
		_box(at.call(x, (SLITS.x + SLITS.y) / 2.0), Vector3(0.07, SLITS.y - SLITS.x, SHEET), PAINT, PAINT)
	var step := (SLITS.y - SLITS.x) / SLATS
	for i in SLATS:
		_box(at.call(wide / 2.0, SLITS.x + (i + 0.5) * step), Vector3(wide - 0.14, step * 0.46, 0.012), EDGE, EDGE, 0.5)
	# Pressed lines below, a name plate, and the handle.
	for i in 3:
		_box(at.call(wide / 2.0, 0.32 + i * 0.055, SHEET / 2.0), Vector3(wide - 0.2, 0.016, 0.006), DARK, DARK)
	_box(at.call(wide / 2.0, 1.2, SHEET / 2.0), Vector3(0.12, 0.05, 0.006), STEEL, STEEL)
	_box(at.call(wide - 0.045, 1.02, SHEET / 2.0 + 0.015), Vector3(0.024, 0.15, 0.024), STEEL, STEEL)


func _begin() -> void:
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func _end(name: String) -> void:
	var mesh := tool.commit()
	mesh.resource_name = name
	print(name, " ", ResourceSaver.save(mesh, "res://assets/models/%s.res" % name, ResourceSaver.FLAG_COMPRESS), " ", mesh.get_faces().size() / 3, " triangles")


## outer: its color. inner: that of the sides that look at the middle of the locker. tilt: round X, in rad.
func _box(middle: Vector3, size: Vector3, outer: Color, inner: Color, tilt := 0.0) -> void:
	for axis in 3:
		for way: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = way
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := out.cross(u)
			var looks_in := (middle * Vector3(1, 0, 1)).dot(out) < -0.05
			var turned := Basis(Vector3.RIGHT, tilt)
			tool.set_color(inner if looks_in else outer)
			tool.set_normal(turned * out)
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var at := middle + turned * ((out + u * corner.x + v * corner.y) * size / 2.0)
				var flat := Vector2(at.x + at.z, at.y) if axis != 1 else Vector2(at.x, at.z)
				tool.set_uv(flat / PICTURE)
				tool.add_vertex(at)
