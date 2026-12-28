extends "res://tools/craben/build_late_props.gd"
## The things of missions 16 to 20 of Craben: beds on wheels, the four portraits, the safe and what lies in it, the shotgun,
## the candles, the crib, the wristband, bricks, the last locker, the stretcher and rubble.
##   godot --headless --path . -s tools/craben/build_last_props.gd

const LINEN := Color("d9d6cb")
const WOOD := Color("5a3a1f")
const BRICK := Color("8c6a58")


func _initialize() -> void:
	_ward()
	_office()
	_guns()
	_chapel_things()
	_below()
	quit()


# ---------------------------------------------------------------- mission 16

func _ward() -> void:
	# Along X, 2.1 m long, on four wheels that turn.
	_begin()
	var iron := Color("c9c6b8")
	_box(Vector3(0, 0.42, 0), Vector3(2.0, 0.06, 0.92), iron)
	_box(Vector3(0, 0.53, 0), Vector3(1.94, 0.16, 0.88), LINEN)
	_box(Vector3(0.28, 0.62, 0), Vector3(1.36, 0.04, 0.94), Color("6f8f7c"))
	_box(Vector3(0.28, 0.50, 0.47), Vector3(1.36, 0.24, 0.02), Color("64826f"))
	_box(Vector3(0.28, 0.50, -0.47), Vector3(1.36, 0.24, 0.02), Color("64826f"))
	_tilted(Vector3(-0.74, 0.66, 0), Vector3(0.38, 0.11, 0.66), Color("e6e3d8"), Basis(Vector3.BACK, 0.2))
	for side: float in [-1.0, 1.0]:
		var high := 1.05 if side < 0.0 else 0.88
		for z: float in [-0.44, 0.44]:
			_bar(Vector3(1.03 * side, 0.12, z), Vector3(1.03 * side, high, z), 0.045, iron)
			_box(Vector3(1.03 * side, 0.06, z), Vector3(0.12, 0.12, 0.035), DARK)
			_box(Vector3(1.03 * side, 0.06, z), Vector3(0.05, 0.05, 0.045), STEEL)
		for y: float in [high, high - 0.3]:
			_bar(Vector3(1.03 * side, y, -0.44), Vector3(1.03 * side, y, 0.44), 0.035, iron)
		for i in 5:
			_bar(Vector3(1.03 * side, high - 0.3, -0.30 + 0.15 * i), Vector3(1.03 * side, high, -0.30 + 0.15 * i), 0.018, iron)
	_box(Vector3(1.055, 0.72, 0), Vector3(0.015, 0.20, 0.26), PAPER)
	_end("ward_bed")


# ---------------------------------------------------------------- mission 17

## An oval on the wall, seen from +Z.
func _oval(at: Vector3, size: Vector2, color: Color, sides := 14) -> void:
	var points := PackedVector3Array()
	for i in sides:
		var way := i * TAU / sides
		points.append(at + Vector3(sin(way) * size.x / 2.0, cos(way) * size.y / 2.0, 0))
	for i in range(1, sides - 1):
		_face(points[0], points[i], points[i + 1], color)


