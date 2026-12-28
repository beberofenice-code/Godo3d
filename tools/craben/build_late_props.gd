extends "res://tools/craben/build_props.gd"
## The small things of missions 8 to 15 of Craben: pipes, the door of the freezer, holes in walls, cups, the mobile and the
## music box, the paddles, and what the serum is made of. Works like tools/craben/build_props.gd.
##   godot --headless --path . -s tools/craben/build_late_props.gd

const RED := Color("a32318")
const STEEL := Color("8d979c")
const DARK := Color("2c3238")
const PAPER := Color("e8e1cd")
const BRASS := Color("b98a2e")


func _initialize() -> void:
	_pipes()
	_freezer_door()
	_crate()
	_hole()
	_ward_things()
	_lab_things()
	quit()


# ---------------------------------------------------------------- basement

## Three pipes of the boiler room, in its own coordinates, from the boilers to three plates beside the door. All of them begin
## red, and only the middle one stays red.
func _pipes() -> void:
	_begin()
	var ways := [
		[Color("3f6f96"), [Vector3(-13.6, 1.15, -35.42), Vector3(-13.6, 1.15, -35.24), Vector3(-13.6, 2.42, -35.24), Vector3(-13.6, 2.42, -33.9)], [Vector3(-13.6, 2.42, -33.9), Vector3(-7.4, 2.42, -33.9), Vector3(-7.4, 2.42, -30.30), Vector3(-7.4, 1.98, -30.30)]],
		[RED, [Vector3(-10.2, 1.15, -35.42), Vector3(-10.2, 1.15, -35.24), Vector3(-10.2, 2.64, -35.24), Vector3(-10.2, 2.64, -32.6)], [Vector3(-10.2, 2.64, -32.6), Vector3(-13.0, 2.64, -32.6), Vector3(-13.0, 2.64, -30.30), Vector3(-13.0, 1.98, -30.30)]],
		[Color("4f7a4e"), [Vector3(-6.8, 1.15, -35.42), Vector3(-6.8, 1.15, -35.24), Vector3(-6.8, 2.20, -35.24), Vector3(-6.8, 2.20, -34.5)], [Vector3(-6.8, 2.20, -34.5), Vector3(-5.2, 2.20, -34.5), Vector3(-5.2, 2.20, -30.30), Vector3(-5.2, 1.98, -30.30)]],
	]
	for way: Array in ways:
		for part in 2:
			var points: Array = way[1 + part]
			for i in points.size() - 1:
				_round_bar(points[i], points[i + 1], 0.075, RED if part == 0 else way[0])
				_box(points[i + 1], Vector3.ONE * 0.20, STEEL)
		var last: Vector3 = way[2][3]
		_box(last + Vector3(0, -0.17, -0.105), Vector3(0.96, 0.30, 0.03), Color("e4dcc6"))
		_box(last + Vector3(0, -0.17, -0.09), Vector3(1.02, 0.36, 0.02), DARK)
	# Hangers.
	for at: Vector3 in [Vector3(-10.6, 2.42, -33.9), Vector3(-11.6, 2.64, -32.6), Vector3(-7.4, 2.42, -32.2), Vector3(-5.2, 2.20, -32.4), Vector3(-13.6, 2.42, -34.6), Vector3(-10.2, 2.64, -34.0)]:
		_box(Vector3(at.x, (at.y + 3.0) / 2.0, at.z), Vector3(0.02, 3.0 - at.y, 0.02), DARK)
	_end("steam_pipes")


## Turned round its own middle.
func _tilted(at: Vector3, size: Vector3, color: Color, turn: Basis) -> void:
	_box(turn.inverse() * at, size, color, turn)


func _round_bar(from: Vector3, to: Vector3, radius: float, color: Color) -> void:
	var y := (to - from).normalized()
	var x := (Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).cross(y).normalized()
	_turned(Transform3D(Basis(x, y, x.cross(y)), from), [[0.0, radius], [from.distance_to(to), radius]], color)


