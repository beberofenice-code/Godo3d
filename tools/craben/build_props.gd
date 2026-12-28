extends SceneTree
## Makes the small things of Craben that Harry takes or reads: assets/craben/flashlight.res, bandage.res, register.res,
## key.res, film_1.res to film_3.res, light_box.res, keypad.res, revolver.res, bullets.res, and for the basement axe_box.res,
## file.res, fuse.res, fuse_holder.res, wheel.res and crank.res. Colors are in the corners, for assets/loose.gdshader.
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

	# Three X-rays of one doctor, flat on the floor, his head toward -Z. The light in him is higher in each.
	for i in 3:
		_begin()
		_film(i)
		_end("film_%d" % (i + 1))

	# The light box of the booth, seen from +Z, its back at Z 0. What shines in it is a part of its own, in scripts/craben/light_box.gd.
	_begin()
	_box(Vector3(0, 0, 0.035), Vector3(1.56, 0.70, 0.07), Color("56626a"))
	for part: Array in [[Vector3(0, 0.325, 0.078), Vector3(1.56, 0.05, 0.018)], [Vector3(0, -0.325, 0.078), Vector3(1.56, 0.05, 0.018)], [Vector3(-0.755, 0, 0.078), Vector3(0.05, 0.60, 0.018)], [Vector3(0.755, 0, 0.078), Vector3(0.05, 0.60, 0.018)], [Vector3(-0.25, 0, 0.076), Vector3(0.024, 0.60, 0.014)], [Vector3(0.25, 0, 0.076), Vector3(0.024, 0.60, 0.014)]]:
		_box(part[0], part[1], Color("7d8a92"))
	for x: float in [-0.5, 0.0, 0.5]:
		for side: float in [-0.12, 0.12]:
			_box(Vector3(x + side, 0.288, 0.086), Vector3(0.04, 0.030, 0.016), Color("c3cbd0"))
	_box(Vector3(0.68, -0.38, 0.040), Vector3(0.09, 0.07, 0.06), Color("39444c"))
	_box(Vector3(0.68, -0.38, 0.075), Vector3(0.030, 0.034, 0.016), Color("b03022"))
	_end("light_box")

	# The lock beside the door of the guards, seen from +Z.
	_begin()
	_box(Vector3(0, 0, 0.016), Vector3(0.17, 0.27, 0.032), Color("5f6c74"))
	_box(Vector3(0, 0.088, 0.036), Vector3(0.125, 0.046, 0.010), Color("141a16"))
	for i in 12:
		_box(Vector3(-0.042 + 0.042 * (i % 3), 0.034 - 0.040 * floorf(i / 3.0), 0.038), Vector3(0.031, 0.029, 0.013), Color("d5d8d2") if i < 9 or i == 10 else Color("a5342b") if i == 9 else Color("3f7a4c"))
	_box(Vector3(0, -0.2, 0.010), Vector3(0.022, 0.14, 0.018), Color("39444c"))
	_end("keypad")

	# The revolver of the guard. The barrel toward -Z, the grip down, the middle of the grip at 0.
	_begin()
	var iron := Color("4c555d")
	var dark := Color("2c3238")
	var wood := Color("6b4122")
	_box(Vector3(0, 0.000, 0.004), Vector3(0.026, 0.080, 0.036), wood, Basis(Vector3.RIGHT, 0.30))
	_box(Vector3(0, -0.044, 0.018), Vector3(0.030, 0.018, 0.044), wood, Basis(Vector3.RIGHT, 0.30))
	_box(Vector3(0, 0.062, -0.040), Vector3(0.020, 0.050, 0.088), iron)
	_turned(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.064, -0.028)), [[0.0, 0.0], [0.0, 0.021], [0.044, 0.021], [0.044, 0.0]], Color("68737b"))
	for i in 6:
		var way := i * TAU / 6.0
		_box(Vector3(cos(way) * 0.020, 0.064 + sin(way) * 0.020, -0.056), Vector3(0.005, 0.005, 0.030), dark)
	_turned(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.074, -0.080)), [[0.0, 0.0], [0.0, 0.0115], [0.100, 0.0100], [0.100, 0.0055], [0.096, 0.0]], iron)
	_box(Vector3(0, 0.060, -0.120), Vector3(0.009, 0.010, 0.080), dark)
	_box(Vector3(0, 0.088, -0.172), Vector3(0.004, 0.012, 0.014), dark)
	_box(Vector3(0, 0.092, 0.010), Vector3(0.008, 0.024, 0.012), dark, Basis(Vector3.RIGHT, 0.5))
	for part: Array in [[Vector3(0, 0.014, -0.040), Vector3(0.007, 0.005, 0.044)], [Vector3(0, 0.026, -0.062), Vector3(0.007, 0.028, 0.005)], [Vector3(0, 0.030, -0.036), Vector3(0.005, 0.022, 0.005)]]:
		_box(part[0], part[1], dark)
	_end("revolver")

	# Six bullets in an open box.
	_begin()
	_box(Vector3(0, 0.004, 0), Vector3(0.088, 0.008, 0.064), Color("7a3320"))
	for part: Array in [[Vector3(0, 0.018, 0.031), Vector3(0.088, 0.030, 0.003)], [Vector3(0, 0.018, -0.031), Vector3(0.088, 0.030, 0.003)], [Vector3(0.043, 0.018, 0), Vector3(0.003, 0.030, 0.064)], [Vector3(-0.043, 0.018, 0), Vector3(0.003, 0.030, 0.064)]]:
		_box(part[0], part[1], Color("9a4a2c"))
	for i in 6:
		var stand := Transform3D(Basis.IDENTITY, Vector3(-0.026 + 0.026 * (i % 3), 0.008, -0.014 + 0.028 * floorf(i / 3.0)))
		_turned(stand, [[0.0, 0.0085], [0.028, 0.0085]], Color("c9a24a"))
		_turned(stand, [[0.028, 0.0080], [0.038, 0.0060], [0.043, 0.0]], Color("8d8f92"))
	_end("bullets", 1.3)

	# The box of the fire axe, on the wall and seen from +Z. The glass is a part of its own, in scripts/craben/archive.gd.
	_begin()
	var red := Color("a32318")
	_box(Vector3(0, 0, 0.006), Vector3(0.44, 0.96, 0.012), Color("c9c4b4"))
	for part: Array in [[Vector3(0, 0.49, 0.08), Vector3(0.50, 0.03, 0.16)], [Vector3(0, -0.49, 0.08), Vector3(0.50, 0.03, 0.16)], [Vector3(-0.235, 0, 0.08), Vector3(0.03, 0.96, 0.16)], [Vector3(0.235, 0, 0.08), Vector3(0.03, 0.96, 0.16)]]:
		_box(part[0], part[1], red)
	for part: Array in [[Vector3(0, 0.45, 0.156), Vector3(0.44, 0.05, 0.012)], [Vector3(0, -0.45, 0.156), Vector3(0.44, 0.05, 0.012)], [Vector3(-0.20, 0, 0.156), Vector3(0.04, 0.86, 0.012)], [Vector3(0.20, 0, 0.156), Vector3(0.04, 0.86, 0.012)]]:
		_box(part[0], part[1], red.darkened(0.2))
	for y: float in [-0.20, 0.24]:
		_box(Vector3(0, y, 0.03), Vector3(0.10, 0.03, 0.04), Color("39444c"))
	_end("axe_box")

	# A file of the archive, standing, its back toward +Z.
	_begin()
	_box(Vector3(0, 0.125, 0), Vector3(0.026, 0.25, 0.30), Color("a8834e"))
	_box(Vector3(0.003, 0.127, -0.002), Vector3(0.018, 0.256, 0.290), Color("d9d0b8"))
	_box(Vector3(0, 0.150, 0.1512), Vector3(0.022, 0.110, 0.002), Color("ece6d6"))
	_box(Vector3(0, 0.215, 0.1514), Vector3(0.024, 0.014, 0.002), red)
	_end("file", 1.15)

	# The fuse of the generator, on its side.
	_begin()
	var roll := Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0, 0.034, 0))
	_turned(roll, [[-0.052, 0.0], [-0.052, 0.027], [0.052, 0.027], [0.052, 0.0]], Color("dccfa8"))
	for side: float in [-1.0, 1.0]:
		_turned(roll, [[side * 0.052 - 0.020, 0.0], [side * 0.052 - 0.020, 0.033], [side * 0.052 + 0.020, 0.033], [side * 0.052 + 0.020, 0.0]], Color("b98a2e"))
		_box(Vector3(side * 0.092, 0.034, 0), Vector3(0.044, 0.030, 0.008), Color("a9b0b0"))
	_box(Vector3(0, 0.0615, 0), Vector3(0.050, 0.002, 0.022), red)
	_end("fuse")

	# Where it goes, on the front of the generator, seen from +Z.
	_begin()
	_box(Vector3(0, 0, 0.015), Vector3(0.36, 0.22, 0.03), Color("23292d"))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.092, 0, 0.045), Vector3(0.030, 0.052, 0.030), Color("b98a2e"))
	_box(Vector3(0, 0.088, 0.032), Vector3(0.24, 0.022, 0.004), Color("e4dcc6"))
	_end("fuse_holder")

	# A wheel on a tap, seen from +Z, the stem behind it.
	_begin()
	for i in 14:
		var a := TAU * i / 14.0
		var b := TAU * (i + 1) / 14.0
		_bar(Vector3(cos(a), sin(a), 0) * 0.15, Vector3(cos(b), sin(b), 0) * 0.15, 0.026, red)
	for i in 3:
		var a := TAU * i / 3.0
		_bar(Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 0.15, 0.020, red.darkened(0.15))
	_box(Vector3(0, 0, 0.0), Vector3(0.05, 0.05, 0.036), Color("b98a2e"))
	_bar(Vector3(0, 0, -0.02), Vector3(0, 0, -0.26), 0.030, Color("7d8a92"))
	_end("wheel")

	# The crank of the generator, seen from +Z, its axle at 0.
	_begin()
	_bar(Vector3(0, 0, -0.16), Vector3(0, 0, 0.05), 0.040, Color("7d8a92"))
	_bar(Vector3(0, 0, 0.04), Vector3(0, 0.23, 0.04), 0.034, Color("8d8f92"))
	_bar(Vector3(0, 0.22, 0.04), Vector3(0, 0.22, 0.20), 0.036, red)
	_end("crank")
	quit()


