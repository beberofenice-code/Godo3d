extends "res://tools/build_october_sets.gd"
## Builds the places of the two clips of Craben, scenes/clip/craben_sets.scn, the way the ones of October 1988 are built:
##   godot --headless --path . -s tools/build_craben_sets.gd
## Pieces that end with "Lights" shine by themselves.

const CLIP := "res://scenes/clip/craben_sets.scn"
const SAND := Color(0.80, 0.68, 0.48)
const DARK_WOOD := Color(0.26, 0.17, 0.11)
const BRICK := Color(0.40, 0.24, 0.19)
const NIGHT_GLASS := Color(0.05, 0.07, 0.10)


func _initialize() -> void:
	await process_frame
	_out.name = "Sets"
	_dice.seed = 1985
	_beach()
	_front("Craben", 4, 23, Color(0.52, 0.47, 0.42), Color(0.30, 0.24, 0.21), 3)
	_front("Waipu", 3, 17, Color(0.72, 0.70, 0.60), Color(0.30, 0.42, 0.38), 11)
	_bay()
	_bedroom()
	_park()
	_rite()
	_newborns()
	_lounge()
	_harrys()
	_washroom()
	var scene := PackedScene.new()
	scene.pack(_out)
	print("saved: ", ResourceSaver.save(scene, CLIP, ResourceSaver.FLAG_COMPRESS))
	_out.free()
	quit()


## The water begins at z = 0 and goes to -z. The sea itself is in scripts/craben/opening_clip.gd.
func _beach() -> void:
	# It falls toward the water, in strips.
	var last := Vector2(-6.0, -0.55)
	for step: Array in [[-1.0, -0.10], [1.5, 0.02], [6.0, 0.16], [40.0, 0.5]]:
		var a := Vector3(-120, last.y, last.x)
		var b := Vector3(120, last.y, last.x)
		var next := Vector3(0, step[1], step[0])
		_face([a, b, Vector3(120, next.y, next.z), Vector3(-120, next.y, next.z)], SAND.darkened(0.28 if step[0] < 2.0 else 0.0), 0.35 if step[0] < 2.0 else 1.0)
		last = Vector2(step[0], step[1])
	for i in 9:
		_palm(Vector3(-26.0 + 8.0 * i, 0.3, _dice.randf_range(11.0, 16.0)), _dice.randf_range(5.0, 8.0))
	# Her towel, his shoes, and a castle that is not finished.
	_box(Vector3(-1.0, 0.16, 4.2), Vector3(1.0, 0.02, 1.9), Color(0.75, 0.25, 0.22), 1.0)
	for i in 4:
		_box(Vector3(-1.0, 0.172, 3.5 + 0.45 * i), Vector3(1.0, 0.004, 0.13), Color(0.93, 0.90, 0.82), 1.0)
	for x: float in [-0.25, -0.12]:
		_box(Vector3(x, 0.17, 3.5), Vector3(0.075, 0.03, 0.19), Color(0.20, 0.36, 0.60), 0.8)
	for at: Vector3 in [Vector3(0.55, 0.10, 2.6), Vector3(0.88, 0.10, 2.6), Vector3(0.55, 0.10, 2.9), Vector3(0.88, 0.10, 2.9)]:
		_tube([at, at + Vector3(0, 0.22, 0)], 0.085, SAND.darkened(0.18), 9, 1.0)
	_box(Vector3(0.715, 0.17, 2.75), Vector3(0.36, 0.14, 0.34), SAND.darkened(0.2), 1.0)
	_tube([Vector3(0.20, 0.13, 2.95), Vector3(0.20, 0.31, 2.95)], 0.09, Color(0.86, 0.22, 0.16), 10)
	# The place that sells food.
	var stall := Vector3(6.4, 0.3, 9.4)
	_box(stall + Vector3(0, 0.5, 0), Vector3(2.8, 1.0, 0.7), Color(0.32, 0.52, 0.54), 0.8)
	_box(stall + Vector3(0, 1.02, -0.05), Vector3(3.0, 0.05, 0.9), WOOD, 0.7)
	for x: float in [-1.4, 1.4]:
		for z: float in [-0.4, 1.4]:
			_tube([stall + Vector3(x, 0, z), stall + Vector3(x, 2.4, z)], 0.035, DARK_WOOD, 6)
	for i in 8:
		_box(stall + Vector3(-1.49 + 0.425 * i, 2.42, 0.3), Vector3(0.425, 0.03, 2.5), [Color(0.86, 0.26, 0.20), Color(0.95, 0.92, 0.84)][i % 2], 0.9, 0.0, "", 1.0, Basis(Vector3.RIGHT, 0.14))
	for i in 3:
		_tube([stall + Vector3(-0.9 + 0.5 * i, 1.05, 0), stall + Vector3(-0.9 + 0.5 * i, 1.30, 0)], 0.09, [Color(0.85, 0.55, 0.15), Color(0.9, 0.9, 0.86), Color(0.5, 0.2, 0.12)][i], 9)
	_write("Beach")


