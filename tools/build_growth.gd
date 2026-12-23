extends SceneTree
## Makes the growth in the operating theatre, assets/models/growth.res, on the laundry's west door, in the corridor from there
## to the boiler room, and in the boiler room:
##   godot --headless --path . -s tools/build_growth.gd
## World coordinates of the third floor. UV.x is where along it a point lies, 0 to 1, UV2.x is the thickness.

const FLOOR := 8.0
const DRAIN := Vector3(22, 8.0, -8.2)
const SIDES := 6

var _rng := RandomNumberGenerator.new()
var _tool := SurfaceTool.new()
var _count := 0


func _initialize() -> void:
	_rng.seed = 1212
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Asleep it only lies about the drain and climbs the pedestal: everything below 0.3.
	for i in 5:
		_tube(_coil(i * TAU / 5.0, 0.9 + 0.2 * i), 0.0, 0.26, 0.05, 0.028)
	for i in 11:
		var way := i * TAU / 11.0 + _rng.randf_range(-0.2, 0.2)
		var path := _creep(DRAIN, way, _rng.randf_range(1.6, 3.6), 18)
		_tube(path, 0.02, 0.72, 0.055, 0.012)
		var fork := _rng.randi_range(5, 10)
		_tube(_creep(path[fork], way + _rng.randf_range(0.5, 0.9) * (1 if i % 2 else -1), 1.3, 10), 0.02 + 0.7 * fork / 18.0, 0.75, 0.03, 0.008)
	# Over the table, and up toward the lamp.
	for i in 6:
		var x := -0.85 + 0.34 * i
		var side := 1.0 if i % 2 else -1.0
		var points: Array[Vector3] = [DRAIN + Vector3(x * 0.3, 0.05, side * 0.25), DRAIN + Vector3(x * 0.8, 0.45, side * 0.42), DRAIN + Vector3(x, 0.86 + 0.14 * x, side * 0.4), DRAIN + Vector3(x + 0.05, 1.02 + 0.14 * x, side * 0.12), DRAIN + Vector3(x + 0.12, 1.0 + 0.14 * x, -side * 0.36), DRAIN + Vector3(x + 0.1, 0.7, -side * 0.45)]
		_tube(_smooth(points, 5), 0.12, 0.6, 0.036, 0.014)
	for i in 3:
		var at := DRAIN + Vector3(-0.7 + 0.7 * i, 0.9, 0.3 - 0.3 * i)
		_tube(_smooth([at, at + Vector3(0.15, 0.4, 0.1), at + Vector3(-0.05, 0.8, -0.05), at + Vector3(0.12, 1.25, 0.08)] as Array[Vector3], 5), 0.4, 0.9, 0.03, 0.006)
	# To the walls, and up them.
	_climb([Vector3(20.4, 0, -10.8), Vector3(18.6, 0, -11.2)], Vector3(18.17, 0, -11.3), Vector3(0, 0, 1))
	_climb([Vector3(20.6, 0, -5.8), Vector3(18.8, 0, -4.8)], Vector3(18.17, 0, -4.6), Vector3(0, 0, 1))
	_climb([Vector3(24.0, 0, -7.9), Vector3(25.3, 0, -7.4)], Vector3(25.83, 0, -7.3), Vector3(0, 0, 1))
	_climb([Vector3(23.8, 0, -10.2), Vector3(25.2, 0, -11.2)], Vector3(25.83, 0, -11.3), Vector3(0, 0, 1))
	_climb([Vector3(22.8, 0, -5.8), Vector3(23.2, 0, -4.6)], Vector3(23.3, 0, -4.17), Vector3(1, 0, 0))
	# Out through the swinging doors and along the alcove to the door it holds.
	for i in 3:
		var off := 0.16 * (i - 1)
		var out: Array[Vector3] = [DRAIN + Vector3(-0.2, 0.04, off), Vector3(20.6, 8.04, -8.6 + off), Vector3(19.2, 8.04, -8.3 + off * 2), Vector3(18.1, 8.04, -8.6 + off), Vector3(17.0, 8.04, -8.4 - off * 2), Vector3(15.6, 8.04, -8.7 + off), Vector3(14.45, 8.04, -8.5 + off * 3)]
		_tube(_smooth(out, 7), 0.05, 0.84, 0.05, 0.03)
	for i in 7:
		var z := -9.0 + 0.17 * i
		var up: Array[Vector3] = [Vector3(14.45, 8.04, -8.66 + 0.05 * i), Vector3(14.3, 8.3, lerpf(z, -8.5, 0.5)), Vector3(14.24, 8.9, z), Vector3(14.26, 9.5, z + _rng.randf_range(-0.25, 0.25)), Vector3(14.22, 10.15, z + _rng.randf_range(-0.3, 0.3))]
		_tube(_smooth(up, 6), 0.85, 0.98, 0.036, 0.012)
	for y: float in [8.7, 9.15, 9.6]:
		var over: Array[Vector3] = [Vector3(14.2, y, -9.35), Vector3(14.28, y + 0.12, -8.8), Vector3(14.26, y - 0.06, -8.2), Vector3(14.2, y + 0.1, -7.65)]
		_tube(_smooth(over, 6), 0.88, 0.99, 0.03, 0.014)
	_save("growth")
	# In the laundry room, sheet 15, it has grown over the west door.
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var z := -8.85 + 0.21 * i
		var up: Array[Vector3] = [Vector3(8.3 + 0.1 * (i % 3), -3.97, z + _rng.randf_range(-0.3, 0.3)), Vector3(8.1, -3.7, z), Vector3(8.06, -2.9, z + _rng.randf_range(-0.3, 0.3)), Vector3(8.06, -2.2, z + _rng.randf_range(-0.35, 0.35)), Vector3(8.05, -1.6, z + _rng.randf_range(-0.4, 0.4))]
		_tube(_smooth(up, 6), 0.0, 0.95, 0.055, 0.014)
	for i in 6:
		var y := -3.6 + 0.32 * i
		var over: Array[Vector3] = [Vector3(8.05, y, -9.0), Vector3(8.1, y + _rng.randf_range(-0.2, 0.2), -8.4), Vector3(8.09, y + _rng.randf_range(-0.2, 0.2), -7.7), Vector3(8.05, y + _rng.randf_range(-0.2, 0.2), -7.0)]
		_tube(_smooth(over, 6), 0.1, 0.95, 0.045, 0.014)
	_save("growth_west_door")
	_fill_corridor()
	_save("growth_corridor")
	_cover_boilers()
	_save("growth_boilers")
	_hold_lever(-23.1)
	_save("growth_lever_1f")
	_hold_lever(-22.3)
	_save("growth_lever_3f")
	_crawl_over_catwalks()
	_save("growth_crawl")
	_cover_front_doors()
	_save("growth_front_doors")
	quit()


