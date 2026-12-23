extends SceneTree
## Makes the growth in the operating theatre, assets/models/growth.res, and on the laundry's west door:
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
	quit()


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
