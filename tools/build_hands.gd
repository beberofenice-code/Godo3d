extends SceneTree
## Lukas's hands as he sees them himself, after part B of docs/sketches/characters/01_char_lukas.svg: taped fingerless
## gloves, bare forearms, rolled sleeves, a watch on the left. And the things he can fight with.
##   godot --headless --path . -s tools/build_hands.gd
## A right hand: the wrist is the origin, the fingers point to -Z, the back of the hand to +Y, the thumb to -X.
## Alpha 0 marks the sleeve, which each survivor has in his own color, see assets/hands.gdshader.

const CELL := 0.00738
const FROM := Vector3(-0.088, -0.082, -0.212)
const TO := Vector3(0.062, 0.036, 0.03)

const SKIN := Color("cba88c")
const NAIL := Color("dcb79b")
const GLOVE := Color("52575b")
const PANEL := Color("70757a")
const TAPE := Color("a9aba4")
const BANDAGE := Color("cfcab6")
const DARK := Color("1d2124")
const STEEL := Color("aeb7b5")
const FACE := Color("e6e4d4")

## Of each finger: where its knuckle is, how it is spread, its three lengths, how thick it is at both ends.
const FINGERS := [
	[Vector3(-0.031, 0.002, -0.092), 5.0, [0.043, 0.027, 0.022], 0.0102, 0.0080],
	[Vector3(-0.010, 0.005, -0.098), 1.0, [0.047, 0.031, 0.023], 0.0104, 0.0082],
	[Vector3(0.011, 0.003, -0.094), -3.0, [0.043, 0.029, 0.022], 0.0099, 0.0078],
	[Vector3(0.030, -0.002, -0.084), -8.0, [0.034, 0.021, 0.019], 0.0088, 0.0069],
]
const OPEN := {
	"name": "hand_open",
	"curls": [[20.0, 26.0, 16.0], [24.0, 30.0, 18.0], [28.0, 34.0, 20.0], [32.0, 36.0, 22.0]],
	"thumb": [Vector3(-0.026, -0.006, -0.026), Vector3(-0.050, -0.016, -0.058), Vector3(-0.060, -0.026, -0.088), Vector3(-0.058, -0.034, -0.112)],
}
const GRIP := {
	"name": "hand_grip",
	"curls": [[62.0, 94.0, 58.0], [66.0, 94.0, 56.0], [70.0, 92.0, 56.0], [74.0, 90.0, 54.0]],
	"thumb": [Vector3(-0.026, -0.006, -0.026), Vector3(-0.046, -0.024, -0.060), Vector3(-0.036, -0.045, -0.086), Vector3(-0.014, -0.053, -0.100)],
}

## Segments of the hand: from, to, thick at both ends, which part of the hand.
enum Part { PALM, FIRST, FINGER, TIP, THUMB }

var _segments: Array[Array] = []


func _initialize() -> void:
	for pose: Dictionary in [OPEN, GRIP]:
		_pose(pose)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_skin(tool)
		_forearm(tool)
		_save(tool, pose.name)
	_watch()
	_knife()
	_pipe()
	_axe()
	_bottle()
	_dish()
	quit()


# ---------------------------------------------------------------- the hand

func _pose(pose: Dictionary) -> void:
	_segments.clear()
	for i in 4:
		var finger: Array = FINGERS[i]
		var at: Vector3 = finger[0]
		var bent := 0.0
		# From the wrist to the knuckle: the bones of the back of the hand.
		_segments.append([Vector3(at.x * 0.55, 0.0, -0.012), at, 0.0135, 0.0112, Part.PALM])
		for k in 3:
			bent += deg_to_rad(pose.curls[i][k])
			var way := Vector3(0, -sin(bent), -cos(bent)).rotated(Vector3.UP, deg_to_rad(finger[1]))
			var to := at + way * (finger[2][k] as float)
			_segments.append([at, to, lerpf(finger[3], finger[4], k / 3.0), lerpf(finger[3], finger[4], (k + 1) / 3.0), [Part.FIRST, Part.FINGER, Part.TIP][k]])
			at = to
	var thumb: Array = pose.thumb
	_segments.append([thumb[0], thumb[1], 0.0155, 0.0128, Part.PALM])
	_segments.append([thumb[1], thumb[2], 0.0122, 0.0106, Part.FIRST])
	_segments.append([thumb[2], thumb[3], 0.0104, 0.0088, Part.THUMB])