## A hospital from the street, with its middle doors at the origin. It looks toward +z.
func _front(title: String, floors: int, bays: int, color: Color, trim: Color, lit: int) -> void:
	var wide := bays * 2.4
	var high := floors * 3.6 + 0.6
	_box(Vector3(0, -0.10, 14), Vector3(90, 0.2, 40), Color(0.17, 0.17, 0.18), 0.55)
	_box(Vector3(0, 0.02, 1.8), Vector3(wide, 0.10, 3.4), Color(0.42, 0.42, 0.40), 0.9)
	_box(Vector3(0, high / 2.0, -6.0), Vector3(wide, high, 12.0), color, 1.0, 0.0, "oc_plaster", 3.0)
	_box(Vector3(0, high + 0.2, -6.0), Vector3(wide + 0.8, 0.5, 12.8), trim, 0.9)
	for i in floors:
		_box(Vector3(0, 3.6 * i + 0.35, 0.04), Vector3(wide, 0.16, 0.12), trim, 0.9)
	var bright: Array[Vector3] = []
	for level in floors:
		for bay in bays:
			var x := (bay - (bays - 1) / 2.0) * 2.4
			if level == 0 and absf(x) < 3.2:
				continue
			var at := Vector3(x, 3.6 * level + 2.1, 0.02)
			_box(at, Vector3(1.34, 1.94, 0.10), trim.lightened(0.15), 0.8)
			if _dice.randi() % lit == 0:
				bright.append(at)
			else:
				_box(at + Vector3(0, 0, 0.03), Vector3(1.16, 1.76, 0.08), NIGHT_GLASS, 0.12)
			_box(at + Vector3(0, 0, 0.09), Vector3(0.05, 1.76, 0.03), trim.lightened(0.15), 0.8)
			_box(at + Vector3(0, 0.2, 0.09), Vector3(1.16, 0.05, 0.03), trim.lightened(0.15), 0.8)
	# The way in: a roof on two pillars, and doors of glass.
	_box(Vector3(0, 3.5, 2.2), Vector3(7.4, 0.34, 4.6), trim, 0.8)
	for x: float in [-3.3, 3.3]:
		_box(Vector3(x, 1.7, 4.1), Vector3(0.34, 3.4, 0.34), color.lightened(0.1), 0.9)
	for x: float in [-1.82, 0.0, 1.82]:
		_box(Vector3(x, 1.35, 0.10), Vector3(0.10, 2.7, 0.10), STEEL, 0.4, 0.4)
	_box(Vector3(0, 2.72, 0.10), Vector3(3.74, 0.12, 0.12), STEEL, 0.4, 0.4)
	# Lamps along the drive, a low wall, and trees behind it.
	for x: float in [-11.0, 11.0]:
		_tube([Vector3(x, 0, 8.0), Vector3(x, 4.4, 8.0)], 0.06, Color(0.14, 0.15, 0.16), 7)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 24.0, 0.5, 12.0), Vector3(30.0, 1.0, 0.3), trim.darkened(0.2), 1.0)
	for i in 6:
		_palm(Vector3((-1.0 if i % 2 else 1.0) * _dice.randf_range(14.0, 26.0), 0, _dice.randf_range(3.0, 10.0)), _dice.randf_range(5.0, 9.0))
	_write(title)
	_lit()
	for at in bright:
		_box(at + Vector3(0, 0, 0.03), Vector3(1.16, 1.76, 0.08), Color(0.86, 0.70, 0.42).darkened(_dice.randf_range(0.0, 0.4)))
	for x: float in [-0.91, 0.91]:
		_box(Vector3(x, 1.34, 0.06), Vector3(1.72, 2.60, 0.02), Color(0.95, 0.88, 0.68))
	for x: float in [-11.0, 11.0]:
		_tube([Vector3(x, 4.4, 8.0), Vector3(x, 4.75, 8.0)], 0.17, Color(1.0, 0.86, 0.6), 9)
	_box(Vector3(0, 3.31, 2.6), Vector3(1.6, 0.04, 0.5), Color(1.0, 0.95, 0.82))
	_write(title + "Lights")


