extends SceneTree
## Makes the Stormglass SG-07, the lightning carbine of the user's video: assets/bagakay/stormglass.res, its magazine
## stormglass_cell.res, and the case it lies in, storm_case.res. The grip is at 0, the muzzle toward -Z, 0.86 m long.
## Color in the corners. UV.x says what a face is, for assets/bagakay/stormglass.gdshader: 0 paint, 1 a light, 2 the core of
## the chamber, 3 the light of the rails, 4 the light of the cell. UV.y: how far forward, in m.
##   godot --headless --path . -s tools/bagakay/build_stormglass.gd

const WHITE := Color("d3d9dc")
const GREY := Color("8f999f")
const DARK := Color("343b41")
const BLACK := Color("20252a")
const STEEL := Color("67727a")
const GOLD := Color("d9962a")
const CYAN := Color("6fe9ff")

var _tool: SurfaceTool
var _kind := 0.0


func _initialize() -> void:
	_body()
	_cell()
	_case()
	quit()


func _body() -> void:
	_begin()
	# The two prongs, and between them the rails.
	for s: float in [1.0, -1.0]:
		var top := s > 0.0
		var y := 0.137
		_slab([[0.46, y + s * 0.022], [0.46, y + s * 0.038], [0.18, y + s * 0.044], [0.18, y + s * 0.018]], 0.017, 0.004, DARK)
		_spike([[0.455, y + s * 0.018], [0.455, y + s * 0.040]], [0.53 if top else 0.515, y + s * 0.024], 0.015, STEEL)
		_kind = 3.0
		_box(Vector3(0, y + s * 0.0175, -0.33), Vector3(0.012, 0.004, 0.25), CYAN)
		_kind = 0.0
		for i in 7:
			_box(Vector3(0, y + s * 0.0155, -0.225 - i * 0.036), Vector3(0.024, 0.009, 0.008), STEEL)
	_slab([[0.435, 0.172], [0.42, 0.186], [0.215, 0.195], [0.185, 0.172], [0.20, 0.160]], 0.022, 0.006, WHITE)
	for s: float in [1.0, -1.0]:
		_side(s, [[0.36, 0.1785], [0.35, 0.183], [0.255, 0.186], [0.25, 0.181]], 0.0225, GOLD)
	# Under them the white guard with its slots.
	_slab([[0.40, 0.100], [0.355, 0.080], [0.33, 0.055], [0.23, 0.036], [0.195, 0.056], [0.20, 0.082]], 0.023, 0.007, WHITE)
	for s: float in [1.0, -1.0]:
		for i in 5:
			var f := 0.325 - i * 0.024
			_side(s, [[f, 0.079], [f - 0.008, 0.079], [f - 0.016, 0.056 - i * 0.002], [f - 0.008, 0.056 - i * 0.002]], 0.0232, BLACK)
	# The body.
	_slab([[0.26, 0.112], [0.26, 0.172], [0.18, 0.172], [0.18, 0.088], [0.235, 0.088]], 0.026, 0.005, DARK)
	_slab([[0.235, 0.088], [0.205, 0.046], [0.19, 0.036], [0.05, 0.028], [-0.085, 0.036], [-0.10, 0.050], [-0.10, 0.088]], 0.027, 0.006, DARK)
	_slab([[0.19, 0.092], [0.03, 0.092], [0.03, 0.086], [0.19, 0.086]], 0.031, 0.002, STEEL)
	for s: float in [1.0, -1.0]:
		_kind = 1.0
		_side(s, [[0.232, 0.070], [0.225, 0.078], [0.185, 0.076], [0.185, 0.063], [0.222, 0.063]], 0.0275, CYAN)
		_side(s, [[0.035, 0.064], [0.025, 0.071], [-0.065, 0.071], [-0.080, 0.063], [-0.065, 0.056], [0.025, 0.056]], 0.0275, CYAN)
		_kind = 0.0
		_side(s, [[0.145, 0.063], [0.145, 0.071], [0.095, 0.071], [0.095, 0.063]], 0.0278, GOLD)
		for at: Vector2 in [Vector2(0.165, 0.074), Vector2(0.21, 0.054), Vector2(0.078, 0.072), Vector2(0.070, 0.052), Vector2(0.010, 0.048), Vector2(-0.075, 0.046)]:
			_side(s, _round(at, 0.0045), 0.0282, STEEL)
	# The chamber: a core that shines, rings round it, and three bars.
	_kind = 2.0
	_pipe(0.170, 0.045, 0.127, 0.024, CYAN, 12)
	_kind = 0.0
	for i in 6:
		_ring(0.158 - i * 0.0205, 0.127, 0.028, 0.0335, 0.004, GOLD if i == 3 else GREY)
	_ring(0.180, 0.127, 0.0, 0.037, 0.016, GREY)
	_ring(0.036, 0.127, 0.0, 0.037, 0.016, GREY)
	for a: float in [-0.9, -PI / 2.0, -2.24]:
		_box(Vector3(cos(a) * 0.034, 0.127 + sin(a) * 0.034, -0.108), Vector3(0.006, 0.006, 0.145), STEEL)
	# The white shell behind it.
	_slab([[0.030, 0.158], [-0.005, 0.171], [-0.115, 0.162], [-0.172, 0.121], [-0.150, 0.086], [0.030, 0.088]], 0.030, 0.008, WHITE)
	for s: float in [1.0, -1.0]:
		for i in 4:
			var f := 0.026 - i * 0.011
			_side(s, [[f, 0.142], [f - 0.005, 0.142], [f - 0.013, 0.112], [f - 0.008, 0.112]], 0.0303, BLACK)
		_write(s)
	_slab([[-0.150, 0.128], [-0.168, 0.136], [-0.186, 0.122], [-0.168, 0.092], [-0.156, 0.094]], 0.017, 0.004, GOLD)
	# The rail on top, and the ring to look through.
	_slab([[0.200, 0.186], [0.200, 0.192], [-0.045, 0.184], [-0.045, 0.168], [0.0, 0.168], [0.03, 0.180]], 0.012, 0.002, DARK)
	for i in 13:
		_box(Vector3(0, 0.195 - i * 0.0006, -0.188 + i * 0.0178), Vector3(0.022, 0.007, 0.009), STEEL)
	_slab([[0.055, 0.194], [0.040, 0.206], [0.005, 0.206], [-0.010, 0.192]], 0.013, 0.003, DARK)
	_tube(0.045, -0.002, 0.232, 0.023, 0.031, DARK)
	_box(Vector3(0, 0.265, -0.022), Vector3(0.015, 0.006, 0.020), GOLD)
	_kind = 1.0
	_ring_flat(-0.0025, 0.232, 0.0225, 0.0262, CYAN)
	_kind = 0.0
	# The well of the cell, the trigger, the grip.
	_slab([[0.190, 0.040], [0.180, 0.002], [0.112, 0.000], [0.104, 0.034]], 0.022, 0.005, WHITE)
	_bar(Vector3(0, 0.030, -0.095), Vector3(0, 0.001, -0.086), 0.008, STEEL)
	_bar(Vector3(0, 0.001, -0.086), Vector3(0, -0.005, -0.012), 0.008, STEEL)
	_bar(Vector3(0, 0.032, -0.052), Vector3(0, 0.018, -0.047), 0.008, GOLD)
	_bar(Vector3(0, 0.018, -0.047), Vector3(0, 0.004, -0.054), 0.007, GOLD)
	_slab([[0.030, 0.036], [0.018, -0.070], [-0.044, -0.070], [-0.032, 0.036]], 0.017, 0.005, BLACK)
	for i in 6:
		_box(Vector3(0, 0.012 - i * 0.012, 0.008 + i * 0.0015), Vector3(0.0355, 0.0025, 0.036), STEEL)
	_slab([[0.022, -0.068], [0.018, -0.082], [-0.050, -0.086], [-0.048, -0.068]], 0.018, 0.003, GREY)
	# The stock: a frame, and a plate for the shoulder.
	_bar(Vector3(0, 0.128, 0.165), Vector3(0, 0.106, 0.295), 0.017, DARK)
	_bar(Vector3(0, 0.054, 0.090), Vector3(0, 0.000, 0.300), 0.017, DARK)
	_bar(Vector3(0, 0.066, 0.092), Vector3(0, 0.012, 0.292), 0.007, GREY)
	_slab([[-0.285, 0.118], [-0.330, 0.120], [-0.330, 0.060], [-0.322, 0.000], [-0.300, -0.044], [-0.278, -0.012], [-0.288, 0.030]], 0.018, 0.005, WHITE)
	_slab([[-0.330, 0.118], [-0.345, 0.114], [-0.345, 0.040], [-0.318, -0.046], [-0.300, -0.044], [-0.322, 0.000], [-0.330, 0.060]], 0.016, 0.003, BLACK)
	_end("stormglass")