static func _smooth(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


static func _to_segment(at: Vector3, one: Array) -> float:
	var way: Vector3 = one[1] - one[0]
	var t := clampf((at - one[0]).dot(way) / way.length_squared(), 0.0, 1.0)
	return at.distance_to(one[0] + way * t) - lerpf(one[2], one[3], t)


func _palm(at: Vector3) -> float:
	var wide := lerpf(0.022, 0.031, clampf((-at.z) / 0.09, 0.0, 1.0))
	var d := (at - Vector3(0.0, -0.004, -0.046)).abs() - Vector3(wide, 0.003, 0.034)
	return Vector3(maxf(d.x, 0), maxf(d.y, 0), maxf(d.z, 0)).length() + minf(maxf(d.x, maxf(d.y, d.z)), 0.0) - 0.0125


func _wrist(at: Vector3) -> float:
	# Flatter than round, and open at the back, where the forearm goes on.
	var flat := Vector2(at.x / 1.28, at.y / 0.94 + 0.002)
	return maxf(flat.length() - lerpf(0.0205, 0.0215, clampf(at.z / 0.03, 0.0, 1.0)), at.z - 0.022) if at.z > -0.02 else Vector3(flat.x, flat.y, at.z + 0.02).length() - 0.0205


func _distance(at: Vector3) -> float:
	var hand := _smooth(_palm(at), _wrist(at), 0.016)
	var fingers := INF
	var i := 0
	while i < _segments.size():
		var part: int = _segments[i][4]
		if part == Part.PALM:
			hand = _smooth(hand, _to_segment(at, _segments[i]), 0.010)
			i += 1
			continue
		var finger := INF
		while i < _segments.size() and _segments[i][4] != Part.PALM:
			var d := _to_segment(at, _segments[i])
			finger = d if finger == INF else _smooth(finger, d, 0.0035)
			i += 1
		# Two fingers side by side keep the line between them.
		fingers = finger if fingers == INF else _smooth(fingers, finger, 0.0012)
	return _smooth(hand, fingers, 0.007)


func _normal(at: Vector3) -> Vector3:
	const E := 0.0009
	return Vector3(_distance(at + Vector3(E, 0, 0)) - _distance(at - Vector3(E, 0, 0)), _distance(at + Vector3(0, E, 0)) - _distance(at - Vector3(0, E, 0)),
			_distance(at + Vector3(0, 0, E)) - _distance(at - Vector3(0, 0, E))).normalized()


func _color(at: Vector3, normal: Vector3) -> Color:
	var nearest := _palm(at)
	var best := -1
	var along := 0.0
	for i in _segments.size():
		var d := _to_segment(at, _segments[i])
		if d < nearest - (0.0 if _segments[i][4] == Part.PALM else 0.0015):
			nearest = d
			best = i
			var way: Vector3 = _segments[i][1] - _segments[i][0]
			along = clampf((at - _segments[i][0]).dot(way) / way.length_squared(), 0.0, 1.0)
	var part: int = _segments[best][4] if best != -1 else Part.PALM
	var color := SKIN
	if at.z > -0.004:
		color = TAPE
	elif part == Part.PALM:
		color = GLOVE
		if normal.y > 0.55:
			# The tape over the knuckles, and the padded back.
			color = TAPE if at.z < -0.068 and at.z > -0.083 else PANEL if at.z < -0.024 and at.z > -0.062 and absf(at.x) < 0.024 else GLOVE
	elif part == Part.FIRST and along < 0.62:
		color = GLOVE if along < 0.5 else GLOVE.lightened(0.12)
	elif (part == Part.TIP or part == Part.THUMB) and along > 0.55 and best != -1:
		var way: Vector3 = (_segments[best][1] - _segments[best][0]).normalized()
		var side := Vector3.UP - way * way.dot(Vector3.UP)
		if part == Part.TIP and side.length() > 0.2 and normal.dot(_nail_side(best)) > 0.86:
			color = NAIL
	# Dark where two parts meet.
	var open := clampf(_distance(at + normal * 0.009) / 0.009, 0.0, 1.0)
	return _solid(color * lerpf(0.45, 1.0, open))


## Which way the nail of a finger looks: away from the palm side of its last joint.
func _nail_side(i: int) -> Vector3:
	var way: Vector3 = (_segments[i][1] - _segments[i][0]).normalized()
	var across := Vector3.RIGHT
	return across.cross(way).normalized()


## Surface nets: one corner for each cell the skin goes through, then pulled onto it.
func _skin(tool: SurfaceTool) -> void:
	var count := Vector3i(((TO - FROM) / CELL).ceil()) + Vector3i.ONE
	var field := PackedFloat32Array()
	field.resize(count.x * count.y * count.z)
	var index := func(x: int, y: int, z: int) -> int: return (z * count.y + y) * count.x + x
	for z in count.z:
		for y in count.y:
			for x in count.x:
				field[index.call(x, y, z)] = _distance(FROM + Vector3(x, y, z) * CELL)
	var corners := {}
	var points: Array[Vector3] = []
	for z in count.z - 1:
		for y in count.y - 1:
			for x in count.x - 1:
				var sum := Vector3.ZERO
				var crossings := 0
				for axis in 3:
					for k in 4:
						var a := Vector3i(x, y, z)
						a[(axis + 1) % 3] += k & 1
						a[(axis + 2) % 3] += k >> 1
						var b := a
						b[axis] += 1
						var da: float = field[index.call(a.x, a.y, a.z)]
						var db: float = field[index.call(b.x, b.y, b.z)]
						if (da < 0.0) != (db < 0.0):
							sum += Vector3(a).lerp(Vector3(b), da / (da - db))
							crossings += 1
				if crossings:
					var at := FROM + sum / crossings * CELL
					for i in 3:
						at -= _normal(at) * _distance(at)
					corners[index.call(x, y, z)] = points.size()
					points.append(at)
	var normals: Array[Vector3] = []
	for at in points:
		normals.append(_normal(at))
	var put := func(i: int) -> void:
		tool.set_color(_color(points[i], normals[i]))
		tool.set_normal(normals[i])
		tool.add_vertex(points[i])
	for z in range(1, count.z - 1):
		for y in range(1, count.y - 1):
			for x in range(1, count.x - 1):
				var here := field[index.call(x, y, z)] < 0.0
				for axis in 3:
					var b := Vector3i(x, y, z)
					b[axis] += 1
					if (field[index.call(b.x, b.y, b.z)] < 0.0) == here:
						continue
					var quad: Array[int] = []
					for k: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(0, 0), Vector2i(-1, 0)]:
						var cell := Vector3i(x, y, z)
						cell[(axis + 1) % 3] += k.x
						cell[(axis + 2) % 3] += k.y
						quad.append(corners[index.call(cell.x, cell.y, cell.z)])
					if here:
						quad.reverse()
					for i: int in [0, 1, 2, 0, 2, 3]:
						put.call(quad[i])


