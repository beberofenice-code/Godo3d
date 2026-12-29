extends SceneTree
## Makes the small things of Bagakay: assets/bagakay/bolt_cutters.res, chain.res, rope.res, photo.res, wristband.res, beam.res
## and church_key.res. Colors are in the corners, for assets/loose.gdshader.
##   godot --headless --path . -s tools/bagakay/build_props.gd

var _tool: SurfaceTool


func _initialize() -> void:
	# On its side, the blades toward +X.
	_begin()
	for s: float in [-1.0, 1.0]:
		_bar(Vector3(-0.30, 0.02, 0.10 * s), Vector3(0.02, 0.02, 0.030 * s), 0.024, Color("8a2a20"))
		_bar(Vector3(-0.38, 0.02, 0.115 * s), Vector3(-0.29, 0.02, 0.098 * s), 0.032, Color("20262a"))
		_bar(Vector3(0.02, 0.02, 0.030 * s), Vector3(0.12, 0.02, 0.040 * s), 0.030, Color("59646a"))
		_bar(Vector3(0.12, 0.02, 0.040 * s), Vector3(0.20, 0.02, 0.008 * s), 0.026, Color("8b979c"))
	_box(Vector3(0.05, 0.02, 0), Vector3(0.05, 0.034, 0.05), Color("3a4348"))
	_end("bolt_cutters")

	# Round the two handles of a gate, with a lock.
	_begin()
	for i in 22:
		var a := i * TAU / 22.0
		var at := Vector3(cos(a) * 0.17, sin(a) * 0.15 - 0.02 * absf(cos(a)), 0.0)
		_box(at, Vector3(0.056, 0.020, 0.034) if i % 2 else Vector3(0.056, 0.034, 0.018), Color("7d7a70") if i % 3 else Color("6a4b34"), Basis(Vector3.BACK, a + PI / 2.0))
	_box(Vector3(0, -0.23, 0.01), Vector3(0.10, 0.09, 0.035), Color("a08436"))
	_box(Vector3(0, -0.235, 0.03), Vector3(0.014, 0.03, 0.004), Color("20180c"))
	_end("chain")

	# The rope of the bell, from 8 m down to his hands.
	_begin()
	_turned(Transform3D.IDENTITY, [[0.72, 0.0], [0.74, 0.03], [0.84, 0.035], [0.86, 0.022], [3.0, 0.021], [5.0, 0.021], [7.6, 0.021]], Color("a68a5c"))
	for y: float in [1.1, 1.35, 1.6]:
		_turned(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), [[-0.05, 0.024], [-0.03, 0.032], [0.03, 0.032], [0.05, 0.024]], Color("7a2a24"))
	_end("rope")

	# Two of them, before a church, in a frame that stands.
	_begin()
	var back := Basis(Vector3.RIGHT, -0.22)
	_box(Vector3(0, 0.10, 0), Vector3(0.17, 0.20, 0.014), Color("6b4a2e"), back)
	_box(Vector3(0, 0.10, 0.008), Vector3(0.14, 0.17, 0.003), Color("9aa8a6"), back)
	_box(Vector3(0, 0.055, 0.010), Vector3(0.14, 0.08, 0.002), Color("6f7a5c"), back)
	for side: Array in [[-0.028, Color("d8cdb8"), Color("1c1412")], [0.028, Color("b5533c"), Color("2c2018")]]:
		_box(Vector3(side[0], 0.075, 0.012), Vector3(0.040, 0.075, 0.003), side[1], back)
		_box(Vector3(side[0], 0.128, 0.013), Vector3(0.028, 0.036, 0.003), side[2], back)
		_box(Vector3(side[0], 0.124, 0.015), Vector3(0.018, 0.024, 0.003), Color("c59a7c"), back)
	_end("photo")

	# From a hospital, cut open.
	_begin()
	for i in 9:
		var a := -2.2 + i * 0.55
		_box(Vector3(cos(a) * 0.045, 0.011, sin(a) * 0.045), Vector3(0.004, 0.022, 0.028), Color("e6e2d4"), Basis(Vector3.UP, -a))
	_box(Vector3(0.049, 0.011, 0), Vector3(0.002, 0.012, 0.026), Color("35506e"))
	_end("wristband")

	# Across two doors.
	_begin()
	_box(Vector3.ZERO, Vector3(2.5, 0.16, 0.09), Color("6d4a30"))
	for x: float in [-1.05, 1.05]:
		_box(Vector3(x, 0, 0), Vector3(0.10, 0.18, 0.11), Color("3b3a38"))
	_end("beam")

	# An old one, long, on a string.
	_begin()
	_bar(Vector3(-0.09, 0.012, 0), Vector3(0.05, 0.012, 0), 0.014, Color("8d7a4a"))
	_box(Vector3(-0.075, 0.012, 0.022), Vector3(0.030, 0.008, 0.036), Color("8d7a4a"))
	for i in 10:
		var a := i * TAU / 10.0
		_box(Vector3(0.078 + cos(a) * 0.028, 0.012, sin(a) * 0.028), Vector3(0.010, 0.010, 0.020), Color("a08c58"), Basis(Vector3.UP, -a))
	_bar(Vector3(0.10, 0.008, 0), Vector3(0.19, 0.006, 0.06), 0.006, Color("a5382c"))
	_end("church_key", 1.3)
	quit()