## Sheet 16: from the laundry's door to X 3 it shuts the corridor, 3.2 m wide and 2.8 m high.
func _fill_corridor() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Along the floor, the walls and the ceiling. Each tube keeps to its own side.
	for i in 18:
		var side := i / 18.0
		var path: Array[Vector3] = []
		for k in 7:
			var at := _round_corridor(side + 0.012 * sin(k * 1.9 + i), 0.05)
			path.append(Vector3(lerpf(7.6, 3.0 + 0.4 * (i % 3), k / 6.0), at.y, at.z))
		_tube(_smooth(path, 5), 0.0, 0.8, 0.13, 0.07)
	# Across it, more and more of them toward the west.
	for i in 44:
		var x := lerpf(5.8, 2.95, sqrt(i / 43.0))
		var from := _rng.randf()
		var to := from + _rng.randf_range(0.3, 0.7)
		var a := _round_corridor(from, 0.0)
		var b := _round_corridor(to, 0.0)
		var path: Array[Vector3] = []
		for k in 6:
			var at := a.lerp(b, k / 5.0)
			at += Vector3(0, _rng.randf_range(-0.14, 0.14), _rng.randf_range(-0.14, 0.14)) * float(k > 0 and k < 5)
			path.append(Vector3(x + _rng.randf_range(-0.16, 0.16), clampf(at.y, -3.98, -1.22), clampf(at.z, -9.78, -6.62)))
		var start := lerpf(0.35, 0.72, i / 43.0)
		_tube(_smooth(path, 5), start, start + 0.27, 0.12, 0.07)


## A point on the inside of the corridor: 0 to 1 goes all the way round.
func _round_corridor(part: float, away: float) -> Vector3:
	var low := Vector2(-9.8 + away, -4.0 + away)
	var size := Vector2(3.2, 2.8) - 2.0 * Vector2(away, away)
	var far := fposmod(part, 1.0) * 2.0 * (size.x + size.y)
	var at := Vector2(minf(far, size.x), 0.0)
	if far > size.x:
		at = Vector2(size.x, minf(far - size.x, size.y))
	if far > size.x + size.y:
		at = Vector2(maxf(0.0, 2.0 * size.x + size.y - far), size.y)
	if far > 2.0 * size.x + size.y:
		at = Vector2(0.0, 2.0 * (size.x + size.y) - far)
	return Vector3(0, low.y + at.y, low.x + at.x)