## Rings along Z: place, half width, half height, color.
func _forearm(tool: SurfaceTool) -> void:
	var sleeve := Color(1, 1, 1, 0)
	var fold := Color(0.72, 0.72, 0.72, 0)
	_tube(tool, [[-0.006, 0.0275, 0.0215, TAPE], [0.014, 0.0282, 0.0222, TAPE], [0.0145, 0.0268, 0.0206, SKIN * 0.7], [0.05, 0.0285, 0.0225, SKIN],
			[0.10, 0.0345, 0.0285, SKIN], [0.15, 0.0400, 0.0345, SKIN], [0.172, 0.0415, 0.0362, SKIN * 0.55]], 16)
	_tube(tool, [[0.170, 0.0420, 0.0365, fold], [0.166, 0.0500, 0.0445, sleeve], [0.186, 0.0535, 0.0478, sleeve], [0.206, 0.0520, 0.0465, fold],
			[0.210, 0.0490, 0.0440, fold], [0.26, 0.0540, 0.0490, sleeve], [0.40, 0.0600, 0.0560, sleeve], [0.66, 0.0680, 0.0640, sleeve]], 16)


## Half widths and heights at places along Z.
func _tube(tool: SurfaceTool, rings: Array, around: int, middle := Vector3(0, -0.002, 0)) -> void:
	for i in rings.size() - 1:
		for k in around:
			var quad: Array[Array] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var ring: Array = rings[i + step.x]
				var angle := TAU * (k + step.y) / around
				var before: Array = rings[maxi(0, i + step.x - 1)]
				var after: Array = rings[mini(rings.size() - 1, i + step.x + 1)]
				var lean: float = -(after[1] - before[1]) / maxf(absf(after[0] - before[0]), 0.004) * signf(after[0] - before[0] + 0.0001)
				quad.append([middle + Vector3(cos(angle) * ring[1], sin(angle) * ring[2], ring[0]), Vector3(cos(angle), sin(angle), clampf(lean, -2.0, 2.0)).normalized(), ring[3]])
			for j: int in [0, 2, 1, 0, 3, 2]:
				var color: Color = quad[j][2]
				tool.set_color(_solid(color) if color.a > 0.0 else color)
				tool.set_normal(quad[j][1])
				tool.add_vertex(quad[j][0])