## The Emergency hall. The bed stands at the origin with its head to -z, the desk at its left hand.
func _bay() -> void:
	_box(Vector3(0, -0.05, 0), Vector3(16, 0.1, 12), Color(0.68, 0.70, 0.64), 0.4, 0.0, "oc_floor", 2.0)
	_box(Vector3(0, 3.15, 0), Vector3(16, 0.1, 12), Color(0.80, 0.80, 0.76), 0.95, 0.0, "oc_plaster", 3.0)
	for wall: Array in [[Vector3(0, 0, -3.0), Vector3(16, 0, 0.1)], [Vector3(-7.0, 0, 0), Vector3(0.1, 0, 12)], [Vector3(7.0, 0, 0), Vector3(0.1, 0, 12)], [Vector3(0, 0, 6.0), Vector3(16, 0, 0.1)]]:
		_wall(wall[0], wall[1], 3.1)
	_bed(Vector3.ZERO, 0.92, 1.95, 0.62, LINEN)
	# Curtains between this bed and the next ones.
	for x: float in [-2.3, 2.3]:
		_tube([Vector3(x, 2.3, -2.95), Vector3(x, 2.3, -0.4)], 0.014, STEEL, 5)
		for i in 9:
			_box(Vector3(x + 0.035 * (1 if i % 2 else -1), 1.28, -2.85 + 0.15 * i), Vector3(0.03, 2.0, 0.16), Color(0.45, 0.62, 0.60).darkened(0.06 * (i % 2)), 1.0)
	for x: float in [-4.4, 4.4]:
		_bed(Vector3(x, 0, -1.6), 0.92, 1.95, 0.62, LINEN)
	# The way to the private rooms.
	_door(Vector3(6.93, 0, 1.6), 1.0)
	_box(Vector3(0, 1.98, -2.94), Vector3(0.9, 0.36, 0.03), WHITE, 0.6)
	_box(Vector3(-4.0, 0.52, 3.6), Vector3(2.2, 1.04, 0.6), WOOD.lightened(0.15), 0.6)
	_box(Vector3(-4.0, 1.06, 3.6), Vector3(2.3, 0.05, 0.7), WHITE, 0.4)
	_box(Vector3(-4.3, 1.10, 3.6), Vector3(0.44, 0.03, 0.30), Color(0.93, 0.91, 0.84), 0.9)
	_tube([Vector3(-3.4, 1.08, 3.5), Vector3(-3.4, 1.15, 3.5)], 0.045, Color(0.75, 0.62, 0.25), 10)
	_write("Bay")
	_lit()
	for x: float in [-3.6, 0.0, 3.6]:
		_box(Vector3(x, 3.07, 0.4), Vector3(1.3, 0.04, 0.26), Color(0.92, 1.0, 0.96))
	_write("BayLights")


## Its head at -z.
func _bed(at: Vector3, wide: float, long: float, high: float, linen: Color) -> void:
	for x: float in [-wide / 2.0, wide / 2.0]:
		for z: float in [-long / 2.0, long / 2.0]:
			_tube([at + Vector3(x, 0, z), at + Vector3(x, high + (0.42 if z < 0.0 else 0.22), z)], 0.018, STEEL, 6)
		_tube([at + Vector3(x, high - 0.10, -long / 2.0), at + Vector3(x, high - 0.10, long / 2.0)], 0.018, STEEL, 6)
	for z: float in [-long / 2.0, long / 2.0]:
		_tube([at + Vector3(-wide / 2.0, high + (0.42 if z < 0.0 else 0.22), z), at + Vector3(wide / 2.0, high + (0.42 if z < 0.0 else 0.22), z)], 0.018, STEEL, 6)
	_box(at + Vector3(0, high, 0), Vector3(wide * 0.94, 0.14, long * 0.96), linen.darkened(0.08), 0.95)
	_box(at + Vector3(0, high + 0.10, -long * 0.36), Vector3(wide * 0.62, 0.09, 0.32), linen, 0.95)


## A blanket over somebody small, or over nobody. Its head end stays open.
func _blanket(at: Vector3, wide: float, long: float, bulge: float, color: Color, title: String) -> void:
	var steps := 14
	for i in steps:
		for k in 10:
			var corners := []
			for c: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]:
				var u := float(c.x) / steps
				var v := float(c.y) / 10.0 * 2.0 - 1.0
				var y := bulge * pow(cos(v * PI / 2.0 * minf(1.0, 1.0)), 0.7) * (0.75 + 0.25 * cos(u * 5.0)) if absf(v) < 0.999 else 0.0
				y += 0.012 * sin(u * 23.0 + v * 5.0)
				corners.append(at + Vector3(v * wide / 2.0, y if absf(v) < 0.85 else -0.13 * (absf(v) - 0.85) / 0.15, (u - 0.5) * long))
			_face([corners[0], corners[3], corners[2], corners[1]], color.darkened(0.05 * ((i + k) % 2)), 1.0)
	_write(title)