## It comes in along the pipes and goes to the central boiler.
func _cover_boilers() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ends: Vector2 in [Vector2(-27.9, -20.4), Vector2(-10.1, -17.6)]:
		for i in 2:
			_tube(_wound(Vector3(ends.x, -0.98, -7.0), Vector3(ends.y, -0.98, -7.0), 0.2, 11.0, PI * i), 0.0, 0.6, 0.07, 0.05)
	_tube(_wound(Vector3(-24.0, -0.92, -9.7), Vector3(-15.0, -0.92, -9.7), 0.16, 9.0, 0.0), 0.2, 0.7, 0.05, 0.03)
	for x: float in [-22.3, -16.45]:
		for i in 2:
			_tube(_wound(Vector3(x, -0.65, -6.5), Vector3(x, -4.35, -6.5), 0.43, 4.0, PI * i), 0.3, 0.8, 0.085, 0.06)
	# To the furnace door, from above and out of the water. X from the middle of the boiler, height over the catwalks.
	for way: Array in [
			[Vector3(-1.9, 3.3, -7.0), Vector3(-1.3, 2.8, -6.3), Vector3(-1.75, 2.3, -5.75), Vector3(-1.35, 1.8, -5.72), Vector3(-0.8, 1.32, -5.74)],
			[Vector3(1.8, 3.3, -7.0), Vector3(1.2, 2.75, -6.2), Vector3(1.35, 2.25, -5.75), Vector3(1.45, 1.7, -5.72), Vector3(0.82, 1.28, -5.74)],
			[Vector3(-0.4, 3.35, -7.0), Vector3(0.1, 2.9, -6.2), Vector3(0.05, 2.3, -5.75), Vector3(-0.08, 1.85, -5.72), Vector3(0.05, 1.45, -5.74)],
			[Vector3(-3.3, 0.0, -6.7), Vector3(-2.6, -0.32, -6.3), Vector3(-2.0, 0.25, -5.75), Vector3(-1.4, 0.1, -5.72), Vector3(-0.78, 0.42, -5.74)],
			[Vector3(2.55, 0.2, -6.7), Vector3(2.0, -0.3, -6.2), Vector3(1.75, 0.2, -5.75), Vector3(1.25, 0.05, -5.72), Vector3(0.8, 0.4, -5.74)]]:
		var path: Array[Vector3] = []
		for point: Vector3 in way:
			path.append(point + Vector3(-19.0, -4.0, 0.0))
		_tube(_smooth(path, 6), 0.5, 0.95, 0.12, 0.04)
		for i in 3:
			var from: Vector3 = path[1 + i]
			var twig: Array[Vector3] = [from]
			for k in 3:
				from += Vector3(_rng.randf_range(-0.28, 0.28), _rng.randf_range(-0.2, 0.2), 0.0)
				twig.append(Vector3(from.x, from.y, minf(from.z, -5.73)))
			_tube(_smooth(twig, 4), 0.75, 0.98, 0.03, 0.006)
	# Out of the water and over the catwalk.
	_tube(_smooth([Vector3(-21.4, -4.4, -6.7), Vector3(-20.9, -3.94, -7.45), Vector3(-20.6, -3.95, -8.1), Vector3(-21.2, -3.95, -8.8), Vector3(-21.6, -4.4, -9.5)] as Array[Vector3], 6), 0.4, 0.8, 0.06, 0.05)
	_tube(_smooth([Vector3(-16.5, -4.4, -6.9), Vector3(-16.7, -3.94, -7.45), Vector3(-16.2, -3.95, -8.0), Vector3(-15.4, -3.95, -8.4)] as Array[Vector3], 6), 0.4, 0.8, 0.055, 0.02)


## The levers of 1F and 3F, each its own mesh: the saw cuts them one by one.
func _hold_lever(x: float) -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var off := 0.055 * (i - 1)
		_tube(_smooth([Vector3(x + off * 5.0, -0.62, -15.93), Vector3(x + off * 3.0, -1.2, -15.9), Vector3(x + off, -2.1, -15.82), Vector3(x - off * 2.0, -2.55, -15.66), Vector3(x + off * 3.0, -2.85, -15.62), Vector3(x - off, -3.15, -15.86)] as Array[Vector3], 5), 0.4, 0.9, 0.034, 0.018)
	for y: float in [-2.62, -2.82]:
		_tube(_smooth([Vector3(x - 0.16, y, -15.84), Vector3(x - 0.06, y + 0.03, -15.62), Vector3(x + 0.07, y - 0.02, -15.6), Vector3(x + 0.16, y + 0.03, -15.84)] as Array[Vector3], 5), 0.7, 0.95, 0.026, 0.02)