## On the left wrist, over a bandage. It is seen from above.
func _watch() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(tool, [[0.022, 0.0285, 0.0226, BANDAGE * 0.8], [0.0225, 0.0300, 0.0242, BANDAGE], [0.078, 0.0335, 0.0278, BANDAGE], [0.0785, 0.0320, 0.0262, BANDAGE * 0.8]], 16)
	_tube(tool, [[0.040, 0.0310, 0.0252, DARK], [0.0405, 0.0325, 0.0268, DARK], [0.0595, 0.0335, 0.0280, DARK], [0.060, 0.0320, 0.0262, DARK]], 16)
	_lathe(tool, [[0.0, 0.0175, STEEL], [0.0055, 0.0180, STEEL], [0.0075, 0.0160, STEEL], [0.0076, 0.0135, FACE], [0.0076, 0.0, FACE]], 18, Transform3D(Basis(), Vector3(0, 0.0235, 0.050)))
	_box(tool, Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.0022, 0.0316, 0.0475)), Vector3(0.0016, 0.0006, 0.0085), DARK)
	_box(tool, Transform3D(Basis(Vector3.UP, -1.1), Vector3(-0.003, 0.0316, 0.0485)), Vector3(0.0013, 0.0006, 0.0105), DARK)
	_save(tool, "hand_watch")


# ---------------------------------------------------------------- what he fights with. The grip is the origin, the far end points to +Y.

func _knife() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := Color("4a3626")
	_tube_up(tool, [[-0.058, 0.0085, 0.0125, wood * 0.7], [-0.056, 0.0100, 0.0145, wood], [-0.02, 0.0090, 0.0125, wood], [0.02, 0.0092, 0.0135, wood], [0.052, 0.0088, 0.0130, wood], [0.054, 0.0098, 0.0150, STEEL * 0.7], [0.062, 0.0092, 0.0145, STEEL * 0.8]], 10)
	# The blade: a back, an edge to -Z, and two ground sides. Dried blood near the point.
	var edge := [[0.060, -0.0145], [0.075, -0.0205], [0.150, -0.0200], [0.205, -0.0130], [0.240, 0.0060]]
	var back := [[0.060, 0.0130], [0.075, 0.0130], [0.150, 0.0125], [0.205, 0.0105], [0.240, 0.0062]]
	for side: float in [-1.0, 1.0]:
		for i in edge.size() - 1:
			var steel := STEEL if i < 2 else STEEL.lerp(Color("5a1712"), 0.35 + 0.2 * (i - 2))
			var quad: Array[Vector3] = [Vector3(side * 0.0016, back[i][0], back[i][1]), Vector3(side * 0.0016 * (0.2 if i == edge.size() - 2 else 1.0), back[i + 1][0], back[i + 1][1]),
					Vector3(0, edge[i + 1][0], edge[i + 1][1]), Vector3(0, edge[i][0], edge[i][1])]
			_quad(tool, quad, Vector3(side, 0, -0.12).normalized(), [steel * 0.8, steel * 0.8, steel.lightened(0.25), steel.lightened(0.25)], side > 0.0)
	for i in back.size() - 1:
		_quad(tool, [Vector3(-0.0016, back[i][0], back[i][1]), Vector3(0.0016, back[i][0], back[i][1]), Vector3(0.0016, back[i + 1][0], back[i + 1][1]), Vector3(-0.0016, back[i + 1][0], back[i + 1][1])],
				Vector3(0, 0, 1), [STEEL * 0.6, STEEL * 0.6, STEEL * 0.6, STEEL * 0.6], false)
	_save(tool, "knife")


func _pipe() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var iron := Color("8f8a82")
	var rust := Color("85553a")
	_lathe(tool, [[-0.09, 0.0, DARK], [-0.09, 0.0125, rust], [-0.06, 0.0128, iron * 0.8], [0.10, 0.0128, iron], [0.26, 0.0128, iron.lerp(rust, 0.4)], [0.40, 0.0128, rust],
			[0.405, 0.0185, iron], [0.445, 0.0190, iron], [0.450, 0.0160, rust], [0.450, 0.0110, DARK], [0.430, 0.0, DARK * 0.4]], 12, Transform3D.IDENTITY)
	_save(tool, "pipe")