## Where Fiona lives. A small bed at the wall, and a window with the moon behind her.
func _bedroom() -> void:
	var paper := Color(0.44, 0.45, 0.40)
	_box(Vector3(0, -0.05, 0), Vector3(5, 0.1, 5), DARK_WOOD, 0.7)
	for i in 11:
		_box(Vector3(-2.5 + 0.5 * i, 0.002, 0), Vector3(0.012, 0.006, 5), DARK_WOOD.darkened(0.5), 1.0)
	_box(Vector3(0, 2.75, 0), Vector3(5, 0.1, 5), paper.darkened(0.3), 1.0)
	_box(Vector3(-2.2, 1.35, 0), Vector3(0.1, 2.7, 5), paper, 1.0, 0.0, "oc_plaster", 3.0)
	_box(Vector3(2.2, 1.35, 0), Vector3(0.1, 2.7, 5), paper, 1.0, 0.0, "oc_plaster", 3.0)
	# The wall behind her, round the window.
	for part: Array in [[Vector3(-1.45, 1.35, -1.6), Vector3(1.5, 2.7, 0.1)], [Vector3(1.45, 1.35, -1.6), Vector3(1.5, 2.7, 0.1)], [Vector3(0, 0.45, -1.6), Vector3(1.4, 0.9, 0.1)], [Vector3(0, 2.5, -1.6), Vector3(1.4, 0.4, 0.1)]]:
		_box(part[0], part[1], paper, 1.0, 0.0, "oc_plaster", 3.0)
	for x: float in [-0.7, 0.0, 0.7]:
		_box(Vector3(x, 1.6, -1.6), Vector3(0.05, 1.4, 0.14), Color(0.60, 0.58, 0.52), 0.8)
	for y: float in [0.92, 1.6, 2.28]:
		_box(Vector3(0, y, -1.6), Vector3(1.4, 0.05, 0.14), Color(0.60, 0.58, 0.52), 0.8)
	_bed(Vector3(0, 0, -0.55) , 0.72, 1.55, 0.40, Color(0.75, 0.75, 0.70))
	_box(Vector3(0, 0.49, -0.35), Vector3(0.70, 0.03, 1.05), Color(0.24, 0.38, 0.58), 1.0)
	# What is left of him: drawings, a ball, a small car, shoes.
	for i in 5:
		var at := Vector3(-2.14, 1.25 + 0.34 * (i % 2), -1.1 + 0.42 * i)
		_box(at, Vector3(0.01, 0.28, 0.36), Color(0.90, 0.87, 0.76), 1.0, 0.0, "", 1.0, Basis(Vector3.RIGHT, _dice.randf_range(-0.08, 0.08)))
		_tube([at + Vector3(0.008, -0.05, -0.06), at + Vector3(0.012, -0.05, -0.06)], 0.045, [Color(0.85, 0.65, 0.15), Color(0.25, 0.45, 0.75), Color(0.75, 0.25, 0.2)][i % 3], 9)
		_box(at + Vector3(0.01, -0.02, 0.08), Vector3(0.006, 0.15, 0.03), Color(0.3, 0.3, 0.35), 1.0)
	_tube([Vector3(1.05, 0.02, 0.15), Vector3(1.05, 0.10, 0.15), Vector3(1.05, 0.20, 0.15)], 0.085, Color(0.72, 0.22, 0.16), 10)
	for x: float in [-0.75, -0.62]:
		_box(Vector3(x, 0.035, 0.62), Vector3(0.075, 0.06, 0.18), Color(0.20, 0.36, 0.60), 0.8)
	_box(Vector3(1.6, 0.35, -1.2), Vector3(0.7, 0.7, 0.45), DARK_WOOD, 0.8)
	_box(Vector3(1.6, 0.85, -1.25), Vector3(0.24, 0.30, 0.03), Color(0.62, 0.50, 0.24), 0.5)
	_box(Vector3(1.6, 0.85, -1.232), Vector3(0.19, 0.25, 0.01), Color(0.78, 0.72, 0.60), 0.8)
	_write("Bedroom")