## Its top at 0, where the well begins.
func _cell() -> void:
	_begin()
	_slab([[0.030, 0.012], [0.031, -0.046], [0.012, -0.074], [-0.024, -0.068], [-0.031, -0.044], [-0.030, 0.012]], 0.015, 0.003, DARK)
	_slab([[0.028, -0.052], [0.012, -0.077], [-0.025, -0.071], [-0.026, -0.060], [0.010, -0.064]], 0.0165, 0.002, WHITE)
	for s: float in [1.0, -1.0]:
		_kind = 4.0
		_side(s, [[0.022, 0.002], [0.023, -0.043], [0.012, -0.057], [-0.021, -0.053], [-0.024, -0.042], [-0.022, 0.002]], 0.0153, CYAN)
		_kind = 0.0
		for y: float in [-0.014, -0.030]:
			_side(s, [[0.023, y], [0.023, y - 0.003], [-0.023, y - 0.003], [-0.023, y]], 0.0158, GREY)
	_end("stormglass_cell")


## Open, on the ground, its lid leaning back. 1.1 m wide.
func _case() -> void:
	_begin()
	var foam := Color("16191c")
	var shell := Color("4a5258")
	_box(Vector3(0, 0.02, 0), Vector3(1.10, 0.04, 0.46), shell)
	for s: float in [1.0, -1.0]:
		_box(Vector3(0, 0.10, 0.215 * s), Vector3(1.10, 0.17, 0.03), shell)
		_box(Vector3(0.535 * s, 0.10, 0), Vector3(0.03, 0.17, 0.46), shell)
		for x: float in [0.44, -0.44]:
			_box(Vector3(x, 0.10, 0.234 * s), Vector3(0.07, 0.19, 0.012), STEEL)
		_box(Vector3(0.555 * s, 0.11, 0), Vector3(0.012, 0.03, 0.16), BLACK)
	_box(Vector3(0, 0.075, 0), Vector3(1.04, 0.07, 0.40), foam)
	var lid := Basis(Vector3.RIGHT, -1.90)
	var hinge := Vector3(0, 0.19, -0.23)
	_box(lid.inverse() * hinge + Vector3(0, 0.03, 0.23), Vector3(1.10, 0.06, 0.46), shell, lid)
	_box(lid.inverse() * hinge + Vector3(0, 0.0, 0.23), Vector3(1.03, 0.02, 0.39), foam, lid)
	_box(lid.inverse() * hinge + Vector3(0, -0.012, 0.23), Vector3(0.62, 0.008, 0.012), GOLD, lid)
	_kind = 1.0
	for x: float in [-0.50, 0.50]:
		_box(Vector3(x, 0.187, 0.215), Vector3(0.05, 0.006, 0.02), CYAN)
	_kind = 0.0
	_end("storm_case")