## Mission 10: out of the furnace and over all catwalks. The ways and lengths are those in scripts/vein_crawl.gd.
func _crawl_over_catwalks() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for way in VeinCrawl.WAYS:
		var from: Vector2 = way[0]
		var to: Vector2 = way[1]
		var length := from.distance_to(to)
		var across := (to - from).normalized().orthogonal()
		for i in 9:
			var side := lerpf(-0.6, 0.6, i / 8.0)
			var path: Array[Vector3] = []
			var steps := maxi(3, roundi(length / 0.7))
			for k in steps + 1:
				var at := from.lerp(to, float(k) / steps) + across * clampf(side + _rng.randf_range(-0.22, 0.22), -0.66, 0.66)
				path.append(Vector3(at.x, -3.94 + _rng.randf_range(0.0, 0.12), at.y))
			_tube(_smooth(path, 3), way[2] / VeinCrawl.FARTHEST, (way[2] + length) / VeinCrawl.FARTHEST, _rng.randf_range(0.05, 0.1), 0.05)
		# Up the rails and into the air.
		for i in roundi(length * 2.0):
			var t := (i + 0.5) / roundi(length * 2.0)
			var side := 0.64 if i % 2 else -0.64
			var at := from.lerp(to, t) + across * side
			var foot := Vector3(at.x, -3.95, at.y)
			var lean := Vector3(across.x, 0, across.y) * -side
			var start: float = (way[2] + length * t) / VeinCrawl.FARTHEST
			var up: Array[Vector3] = [foot, foot + Vector3(_rng.randf_range(-0.1, 0.1), 0.45, _rng.randf_range(-0.1, 0.1)), foot + Vector3(0, _rng.randf_range(0.8, 1.2), 0) + lean * 0.15, foot + Vector3(0, _rng.randf_range(1.0, 1.7), 0) + lean * _rng.randf_range(0.3, 0.7)]
			_tube(_smooth(up, 4), start, start + 0.04, 0.045, 0.008)
	# All over the platform.
	var neck := Vector3(VeinCrawl.NECK.x, -3.94, VeinCrawl.NECK.y)
	for i in 24:
		var way := lerpf(PI + 0.05, TAU - 0.05, i / 23.0)
		var path: Array[Vector3] = []
		for k in 8:
			var at := VeinCrawl.NECK + Vector2.from_angle(way + _rng.randf_range(-0.1, 0.1)) * (0.8 * k)
			at = at.clamp(VeinCrawl.PLATFORM.position + Vector2(0.15, 0.25), VeinCrawl.PLATFORM.end - Vector2(0.15, 0.1))
			path.append(Vector3(at.x, neck.y + _rng.randf_range(0.0, 0.12), at.y))
		_tube(_smooth(path, 3), VeinCrawl.NECK_AT / VeinCrawl.FARTHEST, (VeinCrawl.NECK_AT + 5.6) / VeinCrawl.FARTHEST, 0.09, 0.05)


## Mission 10: up through the floor of the lobby and over the five boards. Below 0.2 it only lies at the foot of the doors.
func _cover_front_doors() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var x := -1.4 + 0.35 * i
		var along: Array[Vector3] = [Vector3(x - 0.5, 0.0, -0.2), Vector3(x - 0.15, 0.04, -0.14), Vector3(x + 0.2, 0.05, -0.16), Vector3(x + 0.5, 0.0, -0.1)]
		_tube(_smooth(along, 5), 0.0, 0.14, 0.05, 0.035)
	for i in 13:
		var x := -1.32 + 0.22 * i
		var up: Array[Vector3] = [Vector3(x, 0.02, -0.14)]
		for k in 5:
			x = clampf(x + _rng.randf_range(-0.24, 0.24), -1.45, 1.45)
			up.append(Vector3(x, 0.5 * (k + 1) + _rng.randf_range(-0.12, 0.12), -0.1 - 0.05 * (k % 2)))
		_tube(_smooth(up, 5), 0.12, 0.96, 0.055, 0.012)
	for i in 8:
		var y := 0.35 + 0.29 * i
		var side := 1.0 if i % 2 else -1.0
		var over: Array[Vector3] = [Vector3(-1.5 * side, y - 0.1, -0.07)]
		for k in 5:
			over.append(Vector3((-1.0 + 0.5 * k) * side, y + _rng.randf_range(-0.2, 0.2), -0.12 - 0.04 * (k % 2)))
		_tube(_smooth(over, 5), 0.25 + 0.05 * i, 0.97, 0.045, 0.014)


