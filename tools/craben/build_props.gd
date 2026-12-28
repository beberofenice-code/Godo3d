extends SceneTree
## Makes the small things of Craben that Harry takes or reads: assets/craben/flashlight.res, bandage.res, register.res and
## key.res. Colors are in the corners, for assets/loose.gdshader.
##   godot --headless --path . -s tools/craben/build_props.gd

var _tool: SurfaceTool


func _initialize() -> void:
	# On its side, the head toward +X.
	_begin()
	var lie := Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0, 0.031, 0))
	_turned(lie, [[-0.130, 0.0], [-0.130, 0.017], [-0.122, 0.021], [-0.095, 0.021]], Color("22292e"))
	_turned(lie, [[-0.095, 0.0195], [0.045, 0.0195]], Color("39444c"))
	for i in 5:
		_turned(lie, [[-0.080 + i * 0.022, 0.0195], [-0.078 + i * 0.022, 0.0215], [-0.070 + i * 0.022, 0.0215], [-0.068 + i * 0.022, 0.0195]], Color("2a3339"))
	_turned(lie, [[0.045, 0.0195], [0.085, 0.031], [0.118, 0.031], [0.118, 0.027]], Color("6b7780"))
	_turned(lie, [[0.112, 0.027], [0.116, 0.0]], Color("f6e3a4"))
	_box(Vector3(0.026, 0.052, 0), Vector3(0.030, 0.008, 0.012), Color("b03022"))
	_end("flashlight")

	# A roll that stands, its end hanging out.
	_begin()
	_turned(Transform3D.IDENTITY, [[0.0, 0.0], [0.0, 0.040], [0.004, 0.043], [0.071, 0.043], [0.075, 0.040], [0.0755, 0.030]], Color("d9d3c2"))
	_turned(Transform3D.IDENTITY, [[0.0755, 0.030], [0.072, 0.027], [0.0755, 0.024], [0.072, 0.017], [0.0755, 0.013], [0.060, 0.010], [0.060, 0.0]], Color("bdb59f"))
	_box(Vector3(0.055, 0.002, 0.036), Vector3(0.10, 0.003, 0.070), Color("cfc8b5"))
	for part: Array in [[Vector3(0, 0.038, 0.0435), Vector3(0.026, 0.008, 0.002)], [Vector3(0, 0.038, 0.0435), Vector3(0.008, 0.026, 0.002)]]:
		_box(part[0], part[1], Color("a5281c"))
	_end("bandage")

	# The register of the desk, open: a leather cover, two bulging halves, and the marks of the lines.
	_begin()
	_box(Vector3(0, 0.005, 0), Vector3(0.580, 0.010, 0.380), Color("4a2418"))
	for side: float in [-1.0, 1.0]:
		var top := PackedVector2Array([Vector2(0.004, 0.016), Vector2(0.03, 0.029), Vector2(0.08, 0.033), Vector2(0.2, 0.031), Vector2(0.272, 0.024)])
		for i in top.size() - 1:
			var a := top[i]
			var b := top[i + 1]
			var corners := [Vector3(a.x * side, a.y, -0.178), Vector3(b.x * side, b.y, -0.178), Vector3(b.x * side, b.y, 0.178), Vector3(a.x * side, a.y, 0.178)]
			_quad(corners if side > 0.0 else [corners[1], corners[0], corners[3], corners[2]], Color("cdbf9a") if i else Color("a8996f"))
			for z: float in [-0.178, 0.178]:
				var edge := [Vector3(a.x * side, 0.010, z), Vector3(b.x * side, 0.010, z), Vector3(b.x * side, b.y, z), Vector3(a.x * side, a.y, z)]
				_quad(edge if (z < 0.0) == (side < 0.0) else [edge[1], edge[0], edge[3], edge[2]], Color("a39468"))
		var rim := [Vector3(0.272 * side, 0.010, -0.178), Vector3(0.272 * side, 0.010, 0.178), Vector3(0.272 * side, 0.024, 0.178), Vector3(0.272 * side, 0.024, -0.178)]
		_quad(rim if side < 0.0 else [rim[1], rim[0], rim[3], rim[2]], Color("a39468"))
	# The page before it: only lines of ink.
	var dice := RandomNumberGenerator.new()
	dice.seed = 908
	for i in 11:
		var z := -0.140 + i * 0.027
		for word: Array in [[-0.245, 0.030], [-0.205, dice.randf_range(0.045, 0.075)], [-0.120, dice.randf_range(0.030, 0.055)], [-0.052, 0.026]]:
			_flat(Vector3(word[0] + word[1] / 2.0, 0.0345, z), Vector2(word[1], 0.0035), Color("574a38"))
	# A pencil beside the fold.
	_box(Vector3(0.292, 0.014, 0.02), Vector3(0.007, 0.007, 0.16), Color("b98a2e"))
	_end("register")

	# Two keys on a ring, with a red tag.
	_begin()
	var steel := Color("a9a38c")
	for i in 12:
		var way := i * TAU / 12.0
		_bar(Vector3(cos(way), 0, sin(way)) * 0.024 + Vector3(0, 0.005, 0), Vector3(cos(way + TAU / 12.0), 0, sin(way + TAU / 12.0)) * 0.024 + Vector3(0, 0.005, 0), 0.004, steel)
	for turn: float in [0.35, 0.95]:
		var basis := Basis(Vector3.UP, turn)
		for part: Array in [[Vector3(0.036, 0.005, 0), Vector3(0.022, 0.004, 0.022)], [Vector3(0.070, 0.005, 0), Vector3(0.050, 0.005, 0.007)], [Vector3(0.086, 0.005, 0.007), Vector3(0.006, 0.004, 0.011)], [Vector3(0.074, 0.005, 0.006), Vector3(0.005, 0.004, 0.009)]]:
			_box(part[0], part[1], steel, basis)
	_box(Vector3(-0.050, 0.004, 0), Vector3(0.056, 0.005, 0.030), Color("b32a1d"), Basis(Vector3.UP, 0.3))
	_end("key", 1.5)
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
	ResourceSaver.save(mesh, "res://assets/craben/%s.res" % title)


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
	var way := to - from
	_box(Vector3.ZERO, Vector3(way.length() + wide * 0.4, wide, wide), color, Basis.IDENTITY) if way == Vector3.ZERO else _box_between(from, to, wide, color)


func _box_between(from: Vector3, to: Vector3, wide: float, color: Color) -> void:
	var x := (to - from).normalized()
	var turn := Basis(x, Vector3.UP, x.cross(Vector3.UP))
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