# ---------------------------------------------------------------- shapes. A point is [how far forward, how high].

func _begin() -> void:
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func _end(title: String) -> void:
	_tool.generate_normals()
	_tool.index()
	var mesh := _tool.commit()
	print("%s: %d triangles, %s" % [title, mesh.surface_get_array_index_len(0) / 3, mesh.get_aabb()])
	ResourceSaver.save(mesh, "res://assets/bagakay/%s.res" % title)


func _corner(at: Vector3, color: Color) -> void:
	_tool.set_smooth_group(-1)
	_tool.set_color(color)
	_tool.set_uv(Vector2(_kind, -at.z))
	_tool.add_vertex(at)


## Three corners, turned so that it looks away from there.
func _face(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, color: Color) -> void:
	if (b - a).cross(c - a).length() < 1e-9:
		return
	var out := (b - a).cross(c - a).dot((a + b + c) / 3.0 - inside) < 0.0
	for one: Vector3 in ([a, b, c] if out else [a, c, b]):
		_corner(one, color)


func _points(from: Array) -> PackedVector2Array:
	var all := PackedVector2Array()
	for one: Array in from:
		all.append(Vector2(one[0], one[1]))
	return all


## An outline with a body: so wide to each side, its edges cut off.
func _slab(outline: Array, half: float, cut: float, color: Color) -> void:
	var outer := _points(outline)
	var middle := Vector2.ZERO
	for one in outer:
		middle += one / outer.size()
	var inner := PackedVector2Array()
	for one in outer:
		inner.append(one + (middle - one).limit_length(cut))
	var inside := Vector3(0, middle.y, -middle.x)
	for i in outer.size():
		var k := (i + 1) % outer.size()
		var here := outer[i]
		var next := outer[k]
		var normal := (next - here).orthogonal().normalized()
		var from := (here + next) / 2.0
		# A hollow outline: ask its own side, not its middle.
		var core := from + (normal if Geometry2D.is_point_in_polygon(from + normal * 0.0008, outer) else -normal) * 0.001
		var in_it := Vector3(0, core.y, -core.x)
		var w := half - cut
		_face(_at(here, w), _at(next, w), _at(next, -w), in_it, color)
		_face(_at(here, w), _at(next, -w), _at(here, -w), in_it, color)
		for s: float in [1.0, -1.0]:
			_face(_at(here, w * s), _at(next, w * s), _at(inner[k], half * s), in_it, color.lightened(0.10))
			_face(_at(here, w * s), _at(inner[k], half * s), _at(inner[i], half * s), in_it, color.lightened(0.10))
	for s: float in [1.0, -1.0]:
		_side(s, inner, half, color, inside)