## Its hinge at 0, on the floor, and the door toward +X, seen from +Z.
func _freezer_door() -> void:
	_begin()
	_box(Vector3(0.88, 1.09, 0), Vector3(1.76, 2.16, 0.10), Color("d5dbd8"))
	_box(Vector3(0.88, 1.09, 0.056), Vector3(1.60, 2.00, 0.014), Color("c3cbc9"))
	for y: float in [0.45, 1.75]:
		_box(Vector3(0.10, y, 0.075), Vector3(0.34, 0.09, 0.03), STEEL)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(1.54, 1.10, 0.10 * side), Vector3(0.06, 0.42, 0.10), STEEL)
		_box(Vector3(1.54, 1.10, 0.15 * side), Vector3(0.09, 0.46, 0.03), DARK)
	_box(Vector3(0.80, 1.62, 0.066), Vector3(0.72, 0.24, 0.006), RED)
	_box(Vector3(0.80, 1.62, 0.070), Vector3(0.64, 0.05, 0.004), PAPER)
	_end("freezer_door")


func _crate() -> void:
	_begin()
	var wood := Color("8a6239")
	for side: float in [-1.0, 1.0]:
		for y: float in [0.06, 0.18]:
			_box(Vector3(0, y, 0.18 * side), Vector3(0.54, 0.09, 0.02), wood)
			_box(Vector3(0.26 * side, y, 0), Vector3(0.02, 0.09, 0.36), wood.darkened(0.1))
	_box(Vector3(0, 0.01, 0), Vector3(0.52, 0.02, 0.34), wood.darkened(0.3))
	for i in 6:
		var stand := Transform3D(Basis.IDENTITY, Vector3(-0.17 + 0.17 * (i % 3), 0.02, -0.08 + 0.16 * floorf(i / 3.0)))
		_turned(stand, [[0.0, 0.036], [0.17, 0.036], [0.22, 0.014], [0.28, 0.014], [0.28, 0.0]], Color("5a3a1a") if i % 2 else Color("3d5a34"))
	_end("bottle_crate")

	_begin()
	_box(Vector3(0, 0.004, 0), Vector3(0.16, 0.006, 0.075), PAPER)
	_box(Vector3(0, 0.0075, -0.026), Vector3(0.16, 0.002, 0.022), Color("4a7088"))
	_box(Vector3(0.0, 0.0078, 0.010), Vector3(0.10, 0.001, 0.008), DARK)
	_box(Vector3(0.0, 0.010, -0.046), Vector3(0.03, 0.006, 0.020), STEEL)
	_end("name_tag", 1.6)

	# Across the doors of a stairwell, seen from +Z.
	_begin()
	_bar(Vector3(-1.32, 0, 0.06), Vector3(1.32, 0, 0.06), 0.07, STEEL.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(1.24 * side, -0.05, 0.05), Vector3(0.06, 0.16, 0.12), DARK)
	_end("door_bar")


## Where somebody came through a wall: broken bricks round the dark, seen from +Z, its middle at 0 on the floor.
func _hole() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1010
	_begin()
	var brick := Color("7a4636")
	var rim: Array[Vector2] = []
	rim.append_array([Vector2(1.06, 0.0), Vector2(1.22, 0.45), Vector2(1.04, 0.9)])
	for i in 16:
		var way := PI * i / 15.0
		rim.append(Vector2(cos(way) * dice.randf_range(1.02, 1.26), 1.30 + sin(way) * dice.randf_range(1.22, 1.50)))
	rim.append_array([Vector2(-1.10, 0.9), Vector2(-1.18, 0.45), Vector2(-1.06, 0.0), Vector2(1.06, 0.0)])
	for i in rim.size() - 1:
		var a := rim[i]
		var b := rim[i + 1]
		for one: Vector2 in [a, b]:
			_tool.set_smooth_group(-1)
		for p: Vector3 in [Vector3(0, 1.1, 0.012), Vector3(b.x, b.y, 0.012), Vector3(a.x, a.y, 0.012)]:
			_tool.set_color(Color("050404"))
			_tool.add_vertex(p)
		var out := (a + b) / 2.0
		if out.y < 0.01:
			continue
		for k in 2:
			var at := out * dice.randf_range(1.0, 1.10) + Vector2(dice.randf_range(-0.05, 0.05), 0)
			_tilted(Vector3(at.x, maxf(0.05, at.y), 0.03 + 0.04 * k), Vector3(0.24, 0.085, 0.10), brick.darkened(dice.randf_range(0.0, 0.35)), Basis(Vector3.BACK, dice.randf_range(-0.5, 0.5)))
		_tilted(Vector3(out.x * 1.12, maxf(0.05, out.y * 1.06), 0.015), Vector3(0.30, 0.26, 0.03), Color("b7ad98").darkened(dice.randf_range(0.0, 0.2)), Basis(Vector3.BACK, dice.randf_range(0.0, 1.5)))
	for i in 34:
		var far := dice.randf()
		var at := Vector3(dice.randf_range(-1.5, 1.5) * (1.0 - far * 0.2), 0.05 + 0.10 * (1.0 - far) * dice.randf(), 0.06 + 1.3 * far * far)
		_tilted(at, Vector3(0.22, 0.08, 0.10) * dice.randf_range(0.6, 1.2), brick.darkened(dice.randf_range(0.0, 0.4)) if i % 3 else Color("a89f8c"), Basis.from_euler(Vector3(dice.randf_range(-0.4, 0.4), dice.randf() * TAU, dice.randf_range(-0.4, 0.4))))
	_end("wall_hole")