func _begin() -> void:
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func _end(title: String, larger := 1.0) -> void:
	_tool.generate_normals()
	_tool.index()
	var mesh := _tool.commit()
	if larger != 1.0:
		var again := SurfaceTool.new()
		again.begin(Mesh.PRIMITIVE_TRIANGLES)
		again.append_from(mesh, 0, Transform3D(Basis.from_scale(Vector3.ONE * larger)))
		mesh = again.commit()
	print("%s: %d corners, %s" % [title, mesh.surface_get_array_len(0), mesh.get_aabb()])
	ResourceSaver.save(mesh, "res://assets/bagakay/%s.res" % title)


## Clockwise, seen from outside.
func _quad(corners: Array, color: Color) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		_tool.set_smooth_group(-1)
		_tool.set_color(color)
		_tool.add_vertex(corners[i])


func _flat(at: Vector3, size: Vector2, color: Color) -> void:
	var x := size.x / 2.0
	var z := size.y / 2.0
	_quad([at + Vector3(-x, 0, -z), at + Vector3(x, 0, -z), at + Vector3(x, 0, z), at + Vector3(-x, 0, z)], color)


func _box(at: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
	var h := size / 2.0
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var u := Vector3(side.y, side.z, side.x)
		var v := side.cross(u)
		_quad([turn * (at + (side - u - v) * h), turn * (at + (side - u + v) * h), turn * (at + (side + u + v) * h), turn * (at + (side + u - v) * h)], color)


func _bar(from: Vector3, to: Vector3, wide: float, color: Color) -> void:
	_box_between(from, to, wide, color)


func _box_between(from: Vector3, to: Vector3, wide: float, color: Color) -> void:
	var x := (to - from).normalized()
	var up := Vector3.UP if absf(x.y) < 0.001 else (Vector3.BACK if absf(x.z) < 0.9 else Vector3.RIGHT)
	up = (up - x * up.dot(x)).normalized()
	var turn := Basis(x, up, x.cross(up))
	_box(turn.inverse() * ((from + to) / 2.0), Vector3(from.distance_to(to) + wide * 0.4, wide, wide), color, turn)


## Turned on a lathe round Y: height and radius of each ring.
func _turned(place: Transform3D, rings: Array, color: Color) -> void:
	const SIDES := 14
	for i in rings.size() - 1:
		for k in SIDES:
			var a := k * TAU / SIDES
			var b := (k + 1) * TAU / SIDES
			var low: Array = rings[i]
			var high: Array = rings[i + 1]
			var corners := [Vector3(cos(a) * low[1], low[0], sin(a) * low[1]), Vector3(cos(a) * high[1], high[0], sin(a) * high[1]), Vector3(cos(b) * high[1], high[0], sin(b) * high[1]), Vector3(cos(b) * low[1], low[0], sin(b) * low[1])]
			for one: int in [0, 1, 2, 0, 2, 3]:
				_tool.set_smooth_group(1 + i)
				_tool.set_color(color)
				_tool.add_vertex(place * corners[one])