func _at(point: Vector2, x: float) -> Vector3:
	return Vector3(x, point.y, -point.x)


## Flat, on one of its sides.
func _side(s: float, outline: Variant, half: float, color: Color, _inside := Vector3.ZERO) -> void:
	var points: PackedVector2Array = outline if outline is PackedVector2Array else _points(outline)
	var cut := Geometry2D.triangulate_polygon(points)
	for i in range(0, cut.size(), 3):
		var a := _at(points[cut[i]], half * s)
		_face(a, _at(points[cut[i + 1]], half * s), _at(points[cut[i + 2]], half * s), a - Vector3(s, 0, 0), color)


func _round(at: Vector2, radius: float) -> PackedVector2Array:
	var all := PackedVector2Array()
	for i in 6:
		all.append(at + Vector2.from_angle(i * TAU / 6.0) * radius)
	return all


## From an edge to one point.
func _spike(edge: Array, tip: Array, half: float, color: Color) -> void:
	var a := Vector2(edge[0][0], edge[0][1])
	var b := Vector2(edge[1][0], edge[1][1])
	var end := _at(Vector2(tip[0], tip[1]), 0.0)
	var inside := (_at((a + b) / 2.0, 0.0) * 0.7 + end * 0.3)
	var base := [_at(a, half), _at(b, half), _at(b, -half), _at(a, -half)]
	for i in 4:
		_face(base[i], base[(i + 1) % 4], end, inside, color if i % 2 else color.darkened(0.2))


func _circle(f: float, y: float, radius: float, i: int, sides: int) -> Vector3:
	var a := (i + 0.5) * TAU / sides
	return Vector3(cos(a) * radius, y + sin(a) * radius, -f)


func _pipe(from: float, to: float, y: float, radius: float, color: Color, sides := 12) -> void:
	var inside := Vector3(0, y, -(from + to) / 2.0)
	for i in sides:
		_face(_circle(from, y, radius, i, sides), _circle(from, y, radius, i + 1, sides), _circle(to, y, radius, i + 1, sides), inside, color)
		_face(_circle(from, y, radius, i, sides), _circle(to, y, radius, i + 1, sides), _circle(to, y, radius, i, sides), inside, color)


## A band round the barrel, and closed at both ends if there is nothing in it.
func _ring(f: float, y: float, within: float, radius: float, long: float, color: Color) -> void:
	_pipe(f + long / 2.0, f - long / 2.0, y, radius, color)
	for s: float in [1.0, -1.0]:
		_disc(f + s * long / 2.0, s, y, within, radius, color.lightened(0.08), 12)