## Luneta Park at night. The swings hang by themselves, see "Swing".
func _park() -> void:
	_box(Vector3(0, -0.10, -10), Vector3(90, 0.2, 60), Color(0.10, 0.14, 0.08), 1.0)
	_box(Vector3(0, -0.06, 0), Vector3(9, 0.16, 7), Color(0.34, 0.28, 0.20), 1.0)
	var paint := Color(0.55, 0.20, 0.16)
	for x: float in [-2.6, 2.6]:
		for z: float in [-0.9, 0.9]:
			_tube([Vector3(x, 0, z), Vector3(x, 2.6, 0)], 0.045, paint, 7)
	_tube([Vector3(-2.7, 2.6, 0), Vector3(2.7, 2.6, 0)], 0.045, paint, 7)
	# A slide behind them, a bench, a lamp, a fence.
	for x: float in [4.5, 5.1]:
		_tube([Vector3(x, 0, -5.0), Vector3(x, 2.6, -5.0)], 0.035, STEEL, 6)
	for i in 7:
		_tube([Vector3(4.5, 0.3 + 0.32 * i, -5.0), Vector3(5.1, 0.3 + 0.32 * i, -5.0)], 0.02, STEEL, 5)
	_box(Vector3(4.8, 1.05, -3.35), Vector3(0.6, 0.04, 3.9), Color(0.30, 0.42, 0.58), 0.35, 0.4, "", 1.0, Basis(Vector3.RIGHT, 0.55))
	_box(Vector3(-5.0, 0.45, -2.4), Vector3(1.7, 0.06, 0.4), WOOD, 0.8)
	_box(Vector3(-5.0, 0.80, -2.62), Vector3(1.7, 0.30, 0.05), WOOD, 0.8)
	for x: float in [-5.7, -4.3]:
		_box(Vector3(x, 0.22, -2.4), Vector3(0.08, 0.44, 0.4), Color(0.15, 0.16, 0.16), 0.8)
	_tube([Vector3(-3.6, 0, -4.4), Vector3(-3.6, 3.6, -4.4)], 0.05, Color(0.12, 0.13, 0.13), 7)
	for i in 40:
		_box(Vector3(-20.0 + 1.0 * i, 0.55, -9.0), Vector3(0.05, 1.1, 0.05), Color(0.12, 0.13, 0.13), 0.8)
	_box(Vector3(0, 1.0, -9.0), Vector3(40, 0.05, 0.05), Color(0.12, 0.13, 0.13), 0.8)
	for i in 14:
		_palm(Vector3(-26.0 + 4.0 * i + _dice.randf_range(-1.0, 1.0), 0, _dice.randf_range(-20.0, -11.0)), _dice.randf_range(5.0, 9.0))
	_write("Park")
	_lit()
	_tube([Vector3(-3.6, 3.6, -4.4), Vector3(-3.6, 3.9, -4.4)], 0.16, Color(1.0, 0.88, 0.62), 9)
	_write("ParkLights")
	# It turns round its own bar.
	for x: float in [-0.24, 0.24]:
		_tube([Vector3(x, 0, 0), Vector3(x, -2.05, 0)], 0.011, STEEL, 5)
	_box(Vector3(0, -2.07, 0), Vector3(0.56, 0.04, 0.22), WOOD, 0.8)
	_write("Swing")


## Bricks, seven candles in a ring, and a bowl in the middle.
func _rite() -> void:
	_box(Vector3(0, -0.05, 0), Vector3(8, 0.1, 8), Color(0.20, 0.19, 0.18), 0.8)
	_box(Vector3(0, 2.75, 0), Vector3(8, 0.1, 8), Color(0.12, 0.11, 0.10), 1.0)
	for wall in 4:
		var turn := Basis(Vector3.UP, wall * PI / 2.0)
		_box(turn * Vector3(0, 1.35, -3.6), Vector3(8, 2.7, 0.1), BRICK.darkened(0.45), 1.0, 0.0, "", 1.0, turn)
		for row in 14:
			for i in 12:
				if _dice.randf() < 0.8:
					_box(turn * Vector3(-3.4 + 0.6 * i + 0.3 * (row % 2), 0.10 + 0.19 * row, -3.55), Vector3(0.56, 0.165, 0.06), BRICK.darkened(_dice.randf_range(0.0, 0.35)), 1.0, 0.0, "", 1.0, turn)
	for i in 7:
		var at := Vector3(sin(i * TAU / 7.0), 0, cos(i * TAU / 7.0)) * 1.25
		_tube([at, at + Vector3(0, 0.05, 0)], 0.07, Color(0.55, 0.50, 0.40), 9)
		_tube([at, at + Vector3(0, 0.16 + 0.05 * (i % 3), 0)], 0.032, Color(0.88, 0.84, 0.72), 8)
	_tube([Vector3(0, 0, 0), Vector3(0, 0.05, 0)], 0.10, STEEL.darkened(0.3), 12)
	_tube([Vector3(0, 0.05, 0), Vector3(0, 0.13, 0)], 0.19, STEEL.darkened(0.3), 14)
	_tube([Vector3(0, 0.12, 0), Vector3(0, 0.131, 0)], 0.165, Color(0.03, 0.02, 0.02), 14, 0.2)
	_write("Rite")
	_lit()
	for i in 7:
		var at := Vector3(sin(i * TAU / 7.0), 0, cos(i * TAU / 7.0)) * 1.25 + Vector3(0, 0.16 + 0.05 * (i % 3), 0)
		_tube([at + Vector3(0, 0.012, 0), at + Vector3(0, 0.035, 0), at + Vector3(0, 0.062, 0)], 0.010, Color(1.0, 0.80, 0.42), 6)
	_write("RiteLights")