## The fire axe of Craben: red, with a pick behind the blade. The edge is toward -Z.
func _axe() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := Color("9a7444")
	var red := Color("a32318")
	# From the top down.
	_tube_up(tool, [[0.500, 0.0120, 0.0185, wood * 0.6], [0.44, 0.0125, 0.0190, wood * 0.8], [0.30, 0.0120, 0.0170, wood * 0.9], [0.05, 0.0125, 0.0165, wood], [-0.085, 0.0130, 0.0190, wood], [-0.112, 0.0150, 0.0250, wood], [-0.120, 0.0120, 0.0200, wood * 0.6]], 10)
	# The head: from the pick behind to the edge in front, as [z, half its height, half its width, how far it hangs].
	var head := [[0.125, 0.003, 0.002, -0.022], [0.085, 0.012, 0.008, -0.010], [0.030, 0.026, 0.017, 0.0], [-0.030, 0.030, 0.017, 0.0], [-0.070, 0.036, 0.010, 0.0], [-0.115, 0.058, 0.005, -0.004], [-0.138, 0.070, 0.0008, -0.006]]
	for i in head.size() - 1:
		var a: Array = head[i]
		var b: Array = head[i + 1]
		var paint := STEEL.lightened(0.15) if i == head.size() - 2 else STEEL if i == 0 else red
		for side: float in [-1.0, 1.0]:
			_quad(tool, [Vector3(side * a[2], 0.455 + a[3] + a[1], a[0]), Vector3(side * b[2], 0.455 + b[3] + b[1], b[0]), Vector3(side * b[2], 0.455 + b[3] - b[1], b[0]), Vector3(side * a[2], 0.455 + a[3] - a[1], a[0])],
					Vector3(side, 0, 0), [paint, paint, paint * 0.8, paint * 0.8], side < 0.0)
		for up: float in [-1.0, 1.0]:
			_quad(tool, [Vector3(-a[2], 0.455 + a[3] + up * a[1], a[0]), Vector3(a[2], 0.455 + a[3] + up * a[1], a[0]), Vector3(b[2], 0.455 + b[3] + up * b[1], b[0]), Vector3(-b[2], 0.455 + b[3] + up * b[1], b[0])],
					Vector3(0, up, 0), [paint * 0.7, paint * 0.7, paint * 0.7, paint * 0.7], up > 0.0)
	_save(tool, "axe")


func _bottle() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass := Color("5a3a1c")
	var label := Color("c9c2a4")
	# Held by its neck, so the bottom points away.
	_lathe(tool, [[-0.052, 0.0, Color("2b2017")], [-0.052, 0.0125, Color("8d8f88")], [-0.040, 0.0130, Color("8d8f88")], [-0.0395, 0.0105, glass], [0.020, 0.0118, glass.lightened(0.1)], [0.052, 0.0300, glass.lightened(0.16)],
			[0.070, 0.0345, glass], [0.078, 0.0347, glass], [0.0785, 0.0352, label], [0.145, 0.0352, label * 0.9], [0.1455, 0.0347, glass], [0.172, 0.0345, glass * 0.8], [0.178, 0.0310, glass * 0.7], [0.175, 0.0, glass * 0.5]], 14, Transform3D.IDENTITY)
	_box(tool, Transform3D(Basis(), Vector3(0, 0.112, 0.0350)), Vector3(0.022, 0.006, 0.0014), Color("a33126"))
	_box(tool, Transform3D(Basis(), Vector3(0, 0.112, 0.0350)), Vector3(0.006, 0.022, 0.0014), Color("a33126"))
	_save(tool, "bottle")


