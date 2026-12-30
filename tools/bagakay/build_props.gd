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
	_the_nest()
	_pots()
	_refill_box()
	quit()


## For the wall, its back at z 0: a yellow cabinet, open in the middle, with three cells in it and a cable up the wall.
func _refill_box() -> void:
	const YELLOW := Color("c9962c")
	const STEEL := Color("4a5459")
	_begin()
	_box(Vector3(0, 0, 0.02), Vector3(0.62, 0.86, 0.04), STEEL)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0.285 * s, 0, 0.12), Vector3(0.05, 0.86, 0.20), YELLOW)
	_box(Vector3(0, 0.315, 0.12), Vector3(0.52, 0.23, 0.20), YELLOW)
	_box(Vector3(0, -0.355, 0.12), Vector3(0.52, 0.15, 0.20), YELLOW)
	for i in 5:
		_box(Vector3(-0.2 + 0.1 * i, -0.355, 0.221), Vector3(0.045, 0.10, 0.004), Color("201c16"), Basis(Vector3.BACK, -0.5))
	for x: float in [-0.16, 0.0, 0.16]:
		var here := Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.12))
		_turned(here, [[-0.28, 0.0], [-0.28, 0.058], [-0.22, 0.058], [-0.22, 0.046]], Color("2a3034"))
		_turned(here, [[-0.22, 0.044], [0.12, 0.044]], Color("8ff0ff"))
		_turned(here, [[0.12, 0.046], [0.12, 0.058], [0.20, 0.058]], Color("2a3034"))
	_bar(Vector3(0.18, 0.42, 0.05), Vector3(0.18, 1.6, 0.03), 0.03, Color("191919"))
	_bar(Vector3(0.18, 1.6, 0.03), Vector3(-1.9, 1.6, 0.03), 0.03, Color("191919"))
	_end("refill_box")


## What grew behind the pond. Its back is at z -1, where the wall is, and she hangs in the middle, open to +z.
func _the_nest() -> void:
	const BLACK := Color("17131b")
	const GREY := Color("2b2430")
	var dice := RandomNumberGenerator.new()
	dice.seed = 88
	_begin()
	# Arms out of the ground and up the wall, all of them round her.
	for i in 26:
		var a := lerpf(-0.35, PI + 0.35, i / 25.0) + dice.randf_range(-0.06, 0.06)
		var near := Vector3(cos(a) * 0.62, 1.05 + sin(a) * 0.95, -0.42)
		var far := Vector3(cos(a) * dice.randf_range(2.4, 3.9), maxf(0.0, 0.9 + sin(a) * dice.randf_range(2.2, 3.4)), -0.95 if sin(a) > 0.15 else dice.randf_range(-0.7, 0.9))
		var bow := Vector3(0, dice.randf_range(-0.25, 0.35), dice.randf_range(0.10, 0.5))
		_limb(near, far, bow, dice.randf_range(0.10, 0.17), 0.035, BLACK if i % 3 else GREY, dice)
	# A ring of it, that holds the arms together.
	for ring: Array in [[0.70, 1.02, 0.12], [1.35, 1.7, 0.075], [2.1, 2.45, 0.055]]:
		for i in 22:
			var a := lerpf(-0.5, PI + 0.5, i / 22.0)
			var b := lerpf(-0.5, PI + 0.5, (i + 1) / 22.0)
			var way := func(at: float, k: int) -> Vector3: return Vector3(cos(at) * ring[0], maxf(0.03, 1.02 + sin(at) * ring[1]), -0.50 - 0.12 * ring[0] + 0.10 * sin(k * 2.4))
			_box_between(way.call(a, i), way.call(b, i + 1), ring[2] * (1.0 + 0.3 * sin(i * 1.7)), BLACK)
	# What it stands on.
	for i in 16:
		var a := i * TAU / 16.0
		_ball(Vector3(cos(a) * dice.randf_range(0.3, 1.7), 0.0, -0.35 + sin(a) * dice.randf_range(0.2, 0.7)), Vector3(0.42, dice.randf_range(0.10, 0.26), 0.34), BLACK if i % 2 else GREY, dice)
	_end("nest")
	# Across her. It sags a little.
	_begin()
	for k in 3:
		_limb(Vector3(-0.80, 0.02 * k, -0.24), Vector3(0.80, 0.05 - 0.02 * k, -0.24), Vector3(0, -0.10 + 0.05 * k, 0.46), 0.052 - 0.010 * k, 0.050 - 0.010 * k, BLACK, dice, 10)
	_end("strand")
	# It feeds the nest.
	_begin()
	_ball(Vector3.ZERO, Vector3(0.40, 0.46, 0.36), GREY, dice, 11, 8)
	for i in 9:
		var a := i * TAU / 9.0
		_limb(Vector3(cos(a) * 0.05, sin(a) * 0.05, 0.36), Vector3(cos(a) * 0.62, sin(a) * 0.66, -0.12), Vector3(cos(a), sin(a), 0.9) * 0.24, 0.05, 0.022, BLACK, dice, 6)
	_end("knot")
	# What is left of the large one, as long as a hand.
	_begin()
	for i in 3:
		var from := Vector3(-0.13 + 0.05 * i, 0.03, 0.02 * (i - 1))
		var to := Vector3(0.12 + 0.05 * (i % 2), 0.045 + 0.05 * i, 0.05 * (i - 1))
		_bar(from, from.lerp(to, 0.45), 0.052 - 0.008 * i, Color("17131f"))
		_bar(from.lerp(to, 0.40), from.lerp(to, 0.80), 0.036 - 0.006 * i, Color("3d3550"))
		_bar(from.lerp(to, 0.75), to, 0.016, Color("8d80a4"))
	_end("black_splinter")
	# Six pieces on a desk.
	_begin()
	for i in 6:
		var at := Vector3(-0.17 + 0.17 * (i % 3), 0.002 + 0.001 * i, -0.09 + 0.18 * (i / 3))
		var turn := Basis(Vector3.UP, dice.randf_range(-0.5, 0.5))
		_box(turn.inverse() * at, Vector3(0.14, 0.002, 0.15), Color("d9cfa6"), turn)
		for k in 4:
			_box(turn.inverse() * at + Vector3(0, 0.002, -0.05 + 0.033 * k), Vector3(0.10 - 0.02 * (k % 2), 0.001, 0.008), Color("39444e") if k else Color("8f3026"), turn)
	_end("torn_page")
	# What she had to cut bandages with.
	_begin()
	for s: float in [-1.0, 1.0]:
		_bar(Vector3(-0.02, 0.010 + 0.004 * s, 0), Vector3(0.12, 0.010 + 0.004 * s, 0.016 * s), 0.009, Color("b9c2c6"))
		_bar(Vector3(-0.02, 0.010 + 0.004 * s, 0), Vector3(-0.09, 0.010 + 0.004 * s, -0.022 * s), 0.008, Color("9aa4a8"))
		for i in 8:
			var a := i * TAU / 8.0
			_box(Vector3(-0.115 + cos(a) * 0.024, 0.010, -0.030 * s + sin(a) * 0.020), Vector3(0.008, 0.008, 0.018), Color("9aa4a8"), Basis(Vector3.UP, -a))
	_end("scissors", 1.35)