func _face(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_quad([a, b, c, c], color)


func _office() -> void:
	# Four directors, each older than the one after him: gray, beard, glasses, and the last without a face.
	var looks := {
		"1921": [Color("8d6a52"), Color("cfcac0"), Color("1f1c1a"), Color("3a3f35")],
		"1938": [Color("a27a5e"), Color("6d5a48"), Color("26303c"), Color("4a3a2c")],
		"1956": [Color("9a745a"), Color("2a2320"), Color("3d3a38"), Color("2f3f4a")],
		"1974": [Color("a58069"), Color("4a3524"), Color("d4d0c4"), Color("4f4636")],
	}
	for year: String in looks:
		var look: Array = looks[year]
		_begin()
		for bar: Array in [[Vector3(0, 0.51, 0), Vector3(0.88, 0.09, 0.05)], [Vector3(0, -0.51, 0), Vector3(0.88, 0.09, 0.05)], [Vector3(0.40, 0, 0), Vector3(0.09, 0.94, 0.05)], [Vector3(-0.40, 0, 0), Vector3(0.09, 0.94, 0.05)]]:
			_box(bar[0], bar[1], BRASS.darkened(0.25))
		_box(Vector3.ZERO, Vector3(0.74, 0.96, 0.02), look[3])
		_oval(Vector3(0, -0.36, 0.012), Vector2(0.62, 0.42), look[2])
		_box(Vector3(0, -0.42, 0.006), Vector3(0.62, 0.12, 0.012), look[2])
		_oval(Vector3(0, -0.20, 0.014), Vector2(0.14, 0.22), PAPER)
		_oval(Vector3(0, 0.03, 0.016), Vector2(0.27, 0.36), look[0])
		_oval(Vector3(0, 0.16, 0.018), Vector2(0.30, 0.15), look[1])
		_oval(Vector3(0, 0.085, 0.019), Vector2(0.24, 0.09), look[0])
		for side: float in [-1.0, 1.0]:
			_oval(Vector3(0.055 * side, 0.045, 0.021), Vector2(0.05, 0.026), Color("e6ddcf"), 8)
			_oval(Vector3(0.055 * side, 0.045, 0.022), Vector2(0.02, 0.026), DARK, 8)
			_box(Vector3(0.055 * side, 0.078, 0.021), Vector3(0.06, 0.010, 0.002), look[1])
		_box(Vector3(0, -0.055, 0.021), Vector3(0.07, 0.010, 0.002), look[0].darkened(0.5))
		if year in ["1921", "1938"]:
			_oval(Vector3(0, -0.095, 0.022), Vector2(0.20, 0.14) if year == "1921" else Vector2(0.12, 0.04), look[1])
		if year == "1956":
			for side: float in [-1.0, 1.0]:
				for bar: Array in [[Vector3(0.056 * side, 0.066, 0.023), Vector3(0.075, 0.006, 0.002)], [Vector3(0.056 * side, 0.024, 0.023), Vector3(0.075, 0.006, 0.002)]]:
					_box(bar[0], bar[1], DARK)
		if year == "1974":
			_box(Vector3(0, -0.24, 0.018), Vector3(0.05, 0.16, 0.002), Color("7d1512"))
		_box(Vector3(0, -0.51, 0.028), Vector3(0.26, 0.055, 0.006), BRASS)
		_end("portrait_" + year)

	# Over the front of the safe: the dark in it, a shelf, and the door that stands open. Seen from +Z, its foot at 0.
	_begin()
	_box(Vector3(0, 0.55, 0.030), Vector3(0.78, 0.92, 0.03), Color("101315"))
	_box(Vector3(0, 0.60, 0.05), Vector3(0.76, 0.02, 0.05), STEEL)
	var swung := Basis(Vector3.UP, -1.9)
	_tilted(Vector3(-0.40, 0.55, 0.06) + swung * Vector3(0.38, 0, 0), Vector3(0.78, 0.92, 0.09), Color("59656b"), swung)
	_tilted(Vector3(-0.40, 0.60, 0.06) + swung * Vector3(0.38, 0, 0.06), Vector3(0.16, 0.16, 0.05), BRASS, swung)
	_end("safe_open")

	# A letter, open, that somebody has folded and unfolded many times.
	_begin()
	_box(Vector3(0, 0.003, 0), Vector3(0.21, 0.003, 0.29), PAPER)
	_box(Vector3(0, 0.0052, -0.05), Vector3(0.21, 0.0008, 0.002), PAPER.darkened(0.2))
	_box(Vector3(0, 0.0052, 0.05), Vector3(0.21, 0.0008, 0.002), PAPER.darkened(0.2))
	for i in 6:
		_flat(Vector3(-0.01 * (i % 2), 0.0062, -0.10 + 0.034 * i), Vector2(0.15 - 0.02 * (i % 3), 0.005), Color("2c3a5a"))
	_end("letter", 1.3)


# ---------------------------------------------------------------- the shotgun

## Two barrels toward -Z, the hand behind the triggers at 0.
func _guns() -> void:
	_begin()
	var iron := Color("3f474d")
	_box(Vector3(0, -0.010, 0.02), Vector3(0.032, 0.060, 0.09), WOOD, Basis(Vector3.RIGHT, 0.45))
	_box(Vector3(0, -0.055, 0.17), Vector3(0.036, 0.105, 0.26), WOOD, Basis(Vector3.RIGHT, 0.20))
	_box(Vector3(0, -0.085, 0.30), Vector3(0.038, 0.125, 0.018), DARK, Basis(Vector3.RIGHT, 0.20))
	_box(Vector3(0, 0.042, -0.07), Vector3(0.044, 0.052, 0.13), Color("8d979c"))
	for side: float in [-1.0, 1.0]:
		_turned(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.0135 * side, 0.056, -0.12)), [[0.0, 0.0], [0.0, 0.0135], [0.46, 0.0125], [0.46, 0.0085], [0.44, 0.0]], iron)
		_box(Vector3(0.012 * side, 0.078, -0.03), Vector3(0.008, 0.024, 0.016), DARK, Basis(Vector3.RIGHT, 0.5))
	_box(Vector3(0, 0.030, -0.26), Vector3(0.046, 0.030, 0.22), WOOD)
	_box(Vector3(0, 0.072, -0.35), Vector3(0.006, 0.004, 0.44), DARK)
	for part: Array in [[Vector3(0, -0.004, -0.050), Vector3(0.007, 0.005, 0.07)], [Vector3(0, 0.010, -0.086), Vector3(0.007, 0.028, 0.005)], [Vector3(0, 0.012, -0.04), Vector3(0.005, 0.022, 0.005)]]:
		_box(part[0], part[1], DARK)
	_end("shotgun")

	_begin()
	_box(Vector3(0, 0.004, 0), Vector3(0.11, 0.008, 0.08), Color("23402c"))
	for part: Array in [[Vector3(0, 0.020, 0.039), Vector3(0.11, 0.034, 0.003)], [Vector3(0, 0.020, -0.039), Vector3(0.11, 0.034, 0.003)], [Vector3(0.054, 0.020, 0), Vector3(0.003, 0.034, 0.08)], [Vector3(-0.054, 0.020, 0), Vector3(0.003, 0.034, 0.08)]]:
		_box(part[0], part[1], Color("2f5a3c"))
	for i in 8:
		var stand := Transform3D(Basis.IDENTITY, Vector3(-0.036 + 0.024 * (i % 4), 0.008, -0.017 + 0.034 * floorf(i / 4.0)))
		_turned(stand, [[0.0, 0.0115], [0.014, 0.0115], [0.014, 0.0105]], BRASS)
		_turned(stand, [[0.014, 0.0105], [0.052, 0.0105], [0.054, 0.0]], RED)
	_end("shells", 1.35)