## Twelve cribs behind a pane of glass. The hallway is on this side, +z.
func _newborns() -> void:
	_box(Vector3(0, -0.05, 0), Vector3(14, 0.1, 12), Color(0.70, 0.73, 0.68), 0.4, 0.0, "oc_floor", 2.0)
	_box(Vector3(0, 2.95, 0), Vector3(14, 0.1, 12), Color(0.80, 0.80, 0.76), 1.0, 0.0, "oc_plaster", 3.0)
	_wall(Vector3(0, 0, -5.4), Vector3(14, 0, 0.1), 2.9)
	for x: float in [-6.0, 6.0]:
		_wall(Vector3(x, 0, 0), Vector3(0.1, 0, 12), 2.9)
	# The wall with the pane.
	_box(Vector3(0, 0.5, 0), Vector3(14, 1.0, 0.14), GREEN, 0.5, 0.0, "oc_plaster", 3.0)
	_box(Vector3(0, 2.6, 0), Vector3(14, 0.7, 0.14), CREAM, 0.9, 0.0, "oc_plaster", 3.0)
	for x: float in [-5.4, 5.4]:
		_box(Vector3(x, 1.6, 0), Vector3(3.2, 1.3, 0.14), CREAM, 0.9, 0.0, "oc_plaster", 3.0)
	for x: float in [-3.8, 0.0, 3.8]:
		_box(Vector3(x, 1.62, 0), Vector3(0.07, 1.3, 0.18), WHITE, 0.6)
	_box(Vector3(0, 0.99, 0), Vector3(7.7, 0.06, 0.24), WHITE, 0.6)
	for row in 2:
		for i in 6:
			var at := Vector3(-2.75 + 1.1 * i, 0, -1.3 - 1.7 * row)
			for x: float in [-0.24, 0.24]:
				for z: float in [-0.36, 0.36]:
					_tube([at + Vector3(x, 0.03, z), at + Vector3(x, 0.98, z)], 0.012, STEEL, 5)
			for y: float in [0.72, 0.98]:
				for z: float in [-0.36, 0.36]:
					_tube([at + Vector3(-0.24, y, z), at + Vector3(0.24, y, z)], 0.010, STEEL, 5)
				for x: float in [-0.24, 0.24]:
					_tube([at + Vector3(x, y, -0.36), at + Vector3(x, y, 0.36)], 0.010, STEEL, 5)
			_box(at + Vector3(0, 0.74, 0), Vector3(0.46, 0.07, 0.70), LINEN, 0.95)
			# One is empty: number 3, in front.
			if row == 0 and i == 3:
				_box(at + Vector3(0.06, 0.785, 0.10), Vector3(0.34, 0.02, 0.36), Color(0.62, 0.74, 0.84), 1.0, 0.0, "", 1.0, Basis(Vector3.UP, 0.5))
			else:
				_tube([at + Vector3(0, 0.82, 0.24), at + Vector3(0, 0.84, 0.0), at + Vector3(0, 0.82, -0.14)], 0.095, [Color(0.62, 0.74, 0.84), Color(0.88, 0.72, 0.74), Color(0.88, 0.86, 0.72)][(i + row) % 3], 9, 1.0)
				_tube([at + Vector3(0, 0.80, -0.22), at + Vector3(0, 0.90, -0.22)], 0.062, Color(0.76, 0.58, 0.47), 9, 1.0)
	_write("Newborns")
	_lit()
	for x: float in [-2.4, 2.4]:
		_box(Vector3(x, 2.87, -2.4), Vector3(1.3, 0.04, 0.26), Color(0.94, 1.0, 0.96))
	_write("NewbornsLights")