func _disc(f: float, s: float, y: float, within: float, radius: float, color: Color, sides: int) -> void:
	for i in sides:
		var inside := Vector3(0, y, -f + s)
		_face(_circle(f, y, radius, i, sides), _circle(f, y, radius, i + 1, sides), _circle(f, y, within, i + 1, sides), inside, color)
		_face(_circle(f, y, radius, i, sides), _circle(f, y, within, i + 1, sides), _circle(f, y, within, i, sides), inside, color)


## With eight sides, and he looks through it.
func _tube(from: float, to: float, y: float, within: float, radius: float, color: Color) -> void:
	_pipe(from, to, y, radius, color, 8)
	for i in 8:
		var a := _circle(from, y, within, i, 8)
		var b := _circle(from, y, within, i + 1, 8)
		var c := _circle(to, y, within, i + 1, 8)
		var d := _circle(to, y, within, i, 8)
		var beyond := (a + c) / 2.0 + ((a + c) / 2.0 - Vector3(0, y, -(from + to) / 2.0)).normalized()
		_face(a, b, c, beyond, color.darkened(0.3))
		_face(a, c, d, beyond, color.darkened(0.3))
	_disc(from, 1.0, y, within, radius, color, 8)
	_disc(to, -1.0, y, within, radius, color.lightened(0.1), 8)


func _ring_flat(f: float, y: float, within: float, radius: float, color: Color) -> void:
	_disc(f, -1.0, y, within, radius, color, 8)


func _box(at: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
	var h := size / 2.0
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var u := Vector3(side.y, side.z, side.x)
		var v := side.cross(u)
		var c := [turn * (at + (side - u - v) * h), turn * (at + (side - u + v) * h), turn * (at + (side + u + v) * h), turn * (at + (side + u - v) * h)]
		_face(c[0], c[1], c[2], turn * at, color)
		_face(c[0], c[2], c[3], turn * at, color)


func _bar(from: Vector3, to: Vector3, wide: float, color: Color) -> void:
	var z := (to - from).normalized()
	var turn := Basis(Vector3.RIGHT, z.cross(Vector3.RIGHT), z)
	_box(turn.inverse() * ((from + to) / 2.0), Vector3(wide, wide, from.distance_to(to) + wide * 0.4), color, turn)


## SG-07 and three lines, as on the shell in the video: strokes on a field of 2 by 4 for each letter.
func _write(s: float) -> void:
	const LETTERS := {
		"S": [[2, 4, 0, 4], [0, 4, 0, 2], [0, 2, 2, 2], [2, 2, 2, 0], [2, 0, 0, 0]], "G": [[2, 4, 0, 4], [0, 4, 0, 0], [0, 0, 2, 0], [2, 0, 2, 2], [2, 2, 1, 2]],
		"-": [[0, 2, 1.4, 2]], "0": [[0, 0, 2, 0], [2, 0, 2, 4], [2, 4, 0, 4], [0, 4, 0, 0]], "7": [[0, 4, 2, 4], [2, 4, 0.8, 0]]}
	const STEP := 0.0042
	var x := 0.0
	var strokes := []
	for letter in "SG-07":
		for one: Array in LETTERS[letter]:
			strokes.append([Vector2(x + one[0], one[1]), Vector2(x + one[2], one[3]), 0.62])
		x += 2.4 if letter == "-" else 3.0
	for i in 3:
		strokes.append([Vector2(x + 1.0, 3.4 - i * 1.3), Vector2(x + 5.0 - i * 1.3, 3.4 - i * 1.3), 0.40])
	for one: Array in strokes:
		var along: Vector2 = (one[1] - one[0]).normalized() * one[2] / 2.0
		var over := along.orthogonal()
		var quad := PackedVector2Array()
		for corner: Vector2 in [one[0] - along - over, one[1] + along - over, one[1] + along + over, one[0] - along + over]:
			# To be read from both sides. It leans forward.
			var across := (corner.x + corner.y * 0.18) * STEP
			quad.append(Vector2(-0.026 - (across if s < 0.0 else 0.083 - across), 0.124 + corner.y * STEP))
		_side(s, quad, 0.0304, BLACK)