# ---------------------------------------------------------------- mission 18

func _chapel_things() -> void:
	_begin()
	_box(Vector3(0, 0.004, 0), Vector3(0.42, 0.006, 0.30), Color("cfc7b0"))
	_flat(Vector3(0, 0.0078, -0.115), Vector2(0.36, 0.030), DARK)
	_flat(Vector3(-0.10, 0.0078, -0.02), Vector2(0.17, 0.12), Color("6d675b"))
	for i in 9:
		_flat(Vector3(0.095, 0.0078, -0.075 + 0.023 * i), Vector2(0.16 - 0.03 * (i % 3), 0.007), Color("4a453c"))
	for i in 4:
		_flat(Vector3(-0.10, 0.0078, 0.060 + 0.020 * i), Vector2(0.17 - 0.03 * (i % 2), 0.007), Color("4a453c"))
	_end("newspaper")

	_begin()
	_turned(Transform3D.IDENTITY, [[0.0, 0.0], [0.0, 0.055], [0.010, 0.055], [0.014, 0.030], [0.030, 0.026], [0.030, 0.0]], BRASS)
	_turned(Transform3D.IDENTITY, [[0.022, 0.024], [0.17, 0.022], [0.178, 0.014], [0.172, 0.0]], Color("ece4cc"))
	_box(Vector3(0, 0.182, 0), Vector3(0.004, 0.022, 0.004), DARK)
	_end("candle")

	# The twelfth baby: a crib, a blue blanket, a face that sleeps.
	_begin()
	for x: float in [-0.38, 0.38]:
		for z: float in [-0.24, 0.24]:
			_bar(Vector3(x, 0.0, z), Vector3(x, 0.92, z), 0.04, WOOD.lightened(0.15))
	for z: float in [-0.24, 0.24]:
		for y: float in [0.52, 0.90]:
			_bar(Vector3(-0.38, y, z), Vector3(0.38, y, z), 0.028, WOOD.lightened(0.15))
		for i in 7:
			_bar(Vector3(-0.30 + 0.1 * i, 0.52, z), Vector3(-0.30 + 0.1 * i, 0.90, z), 0.016, WOOD.lightened(0.2))
	for x: float in [-0.38, 0.38]:
		_box(Vector3(x, 0.71, 0), Vector3(0.025, 0.40, 0.46), WOOD.lightened(0.1))
	_box(Vector3(0, 0.56, 0), Vector3(0.74, 0.08, 0.46), LINEN)
	_end("crib")
	_begin()
	_turned(Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.22, 0.09, 0)), [[0.0, 0.0], [0.02, 0.060], [0.14, 0.098], [0.30, 0.092], [0.40, 0.070], [0.42, 0.0]], Color("7fb0cc"))
	_turned(Transform3D(Basis.IDENTITY, Vector3(-0.24, 0.05, 0)), [[0.0, 0.0], [0.01, 0.045], [0.05, 0.068], [0.10, 0.060], [0.13, 0.030], [0.136, 0.0]], Color("c79a7e"))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(-0.245, 0.175, 0.024 * side), Vector3(0.004, 0.006, 0.020), Color("5a3a2a"))
	_box(Vector3(-0.21, 0.181, 0), Vector3(0.004, 0.006, 0.016), Color("9a5a4a"))
	_end("baby")