## A kidney dish of steel, held by its rim.
func _dish() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const AROUND := 22
	var rim: Array[Vector2] = []
	for i in AROUND:
		var a := TAU * i / AROUND
		# Bent like a bean: the middle is pushed to one side.
		var long := cos(a) * 0.118
		rim.append(Vector2(sin(a) * 0.052 + 0.030 * cos(long / 0.118 * PI * 0.5) - 0.012, long))
	var ring := func(scale_by: float, height: float) -> Array[Vector3]:
		var all: Array[Vector3] = []
		for at in rim:
			all.append(Vector3(height, at.y * scale_by + 0.10, at.x * scale_by))
		return all
	var rings: Array = [ring.call(0.80, 0.0), ring.call(1.0, 0.036), ring.call(1.05, 0.037), ring.call(0.97, 0.034), ring.call(0.78, 0.003)]
	var colors: Array[Color] = [STEEL * 0.55, STEEL * 0.85, STEEL.lightened(0.3), STEEL * 0.8, STEEL * 0.6]
	for r in rings.size() - 1:
		for i in AROUND:
			var k := (i + 1) % AROUND
			var a: Vector3 = rings[r][i]
			var b: Vector3 = rings[r][k]
			var c: Vector3 = rings[r + 1][k]
			var d: Vector3 = rings[r + 1][i]
			var normal := (b - a).cross(d - a).normalized()
			_quad(tool, [a, b, c, d], normal, [colors[r], colors[r], colors[r + 1], colors[r + 1]], true)
	for bottom: int in [0, 4]:
		var middle := Vector3(0.0 if bottom == 0 else 0.003, 0.10, 0.006)
		for i in AROUND:
			var a: Vector3 = rings[bottom][i]
			var b: Vector3 = rings[bottom][(i + 1) % AROUND]
			for at: Vector3 in ([middle, a, b] if bottom == 4 else [middle, b, a]):
				tool.set_color(colors[bottom] if at != middle or bottom == 0 else Color("5a1712").lerp(STEEL, 0.4))
				tool.set_normal(Vector3.RIGHT if bottom == 4 else Vector3.LEFT)
				tool.add_vertex(at)
	_save(tool, "dish")


# ---------------------------------------------------------------- shapes

## Rings up Y: height, radius, color.
func _lathe(tool: SurfaceTool, rings: Array, around: int, place: Transform3D) -> void:
	for i in rings.size() - 1:
		var up := Vector2(rings[i + 1][0] - rings[i][0], rings[i + 1][1] - rings[i][1])
		var lean := Vector2(up.x, -up.y).normalized()
		for k in around:
			var quad: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var angle := TAU * (k + step.y) / around
				var out := Vector3(cos(angle), 0, sin(angle))
				quad.append(place * (out * (rings[i + step.x][1] as float) + Vector3.UP * (rings[i + step.x][0] as float)))
				normals.append(place.basis * (out * lean.x + Vector3.UP * lean.y))
			for j: int in [0, 1, 2, 0, 2, 3]:
				tool.set_color(_solid(rings[i][2] if j == 0 or j == 3 else rings[i + 1][2]))
				tool.set_normal(normals[j])
				tool.add_vertex(quad[j])


## Like _lathe, with a half width in X and in Z.
func _tube_up(tool: SurfaceTool, rings: Array, around: int) -> void:
	for i in rings.size() - 1:
		for k in around:
			var quad: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var angle := TAU * (k + step.y) / around
				var ring: Array = rings[i + step.x]
				quad.append(Vector3(cos(angle) * ring[1], ring[0], sin(angle) * ring[2]))
				normals.append(Vector3(cos(angle), 0, sin(angle)))
			for j: int in [0, 1, 2, 0, 2, 3]:
				tool.set_color(_solid(rings[i][3] if j == 0 or j == 3 else rings[i + 1][3]))
				tool.set_normal(normals[j])
				tool.add_vertex(quad[j])


func _quad(tool: SurfaceTool, at: Array, normal: Vector3, colors: Array, turned: bool) -> void:
	for j: int in ([0, 1, 2, 0, 2, 3] if not turned else [0, 2, 1, 0, 3, 2]):
		tool.set_color(_solid(colors[j]))
		tool.set_normal(normal)
		tool.add_vertex(at[j])


func _box(tool: SurfaceTool, place: Transform3D, size: Vector3, color: Color) -> void:
	for axis in 3:
		for way: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = way
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := out.cross(u)
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				tool.set_color(_solid(color))
				tool.set_normal(place.basis * out)
				tool.add_vertex(place * ((out + u * corner.x + v * corner.y) * size / 2.0))


func _solid(color: Color) -> Color:
	return Color(color.r, color.g, color.b, 1.0)


func _save(tool: SurfaceTool, name: String) -> void:
	tool.index()
	var mesh := tool.commit()
	mesh.resource_name = name
	print(name, " ", error_string(ResourceSaver.save(mesh, "res://assets/models/%s.res" % name, ResourceSaver.FLAG_COMPRESS)), " ", mesh.get_faces().size() / 3, " triangles, ", mesh.get_aabb())