## Three of them stand before the health center. Two have died of thirst.
func _pots() -> void:
	const CLAY := Color("a05a3c")
	for kind in 3:
		var dice := RandomNumberGenerator.new()
		dice.seed = 5 + kind
		_begin()
		_turned(Transform3D.IDENTITY, [[0.0, 0.0], [0.0, 0.10], [0.22, 0.15], [0.22, 0.17], [0.27, 0.17], [0.27, 0.14], [0.23, 0.13], [0.23, 0.0]], CLAY)
		_turned(Transform3D.IDENTITY, [[0.236, 0.13], [0.24, 0.0]], Color("33261c"))
		match kind:
			0:
				for i in 11:
					var a := i * TAU / 11.0
					var out := Vector3(cos(a), 0, sin(a)) * dice.randf_range(0.18, 0.32)
					_limb(Vector3(0, 0.23, 0), out + Vector3.UP * dice.randf_range(0.16, 0.30), Vector3(0, 0.16, 0), 0.014, 0.030, Color("7a6238") if i % 3 else Color("5f4a2c"), dice, 4)
			1:
				for i in 5:
					var a := i * 1.3
					var top := Vector3(cos(a) * 0.12, dice.randf_range(0.44, 0.60), sin(a) * 0.12)
					_limb(Vector3(cos(a) * 0.04, 0.23, sin(a) * 0.04), top, Vector3(0.02, 0, 0.02), 0.012, 0.010, Color("6a6338"), dice, 4)
					_ball(top + Vector3(0.03, -0.03, 0), Vector3(0.05, 0.04, 0.05), Color("7c3f38"), dice, 6, 4)
			2:
				_ball(Vector3(0, 0.40, 0), Vector3(0.095, 0.21, 0.095), Color("4f7a4a"), dice, 10, 7)
				_limb(Vector3(0.07, 0.38, 0), Vector3(0.17, 0.52, 0.02), Vector3(0.05, -0.03, 0), 0.07, 0.055, Color("56834f"), dice, 5)
				for i in 26:
					var a := i * 2.4
					var y := 0.28 + 0.24 * fmod(i * 0.37, 1.0)
					var r := 0.098 * sqrt(maxf(0.0, 1.0 - pow((y - 0.40) / 0.21, 2.0)))
					_bar(Vector3(cos(a) * r, y, sin(a) * r), Vector3(cos(a) * (r + 0.03), y + 0.008, sin(a) * (r + 0.03)), 0.004, Color("e6e0c0"))
				_ball(Vector3(0.0, 0.62, 0.0), Vector3(0.04, 0.03, 0.04), Color("d8576a"), dice, 7, 4)
		_end(["pot_fern", "pot_flowers", "pot_cactus"][kind])


## Bowed, and thinner or thicker toward its end.
func _limb(from: Vector3, to: Vector3, bow: Vector3, wide: float, ends: float, color: Color, dice: RandomNumberGenerator, parts := 7) -> void:
	var last := from
	for i in parts:
		var t := (i + 1.0) / parts
		var next := from.lerp(to, t) + bow * sin(t * PI)
		_box_between(last, next, lerpf(wide, ends, t) * dice.randf_range(0.85, 1.2), color)
		last = next


func _ball(at: Vector3, size: Vector3, color: Color, dice: RandomNumberGenerator, sides := 8, rings := 5) -> void:
	var all := []
	for j in rings + 1:
		var ring := []
		for k in sides:
			var a := (k + 0.5 * (j % 2)) * TAU / sides
			var wide := sin(PI * j / rings)
			ring.append(at + Vector3(cos(a) * wide, cos(PI * j / rings), sin(a) * wide) * size * (dice.randf_range(0.86, 1.12) if wide > 0.01 else 1.0))
		all.append(ring)
	for j in rings:
		for k in sides:
			var next := (k + 1) % sides
			_quad([all[j + 1][k], all[j][k], all[j][next], all[j + 1][next]], color.lightened(0.06 * ((j + k) % 2)))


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