## The doctors' lounge at night: a table with a lamp over it.
func _lounge() -> void:
	_box(Vector3(0, -0.05, 0), Vector3(9, 0.1, 9), Color(0.46, 0.44, 0.36), 0.7, 0.0, "oc_floor", 2.0)
	_box(Vector3(0, 2.95, 0), Vector3(9, 0.1, 9), Color(0.60, 0.58, 0.52), 1.0, 0.0, "oc_plaster", 3.0)
	for wall: Array in [[Vector3(0, 0, -2.6), Vector3(9, 0, 0.1)], [Vector3(-3.6, 0, 0), Vector3(0.1, 0, 9)], [Vector3(3.6, 0, 0), Vector3(0.1, 0, 9)]]:
		_wall(wall[0], wall[1], 2.9)
	_box(Vector3(0, 0.74, 0), Vector3(1.9, 0.05, 0.95), WOOD, 0.6)
	for x: float in [-0.85, 0.85]:
		for z: float in [-0.38, 0.38]:
			_box(Vector3(x, 0.36, z), Vector3(0.06, 0.72, 0.06), WOOD.darkened(0.2), 0.8)
	_box(Vector3(0.45, 0.785, -0.2), Vector3(0.34, 0.03, 0.24), Color(0.70, 0.60, 0.42), 0.9)
	_box(Vector3(-2.6, 0.95, -2.2), Vector3(0.75, 1.9, 0.65), WHITE, 0.35)
	_box(Vector3(-2.32, 1.1, -1.86), Vector3(0.03, 0.4, 0.04), STEEL, 0.3, 0.5)
	_box(Vector3(1.6, 0.42, -2.15), Vector3(1.9, 0.42, 0.75), Color(0.40, 0.26, 0.18), 0.9)
	_box(Vector3(1.6, 0.80, -2.42), Vector3(1.9, 0.6, 0.22), Color(0.40, 0.26, 0.18), 0.9)
	_tube([Vector3(0, 2.9, 0), Vector3(0, 2.12, 0)], 0.008, RUBBER, 4)
	_tube([Vector3(0, 2.12, 0), Vector3(0, 2.02, 0)], 0.17, DEEP_GREEN, 12)
	_write("Lounge")
	_lit()
	_tube([Vector3(0, 2.02, 0), Vector3(0, 1.97, 0)], 0.10, Color(1.0, 0.90, 0.68), 10)
	_write("LoungeLights")
	# A cup, seen from near: its floor is the coffee.
	_ring(0.040, 0.036, 0.0, 0.085, WHITE)
	_tube([Vector3(0, 0, 0), Vector3(0, 0.006, 0)], 0.038, WHITE, 18)
	for i in 5:
		var a := -1.1 + 0.55 * i
		var b := a + 0.55
		if i < 4:
			_tube([Vector3(0.038 + 0.026 * cos(a), 0.045 + 0.026 * sin(a), 0), Vector3(0.038 + 0.026 * cos(b), 0.045 + 0.026 * sin(b), 0)], 0.0045, WHITE, 6)
	_tube([Vector3(0, 0.060, 0), Vector3(0, 0.069, 0)], 0.0362, Color(0.10, 0.045, 0.02), 18, 0.08)
	_write("Cup")
	_box(Vector3.ZERO, Vector3(0.46, 0.014, 0.30), Color(0.55, 0.50, 0.40), 0.5)
	_write("CupTray")


func _ring(out: float, inside: float, low: float, high: float, color: Color) -> void:
	for i in 18:
		var a := Vector3(cos(i * TAU / 18.0), 0, sin(i * TAU / 18.0))
		var b := Vector3(cos((i + 1) * TAU / 18.0), 0, sin((i + 1) * TAU / 18.0))
		var up := Vector3(0, high, 0)
		var down := Vector3(0, low, 0)
		_face([a * out + down, b * out + down, b * out + up, a * out + up], color, 0.3)
		_face([a * inside + down, b * inside + down, b * inside + up, a * inside + up], color, 0.3)
		_face([a * inside + up, b * inside + up, b * out + up, a * out + up], color, 0.3)