## Round a pipe or a pillar.
func _wound(from: Vector3, to: Vector3, radius: float, turns: float, start: float) -> Array[Vector3]:
	var along := (to - from).normalized()
	var across := along.cross(Vector3.BACK if absf(along.z) < 0.5 else Vector3.UP).normalized()
	var up := across.cross(along)
	var path: Array[Vector3] = []
	var steps := int(turns * 9.0)
	for i in steps + 1:
		var t := float(i) / steps
		var turn := start + t * turns * TAU + 0.5 * sin(t * 23.0)
		path.append(from.lerp(to, t) + (across * cos(turn) + up * sin(turn)) * radius)
	return path


func _save(title: String) -> void:
	_tool.index()
	DirAccess.make_dir_recursive_absolute("res://assets/models")
	var error := ResourceSaver.save(_tool.commit(), "res://assets/models/%s.res" % title, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles, %s" % [title, _count, error_string(error)])
	_count = 0


## Round the pedestal and up under the table.
func _coil(from: float, turns: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i in 23:
		var t := i / 22.0
		var out := lerpf(0.42, 0.2, minf(t * 2.5, 1.0)) + 0.1 * smoothstep(0.75, 1.0, t)
		path.append(DRAIN + Vector3(cos(from + t * turns * TAU) * out, 0.03 + 0.78 * t * t + 0.05 * t, sin(from + t * turns * TAU) * out))
	return path


## Over the floor, winding.
func _creep(from: Vector3, way: float, length: float, steps: int) -> Array[Vector3]:
	var path: Array[Vector3] = [from + Vector3.UP * (0.03 if from == DRAIN else 0.0)]
	for i in steps:
		way += _rng.randf_range(-0.35, 0.35)
		var at := path[-1] + Vector3(cos(way), 0, sin(way)) * length / steps
		path.append(Vector3(clampf(at.x, 18.25, 25.75), FLOOR + 0.03, clampf(at.z, -13.6, -4.25)))
	return path


## Along the floor to a wall, up it, and out in branches. `side` runs along the wall.
func _climb(floor_points: Array[Vector3], foot: Vector3, side: Vector3) -> void:
	var points: Array[Vector3] = [DRAIN + Vector3.UP * 0.04]
	for point in floor_points:
		points.append(Vector3(point.x, FLOOR + 0.04, point.z))
	foot.y = FLOOR + 0.06
	points.append(foot)
	points.append(foot + Vector3(0, 0.7, 0) + side * 0.12)
	points.append(foot + Vector3(0, 1.4, 0) - side * 0.08)
	_tube(_smooth(points, 6), 0.06, 0.8, 0.06, 0.03)
	for i in 5:
		var lean := lerpf(-1.1, 1.1, i / 4.0)
		var at := points[-1] - Vector3(0, 0.25 * (i % 3), 0)
		var branch: Array[Vector3] = [at]
		for k in 4:
			at += Vector3(0, _rng.randf_range(0.12, 0.3), 0) + side * lean * _rng.randf_range(0.15, 0.4)
			at.y = minf(at.y, FLOOR + (1.95 if foot.z < -11.0 else 3.6))
			branch.append(at)
		_tube(_smooth(branch, 4), 0.76, 0.99, 0.026, 0.005)


func _smooth(points: Array[Vector3], each: int) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i in points.size() - 1:
		for k in each:
			path.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], float(k) / each))
	path.append(points[-1])
	return path


func _tube(path: Array[Vector3], from: float, to: float, thick: float, thin: float) -> void:
	var rings: Array = []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		var ahead := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var across := ahead.cross(Vector3.RIGHT if absf(ahead.y) > 0.8 else Vector3.UP).normalized()
		var up := across.cross(ahead)
		var radius := lerpf(thick, thin, t) * _rng.randf_range(0.85, 1.15)
		var ring: Array = []
		for k in SIDES + 1:
			var turn := TAU * k / SIDES
			var normal := across * cos(turn) + up * sin(turn)
			ring.append([path[i] + normal * radius, normal, Vector2(lerpf(from, to, t), float(k) / SIDES), Vector2(radius, 0)])
		rings.append(ring)
	for i in rings.size() - 1:
		for k in SIDES:
			for corner: Array in [rings[i][k], rings[i][k + 1], rings[i + 1][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]:
				_tool.set_normal(corner[1])
				_tool.set_uv(corner[2])
				_tool.set_uv2(corner[3])
				_tool.add_vertex(corner[0])
			_count += 2