# ---------------------------------------------------------------- second floor

func _polygon(points: PackedVector2Array, at: Vector3, deep: float, color: Color) -> void:
	for side: float in [1.0, -1.0]:
		for i in Geometry2D.triangulate_polygon(points):
			pass
		var index := Geometry2D.triangulate_polygon(points)
		for i in range(0, index.size(), 3):
			var corners := [points[index[i]], points[index[i + 1]], points[index[i + 2]]]
			var turned: float = (corners[1] - corners[0]).cross(corners[2] - corners[0])
			# Clockwise, seen from its side.
			if (turned > 0.0) == (side > 0.0):
				corners.reverse()
			for p: Vector2 in corners:
				_tool.set_smooth_group(-1)
				_tool.set_color(color)
				_tool.add_vertex(at + Vector3(p.x, p.y, side * deep / 2.0))


func _moon(size: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 13:
		points.append(Vector2.from_angle(lerpf(-1.9, 1.9, i / 12.0) + PI) * size)
	for i in range(1, 12):
		points.append(Vector2(0.42 * size, 0) + Vector2.from_angle(lerpf(1.95, -1.95, i / 12.0) + PI) * size * 0.80)
	return points


func _star(size: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		points.append(Vector2.from_angle(PI / 2.0 + i * PI / 5.0) * (size if i % 2 == 0 else size * 0.45))
	return points


func _bird(size: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for p: Vector2 in [Vector2(-1.1, 0.35), Vector2(-0.75, 0.5), Vector2(-0.45, 0.25), Vector2(-0.1, 0.35), Vector2(0.35, 0.95), Vector2(0.45, 0.25), Vector2(1.1, 0.15), Vector2(0.6, -0.15), Vector2(0.1, -0.5), Vector2(-0.45, -0.35), Vector2(-0.75, 0.1)]:
		points.append(p * size)
	return points


func _ward_things() -> void:
	var shapes := {"moon": _moon(1.0), "star": _star(1.0), "bird": _bird(1.0)}
	var tones := {"moon": Color("e3cf7a"), "star": Color("e9a24b"), "bird": Color("7fb2c9")}
	# From the ceiling, its hook at 0: four pictures in a row, to be read from the window with the cots.
	_begin()
	_bar(Vector3(0, 0, 0), Vector3(0, -0.45, 0), 0.012, STEEL)
	_bar(Vector3(-0.62, -0.45, 0), Vector3(0.62, -0.45, 0), 0.022, Color("cfa06a"))
	var order := ["moon", "star", "star", "bird"]
	for i in 4:
		var x := -0.60 + 0.40 * i
		_bar(Vector3(x, -0.45, 0), Vector3(x, -0.66, 0), 0.006, PAPER)
		var small := PackedVector2Array()
		for p: Vector2 in shapes[order[i]]:
			small.append(p * 0.145)
		_polygon(small, Vector3(x, -0.81, 0), 0.02, tones[order[i]])
	_end("mobile")
	# The music box, open: three keys before it, each a thing of its own.
	_begin()
	_box(Vector3(0, 0.07, -0.03), Vector3(0.66, 0.14, 0.24), Color("7c4a34"))
	_box(Vector3(0, 0.144, -0.03), Vector3(0.60, 0.012, 0.18), Color("a9453f"))
	_tilted(Vector3(0, 0.27, -0.165), Vector3(0.66, 0.26, 0.02), Color("7c4a34"), Basis(Vector3.RIGHT, -0.22))
	_turned(Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(-0.12, 0.165, -0.03)), [[0.0, 0.0], [0.0, 0.03], [0.24, 0.03], [0.24, 0.0]], BRASS)
	_bar(Vector3(0.33, 0.08, -0.03), Vector3(0.40, 0.08, -0.03), 0.014, BRASS)
	_end("music_box")
	for title: String in shapes:
		_begin()
		_box(Vector3(0, 0.012, 0), Vector3(0.19, 0.024, 0.15), PAPER)
		_box(Vector3(0, 0.026, 0), Vector3(0.17, 0.006, 0.13), Color("5f3626"))
		var small := PackedVector2Array()
		for p: Vector2 in shapes[title]:
			small.append(p * 0.052)
		var index := Geometry2D.triangulate_polygon(small)
		for i in range(0, index.size(), 3):
			var corners := [small[index[i]], small[index[i + 1]], small[index[i + 2]]]
			if (corners[1] - corners[0]).cross(corners[2] - corners[0]) > 0.0:
				corners.reverse()
			for p: Vector2 in corners:
				_tool.set_smooth_group(-1)
				_tool.set_color(tones[title])
				_tool.add_vertex(Vector3(p.x, 0.0305, -p.y))
		_end("key_" + title)

	# Cups of the lounge: one is still full.
	for full: bool in [true, false]:
		_begin()
		var cup := Color("ece5d2") if not full else Color("9fc0a8")
		_turned(Transform3D.IDENTITY, [[0.0, 0.0], [0.0, 0.034], [0.09, 0.043], [0.09, 0.037], [0.012, 0.030]], cup)
		for part: Array in [[Vector3(0.045, 0.07, 0), Vector3(0.075, 0.07, 0)], [Vector3(0.075, 0.07, 0), Vector3(0.075, 0.03, 0)], [Vector3(0.075, 0.03, 0), Vector3(0.042, 0.025, 0)]]:
			_bar(part[0], part[1], 0.010, cup)
		_turned(Transform3D.IDENTITY, [[0.078 if full else 0.013, 0.036 if full else 0.030], [0.0782 if full else 0.0132, 0.0]], Color("7f8a3a") if full else Color("2b1406"))
		_turned(Transform3D.IDENTITY, [[-0.001, 0.07], [0.004, 0.072], [0.004, 0.0]], cup.darkened(0.12))
		_end("cup_full" if full else "cup_empty", 1.35)

	# Something to read, on a wall, seen from +Z. The words come from the script.
	_begin()
	_box(Vector3(0, 0, 0.006), Vector3(0.50, 0.66, 0.012), PAPER)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.22 * side, 0.30, 0.014), Vector3(0.018, 0.018, 0.008), RED)
	_end("notice")

	# A bottle with a rag in it. Its neck is down in its own file, as the bottle of assets/models.
	_begin()
	_turned(Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), [[-0.13, 0.0], [-0.13, 0.036], [0.04, 0.036], [0.09, 0.014], [0.15, 0.014], [0.15, 0.0]], Color("8fa39a"))
	_turned(Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), [[-0.06, 0.0372], [-0.06, 0.0374], [0.02, 0.0374], [0.02, 0.0372]], PAPER)
	_tilted(Vector3(0.01, -0.17, 0.0), Vector3(0.035, 0.07, 0.03), Color("d8cfb5"), Basis(Vector3.BACK, 0.3))
	_tilted(Vector3(0.025, -0.215, 0.0), Vector3(0.025, 0.05, 0.022), Color("ff9a2e"), Basis(Vector3.BACK, 0.5))
	_end("fire_bottle")

	# The paddles on their cart, seen from +Z.
	_begin()
	_box(Vector3(0, 0.44, 0), Vector3(0.50, 0.04, 0.42), Color("c9ced0"))
	_box(Vector3(0, 0.10, 0), Vector3(0.50, 0.04, 0.42), Color("c9ced0"))
	for x: float in [-0.22, 0.22]:
		for z: float in [-0.18, 0.18]:
			_bar(Vector3(x, 0.03, z), Vector3(x, 0.46, z), 0.022, STEEL)
			_box(Vector3(x, 0.03, z), Vector3(0.03, 0.06, 0.06), DARK)
	_box(Vector3(0, 0.62, -0.03), Vector3(0.46, 0.32, 0.32), Color("d8d2bd"))
	_box(Vector3(-0.08, 0.66, 0.135), Vector3(0.24, 0.17, 0.01), Color("12261b"))
	_box(Vector3(-0.08, 0.66, 0.142), Vector3(0.20, 0.012, 0.004), Color("7be08f"))
	_box(Vector3(0.15, 0.70, 0.137), Vector3(0.07, 0.07, 0.02), RED)
	_box(Vector3(0.15, 0.58, 0.137), Vector3(0.05, 0.05, 0.02), BRASS)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.12 * side, 0.80, -0.02), Vector3(0.10, 0.05, 0.13), DARK)
		_bar(Vector3(0.12 * side, 0.84, -0.06), Vector3(0.12 * side, 0.84, 0.03), 0.028, RED)
	_end("shock_cart")

	_begin()
	_turned(Transform3D.IDENTITY, [[0.0, 0.052], [0.012, 0.048], [0.05, 0.036], [0.075, 0.026], [0.088, 0.008], [0.10, 0.008]], BRASS)
	_turned(Transform3D.IDENTITY, [[0.10, 0.0], [0.10, 0.014], [0.17, 0.018], [0.19, 0.012], [0.19, 0.0]], Color("5a3a1a"))
	_end("bell", 1.2)

	# What cries behind the curtain, on a bed.
	_begin()
	_box(Vector3(0, 0.13, 0), Vector3(0.30, 0.26, 0.18), Color("6b4a30"))
	_box(Vector3(0, 0.13, 0.093), Vector3(0.26, 0.22, 0.008), Color("b7a37c"))
	_box(Vector3(0, 0.13, 0.098), Vector3(0.20, 0.012, 0.004), DARK)
	_box(Vector3(0, 0.17, 0.098), Vector3(0.20, 0.012, 0.004), DARK)
	_box(Vector3(0, 0.09, 0.098), Vector3(0.20, 0.012, 0.004), DARK)
	_end("speaker", 1.3)

	# Before a bed, on its rail, seen from +Z.
	_begin()
	_bar(Vector3(-1.0, 2.2, 0), Vector3(1.0, 2.2, 0), 0.03, STEEL)
	for i in 14:
		var x := -0.98 + 0.14 * i
		var a := Vector3(x, 0, 0.05 if i % 2 else -0.05)
		var b := Vector3(x + 0.14, 0, -0.05 if i % 2 else 0.05)
		var cloth := Color("6f8f7c").darkened(0.12 * (i % 2))
		_quad([a + Vector3.UP * 0.2, a + Vector3.UP * 2.18, b + Vector3.UP * 2.18, b + Vector3.UP * 0.2], cloth)
		_quad([b + Vector3.UP * 0.2, b + Vector3.UP * 2.18, a + Vector3.UP * 2.18, a + Vector3.UP * 0.2], cloth)
	_end("bed_curtain")

	# A table on wheels, for what somebody left there.
	_begin()
	_box(Vector3(0, 0.86, 0), Vector3(1.0, 0.03, 0.5), STEEL)
	_box(Vector3(0, 0.40, 0), Vector3(0.96, 0.02, 0.46), STEEL.darkened(0.1))
	for x: float in [-0.46, 0.46]:
		for z: float in [-0.21, 0.21]:
			_bar(Vector3(x, 0.05, z), Vector3(x, 0.86, z), 0.024, STEEL)
			_box(Vector3(x, 0.03, z), Vector3(0.03, 0.06, 0.05), DARK)
	_end("trolley")