# ---------------------------------------------------------------- missions 19 and 20

func _below() -> void:
	# A band of paper for an arm that small.
	_begin()
	for i in 14:
		var a := i * TAU / 14.0
		var b := (i + 1) * TAU / 14.0
		_bar(Vector3(cos(a) * 0.034, 0.012, sin(a) * 0.026), Vector3(cos(b) * 0.034, 0.012, sin(b) * 0.026), 0.013, Color("8ec4d8") if i not in [3, 4] else PAPER)
	_end("wristband", 2.4)

	# One of the drawers, pulled out: a tray with a small sheet. Its front toward +Z.
	_begin()
	_box(Vector3(0, 0, 0), Vector3(0.80, 0.04, 1.1), STEEL)
	_box(Vector3(0, 0.36, 0.56), Vector3(0.88, 0.84, 0.05), Color("aab3b6"))
	_box(Vector3(0, 0.05, 0.05), Vector3(0.60, 0.05, 0.80), LINEN)
	_box(Vector3(0.0, 0.10, 0.10), Vector3(0.34, 0.06, 0.40), Color("cfcabd"))
	_end("cold_tray")

	# A doorway that somebody has walled up, 2.2 m wide, seen from both sides.
	var dice := RandomNumberGenerator.new()
	dice.seed = 1012
	_begin()
	_box(Vector3(0, 1.1, 0), Vector3(2.2, 2.2, 0.12), Color("4a4038"))
	for row in 13:
		var y := 0.085 + 0.169 * row
		for i in 6:
			var x := -1.1 + 0.38 * i + (0.19 if row % 2 else 0.0)
			var from := maxf(x, -1.1)
			var to := minf(x + 0.36, 1.1)
			if to - from > 0.05:
				_box(Vector3((from + to) / 2.0, y, 0), Vector3(to - from, 0.148, 0.17 + dice.randf_range(0.0, 0.03)), BRICK.darkened(dice.randf_range(0.0, 0.35)))
	_end("bricks")

	# What is left of it: at the sides and on the floor.
	_begin()
	for row in 13:
		var y := 0.085 + 0.169 * row
		for side: float in [-1.0, 1.0]:
			var long := dice.randf_range(0.03, 0.26)
			_box(Vector3((1.1 - long / 2.0) * side, y, 0), Vector3(long, 0.148, 0.18), BRICK.darkened(dice.randf_range(0.0, 0.35)))
	for i in 34:
		var spot := Vector3(dice.randf_range(-1.3, 1.3), 0.05, dice.randf_range(-1.0, 1.0))
		var one := Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.BACK, dice.randf_range(-0.4, 0.4))
		_tilted(spot, Vector3(dice.randf_range(0.10, 0.30), 0.12, 0.15), BRICK.darkened(dice.randf_range(0.0, 0.4)), one)
	_end("bricks_gone")

	# The last locker of the row. It is a door: its hinge at 0, the locker toward +X, its back to the wall at -Z.
	_begin()
	_box(Vector3(0.52, 0.98, 0), Vector3(1.04, 1.90, 0.46), Color("5d7364"))
	for x: float in [0.27, 0.77]:
		_box(Vector3(x, 0.98, 0.236), Vector3(0.46, 1.80, 0.016), Color("6b8472"))
		_box(Vector3(x + 0.17, 1.0, 0.25), Vector3(0.03, 0.12, 0.02), DARK)
		for i in 4:
			_box(Vector3(x, 1.62 + 0.05 * i, 0.246), Vector3(0.24, 0.014, 0.004), DARK)
	_box(Vector3(0.77, 1.30, 0.250), Vector3(0.12, 0.055, 0.006), Color("8ec4d8"))
	_end("last_locker")

	# On wheels, folded up high, with straps. Along X.
	_begin()
	_box(Vector3(0, 0.78, 0), Vector3(1.95, 0.05, 0.58), STEEL)
	_box(Vector3(0, 0.84, 0), Vector3(1.90, 0.08, 0.54), Color("c0632a"))
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.24, 0.24]:
			_bar(Vector3(x, 0.10, z), Vector3(-x * 0.55, 0.76, z), 0.028, STEEL)
			_box(Vector3(x, 0.05, z), Vector3(0.10, 0.10, 0.03), DARK)
	_end("stretcher")
	_begin()
	_box(Vector3(0.24, 0.10, 0), Vector3(1.30, 0.17, 0.50), Color("8f9c8c"))
	_box(Vector3(0.24, 0.11, 0.252), Vector3(1.30, 0.17, 0.01), Color("7f8c7c"))
	for x: float in [-0.10, 0.50]:
		_box(Vector3(x, 0.11, 0), Vector3(0.05, 0.185, 0.54), Color("3a2f26"))
	_end("stretcher_cover")

	# Where the ceiling came down.
	_begin()
	for i in 40:
		var far := sqrt(dice.randf()) * 1.5
		var way := dice.randf() * TAU
		var size := Vector3(dice.randf_range(0.18, 0.7), dice.randf_range(0.10, 0.34), dice.randf_range(0.18, 0.5))
		var turned := Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, dice.randf_range(-0.5, 0.5))
		_tilted(Vector3(cos(way) * far, maxf(0.05, (1.5 - far) * dice.randf_range(0.1, 0.75)), sin(way) * far), size, Color("8a8478").darkened(dice.randf_range(0.0, 0.4)), turned)
	for i in 3:
		_tilted(Vector3(-0.4 + 0.4 * i, 0.9, 0), Vector3(0.05, 2.0, 0.05), Color("5a4030"), Basis(Vector3.BACK, -0.6 + 0.6 * i))
	_end("rubble")