## Harry at home. The phone hangs on the wall at -z.
func _harrys() -> void:
	var paper := Color(0.50, 0.44, 0.33)
	_box(Vector3(0, -0.05, 0), Vector3(7, 0.1, 7), DARK_WOOD, 0.7)
	_box(Vector3(0, 2.75, 0), Vector3(7, 0.1, 7), paper.darkened(0.2), 1.0)
	_box(Vector3(0, 1.35, -0.62), Vector3(7, 2.7, 0.1), paper, 1.0, 0.0, "oc_plaster", 3.0)
	for x: float in [-2.6, 2.6]:
		_box(Vector3(x, 1.35, 0), Vector3(0.1, 2.7, 7), paper, 1.0, 0.0, "oc_plaster", 3.0)
	_box(Vector3(0.0, 1.42, -0.53), Vector3(0.20, 0.30, 0.10), Color(0.45, 0.10, 0.09), 0.3)
	_tube([Vector3(0, 1.38, -0.48), Vector3(0, 1.38, -0.45)], 0.055, WHITE, 14)
	_box(Vector3(0.95, 0.42, -0.35), Vector3(0.7, 0.84, 0.40), DARK_WOOD, 0.8)
	_tube([Vector3(1.05, 0.84, -0.35), Vector3(1.05, 1.10, -0.35)], 0.05, Color(0.45, 0.40, 0.30), 9)
	# From the paper: what he did in summer.
	_box(Vector3(-0.75, 1.62, -0.56), Vector3(0.36, 0.46, 0.01), Color(0.84, 0.80, 0.68), 1.0)
	_box(Vector3(-0.75, 1.77, -0.553), Vector3(0.30, 0.05, 0.004), Color(0.12, 0.11, 0.10), 1.0)
	_box(Vector3(-0.80, 1.63, -0.553), Vector3(0.18, 0.15, 0.004), Color(0.42, 0.44, 0.44), 1.0)
	for i in 4:
		_box(Vector3(-0.75, 1.52 - 0.022 * i, -0.553), Vector3(0.30, 0.008, 0.004), Color(0.35, 0.33, 0.30), 1.0)
	_write("Harrys")
	_lit()
	_tube([Vector3(1.05, 1.10, -0.35), Vector3(1.05, 1.32, -0.35)], 0.13, Color(1.0, 0.80, 0.50), 12)
	_write("HarrysLights")
	# The receiver, along y.
	var red := Color(0.45, 0.10, 0.09)
	_tube([Vector3(0, -0.09, 0), Vector3(0, 0.0, -0.022), Vector3(0, 0.09, 0)], 0.016, red, 8)
	for y: float in [-0.09, 0.09]:
		_tube([Vector3(0, y, -0.004), Vector3(0, y, 0.03)], 0.030, red, 10)
	_write("Receiver")


## A basin on tiles. The camera stands where the mirror hangs, at z = -0.62.
func _washroom() -> void:
	var tile := Color(0.60, 0.70, 0.66)
	_box(Vector3(0, -0.05, 1.0), Vector3(5, 0.1, 6), Color(0.42, 0.44, 0.40), 0.5, 0.0, "oc_tiles", 1.2)
	_box(Vector3(0, 2.65, 1.0), Vector3(5, 0.1, 6), Color(0.60, 0.60, 0.55), 1.0, 0.0, "oc_plaster", 3.0)
	for wall: Array in [[Vector3(-1.5, 1.3, 1.0), Vector3(0.1, 2.6, 6)], [Vector3(1.9, 1.3, 1.0), Vector3(0.1, 2.6, 6)], [Vector3(0, 1.3, 2.6), Vector3(5, 2.6, 0.1)]]:
		_box(wall[0], wall[1], tile, 0.35, 0.0, "oc_tiles", 1.2)
	# The basin, open above.
	_box(Vector3(0, 0.80, -0.05), Vector3(0.56, 0.05, 0.40), WHITE, 0.2)
	for side: Array in [[Vector3(0, 0.87, 0.16), Vector3(0.60, 0.13, 0.04)], [Vector3(0, 0.87, -0.26), Vector3(0.60, 0.13, 0.06)], [Vector3(-0.29, 0.87, -0.05), Vector3(0.04, 0.13, 0.42)], [Vector3(0.29, 0.87, -0.05), Vector3(0.04, 0.13, 0.42)]]:
		_box(side[0], side[1], WHITE, 0.2)
	_tube([Vector3(0, 0.0, -0.1), Vector3(0, 0.78, -0.1)], 0.05, WHITE, 9)
	_box(Vector3(0.75, 1.05, 2.53), Vector3(0.86, 2.1, 0.05), WOOD, 0.8)
	_tube([Vector3(-1.42, 1.5, 0.9), Vector3(-1.42, 1.5, 1.5)], 0.012, STEEL, 5)
	_box(Vector3(-1.40, 1.22, 1.2), Vector3(0.03, 0.56, 0.46), Color(0.80, 0.76, 0.62), 1.0)
	_write("Washroom")
	_blanket(Vector3(0, 0.70, 0.12), 0.86, 1.35, 0.10, Color(0.42, 0.52, 0.60), "Blanket")