# ---------------------------------------------------------------- the serum

func _lab_things() -> void:
	_begin()
	_turned(Transform3D.IDENTITY, [[0.0, 0.0], [0.0, 0.05], [0.13, 0.05], [0.15, 0.03], [0.17, 0.03], [0.17, 0.0]], Color("6b4a22"))
	_turned(Transform3D.IDENTITY, [[0.03, 0.0505], [0.03, 0.0508], [0.10, 0.0508], [0.10, 0.0505]], PAPER)
	_turned(Transform3D.IDENTITY, [[0.17, 0.0], [0.17, 0.036], [0.20, 0.036], [0.20, 0.0]], DARK)
	_end("silver_bottle")

	_begin()
	_box(Vector3(0, 0.02, 0), Vector3(0.13, 0.036, 0.19), Color("7d1512"))
	_box(Vector3(0, 0.0395, 0.01), Vector3(0.09, 0.002, 0.08), PAPER)
	_box(Vector3(0, 0.0410, 0.01), Vector3(0.03, 0.001, 0.045), Color("23180f"))
	_box(Vector3(0, 0.0416, 0.01), Vector3(0.014, 0.001, 0.027), PAPER)
	_bar(Vector3(0, 0.02, -0.09), Vector3(0.03, 0.015, -0.15), 0.012, Color("c9b9a0"))
	_end("blood_bag", 1.3)

	_begin()
	_turned(Transform3D.IDENTITY, [[0.0, 0.0], [0.0, 0.016], [0.075, 0.016], [0.082, 0.010], [0.095, 0.010]], Color("c7d3d0"))
	_turned(Transform3D.IDENTITY, [[0.004, 0.0165], [0.036, 0.0165]], Color("e78a1f"))
	_turned(Transform3D.IDENTITY, [[0.095, 0.0], [0.095, 0.013], [0.115, 0.013], [0.115, 0.0]], RED)
	_end("vial", 1.5)

	# The machine that spins, its lid open: a bowl with holes. In front three switches.
	_begin()
	_box(Vector3(0, 0.16, 0), Vector3(0.62, 0.32, 0.52), Color("c8c4b2"))
	_turned(Transform3D(Basis.IDENTITY, Vector3(0, 0.32, -0.02)), [[0.0, 0.21], [0.03, 0.21], [0.03, 0.18], [-0.01, 0.17], [-0.01, 0.0]], STEEL)
	_box(Vector3(0, 0.14, 0.263), Vector3(0.50, 0.14, 0.01), DARK)
	_box(Vector3(-0.14, 0.15, 0.272), Vector3(0.12, 0.07, 0.01), Color("1c3a24"))
	for i in 3:
		_box(Vector3(0.02 + 0.09 * i, 0.14, 0.275), Vector3(0.05, 0.05, 0.02), [Color("7d1512"), Color("b7bcc0"), Color("e78a1f")][i])
	_end("spinner")
	_begin()
	_turned(Transform3D.IDENTITY, [[0.0, 0.0], [0.0, 0.06], [0.03, 0.15], [0.05, 0.15], [0.05, 0.0]], Color("7d8a92"))
	for i in 6:
		var way := i * TAU / 6.0
		_box(Vector3(cos(way) * 0.11, 0.045, sin(way) * 0.11), Vector3(0.034, 0.05, 0.034), Color("e8e1cd") if i % 2 else Color("7d1512"))
	_end("rotor")

	_begin()
	for i in 3:
		var z := -0.06 + 0.06 * i
		_bar(Vector3(-0.05, 0.022, z), Vector3(0.05, 0.022, z), 0.030, Color("9fc4c9"))
		_bar(Vector3(-0.03, 0.022, z), Vector3(0.03, 0.022, z), 0.033, Color("c9771f"))
		_bar(Vector3(0.055, 0.022, z), Vector3(0.13, 0.022, z), 0.005, STEEL)
		_bar(Vector3(-0.055, 0.022, z), Vector3(-0.10, 0.022, z), 0.012, PAPER)
		_box(Vector3(-0.10, 0.022, z), Vector3(0.008, 0.036, 0.036), PAPER)
	_end("syringes", 1.2)