## His skull, spine, ribs, hips and arms, and the light.
func _film(which: int) -> void:
	var bone := Color("9db4c4")
	_box(Vector3(0, 0.002, 0), Vector3(0.30, 0.004, 0.38), Color("0c1722"))
	_flat(Vector3(-0.110, 0.0052, -0.172), Vector2(0.060, 0.016), Color("d9e2e6"))
	var parts := [[0, -0.128, 0.052, 0.058], [0, -0.092, 0.030, 0.020], [0, 0.015, 0.012, 0.200], [0, 0.128, 0.110, 0.030], [-0.034, 0.160, 0.020, 0.045], [0.034, 0.160, 0.020, 0.045], [-0.104, 0.000, 0.012, 0.130], [0.104, 0.000, 0.012, 0.130], [0, -0.070, 0.180, 0.009]]
	for i in 6:
		parts.append([0, -0.050 + i * 0.022, 0.150 - 0.012 * absf(i - 1.5), 0.006])
	for one: Array in parts:
		_flat(Vector3(one[0], 0.0050, one[1]), Vector2(one[2], one[3]), bone.darkened(0.25 if one[3] < 0.007 else 0.0))
	var at: Vector2 = [Vector2(0.012, 0.082), Vector2(0.0, -0.020), Vector2(0.0, -0.130)][which]
	for ring: Array in [[0.052, Color("a4551a")], [0.034, Color("ffab3f")], [0.018, Color("ffeab8")]]:
		_flat(Vector3(at.x, 0.0056 + 0.0004 * (0.052 - ring[0]) / 0.01, at.y), Vector2(ring[0], ring[0]), ring[1])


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
