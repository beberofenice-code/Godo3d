extends "res://tools/bagakay/masonry.gd"
## Builds the town of Bagakay, scenes/bagakay/town.scn. docs/story/bagakay.md says what is where.
##     godot --headless --path . -s tools/bagakay/build_town.gd

const OUT := "res://scenes/bagakay/town.scn"
const RUST := Color(0.62, 0.42, 0.32)
const DARK := Color(0.32, 0.33, 0.35)
const WOOD := Color(0.62, 0.50, 0.42)
const ROOF_RED := Color(0.86, 0.60, 0.52)
const FAIR := [Color(0.88, 0.84, 0.70), Color(0.66, 0.78, 0.74), Color(0.86, 0.72, 0.62), Color(0.72, 0.76, 0.84), Color(0.80, 0.80, 0.76), Color(0.74, 0.80, 0.64)]
const CHURCH := Rect2(-54, -30, 24, 14)
const SCHOOL := Rect2(30, -38, 26, 9.5)
const STORE := Rect2(29, 6, 14, 12)
const TOOLS := Rect2(-43, 6, 14, 11)
const HERS := Rect2(-9, 16, 12, 12)
const NEXT_DOOR := Rect2(8, 18, 9, 10)
const EATERY := Rect2(4.5, 6, 7, 7.5)
const HEALTH := Rect2(28.5, 20.5, 9, 7.6)
## The watchtower: scripts/bagakay/tower.gd knows the same place and the same height.
const TOWER := Vector3(10.5, 0, -13)
const TOWER_HIGH := 4.5

var doors: Node3D
## As it was before that night, for the clip: tools/bagakay/build_clip_sets.gd.
var clean := false


func _initialize() -> void:
	scene.name = "Town"
	dice.seed = 1992
	doors = add(Node3D.new(), "Doors")
	_ground()
	_church()
	_park()
	_school()
	_store()
	_hardware()
	_her_house()
	_house_next_door()
	_closed_fronts()
	_edges()
	_streets()
	_eatery()
	_generator(Vector3(-15.6, 0, 14.1))
	_health()
	await put_up({"eatery": 16.0, "health": 16.0, "church": 24.0, "school": 20.0, "store": 18.0, "hardware": 18.0, "hers": 14.0, "nextdoor": 14.0})
	_floor()
	_solid_jeepney()
	_tower_rails()
	var made := PackedScene.new()
	made.pack(scene)
	print(OUT, " ", error_string(ResourceSaver.save(made, OUT, ResourceSaver.FLAG_COMPRESS)))
	quit()


## The driver's own jeepney is a model of its own, tools/bagakay/build_jeepney.gd: it drives in the end. Here is only what is
## solid of it, until then: scripts/bagakay/taken.gd. Its hood is low, for what has grown out of it.
func _solid_jeepney() -> void:
	var body := add(StaticBody3D.new(), "Jeepney")
	body.transform = Transform3D(Basis(Vector3.UP, 1.2), Vector3(31.5, 0, -1.6))
	for one: Array in [[Vector3(0, 0.55, -1.7), Vector3(1.8, 1.2, 1.3)], [Vector3(0, 1.0, 0.75), Vector3(1.9, 2.1, 3.6)]]:
		var shape := BoxShape3D.new()
		shape.size = one[1]
		var part: CollisionShape3D = add(CollisionShape3D.new(), "Box", body)
		part.shape = shape
		part.position = one[0]


func _floor() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(136, 1, 112)
	var part: CollisionShape3D = add(CollisionShape3D.new(), "Ground", scene.get_node("Solid"))
	part.shape = shape
	part.position.y = -0.5


func _ground() -> void:
	var xs := _steps([-66, -60, -27.5, -26, -20, -18.5, 18.5, 20, 26, 27.5, 60, 66])
	var zs := _steps([-50, -40, -5.5, -4, 4, 5.5, 28.5, 30, 36, 37.5, 50])
	for i in xs.size() - 1:
		for k in zs.size() - 1:
			var area := Rect2(xs[i], zs[k], xs[i + 1] - xs[i], zs[k + 1] - zs[k])
			var x := area.get_center().x
			var z := area.get_center().y
			var road := absf(z) < 4.0 or z > 30.0 and z < 36.0 or absf(absf(x) - 23.0) < 3.0
			var walk := absf(z) < 5.5 or z > 28.5 and z < 37.5 or absf(absf(x) - 23.0) < 4.5
			var stuff := "asphalt" if road else "pavement" if walk else "concrete" if absf(x) > 27.5 and z < 0.0 else "grass" if z < 0.0 else "soil"
			flat(area, 0.0, stuff, WHITE.darkened(dice.randf_range(0.0, 0.05)))
	# What is left of the line in the middle of the street.
	for x in range(-58, 58, 5):
		if absf(absf(x + 1.0) - 23.0) > 4.0 and dice.randf() > 0.2:
			flat(Rect2(x, -0.07, 2.2, 0.14), 0.012, "paint", Color(0.62, 0.60, 0.50))


func _steps(stops: Array) -> Array:
	var all := [float(stops[0])]
	for i in stops.size() - 1:
		var many := ceili((stops[i + 1] - stops[i]) / 3.6)
		for k in many:
			all.append(lerpf(stops[i], stops[i + 1], (k + 1.0) / many))
	return all


# ---------------------------------------------------------------- the church
func _church() -> void:
	var a := CHURCH
	var stone := Color(0.95, 0.92, 0.86)
	var windows := []
	for i in 5:
		windows.append([3.2 + 4.0 * i, 4.5 + 4.0 * i, 2.6, 5.8])
	walls(a, 8.0, 0.55, "stone", "plaster", stone, Color(0.86, 0.80, 0.70), {"n": windows + [[20.6, 22.4, 0, 2.3]], "s": windows + [[1.3, 2.4, 0, 2.2]], "e": [[5.9, 8.1, 0, 2.2], [6.2, 7.8, 4.3, 5.9]]})
	flat(a.grow(-0.4), 0.02, "tiles", Color(0.86, 0.78, 0.70))
	gable(a, 8.0, 12.2, true, 0.5, "roof", ROOF_RED, "stone", stone)
	# Glass in all windows. Light comes through.
	opaque = false
	for z: float in [a.position.y + 0.3, a.end.y - 0.3]:
		for i in 5:
			var x := a.position.x + 3.85 + 4.0 * i
			box(Vector3(x, 4.2, z), Vector3(1.3, 3.2, 0.05), "paint", [Color(0.42, 0.20, 0.17), Color(0.17, 0.28, 0.38), Color(0.44, 0.34, 0.15)][i % 3], {"glow": 0.10})
			for y: float in [3.4, 4.2, 5.0]:
				box(Vector3(x, y, z), Vector3(1.3, 0.05, 0.09), "rubber")
			box(Vector3(x, 4.2, z), Vector3(0.05, 3.2, 0.09), "rubber")
	opaque = true
	for x: float in [a.end.x + 0.02, a.end.x - 0.58]:
		mark("rose", Vector3(x, 5.1, -23), Vector3.RIGHT if x > a.end.x else Vector3.LEFT, 2.1, 0, 0, 0.12)
	# The front: pillars, a ledge, a niche and three steps.
	for z: float in [-29.4, -25.4, -20.6, -16.6]:
		box(Vector3(a.end.x + 0.2, 3.9, z), Vector3(0.45, 7.8, 0.7), "stone", stone.darkened(0.08), {"solid": true})
	for y: float in [3.7, 7.9]:
		box(Vector3(a.end.x + 0.25, y, -23), Vector3(0.6, 0.35, 14.4), "stone", stone.darkened(0.12))
	for z: float in [-24.35, -21.65]:
		box(Vector3(a.end.x + 0.12, 1.25, z), Vector3(0.35, 2.5, 0.4), "stone", stone.lightened(0.1), {"solid": true})
	box(Vector3(a.end.x + 0.12, 2.65, -23), Vector3(0.4, 0.45, 3.2), "stone", stone.lightened(0.1))
	for y: float in [12.6, 13.1]:
		box(Vector3(a.end.x, y, -23), Vector3(0.14, 1.5, 0.14) if y < 13.0 else Vector3(0.14, 0.14, 0.9), "rubber")
	door("Church", Vector3(a.end.x - 0.28, 0, -23), PI / 2.0, 2.2, 2, "wood", Color(0.62, 0.42, 0.30), doors)
	door("ChurchSide", Vector3(-52.15, 0, a.end.y - 0.28), 0.0, 1.1, 1, "wood", Color(0.55, 0.40, 0.30), doors)
	# The tower beside it, with the rope in its room and the bell on top.
	var t := Rect2(-35.6, -35.4, 5.6, 5.4)
	for y: Array in [[0.0, 8.6, []], [8.6, 14.5, [[1.7, 3.8, 10.0, 13.0]]]]:
		for one: Array in [[t.position, Vector2(t.end.x, t.position.y)], [Vector2(t.end.x, t.position.y), t.end], [Vector2(t.position.x, t.end.y), t.position], [t.end, Vector2(t.position.x, t.end.y)]]:
			if one[0] == t.end and y[0] == 0.0:
				continue
			wall(one[0], one[1], y[0], y[1], 0.5, "stone", "stone", stone.darkened(0.05), stone.darkened(0.2), y[2])
	box(Vector3(t.get_center().x, 8.6, t.get_center().y), Vector3(6.2, 0.4, 6.0), "stone", stone.darkened(0.12))
	box(Vector3(t.get_center().x, 14.6, t.get_center().y), Vector3(6.2, 0.4, 6.0), "stone", stone.darkened(0.12))
	var top := Vector3(t.get_center().x, 17.8, t.get_center().y)
	var foot := [Vector3(-3, -3, 2.9), Vector3(3, -3, 2.9), Vector3(3, -3, -2.9), Vector3(-3, -3, -2.9)]
	for i in 4:
		three(top + foot[i], top + foot[(i + 1) % 4], top, "roof", ROOF_RED)
	box(top + Vector3(0, 0.7, 0), Vector3(0.12, 1.5, 0.12), "rubber")
	box(top + Vector3(0, 1.0, 0), Vector3(0.12, 0.12, 0.8), "rubber")
	bar([Vector3(top.x, 12.9, top.z), Vector3(top.x, 12.6, top.z), Vector3(top.x, 12.0, top.z), Vector3(top.x, 11.4, top.z)], [0.12, 0.45, 0.55, 0.8], "paint", Color(0.50, 0.38, 0.20), 10)
	room = "church"
	flat(t.grow(-0.4), 0.02, "tiles", Color(0.7, 0.66, 0.62))
	box(Vector3(top.x, 8.3, top.z), Vector3(4.8, 0.1, 4.6), "boards", WOOD, {"leave": "y+"})
	for i in 8:
		for z: float in [-26.2, -19.8]:
			_pew(Vector3(-34.6 - 1.55 * i, 0, z))
	flat(Rect2(-50, -23.9, 19, 1.8), 0.03, "cloth", Color(0.42, 0.11, 0.10))
	# The altar, two steps up.
	box(Vector3(-52.0, 0.08, -23), Vector3(3.0, 0.16, 8.0), "stone", stone, {"solid": false})
	box(Vector3(-52.0, 0.62, -23), Vector3(0.9, 0.92, 2.6), "stone", stone.lightened(0.05), {"solid": true})
	box(Vector3(-52.0, 1.10, -23), Vector3(1.0, 0.05, 2.8), "cloth", Color(0.9, 0.88, 0.8))
	box(Vector3(-53.3, 3.4, -23), Vector3(0.10, 3.4, 0.26), "wood", Color(0.42, 0.28, 0.2))
	box(Vector3(-53.3, 4.2, -23), Vector3(0.12, 0.26, 2.0), "wood", Color(0.42, 0.28, 0.2))
	for z: float in [-24.0, -23.6, -22.4, -22.0]:
		candle(Vector3(-52.0, 1.12, z), 0.14 + 0.05 * absf(z + 23.0))
	candles.append([Vector3(-51.0, 2.2, -23), 7.0, 24.0])
	for z: float in [-28.6, -17.4]:
		box(Vector3(-51.4, 0.5, z), Vector3(0.6, 1.0, 1.3), "wood", WOOD.darkened(0.3), {"solid": true})
		for i in 5:
			candle(Vector3(-51.4 + 0.1 * (i % 2), 1.0, z - 0.45 + 0.22 * i), 0.08 + 0.03 * (i % 3))
		candles.append([Vector3(-50.8, 1.9, z), 4.0, 15.0])
	box(Vector3(-49.4, 0.45, -28.9), Vector3(0.6, 0.9, 0.6), "stone", stone, {"solid": true})
	mark("masses", Vector3(-30.6, 1.75, -26.4), Vector3.LEFT, 0.62)
	for i in 7:
		mark("veins", Vector3(-31.0 - 2.7 * i, 0.03, -23.0 + 1.0 * sin(i * 2.2)), Vector3.UP, 1.7, 1.7, i * 1.3)
	room = ""
	# The small square before it, and a wall round its yard.
	wall(Vector2(-59, -38), Vector2(-27.6, -38), 0, 2.2, 0.25, "stucco", "stucco", Color(0.75, 0.74, 0.7), Color(0.75, 0.74, 0.7))
	wall(Vector2(-59, -6.4), Vector2(-59, -38), 0, 2.2, 0.25, "stucco", "stucco", Color(0.75, 0.74, 0.7), Color(0.75, 0.74, 0.7))
	for i in 9:
		_grave(Vector3(-57.4 + 3.1 * (i % 5), 0, -34.6 if i < 5 else -36.4))
	for z: float in [-31.5, -13.0]:
		_tree(Vector3(-28.9 if z < -30.0 else -33.0, 0, z), 5.2)
	_bench(Vector3(-28.4, 0, -17.6), PI / 2.0)
	_bench(Vector3(-28.4, 0, -28.2), PI / 2.0)
	wall(Vector2(-27.6, -6.4), Vector2(-59, -6.4), 0, 2.2, 0.25, "stucco", "stucco", Color(0.75, 0.74, 0.7), Color(0.75, 0.74, 0.7), [[11, 14, 0, 2.2]])


func _pew(at: Vector3) -> void:
	var tint := Color(0.50, 0.36, 0.27)
	box(at + Vector3(0, 0.44, 0), Vector3(0.42, 0.05, 4.4), "wood", tint, {"leave": ""})
	box(at + Vector3(0.24, 0.62, 0), Vector3(0.05, 0.62, 4.4), "wood", tint)
	for z: float in [-2.2, 0.0, 2.2]:
		box(at + Vector3(0.02, 0.45, z), Vector3(0.52, 0.9, 0.06), "wood", tint.darkened(0.15))
	solid(at + Vector3(0.02, 0.45, 0), Vector3(0.55, 0.9, 4.46))


func candle(at: Vector3, high: float) -> void:
	box(at + Vector3.UP * high / 2.0, Vector3(0.035, high, 0.035), "paint", Color(0.92, 0.86, 0.7), {"glow": 0.25})
	box(at + Vector3.UP * (high + 0.03), Vector3(0.014, 0.05, 0.014), "glow", Color(1.0, 0.75, 0.35), {"glow": 2.2})


func _grave(at: Vector3) -> void:
	box(at + Vector3(0, 0.3, 0), Vector3(1.0, 0.6, 1.9), "concrete", Color(0.9, 0.9, 0.86), {"solid": true})
	box(at + Vector3(0, 0.95, -0.85), Vector3(0.12, 0.8, 0.1), "concrete", Color(0.9, 0.9, 0.86))
	box(at + Vector3(0, 1.1, -0.85), Vector3(0.5, 0.12, 0.1), "concrete", Color(0.9, 0.9, 0.86))


# ---------------------------------------------------------------- the park
func _park() -> void:
	# Paths, a hedge with three ways in, and what stands in the middle.
	for path: Rect2 in [Rect2(-2.4, -30, 4.8, 24.5), Rect2(-18.5, -23.6, 37, 4.2), Rect2(-13, -30.6, 26, 1.8)]:
		flat(path, 0.015, "pavement", Color(1.02, 0.98, 0.92))
	for hedge: Array in [[-18.1, -40, -18.1, -23.8], [-18.1, -19.2, -18.1, -6.1], [18.1, -40, 18.1, -23.8], [18.1, -19.2, 18.1, -6.1], [-18.1, -6.1, -2.6, -6.1], [2.6, -6.1, 18.1, -6.1]]:
		var from := Vector2(hedge[0], hedge[1])
		var to := Vector2(hedge[2], hedge[3])
		var size := Vector3(absf(to.x - from.x) + 0.7, 1.05, absf(to.y - from.y) + 0.7)
		box(Vector3((from.x + to.x) / 2.0, 0.5, (from.y + to.y) / 2.0), size, "leaf", Color(0.86, 0.92, 0.80), {"solid": true})
	for side: float in [-1.0, 1.0]:
		box(Vector3(2.9 * side, 1.3, -6.1), Vector3(0.6, 2.6, 0.6), "stone", WHITE, {"solid": true})
	box(Vector3(0, 2.95, -6.1), Vector3(6.6, 0.75, 0.3), "stone")
	mark("park", Vector3(0, 2.95, -5.94), Vector3.BACK, 3.4)
	mark("park", Vector3(0, 2.95, -6.26), Vector3.FORWARD, 3.4)
	# The monument: a stone needle on steps. No figure on it.
	for step: Array in [[7.2, 0.0, 0.28], [5.6, 0.28, 0.28], [3.4, 0.56, 1.1]]:
		box(Vector3(0, step[1] + step[2] / 2.0, -21.5), Vector3(step[0], step[2], step[0]), "stone", Color(0.92, 0.92, 0.92), {"solid": true})
	var low := 1.66
	var shaft := [[1.25, low], [0.80, 12.0], [0.0, 13.0]]
	for i in 2:
		for k in 4:
			var way := Basis(Vector3.UP, k * PI / 2.0)
			var at := Vector3(0, 0, -21.5)
			var p := func(r: float, s: float, y: float) -> Vector3: return at + way * Vector3(s * r, 0, r) + Vector3.UP * y
			face(p.call(shaft[i][0], -1.0, shaft[i][1]), p.call(shaft[i][0], 1.0, shaft[i][1]), p.call(shaft[i + 1][0], 1.0, shaft[i + 1][1]), p.call(shaft[i + 1][0], -1.0, shaft[i + 1][1]), "stone", Color(0.86, 0.86, 0.88))
	solid(Vector3(0, 7, -21.5), Vector3(2.4, 12, 2.4))
	box(Vector3(0, 1.2, -19.78), Vector3(1.5, 0.7, 0.05), "paint", Color(0.42, 0.33, 0.18))
	mark("veins", Vector3(0, 3.4, -20.33), Vector3.BACK, 2.3, 2.3)
	# The flag at half mast, and a pond with a low wall.
	box(Vector3(0, 0.25, -11.5), Vector3(1.8, 0.5, 1.8), "stone", WHITE, {"solid": true})
	bar([Vector3(0, 0.5, -11.5), Vector3(0, 11.5, -11.5)], 0.06, "paint", Color(0.85, 0.85, 0.85), 6)
	face(Vector3(0.06, 6.1, -11.5), Vector3(1.9, 5.7, -11.3), Vector3(1.8, 6.7, -11.6), Vector3(0.06, 7.3, -11.5), "cloth", Color(0.55, 0.54, 0.52))
	face(Vector3(1.9, 5.7, -11.3), Vector3(0.06, 6.1, -11.5), Vector3(0.06, 7.3, -11.5), Vector3(1.8, 6.7, -11.6), "cloth", Color(0.55, 0.54, 0.52))
	for edge: Array in [[Vector3(0, 0.25, -31.3), Vector3(26, 0.5, 0.5)], [Vector3(0, 0.25, -36.2), Vector3(26, 0.5, 0.5)], [Vector3(-12.75, 0.25, -33.75), Vector3(0.5, 0.5, 4.4)], [Vector3(12.75, 0.25, -33.75), Vector3(0.5, 0.5, 4.4)]]:
		box(edge[0], edge[1], "stone", Color(0.9, 0.9, 0.88))
	solid(Vector3(0, 0.6, -33.75), Vector3(26, 1.2, 5.4))
	flat(Rect2(-12.5, -36, 25, 4.5), 0.32, "water")
	for i in 9:
		mark("litter" if i % 3 else "black1", Vector3(dice.randf_range(-11, 11), 0.325, dice.randf_range(-35.4, -32.2)), Vector3.UP, 1.6, 1.6, i)
	_bandstand(Vector3(-11, 0, -13))
	_swings(Vector3(-11.2, 0, -26.4))
	_tower(TOWER)
	for x: float in [-3.6, 3.6]:
		for z: float in [-9.0, -16.0, -27.6]:
			_lamp_post(Vector3(x, 0, z))
	for spot: Array in [[-3.2, -12.5, PI / 2.0], [3.2, -12.5, -PI / 2.0], [-7.5, -24.4, 0.0], [7.5, -24.4, 0.0], [-7.5, -18.5, PI], [7.5, -18.5, PI], [-3.2, -26.0, PI / 2.0], [3.2, -26.0, -PI / 2.0]]:
		_bench(Vector3(spot[0], 0, spot[1]), spot[2])
	for spot: Vector2 in [Vector2(-15, -8.6), Vector2(-15.6, -17.2), Vector2(-7, -9), Vector2(5.6, -7.8), Vector2(16.4, -7.4), Vector2(16.6, -18.4), Vector2(-15.4, -27), Vector2(15.8, -27), Vector2(-6.2, -27.4), Vector2(6.0, -27.4)]:
		_tree(Vector3(spot.x, 0, spot.y), dice.randf_range(4.6, 6.6))
	for x: float in [-15.6, 15.6]:
		_palm(Vector3(x, 0, -35), 7.5)
	# Another path of black, from the pond to the needle.
	for i in 6:
		mark("veins" if i % 2 else "black1", Vector3(0.7 * sin(i * 1.9), 0.02, -30.6 + 1.0 * i), Vector3.UP, 2.0, 2.0, i * 1.1)


func _bandstand(at: Vector3) -> void:
	for step: Array in [[3.3, 0.0, 0.10], [3.0, 0.10, 0.10]]:
		var ring := []
		for k in 8:
			ring.append(at + Vector3(cos((k + 0.5) * TAU / 8.0) * step[0], step[1], sin((k + 0.5) * TAU / 8.0) * step[0]))
		for k in 8:
			var next := (k + 1) % 8
			face(ring[next], ring[k], ring[k] + Vector3.UP * step[2], ring[next] + Vector3.UP * step[2], "concrete")
			three(at + Vector3.UP * (step[1] + step[2]), ring[next] + Vector3.UP * step[2], ring[k] + Vector3.UP * step[2], "concrete")
	for k in 8:
		var a := (k + 0.5) * TAU / 8.0
		var b := (k + 1.5) * TAU / 8.0
		var p := at + Vector3(cos(a), 0, sin(a)) * 2.75
		var q := at + Vector3(cos(b), 0, sin(b)) * 2.75
		box(p + Vector3.UP * 1.5, Vector3(0.16, 2.8, 0.16), "paint", Color(0.80, 0.82, 0.78), {"solid": true})
		if k not in [1, 5]:
			# The low wall round it.
			var turn := Basis(Vector3.UP, -atan2(q.z - p.z, q.x - p.x))
			box((p + q) / 2.0 + Vector3.UP * 0.65, Vector3(p.distance_to(q), 0.9, 0.12), "wood", Color(0.72, 0.74, 0.68), {"turn": turn, "solid": true})
		var out := 3.5 / 2.75
		three((q - at) * out + at + Vector3.UP * 2.8, (p - at) * out + at + Vector3.UP * 2.8, at + Vector3.UP * 4.3, "roof", ROOF_RED)
		three((p - at) * out + at + Vector3.UP * 2.8, (q - at) * out + at + Vector3.UP * 2.8, at + Vector3.UP * 4.2, "boards", WOOD)


## The watchtower of the park, of steel, and as heavy as it looks: riveted girders on concrete, crossed braces, plates over the
## corners, three flights of stairs round its inside, and a floor at the height of a giant's head. What stops him from
## falling, rails, is not in here: a shot goes between them, see _tower_rails().
func _tower(at: Vector3) -> void:
	const STEEL := Color(0.52, 0.56, 0.60)
	const HEAVY := Color(0.38, 0.42, 0.46)
	const WARNS := Color(0.92, 0.72, 0.16)
	var high := TOWER_HIGH
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var foot := at + Vector3(2.70 * x, 0, 2.70 * z)
			box(foot + Vector3.UP * 3.55, Vector3(0.30, 7.1, 0.30), "steel", STEEL, {"solid": true})
			box(foot + Vector3.UP * 0.20, Vector3(0.74, 0.40, 0.74), "concrete", WHITE, {"solid": true})
			box(foot + Vector3.UP * 0.43, Vector3(0.54, 0.06, 0.54), "steel", HEAVY, {"leave": ""})
			for i in 4:
				var bolt := foot + Vector3(0.21 if i % 2 else -0.21, 0.45, 0.21 if i > 1 else -0.21)
				bar([bolt, bolt + Vector3.UP * 0.07], 0.032, "paint", Color(0.35, 0.36, 0.37), 6)
			# Plates over the corners, where the braces meet.
			for y: float in [0.75, 3.95, 6.7]:
				box(foot + Vector3(-0.20 * x, y, 0.165 * z), Vector3(0.72, 0.62, 0.03), "steel", HEAVY, {"leave": ""})
				box(foot + Vector3(0.165 * x, y, -0.20 * z), Vector3(0.03, 0.62, 0.72), "steel", HEAVY, {"leave": ""})
			# Struts from the posts to the floor.
			bar([foot + Vector3(0, 3.5, 0), foot + Vector3(-1.1 * x, high - 0.20, 0)], 0.075, "steel", HEAVY, 4)
			bar([foot + Vector3(0, 3.5, 0), foot + Vector3(0, high - 0.20, -1.1 * z)], 0.075, "steel", HEAVY, 4)
	# Crossed on all four sides. On the south they stay out of the way in.
	for k in 4:
		var side := Basis(Vector3.UP, k * PI / 2.0)
		var low := 2.35 if k == 0 else 0.75
		bar([at + side * Vector3(-2.55, low, 2.74), at + side * Vector3(2.55, 3.95, 2.74)], 0.06, "steel", STEEL, 4)
		bar([at + side * Vector3(2.55, low, 2.66), at + side * Vector3(-2.55, 3.95, 2.66)], 0.06, "steel", STEEL, 4)
		# What carries the floor, and the roof.
		if k != 0:
			box(at + side * Vector3(0, 0.62, 2.70), Vector3(5.1, 0.16, 0.12), "steel", HEAVY, {"turn": side, "leave": "", "solid": true})
		box(at + side * Vector3(0, 7.03, 2.70), Vector3(6.4, 0.26, 0.20), "steel", HEAVY, {"turn": side, "leave": ""})
	for one: Array in [[Vector3(-0.85, high - 0.27, 2.70), Vector3(4.3, 0.26, 0.20)], [Vector3(2.0, high - 0.27, 2.70), Vector3(1.6, 0.26, 0.20)], [Vector3(-2.70, high - 0.27, 0), Vector3(0.20, 0.26, 5.7)],
			[Vector3(-0.03, high - 0.27, -1.30), Vector3(2.62, 0.26, 0.16)], [Vector3(2.70, high - 0.27, 1.3), Vector3(0.20, 0.26, 2.8)]]:
		box(at + one[0], one[1], "steel", HEAVY, {"leave": ""})
	# Three flights, each over 2.8 m, and what lies between them.
	var rise := high / 3.0
	for i in 3:
		var turn := Basis(Vector3.UP, i * PI / 2.0)
		var along := turn * Vector3.RIGHT
		var out := turn * Vector3.BACK
		var from := at + out * 1.95 - along * 1.4 + Vector3.UP * rise * i
		var to := from + along * 2.8 + Vector3.UP * rise
		var lean := turn * Basis(Vector3.BACK, atan2(rise, 2.8))
		solid((from + to) / 2.0 - lean.y * 0.06, Vector3(from.distance_to(to), 0.12, 1.1), lean)
		for k in 9:
			var step := from + along * (2.8 * (k + 0.5) / 9.0) + Vector3.UP * (rise * (k + 0.5) / 9.0 - 0.01)
			box(step, Vector3(0.33, 0.05, 1.06), "tread", WHITE, {"turn": turn, "leave": ""})
			box(step - along * 0.15 + Vector3.UP * 0.027, Vector3(0.035, 0.006, 1.06), "paint", WARNS, {"turn": turn, "leave": "y-"})
		for side: float in [-0.57, 0.57]:
			# The strings: plates on edge.
			box((from + to) / 2.0 + out * side - Vector3.UP * 0.06, Vector3(from.distance_to(to) + 0.1, 0.26, 0.05), "steel", HEAVY, {"turn": lean, "leave": ""})
		if i < 2:
			box(to + along * 0.55 - Vector3.UP * 0.06, Vector3(1.1, 0.12, 1.1), "tread", WHITE, {"solid": true, "leave": ""})
	for one: Rect2 in TOWER_FLOORS:
		var c := one.get_center()
		box(at + Vector3(c.x, high - 0.07, c.y), Vector3(one.size.x, 0.14, one.size.y), "tread", WHITE, {"solid": true, "leave": ""})
	# The plates of the floor meet, and its edge over the stairs is yellow.
	for x: float in [-1.55, -0.1]:
		box(at + Vector3(x, high + 0.003, 0.8), Vector3(0.03, 0.004, 4.36), "steel", HEAVY.darkened(0.4), {"leave": "y-"})
	box(at + Vector3(0, high + 0.003, 0.9), Vector3(5.9, 0.004, 0.03), "steel", HEAVY.darkened(0.4), {"leave": "y-"})
	box(at + Vector3(-0.05, high + 0.005, -1.26), Vector3(2.6, 0.006, 0.10), "paint", WARNS, {"leave": "y-"})
	box(at + Vector3(2.15, high + 0.005, -0.06), Vector3(1.6, 0.006, 0.10), "paint", WARNS, {"leave": "y-"})
	for one: Array in TOWER_RAILS:
		var a: Vector3 = at + one[0]
		var b: Vector3 = at + one[1]
		for y: float in [0.55, 1.05]:
			bar([a + Vector3.UP * y, b + Vector3.UP * y], 0.030 if y < 1.0 else 0.042, "paint", WARNS if y > 1.0 else HEAVY, 6)
		var many := maxi(1, roundi(a.distance_to(b) / 1.2))
		for k in many + 1:
			var p := a.lerp(b, float(k) / many)
			bar([p, p + Vector3.UP * 1.05], 0.036, "paint", HEAVY, 6)
		# A plate along the foot of it.
		if a.y > at.y + 4.4 and b.y > at.y + 4.4:
			box((a + b) / 2.0 + Vector3.UP * 0.08, Vector3(absf(a.x - b.x) + 0.03, 0.16, absf(a.z - b.z) + 0.03), "steel", HEAVY, {"leave": ""})
	# The roof, of riveted plates, over four ribs.
	for k in 4:
		var way := Basis(Vector3.UP, k * PI / 2.0)
		var p := at + way * Vector3(-3.5, 6.95, 3.5)
		var q := at + way * Vector3(3.5, 6.95, 3.5)
		three(p, q, at + Vector3.UP * 8.7, "steel", Color(0.46, 0.51, 0.55))
		three(q, p, at + Vector3.UP * 8.6, "steel", Color(0.40, 0.43, 0.46))
		bar([p + Vector3.UP * 0.02, at + Vector3.UP * 8.62], 0.07, "steel", HEAVY, 4)
		bar([p, q], 0.05, "steel", HEAVY, 4)
	# A panel on the west side, for the locker and the first aid, and the mast of the siren on the corner.
	box(at + Vector3(-2.96, high + 1.05, 0.55), Vector3(0.05, 1.5, 2.1), "steel", STEEL, {"solid": true, "leave": ""})
	box(at + Vector3(-2.5, high + 0.6, 2.55), Vector3(0.40, 1.2, 0.36), "paint", Color(0.70, 0.24, 0.16), {"solid": true})
	bar([at + Vector3(-2.72, high + 1.2, 2.72), at + Vector3(-2.72, high + 4.9, 2.72)], 0.05, "steel", HEAVY, 6)
	for s: float in [-1.0, 1.0]:
		var horn := at + Vector3(-2.72, high + 4.75, 2.72)
		var out := Vector3(s, 0, 1).normalized()
		bar([horn, horn + out * 0.22, horn + out * 0.60], [0.05, 0.09, 0.26], "paint", Color(0.74, 0.74, 0.68), 9, false)


## Seen from above, from its middle. There is no floor over the last stairs.
const TOWER_FLOORS: Array[Rect2] = [Rect2(-3, -1.4, 4.3, 4.4), Rect2(1.3, -0.2, 1.7, 3.2), Rect2(-3, -3, 1.6, 1.6)]
const TOWER_RAILS := [
	[Vector3(-2.94, 4.5, -2.94), Vector3(-2.94, 4.5, 2.94)], [Vector3(-2.94, 4.5, 2.94), Vector3(2.94, 4.5, 2.94)], [Vector3(2.94, 4.5, 2.94), Vector3(2.94, 4.5, -0.16)],
	[Vector3(2.94, 4.5, -0.16), Vector3(1.34, 4.5, -0.16)], [Vector3(1.34, 4.5, -0.16), Vector3(1.34, 4.5, -1.36)], [Vector3(1.34, 4.5, -1.36), Vector3(-1.36, 4.5, -1.36)],
	[Vector3(-2.94, 4.5, -2.94), Vector3(-1.44, 4.5, -2.94)], [Vector3(-1.44, 4.5, -2.94), Vector3(-1.44, 4.5, -2.52)],
	[Vector3(-1.4, 0, 2.53), Vector3(1.4, 1.5, 2.53)], [Vector3(1.4, 1.5, 2.53), Vector3(2.53, 1.5, 2.53)], [Vector3(2.53, 1.5, 2.53), Vector3(2.53, 1.5, 1.4)],
	[Vector3(2.53, 1.5, 1.4), Vector3(2.53, 3.0, -1.4)], [Vector3(2.53, 3.0, -1.4), Vector3(2.53, 3.0, -2.53)], [Vector3(2.53, 3.0, -2.53), Vector3(1.4, 3.0, -2.53)], [Vector3(1.4, 3.0, -2.53), Vector3(-1.4, 4.5, -2.53)],
	[Vector3(-0.2, 0.64, 1.37), Vector3(1.37, 1.5, 1.37)], [Vector3(1.37, 1.5, 1.37), Vector3(1.37, 3.0, -1.4)], [Vector3(1.37, 3.0, -1.4), Vector3(0.6, 3.43, -1.37)],
]


## Only he is stopped by them: neither a bolt nor the eyes of somebody below.
func _tower_rails() -> void:
	var body := add(StaticBody3D.new(), "TowerRails")
	body.position = TOWER
	body.collision_layer = 4
	body.collision_mask = 0
	for one: Array in TOWER_RAILS:
		var a: Vector3 = one[0]
		var b: Vector3 = one[1]
		var shape := ConvexPolygonShape3D.new()
		var side := (b - a).cross(Vector3.UP).normalized() * 0.04
		var points := PackedVector3Array()
		for p: Vector3 in [a, b]:
			for s: float in [-1.0, 1.0]:
				points.append(p + side * s)
				points.append(p + side * s + Vector3.UP * 1.25)
		shape.points = points
		var part: CollisionShape3D = add(CollisionShape3D.new(), "Rail", body)
		part.shape = shape


## Nobody sits on them.
func _swings(at: Vector3) -> void:
	for x: float in [-2.2, 2.2]:
		for z: float in [-0.9, 0.9]:
			bar([at + Vector3(x, 0, z), at + Vector3(x, 2.4, 0)], 0.04, "paint", RUST, 5)
	bar([at + Vector3(-2.3, 2.4, 0), at + Vector3(2.3, 2.4, 0)], 0.04, "paint", RUST, 5)
	for x: float in [-1.2, 0.0, 1.2]:
		var lean := 0.0 if x != 0.0 else 0.35
		for s: float in [-0.2, 0.2]:
			bar([at + Vector3(x + s, 2.4, 0), at + Vector3(x + s, 0.5 + lean * 0.2, lean)], 0.012, "rubber", WHITE, 4)
		box(at + Vector3(x, 0.48 + lean * 0.2, lean), Vector3(0.46, 0.04, 0.2), "wood", Color(0.8, 0.45, 0.35), {"leave": ""})
	for x: float in [-2.2, 2.2]:
		solid(at + Vector3(x, 1.0, 0), Vector3(0.2, 2.0, 1.6))


func _lamp_post(at: Vector3) -> void:
	bar([at, at + Vector3(0, 0.3, 0), at + Vector3(0, 0.34, 0), at + Vector3(0, 3.4, 0)], [0.14, 0.12, 0.05, 0.04], "rubber", WHITE, 6)
	bar([at + Vector3(0, 3.4, 0), at + Vector3(0, 3.55, 0), at + Vector3(0, 3.85, 0), at + Vector3(0, 3.95, 0)], [0.05, 0.16, 0.16, 0.03], "paint", Color(0.55, 0.56, 0.52), 7)
	solid(at + Vector3(0, 1.2, 0), Vector3(0.24, 2.4, 0.24))


func _bench(at: Vector3, turn: float) -> void:
	var way := Basis(Vector3.UP, turn)
	for x: float in [-0.75, 0.75]:
		box(at + way * Vector3(x, 0.2, 0), Vector3(0.12, 0.4, 0.42), "concrete", WHITE, {"turn": way})
		box(at + way * Vector3(x, 0.62, -0.2), Vector3(0.12, 0.5, 0.08), "concrete", WHITE, {"turn": way})
	for z: float in [-0.12, 0.10]:
		box(at + way * Vector3(0, 0.43, z), Vector3(1.8, 0.05, 0.18), "wood", Color(0.5, 0.52, 0.46), {"turn": way, "leave": ""})
	box(at + way * Vector3(0, 0.76, -0.17), Vector3(1.8, 0.20, 0.04), "wood", Color(0.5, 0.52, 0.46), {"turn": way, "leave": ""})
	solid(at + Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.5), way)


func _tree(at: Vector3, high: float) -> void:
	var lean := Vector3(dice.randf_range(-0.4, 0.4), 0, dice.randf_range(-0.4, 0.4))
	bar([at - Vector3.UP * 0.05, at + lean * 0.5 + Vector3.UP * high * 0.35, at + lean + Vector3.UP * high * 0.72], [0.26, 0.19, 0.12], "wood", Color(0.36, 0.33, 0.30), 6, false)
	for i in 3:
		var a := i * TAU / 3.0 + dice.randf()
		var out := Vector3(cos(a), 0, sin(a))
		var to := at + lean + out * high * 0.24 + Vector3.UP * high * dice.randf_range(0.74, 0.92)
		bar([at + lean * 0.7 + Vector3.UP * high * 0.5, to], [0.10, 0.04], "wood", Color(0.36, 0.33, 0.30), 4, false)
		lump(to, Vector3(1.0, 0.62, 1.0) * high * 0.25, "leaf", Color(0.72, 0.76, 0.66).darkened(dice.randf_range(0, 0.2)), 0.2, 7, 4)
	lump(at + lean + Vector3.UP * high * 0.98, Vector3(1.0, 0.6, 1.0) * high * 0.24, "leaf", Color(0.78, 0.82, 0.70), 0.2, 7, 4)
	solid(at + Vector3(0, 1.2, 0), Vector3(0.45, 2.4, 0.45))


func _palm(at: Vector3, high: float) -> void:
	var lean := Vector3(dice.randf_range(-0.9, 0.9), 0, dice.randf_range(-0.6, 0.6))
	var top := at + lean + Vector3.UP * high
	bar([at, at + lean * 0.3 + Vector3.UP * high * 0.5, top], [0.2, 0.14, 0.12], "wood", Color(0.45, 0.42, 0.38), 6, false)
	for i in 9:
		var way := Basis(Vector3.UP, i * TAU / 9.0 + dice.randf_range(-0.2, 0.2)) * Vector3.RIGHT
		var side := way.cross(Vector3.UP) * 0.34
		var long := dice.randf_range(2.0, 2.7)
		var middle := top + way * long * 0.5 + Vector3.UP * 0.4
		var tip := top + way * long + Vector3.DOWN * dice.randf_range(0.5, 1.1)
		face(top, middle + side, tip, middle - side, "leaf", Color(0.80, 0.84, 0.62))
		face(top, middle - side, tip, middle + side, "leaf", Color(0.60, 0.64, 0.46))
	solid(at + Vector3(0, 1.2, 0), Vector3(0.4, 2.4, 0.4))


# ---------------------------------------------------------------- the school
func _school() -> void:
	var a := SCHOOL
	var out := Color(0.80, 0.86, 0.80)
	var inside := Color(0.76, 0.84, 0.76)
	var wide := a.size.x / 3.0
	var south := []
	var north := []
	for i in 3:
		var x := wide * i
		south.append_array([[x + 1.0, x + 2.1, 0, 2.2], [x + 3.2, x + 5.4, 0.95, 2.4], [x + 6.0, x + 8.0, 0.95, 2.4]])
		north.append_array([[x + 1.4, x + 3.6, 1.3, 2.4], [x + 5.0, x + 7.2, 1.3, 2.4]])
	walls(a, 3.4, 0.2, "stucco", "plaster", out, inside, {"n": north, "s": south})
	flat(a.grow(-0.1), 0.02, "boards", Color(0.8, 0.74, 0.66))
	flat(a.grow(-0.1), 3.38, "plaster", Color(0.7, 0.68, 0.62), true)
	gable(a.grow_side(SIDE_BOTTOM, 0.0), 3.4, 5.4, true, 0.5, "roof", Color(0.72, 0.86, 0.76), "stucco", out)
	# The way along all doors, under its own roof.
	flat(Rect2(30, -28.5, 26, 2.8), 0.02, "tiles", Color(0.8, 0.6, 0.5))
	box(Vector3(43, 3.05, -27.0), Vector3(27, 0.08, 3.4), "roof", Color(0.72, 0.86, 0.76), {"turn": Basis(Vector3.RIGHT, 0.10), "leave": ""})
	for i in 7:
		box(Vector3(30.3 + 4.23 * i, 1.45, -25.85), Vector3(0.18, 2.9, 0.18), "paint", Color(0.60, 0.72, 0.66), {"solid": true})
	box(Vector3(43, 2.45, -25.8), Vector3(9.2, 1.1, 0.08), "paint", Color(0.85, 0.85, 0.8))
	mark("school", Vector3(43, 2.45, -25.75), Vector3.BACK, 8.6)
	for i in 2:
		wall(Vector2(a.position.x + wide * (i + 1) + 0.1, a.position.y + 0.2), Vector2(a.position.x + wide * (i + 1) + 0.1, a.end.y - 0.2), 0, 3.4, 0.2, "plaster", "plaster", inside, inside)
	for i in 3:
		var x := a.position.x + wide * i
		door("Grade%d" % (i + 1), Vector3(x + 1.55, 0, a.end.y - 0.1), 0.0, 1.1, 1, "wood", Color(0.50, 0.62, 0.55), doors)
		mark("room%d" % (i + 1), Vector3(x + 1.55, 2.42, a.end.y), Vector3.BACK, 0.8)
		_grille(Vector3(x + 4.3, 1.675, a.end.y - 0.1), 2.2, 1.45)
		_grille(Vector3(x + 7.0, 1.675, a.end.y - 0.1), 2.0, 1.45)
		_grille(Vector3(x + 2.5, 1.85, a.position.y + 0.1), 2.2, 1.1)
		_grille(Vector3(x + 6.1, 1.85, a.position.y + 0.1), 2.2, 1.1)
		room = "school"
		# The board on the east wall, and desks that look at it.
		box(Vector3(x + wide - 0.12, 1.65, -33.3), Vector3(0.06, 1.3, 4.6), "wood", WOOD)
		face(Vector3(x + wide - 0.16, 1.05, -35.5), Vector3(x + wide - 0.16, 1.05, -31.1), Vector3(x + wide - 0.16, 2.25, -31.1), Vector3(x + wide - 0.16, 2.25, -35.5), "board")
		mark(["sums", "sums", "chalk"][i], Vector3(x + wide - 0.17, 1.65, -33.3 - 0.4), Vector3.LEFT, [1.5, 1.5, 2.4][i])
		box(Vector3(x + wide - 1.3, 0.38, -31.2), Vector3(0.7, 0.76, 1.4), "wood", WOOD, {"solid": true})
		for row in 3:
			for k in 4:
				if i == 2 and row == 0:
					continue
				var turn := dice.randf_range(-0.2, 0.2) if i != 1 else dice.randf_range(-1.6, 1.6)
				_desk(Vector3(x + 1.5 + 1.75 * row + dice.randf_range(-0.1, 0.1), 0, -36.6 + 1.85 * k + (0.0 if k < 3 else -0.1)), turn, i == 1 and dice.randf() < 0.45)
		box(Vector3(x + 0.35, 0.9, -36.4), Vector3(0.4, 1.8, 2.0), "wood", WOOD.darkened(0.2), {"solid": true, "stuffs": {"x+": "goods" if i != 1 else "paper"}, "whole": "x+"})
		room = ""
	# In the third room somebody has shut herself in.
	room = "school"
	candles.append([Vector3(54.6, 1.2, -31.2), 1.5, 6.0])
	candle(Vector3(54.7, 0.76, -31.0), 0.12)
	mark("stay", Vector3(49.0, 1.55, -28.72), Vector3.FORWARD, 0.6)
	room = ""
	mark("her", Vector3(50.6, 0.62, -28.5), Vector3.BACK, 1.9)
	# The yard.
	for x: float in [34.0, 52.0]:
		box(Vector3(x, 1.7, -9.4), Vector3(0.18, 3.4, 0.18), "paint", RUST, {"solid": true})
		box(Vector3(x, 3.2, -9.75 if x > 40.0 else -9.75), Vector3(1.7, 1.1, 0.07), "wood", Color(0.86, 0.84, 0.8))
	box(Vector3(43, 0.2, -18), Vector3(1.6, 0.4, 1.6), "concrete", WHITE, {"solid": true})
	bar([Vector3(43, 0.4, -18), Vector3(43, 8.0, -18)], 0.05, "paint", Color(0.85, 0.85, 0.85), 6)
	bar([Vector3(33.2, 2.4, -24.6), Vector3(33.2, 2.1, -24.6)], [0.02, 0.17], "paint", Color(0.55, 0.42, 0.22), 8)
	for spot: Vector2 in [Vector2(30.5, -12), Vector2(57.4, -14), Vector2(57.0, -21.6)]:
		_tree(Vector3(spot.x, 0, spot.y), 5.4)
	_bench(Vector3(38, 0, -23.6), 0.0)
	_bench(Vector3(48, 0, -23.6), 0.0)
	for i in 4:
		_car_tire(Vector3(46 + 1.3 * i, 0, -12.6), [Color(0.7, 0.3, 0.25), Color(0.3, 0.45, 0.6), Color(0.75, 0.65, 0.3)][i % 3])
	var pale := Color(0.78, 0.80, 0.74)
	wall(Vector2(28, -41), Vector2(59, -41), 0, 2.4, 0.2, "stucco", "stucco", pale, pale)
	wall(Vector2(59, -41), Vector2(59, -6.2), 0, 2.4, 0.2, "stucco", "stucco", pale, pale)
	wall(Vector2(59, -6.2), Vector2(28, -6.2), 0, 2.0, 0.2, "stucco", "stucco", pale, pale, [[14.9, 17.1, 0, 2.0]])
	wall(Vector2(28, -6.2), Vector2(28, -41), 0, 2.0, 0.2, "stucco", "stucco", pale, pale)
	door("SchoolGate", Vector3(43, 0, -6.3), 0.0, 2.2, 2, "paint", Color(0.38, 0.50, 0.44), doors, Vector2(0.7, 0), 1.98)
	mark("who", Vector3(36.5, 1.15, -6.2), Vector3.BACK, 2.4)


func _grille(at: Vector3, wide: float, high: float) -> void:
	var was := opaque
	opaque = false
	box(at, Vector3(wide, 0.05, 0.05), "paint", RUST, {"leave": ""})
	for i in int(wide / 0.28):
		box(at + Vector3(-wide / 2.0 + 0.14 + 0.28 * i, 0, 0), Vector3(0.022, high, 0.022), "paint", RUST, {"leave": "y+y-"})
	opaque = was
	solid(at, Vector3(wide, high, 0.08))


func _desk(at: Vector3, turn: float, fallen: bool) -> void:
	var way := Basis(Vector3.UP, turn)
	if fallen:
		way = way * Basis(Vector3.BACK, PI / 2.0)
		at += Vector3(0, 0.3, 0)
	var tint := Color(0.86, 0.70, 0.54)
	for part: Array in [[Vector3(0.25, 0.62, 0), Vector3(0.4, 0.03, 0.62)], [Vector3(-0.25, 0.38, 0), Vector3(0.36, 0.03, 0.5)], [Vector3(-0.42, 0.62, 0), Vector3(0.03, 0.34, 0.5)]]:
		box(at + way * part[0], part[1], "wood", tint, {"turn": way, "leave": ""})
	for z: float in [-0.24, 0.24]:
		box(at + way * Vector3(-0.05, 0.31, z), Vector3(0.62, 0.62, 0.03), "paint", Color(0.36, 0.40, 0.38), {"turn": way, "leave": ""})
	solid(at + (Vector3(0, 0.0, 0) if fallen else Vector3(-0.05, 0.4, 0)), Vector3(0.8, 0.8, 0.64), Basis(Vector3.UP, turn))


func _car_tire(at: Vector3, tint: Color) -> void:
	bar([at + Vector3(0, 0.0, 0), at + Vector3(0, 0.42, 0)], 0.36, "paint", tint, 9)
	solid(at + Vector3(0, 0.25, 0), Vector3(0.6, 0.5, 0.6))


# ---------------------------------------------------------------- the store that never closes
func _store() -> void:
	var a := STORE
	var pale := Color(0.92, 0.92, 0.88)
	walls(a, 3.6, 0.2, "stucco", "plaster", pale, pale, {"n": [[0.6, 5.2, 0.5, 2.5], [5.9, 8.1, 0, 2.2], [8.8, 13.4, 0.5, 2.5]]})
	flat(a.grow(-0.1), 0.02, "tiles", Color(1.0, 1.0, 0.98))
	flat(a.grow(-0.1), 3.1, "plaster", Color(0.72, 0.72, 0.68), true)
	box(Vector3(36, 3.7, 12), Vector3(14.6, 0.2, 12.6), "concrete")
	box(Vector3(36, 3.05, 5.9), Vector3(14.2, 1.15, 0.35), "paint", Color(0.86, 0.86, 0.80))
	for y: float in [2.62, 2.8]:
		box(Vector3(36, y, 5.7), Vector3(14.24, 0.13, 0.05), "paint", Color(0.16, 0.42, 0.32) if y < 2.7 else Color(0.82, 0.58, 0.20))
	mark("store", Vector3(36, 3.2, 5.725), Vector3.FORWARD, 5.6)
	opaque = false
	for x: float in [31.9, 40.1]:
		box(Vector3(x, 1.5, 6.1), Vector3(4.6, 2.0, 0.04), "glass", Color(1.2, 1.2, 1.2))
		for k in 4:
			box(Vector3(x - 2.3 + 1.533 * k, 1.5, 6.1), Vector3(0.07, 2.0, 0.1), "paint", Color(0.7, 0.7, 0.68))
		# Boards, from inside.
		for k in 3:
			box(Vector3(x + dice.randf_range(-0.5, 0.5), 0.95 + 0.55 * k, 6.24), Vector3(4.2, 0.24, 0.05), "wood", Color(0.7, 0.55, 0.42), {"turn": Basis(Vector3.BACK, dice.randf_range(-0.12, 0.12)), "leave": ""})
	opaque = true
	solid(Vector3(31.9, 1.5, 6.1), Vector3(4.6, 2.0, 0.1))
	solid(Vector3(40.1, 1.5, 6.1), Vector3(4.6, 2.0, 0.1))
	mark("open", Vector3(33.4, 1.9, 6.07), Vector3.FORWARD, 0.8)
	mark("noone", Vector3(38.6, 1.6, 6.07), Vector3.FORWARD, 0.8)
	door("Store", Vector3(36, 0, 6.1), 0.0, 2.2, 2, "paint", Color(0.62, 0.66, 0.66), doors)
	wall(Vector2(29.2, 14), Vector2(42.8, 14), 0, 3.6, 0.2, "plaster", "plaster", pale, pale.darkened(0.15), [[11.2, 12.3, 0, 2.2]])
	door("StoreBack", Vector3(40.95, 0, 14.1), 0.0, 1.1, 1, "paint", Color(0.55, 0.58, 0.55), doors, Vector2(0.12, 0))
	wall(Vector2(34.6, 14.2), Vector2(34.6, 17.8), 0, 3.6, 0.2, "paint", "paint", Color(0.80, 0.82, 0.82), Color(0.86, 0.88, 0.9), [[1.3, 2.4, 0, 2.2]])
	door("ColdRoom", Vector3(34.5, 0, 16.05), PI / 2.0, 1.1, 1, "paint", Color(0.78, 0.80, 0.80), doors, Vector2(0.10, 0))
	room = "store"
	for x: float in [32.6, 35.0, 37.4]:
		_shelf(Vector3(x, 0, 10.6), Vector3(0.9, 1.65, 4.0), "goods")
	for z: float in [8.4, 10.2, 12.0]:
		# Cold once, with a glass door.
		box(Vector3(29.55, 1.05, z), Vector3(0.7, 2.1, 1.75), "paint", Color(0.82, 0.84, 0.84), {"solid": true, "stuffs": {"x+": "goods"}, "tints": {"x+": Color(0.6, 0.7, 0.75)}, "whole": "x+"})
	box(Vector3(40.6, 0.5, 9.4), Vector3(0.75, 1.0, 3.8), "paint", Color(0.84, 0.82, 0.76), {"solid": true, "stuffs": {"x-": "goods"}})
	box(Vector3(40.6, 1.03, 9.4), Vector3(0.9, 0.06, 4.0), "wood", Color(0.7, 0.62, 0.5))
	box(Vector3(40.6, 1.24, 8.3), Vector3(0.45, 0.36, 0.5), "paint", Color(0.36, 0.38, 0.36))
	box(Vector3(42.6, 1.1, 9.4), Vector3(0.4, 2.2, 4.4), "wood", WOOD, {"solid": true, "stuffs": {"x-": "goods"}, "whole": "x-"})
	for i in 5:
		mark(["litter", "black1", "litter", "veins", "blood"][i], Vector3([34.0, 38.6, 31.0, 36.2, 39.4][i], 0.035, [7.6, 12.6, 13.0, 13.2, 7.4][i]), Vector3.UP, 1.5, 1.5, i * 2.0)
	for i in 7:
		_crate(Vector3([36.0, 36.9, 36.1, 38.4, 39.2, 42.2, 42.3][i], [0, 0, 0.55, 0, 0, 0, 0.55][i], [17.4, 17.3, 17.4, 17.3, 17.4, 15.0, 15.1][i]), 0.55 + 0.1 * (i % 2), dice.randf_range(-0.2, 0.2))
	for x: float in [30.0, 33.6]:
		box(Vector3(x, 1.0, 17.45), Vector3(1.6, 2.0, 0.5), "paint", Color(0.72, 0.76, 0.78), {"solid": true, "stuffs": {"z-": "goods"}, "whole": "z-"})
	candles.append([Vector3(30.6, 0.9, 15.4), 1.6, 5.0])
	_crate(Vector3(30.6, 0, 15.0), 0.5, 0.2)
	candle(Vector3(30.6, 0.5, 15.0), 0.10)
	flat(Rect2(29.6, 15.6, 2.0, 0.9), 0.05, "cloth", Color(0.5, 0.56, 0.66))
	candles.append([Vector3(41.6, 1.4, 16.4), 0.5, 4.0])
	room = ""
	# In front: an ice box, gas bottles and a phone.
	box(Vector3(30.2, 0.55, 5.1), Vector3(1.5, 1.1, 0.8), "paint", Color(0.72, 0.80, 0.86), {"solid": true})
	for i in 4:
		bar([Vector3(41.4 + 0.4 * i, 0, 5.2), Vector3(41.4 + 0.4 * i, 0.62, 5.2), Vector3(41.4 + 0.4 * i, 0.78, 5.2)], [0.17, 0.17, 0.07], "paint", Color(0.40, 0.52, 0.64) if i % 2 else Color(0.72, 0.36, 0.26), 8)
	solid(Vector3(42.0, 0.4, 5.2), Vector3(1.6, 0.8, 0.4))


func _shelf(at: Vector3, size: Vector3, stuff: String) -> void:
	var tint := Color(0.70, 0.70, 0.66)
	box(at + Vector3(0, 0.08, 0), Vector3(size.x, 0.16, size.z), "paint", tint)
	box(at + Vector3(0, size.y / 2.0, 0), Vector3(size.x * 0.8, size.y, size.z - 0.1), stuff, WHITE, {"whole": "x+x-", "stuffs": {"z+": "paint", "z-": "paint", "y+": "paint"}})
	for y: float in [0.45, 0.85, 1.25]:
		box(at + Vector3(0, y, 0), Vector3(size.x, 0.035, size.z), "paint", tint)
	solid(at + Vector3(0, size.y / 2.0, 0), size)


func _crate(at: Vector3, size: float, turn: float) -> void:
	box(at + Vector3(0, size / 2.0, 0), Vector3(size * 1.25, size, size), "wood", Color(0.85, 0.66, 0.46), {"turn": Basis(Vector3.UP, turn), "solid": true})


# ---------------------------------------------------------------- the hardware store
func _hardware() -> void:
	var a := TOOLS
	var tint := Color(0.86, 0.76, 0.56)
	walls(a, 3.8, 0.2, "block", "block", WHITE, Color(0.86, 0.84, 0.78), {"n": [[0.8, 4.6, 0.9, 2.5], [5.9, 8.1, 0, 2.2], [9.4, 13.2, 0.9, 2.5]]})
	flat(a.grow(-0.1), 0.02, "concrete", Color(0.86, 0.84, 0.8))
	flat(a.grow(-0.1), 3.5, "boards", Color(0.6, 0.54, 0.48), true)
	gable(a, 3.8, 5.6, true, 0.6, "roof", WHITE, "tin", tint)
	box(Vector3(-36, 3.2, 5.85), Vector3(13.8, 1.2, 0.3), "tin", tint)
	mark("hardware", Vector3(-36, 3.2, 5.69), Vector3.FORWARD, 7.0)
	for x: float in [-40.3, -31.7]:
		_grille(Vector3(x, 1.7, 6.1), 3.8, 1.6)
		# A roller shutter, half way down.
		box(Vector3(x, 2.2, 6.18), Vector3(3.8, 0.7, 0.04), "shutter", WHITE, {"leave": ""})
	door("Hardware", Vector3(-36, 0, 6.1), 0.0, 2.2, 2, "paint", Color(0.66, 0.44, 0.28), doors)
	wall(Vector2(-42.8, 12.4), Vector2(-29.2, 12.4), 0, 3.8, 0.2, "block", "block", Color(0.86, 0.84, 0.78), Color(0.74, 0.72, 0.66), [[10.9, 12.0, 0, 2.2]])
	door("StockRoom", Vector3(-31.35, 0, 12.5), 0.0, 1.1, 1, "paint", Color(0.44, 0.48, 0.50), doors, Vector2(0.14, 0))
	room = "hardware"
	face(Vector3(-42.78, 0.9, 12.0), Vector3(-42.78, 0.9, 7.4), Vector3(-42.78, 2.7, 7.4), Vector3(-42.78, 2.7, 12.0), "tools")
	face(Vector3(-36.0, 0.9, 12.38), Vector3(-41.6, 0.9, 12.38), Vector3(-41.6, 2.7, 12.38), Vector3(-36.0, 2.7, 12.38), "tools")
	box(Vector3(-41.9, 0.45, 9.7), Vector3(0.8, 0.9, 4.4), "wood", WOOD, {"solid": true})
	for x: float in [-39.2, -33.0]:
		_shelf(Vector3(x, 0, 9.4), Vector3(0.9, 1.65, 3.4), "tools" if x < -36.0 else "goods")
	box(Vector3(-30.2, 0.5, 9.2), Vector3(0.8, 1.0, 3.0), "wood", WOOD, {"solid": true})
	for i in 6:
		# Paint, in tins.
		bar([Vector3(-30.2, 1.0, 8.0 + 0.4 * i), Vector3(-30.2, 1.24, 8.0 + 0.4 * i)], 0.11, "paint", [Color(0.7, 0.25, 0.2), Color(0.25, 0.4, 0.6), Color(0.8, 0.7, 0.3)][i % 3], 8)
	for i in 5:
		bar([Vector3(-36.7 + 0.22 * i, 0.0, 12.1), Vector3(-36.8 + 0.26 * i, 2.6 - 0.2 * (i % 3), 12.3)], 0.03, "paint", RUST, 5)
	for i in 4:
		mark(["litter", "veins", "black1", "oil"][i], Vector3([-36.0, -34.6, -37.4, -31.0][i], 0.035, [8.0, 11.2, 11.0, 11.4][i]), Vector3.UP, 1.6, 1.6, i * 1.7)
	# The stock room.
	for x: float in [-41.5, -38.7, -35.9]:
		_shelf(Vector3(x, 0, 16.2), Vector3(2.2, 1.65, 0.9), "tools")
	_crate(Vector3(-33.4, 0, 16.2), 0.7, 0.1)
	_crate(Vector3(-32.5, 0, 16.3), 0.6, -0.2)
	box(Vector3(-38.5, 0.75, 13.0), Vector3(1.8, 0.06, 0.8), "wood", WOOD, {"leave": ""})
	for x: float in [-39.3, -37.7]:
		box(Vector3(x, 0.37, 13.0), Vector3(0.08, 0.74, 0.7), "wood", WOOD)
	solid(Vector3(-38.5, 0.4, 13.0), Vector3(1.8, 0.8, 0.8))
	candle(Vector3(-38.0, 0.78, 13.0), 0.1)
	candles.append([Vector3(-38.0, 1.3, 13.4), 1.5, 5.5])
	room = ""
	for i in 3:
		bar([Vector3(-41.8 + 0.5 * i, 0, 5.1), Vector3(-41.8 + 0.5 * i, 0.85, 5.1)], 0.22, "paint", [Color(0.3, 0.42, 0.55), RUST, Color(0.42, 0.46, 0.4)][i], 9)
	solid(Vector3(-41.3, 0.4, 5.1), Vector3(1.5, 0.9, 0.5))
	box(Vector3(-30.4, 0.35, 5.0), Vector3(1.6, 0.7, 0.7), "block", WHITE, {"solid": true})


# ---------------------------------------------------------------- Nicole's house
func _her_house() -> void:
	var a := HERS
	var out := Color(0.90, 0.80, 0.66)
	var inside := Color(0.80, 0.86, 0.80)
	walls(a, 3.0, 0.18, "stucco", "plaster", out, inside, {"s": [[1.0, 3.2, 0.95, 2.2], [5.5, 6.6, 0, 2.2], [8.4, 10.6, 0.95, 2.2]], "n": [[1.52, 2.28, 1.09, 2.15] if clean else [1.3, 2.3, 1.6, 2.2], [6.8, 8.8, 1.0, 2.2]], "e": [[2.0, 3.6, 1.0, 2.2]]})
	flat(a.grow(-0.09), 0.02, "boards", Color(0.9, 0.76, 0.62))
	flat(Rect2(-8.9, 16.1, 3.5, 5.7), 0.025, "tiles", Color(0.9, 1.0, 1.0))
	flat(a.grow(-0.09), 2.98, "plaster", Color(0.74, 0.72, 0.66), true)
	gable(a, 3.0, 5.0, true, 0.7, "roof", Color(0.80, 0.88, 0.92), "boards", WOOD)
	wall(Vector2(-8.82, 21.8), Vector2(2.82, 21.8), 0, 3.0, 0.14, "plaster", "plaster", inside, inside, [[1.0, 2.1, 0, 2.2], [7.4, 8.5, 0, 2.2]])
	wall(Vector2(-5.3, 16.18), Vector2(-5.3, 21.66), 0, 3.0, 0.14, "plaster", "plaster", inside, Color(0.8, 0.9, 0.92))
	door("Hers", Vector3(-2.95, 0, 27.91), 0.0, 1.1, 1, "wood", Color(0.60, 0.66, 0.60), doors)
	door("HerBath", Vector3(-7.27, 0, 21.87), 0.0, 1.1, 1, "wood", Color(0.80, 0.78, 0.70), doors, Vector2(0.16, 0))
	door("HerRoom", Vector3(-0.87, 0, 21.87), 0.0, 1.1, 1, "wood", Color(0.80, 0.78, 0.70), doors, Vector2(0.16, 0))
	for x: float in [-6.9, 0.5]:
		_grille(Vector3(x, 1.575, 27.91), 2.2, 1.25)
		opaque = false
		for s: float in [-0.75, 0.75]:
			box(Vector3(x + s, 1.55, 27.74), Vector3(0.62, 1.5, 0.05), "cloth", Color(0.62, 0.52, 0.44))
		opaque = true
	_grille(Vector3(-1.2, 1.6, 16.09), 2.0, 1.2)
	room = "hers"
	# Two sat here that night: a sofa, two cups, a television.
	_sofa(Vector3(-7.9, 0, 24.6), PI / 2.0, Color(0.52, 0.42, 0.40))
	box(Vector3(-6.2, 0.4, 24.6), Vector3(0.7, 0.05, 1.3), "wood", WOOD, {"solid": false, "leave": ""})
	solid(Vector3(-6.2, 0.21, 24.6), Vector3(0.7, 0.42, 1.3))
	for z: float in [24.1, 25.1]:
		box(Vector3(-6.2, 0.2, z), Vector3(0.6, 0.4, 0.05), "wood", WOOD)
		bar([Vector3(-6.15, 0.43, z + 0.1), Vector3(-6.15, 0.52, z + 0.1)], 0.04, "paint", Color(0.85, 0.82, 0.74), 8)
	box(Vector3(2.4, 0.35, 24.8), Vector3(0.6, 0.7, 1.5), "wood", WOOD, {"solid": true})
	box(Vector3(2.4, 0.98, 24.8), Vector3(0.5, 0.52, 0.66), "wood", Color(0.36, 0.28, 0.24))
	box(Vector3(2.14, 1.0, 24.75), Vector3(0.02, 0.40, 0.48), "glass")
	box(Vector3(-0.2, 0.74, 23.4), Vector3(1.4, 0.05, 0.9), "wood", WOOD, {"leave": ""})
	box(Vector3(-0.2, 0.36, 23.4), Vector3(0.16, 0.72, 0.16), "wood", WOOD)
	solid(Vector3(-0.2, 0.38, 23.4), Vector3(1.4, 0.76, 0.9))
	# The bathroom: the mirror over the basin, a tub, and what is left of that night.
	box(Vector3(-7.1, 0.82, 16.42), Vector3(0.62, 0.16, 0.46), "paint", Color(0.92, 0.93, 0.92))
	box(Vector3(-7.1, 0.38, 16.36), Vector3(0.18, 0.76, 0.2), "paint", Color(0.92, 0.93, 0.92))
	solid(Vector3(-7.1, 0.45, 16.42), Vector3(0.62, 0.9, 0.46))
	if clean:
		# Only the frame. The clip shows what is in the glass.
		for x: float in [-0.41, 0.41]:
			box(Vector3(-7.1 + x, 1.62, 16.20), Vector3(0.05, 1.16, 0.05), "wood", WOOD, {"leave": ""})
		for y: float in [-0.56, 0.56]:
			box(Vector3(-7.1, 1.62 + y, 16.20), Vector3(0.86, 0.05, 0.05), "wood", WOOD, {"leave": ""})
	else:
		box(Vector3(-7.1, 1.62, 16.20), Vector3(0.86, 1.16, 0.03), "wood", WOOD)
		mark("mirror", Vector3(-7.1, 1.62, 16.22), Vector3.BACK, 0.76, 1.06)
		mark("veins", Vector3(-7.05, 1.50, 16.235), Vector3.BACK, 0.7, 0.7, 0.6)
	box(Vector3(-8.35, 0.3, 19.0), Vector3(0.75, 0.6, 1.8), "paint", Color(0.88, 0.90, 0.88), {"solid": true, "stuffs": {"y+": "paint" if clean else "black"}})
	box(Vector3(-5.9, 0.22, 17.4), Vector3(0.5, 0.44, 0.4), "paint", Color(0.92, 0.93, 0.92), {"solid": true})
	box(Vector3(-5.62, 0.62, 17.4), Vector3(0.18, 0.5, 0.42), "paint", Color(0.92, 0.93, 0.92))
	for spot: Array in [] if clean else [["black1", Vector3(-7.2, 0.035, 18.4), Vector3.UP, 1.9], ["veins", Vector3(-7.0, 0.036, 17.6), Vector3.UP, 2.2], ["veins", Vector3(-8.81, 1.5, 17.6), Vector3.RIGHT, 1.7], ["black1", Vector3(-7.3, 0.036, 20.6), Vector3.UP, 1.4], ["veins", Vector3(-7.4, 0.036, 23.0), Vector3.UP, 1.8]]:
		mark(spot[0], spot[1], spot[2], spot[3], spot[3], 1.2 * (spot[1] as Vector3).z)
	# Her room.
	_bed(Vector3(1.7, 0, 17.9), 0.0, Color(0.62, 0.48, 0.52))
	box(Vector3(-4.7, 1.0, 18.6), Vector3(0.7, 2.0, 1.3), "wood", WOOD.darkened(0.15), {"solid": true})
	box(Vector3(-4.8, 0.4, 20.6), Vector3(0.6, 0.8, 1.0), "wood", WOOD, {"solid": true})
	if clean:
		room = ""
		return
	candles.append([Vector3(-0.2, 1.2, 23.4), 0.8, 5.0])
	candle(Vector3(-0.4, 0.77, 23.5), 0.05)
	room = ""
	# A step, a low wall and a gate that stands open. Something tall has gone out through it.
	box(Vector3(-3, 0.06, 28.3), Vector3(2.0, 0.12, 0.8), "concrete")
	mark("black1", Vector3(-3.0, 0.02, 29.6), Vector3.UP, 2.0, 2.0, 0.5)
	for i in 4:
		mark("veins", Vector3(-2.6 + 0.9 * i, 0.02, 30.8 + 0.5 * i), Vector3.UP, 1.6, 1.6, i)


func _sofa(at: Vector3, turn: float, tint: Color) -> void:
	var way := Basis(Vector3.UP, turn)
	box(at + way * Vector3(0, 0.22, 0), Vector3(1.9, 0.44, 0.75), "cloth", tint, {"turn": way})
	box(at + way * Vector3(0, 0.6, -0.32), Vector3(1.9, 0.6, 0.2), "cloth", tint.darkened(0.1), {"turn": way})
	for x: float in [-0.92, 0.92]:
		box(at + way * Vector3(x, 0.36, 0), Vector3(0.18, 0.72, 0.8), "cloth", tint.darkened(0.15), {"turn": way})
	solid(at + Vector3(0, 0.4, 0), Vector3(2.0, 0.8, 0.8), way)


func _bed(at: Vector3, turn: float, tint: Color) -> void:
	var way := Basis(Vector3.UP, turn)
	box(at + way * Vector3(0, 0.28, 0), Vector3(1.4, 0.10, 2.0), "wood", WOOD, {"turn": way, "leave": ""})
	box(at + way * Vector3(0, 0.42, 0), Vector3(1.34, 0.2, 1.94), "cloth", Color(0.86, 0.84, 0.78), {"turn": way})
	box(at + way * Vector3(0.06, 0.53, 0.35), Vector3(1.36, 0.06, 1.2), "cloth", tint, {"turn": way * Basis(Vector3.UP, 0.08)})
	box(at + way * Vector3(0, 0.55, -0.72), Vector3(0.8, 0.12, 0.36), "cloth", Color(0.9, 0.88, 0.84), {"turn": way})
	box(at + way * Vector3(0, 0.55, -1.0), Vector3(1.44, 1.1, 0.06), "wood", WOOD, {"turn": way})
	for x: float in [-0.62, 0.62]:
		box(at + way * Vector3(x, 0.12, 0.9), Vector3(0.08, 0.24, 0.08), "wood", WOOD, {"turn": way})
	solid(at + Vector3(0, 0.35, 0), Vector3(1.4, 0.7, 2.0), way)


func _house_next_door() -> void:
	var a := NEXT_DOOR
	var out := Color(0.70, 0.80, 0.86)
	var inside := Color(0.86, 0.80, 0.70)
	walls(a, 3.0, 0.18, "boards", "plaster", out, inside, {"s": [[1.0, 2.6, 0.95, 2.2], [4.0, 5.1, 0, 2.2]], "w": [[1.2, 2.4, 1.0, 2.2]], "e": [[6.0, 7.6, 1.0, 2.2]]})
	flat(a.grow(-0.09), 0.02, "boards", Color(0.84, 0.70, 0.58))
	flat(a.grow(-0.09), 2.98, "boards", Color(0.6, 0.54, 0.48), true)
	gable(a, 3.0, 4.8, false, 0.6, "roof", ROOF_RED, "boards", out)
	wall(Vector2(8.18, 22.6), Vector2(16.82, 22.6), 0, 3.0, 0.14, "plaster", "plaster", inside, inside, [[5.6, 6.7, 0, 2.2]])
	door("NextDoor", Vector3(12.55, 0, 27.91), 0.0, 1.1, 1, "wood", Color(0.66, 0.50, 0.40), doors)
	door("FriendRoom", Vector3(14.33, 0, 22.67), 0.0, 1.1, 1, "wood", Color(0.72, 0.62, 0.52), doors, Vector2(0.16, 0))
	_grille(Vector3(9.8, 1.575, 27.91), 1.6, 1.25)
	room = "nextdoor"
	_sofa(Vector3(10.6, 0, 23.2), 0.0, Color(0.40, 0.50, 0.46))
	box(Vector3(15.9, 0.4, 25.4), Vector3(1.4, 0.8, 1.6), "wood", WOOD, {"solid": true})
	for x: float in [10.2, 11.6]:
		_crate(Vector3(x, 0, 27.1), 0.6, 0.3 * (x - 11.0))
	_bed(Vector3(9.4, 0, 19.6), 0.0, Color(0.44, 0.52, 0.62))
	box(Vector3(16.3, 0.9, 19.2), Vector3(0.7, 1.8, 1.4), "wood", WOOD.darkened(0.2), {"solid": true})
	box(Vector3(11.8, 0.35, 18.6), Vector3(0.9, 0.7, 0.6), "wood", WOOD, {"solid": true})
	candle(Vector3(11.7, 0.7, 18.6), 0.12)
	candles.append([Vector3(11.8, 1.2, 19.0), 1.8, 6.0])
	candles.append([Vector3(15.9, 1.3, 25.0), 0.5, 4.0])
	mark("stay", Vector3(15.6, 1.5, 22.75), Vector3.BACK, 0.6)
	mark("litter", Vector3(13.4, 0.035, 25.2), Vector3.UP, 1.6, 1.6)
	room = ""


# ---------------------------------------------------------------- the carinderia
## Tables in front, and the kitchen behind. Its door is nailed shut from this side: scripts/bagakay/eatery.gd.
func _eatery() -> void:
	var a := EATERY
	var tint := Color(0.86, 0.72, 0.62)
	var inside := Color(0.72, 0.84, 0.78)
	walls(a, 3.2, 0.2, "brick", "plaster", WHITE, inside, {"n": [[1.2, 2.3, 0, 2.2], [3.3, 6.3, 1.0, 2.3]]})
	flat(a.grow(-0.1), 0.02, "tiles", Color(0.86, 0.80, 0.70))
	flat(a.grow(-0.1), 3.0, "boards", Color(0.6, 0.54, 0.48), true)
	# Upstairs nobody gets.
	box(Vector3(8, 4.4, 9.75), Vector3(7, 2.4, 7.5), "brick", WHITE, {"leave": "y-"})
	box(Vector3(8, 5.72, 9.75), Vector3(7.5, 0.25, 8), "concrete")
	for x: float in [6.2, 9.8]:
		mark("window", Vector3(x, 4.4, 5.98), Vector3.FORWARD, 1.15, 1.3)
	box(Vector3(8, 2.85, 5.92), Vector3(6.4, 0.72, 0.12), "wood", Color(0.5, 0.44, 0.4))
	mark("eatery", Vector3(8, 2.85, 5.85), Vector3.FORWARD, 3.5)
	box(Vector3(8, 2.44, 5.4), Vector3(6.7, 0.05, 1.3), "tin", tint.lightened(0.1), {"turn": Basis(Vector3.RIGHT, -0.22), "leave": ""})
	# No door: whoever comes must get in, and an open leaf would be in their way. A shutter, pushed up.
	box(Vector3(6.25, 2.12, 6.03), Vector3(1.14, 0.34, 0.06), "shutter", WHITE, {"leave": ""})
	_grille(Vector3(9.3, 1.65, 6.1), 3.0, 1.3)
	wall(Vector2(4.6, 10.0), Vector2(11.4, 10.0), 0, 3.2, 0.16, "plaster", "tiles", inside, Color(0.86, 0.9, 0.88), [[1.0, 3.0, 1.1, 1.95], [4.8, 5.9, 0, 2.2]])
	_grille(Vector3(6.6, 1.525, 10.0), 2.0, 0.85)
	door("Kitchen", Vector3(9.95, 0, 10.09), 0.0, 1.1, 1, "wood", Color(0.66, 0.56, 0.46), doors, Vector2(0.14, 0))
	room = "eatery"
	# The counter with the pots, where people pointed at what they wanted.
	box(Vector3(6.5, 0.5, 9.55), Vector3(2.8, 1.0, 0.6), "wood", WOOD, {"solid": true})
	for i in 4:
		var x := 5.5 + 0.66 * i
		bar([Vector3(x, 1.0, 9.55), Vector3(x, 1.2, 9.55)], 0.21, "paint", Color(0.62, 0.64, 0.66), 10)
		if i != 2:
			bar([Vector3(x, 1.2, 9.55), Vector3(x, 1.25, 9.55), Vector3(x, 1.29, 9.55)], [0.22, 0.05, 0.03], "paint", Color(0.54, 0.56, 0.58), 10)
	for one: Array in [[Vector3(10.4, 0, 7.4), Color(0.42, 0.56, 0.62)], [Vector3(5.35, 0, 8.0), Color(0.70, 0.42, 0.34)]]:
		var at: Vector3 = one[0]
		box(at + Vector3.UP * 0.74, Vector3(0.8, 0.05, 1.2), "wood", one[1], {"leave": ""})
		for x: float in [-0.32, 0.32]:
			for z: float in [-0.5, 0.5]:
				box(at + Vector3(x, 0.36, z), Vector3(0.05, 0.72, 0.05), "wood", WOOD)
		solid(at + Vector3.UP * 0.4, Vector3(0.8, 0.8, 1.2))
		bar([at + Vector3(0.1, 0.765, 0.2), at + Vector3(0.1, 0.80, 0.2)], [0.08, 0.13], "paint", WHITE, 9)
		bar([at + Vector3(-0.15, 0.765, -0.2), at + Vector3(-0.15, 0.96, -0.2), at + Vector3(-0.15, 1.02, -0.2)], [0.035, 0.035, 0.012], "paint", Color(0.55, 0.22, 0.12), 7)
	candle(Vector3(7.72, 1.0, 9.45), 0.12)
	candles.append([Vector3(7.8, 1.6, 8.9), 0.8, 4.6])
	# A stool that fell over, and one that did not.
	bar([Vector3(8.4, 0.18, 7.6), Vector3(8.75, 0.18, 7.75)], 0.17, "paint", Color(0.72, 0.28, 0.24), 8)
	bar([Vector3(9.5, 0.0, 7.0), Vector3(9.5, 0.44, 7.0)], 0.16, "paint", Color(0.72, 0.28, 0.24), 8)
	for i in 3:
		mark(["litter", "black1", "veins"][i], Vector3([8.2, 7.6, 9.9][i], 0.035, [8.6, 7.0, 9.3][i]), Vector3.UP, 1.5, 1.5, i * 1.7)
	# The kitchen.
	box(Vector3(6.0, 0.45, 13.1), Vector3(2.6, 0.9, 0.6), "block", WHITE, {"solid": true})
	for i in 3:
		bar([Vector3(5.2 + 0.8 * i, 0.9, 13.1), Vector3(5.2 + 0.8 * i, 1.02 + 0.12 * (i % 2), 13.1)], [0.24, 0.27], "paint", [DARK, Color(0.60, 0.62, 0.64), DARK][i], 10)
	_shelf(Vector3(9.2, 0, 13.05), Vector3(1.8, 1.65, 0.6), "goods")
	for i in 3:
		lump(Vector3(4.95, 0.22, 10.7 + 0.5 * i), Vector3(0.5, 0.44, 0.44), "cloth", Color(0.84, 0.80, 0.68), 0.1)
	solid(Vector3(4.95, 0.3, 11.2), Vector3(0.6, 0.6, 1.6))
	box(Vector3(11.1, 0.4, 12.6), Vector3(0.5, 0.8, 1.2), "wood", WOOD, {"solid": true})
	candle(Vector3(11.05, 0.8, 12.6), 0.12)
	candles.append([Vector3(10.9, 1.35, 12.4), 1.6, 5.5])
	room = ""


# ---------------------------------------------------------------- the health center
## In front the room where the nurse saw people, and behind a wall the one where she worked: scripts/bagakay/health_center.gd.
func _health() -> void:
	var a := HEALTH
	var out := Color(0.80, 0.88, 0.84)
	var inside := Color(0.80, 0.90, 0.86)
	walls(a, 3.0, 0.18, "stucco", "plaster", out, inside, {"s": [[0.7, 2.3, 0.95, 2.2], [2.9, 4.0, 0, 2.2], [6.2, 8.2, 0.95, 2.2]], "w": [[2.1, 3.9, 0.75, 2.2]]})
	flat(a.grow(-0.09), 0.02, "tiles", Color(0.92, 0.98, 0.96))
	flat(a.grow(-0.09), 2.98, "plaster", Color(0.76, 0.78, 0.74), true)
	gable(a, 3.0, 4.6, true, 0.6, "roof", Color(0.72, 0.86, 0.78), "stucco", out)
	box(Vector3(33.6, 2.72, 28.18), Vector3(4.6, 0.86, 0.12), "wood", Color(0.5, 0.44, 0.4))
	mark("health", Vector3(33.6, 2.72, 28.25), Vector3.BACK, 4.2)
	mark("potnote", Vector3(32.86, 1.5, 28.1), Vector3.BACK, 0.52)
	door("Health", Vector3(31.95, 0, 28.01), 0.0, 1.1, 1, "wood", Color(0.56, 0.68, 0.64), doors)
	_grille(Vector3(30.0, 1.575, 28.01), 1.6, 1.25)
	_grille(Vector3(35.7, 1.575, 28.01), 2.0, 1.25)
	# The west window: they pulled her out through its bars. For him they are too close.
	for i in 7:
		var z := 22.72 + 0.26 * i
		var bent: float = [0.0, -0.05, -0.16, 0.0, 0.16, 0.05, 0.0][i]
		if i != 3:
			bar([Vector3(28.58, 0.75, z), Vector3(28.58 - absf(bent), 1.45, z + bent), Vector3(28.58, 2.2, z)], 0.014, "paint", DARK, 5)
	bar([Vector3(28.58, 2.2, 23.5), Vector3(28.45, 1.9, 23.45), Vector3(28.2, 1.7, 23.3)], 0.014, "paint", DARK, 5)
	solid(Vector3(28.59, 1.5, 23.5), Vector3(0.10, 1.5, 1.8))
	for i in 9:
		box(Vector3(28.05 + 0.09 * (i % 5), 0.03, 22.8 + 0.17 * i), Vector3(0.09, 0.012, 0.05 + 0.02 * (i % 3)), "glass", Color(1.5, 1.6, 1.7), {"turn": Basis(Vector3.UP, i * 1.7)})
	mark("veins", Vector3(28.5, 1.0, 22.0), Vector3.LEFT, 1.5, 1.5)
	mark("black1", Vector3(28.69, 0.5, 23.5), Vector3.RIGHT, 1.1, 0.7)
	room = "health"
	wall(Vector2(34.2, 20.68), Vector2(34.2, 27.92), 0, 3.0, 0.14, "plaster", "plaster", inside, inside, [[4.6, 5.7, 0, 2.2]])
	door("Lab", Vector3(34.13, 0, 25.83), PI / 2.0, 1.1, 1, "wood", Color(0.80, 0.84, 0.80), doors, Vector2(0.16, 0))
	# A bed pushed away from the window, a pleated screen that fell over, a desk, a cabinet, a bench to wait on.
	var iron := Color(0.78, 0.80, 0.80)
	for x: float in [30.72, 31.48]:
		for z: float in [21.0, 22.7]:
			bar([Vector3(x, 0, z), Vector3(x, 0.62, z)], 0.02, "paint", iron, 6)
	box(Vector3(31.1, 0.62, 21.85), Vector3(0.84, 0.05, 1.85), "paint", iron, {"leave": ""})
	box(Vector3(31.1, 0.71, 21.85), Vector3(0.80, 0.13, 1.80), "cloth", Color(0.88, 0.88, 0.82))
	box(Vector3(31.1, 0.82, 21.2), Vector3(0.52, 0.10, 0.32), "cloth", Color(0.94, 0.93, 0.88))
	solid(Vector3(31.1, 0.4, 21.85), Vector3(0.84, 0.8, 1.85))
	mark("black1", Vector3(31.1, 0.78, 22.3), Vector3.UP, 0.7, 0.7)
	for i in 3:
		box(Vector3(29.35 + 0.5 * i, 0.05 + 0.03 * i, 25.1 + 0.14 * i), Vector3(0.05, 0.03, 1.5), "paint", iron, {"turn": Basis(Vector3.UP, 0.3)})
	box(Vector3(29.9, 0.06, 25.25), Vector3(1.0, 0.015, 1.4), "cloth", Color(0.72, 0.82, 0.80), {"turn": Basis(Vector3.UP, 0.3)})
	box(Vector3(33.7, 0.74, 23.4), Vector3(0.78, 0.05, 1.6), "wood", WOOD, {"leave": ""})
	for z: float in [22.75, 24.05]:
		box(Vector3(33.72, 0.36, z), Vector3(0.66, 0.72, 0.36), "wood", WOOD.darkened(0.1))
	solid(Vector3(33.7, 0.4, 23.4), Vector3(0.78, 0.8, 1.6))
	candle(Vector3(33.85, 0.77, 22.85), 0.12)
	candles.append([Vector3(33.3, 1.35, 23.0), 1.7, 6.0])
	box(Vector3(33.6, 0.95, 21.0), Vector3(0.95, 1.9, 0.5), "paint", Color(0.86, 0.90, 0.90), {"solid": true})
	box(Vector3(33.6, 1.3, 21.26), Vector3(0.80, 1.0, 0.02), "glass")
	mark("redcross", Vector3(33.6, 1.62, 21.27), Vector3.BACK, 0.3)
	mark("eyes", Vector3(29.6, 1.65, 20.68), Vector3.BACK, 0.62)
	_bench(Vector3(29.75, 0, 27.55), PI)
	mark("veins", Vector3(29.5, 0.035, 23.5), Vector3.UP, 1.7, 1.7)
	mark("black1", Vector3(30.2, 0.036, 23.3), Vector3.UP, 1.5, 0.9, 0.4)
	mark("litter", Vector3(32.6, 0.035, 24.6), Vector3.UP, 1.5, 1.5, 0.7)
	# Where she worked: a long table with three glasses over a burner, an ice box, a shelf.
	box(Vector3(37.0, 0.88, 24.2), Vector3(0.74, 0.05, 2.6), "paint", iron, {"leave": ""})
	for z: float in [23.0, 25.4]:
		box(Vector3(37.0, 0.43, z), Vector3(0.66, 0.86, 0.06), "paint", iron)
	solid(Vector3(37.0, 0.46, 24.2), Vector3(0.74, 0.92, 2.6))
	for i in 3:
		var at := Vector3(37.02, 0.905, 23.6 + 0.34 * i)
		bar([at, at + Vector3(0, 0.10, 0), at + Vector3(0, 0.15, 0), at + Vector3(0, 0.24, 0)], [0.07, 0.06, 0.022, 0.022], "glass", Color(1.7, 1.9, 1.9), 9)
	bar([Vector3(37.0, 0.905, 24.9), Vector3(37.0, 1.03, 24.9)], [0.05, 0.02], "paint", Color(0.62, 0.52, 0.28), 8)
	box(Vector3(36.95, 0.93, 25.2), Vector3(0.24, 0.05, 0.32), "paper")
	box(Vector3(36.95, 0.72, 21.25), Vector3(0.8, 1.44, 0.72), "paint", Color(0.90, 0.92, 0.92), {"solid": true})
	bar([Vector3(36.52, 0.7, 21.0), Vector3(36.52, 1.1, 21.0)], 0.018, "paint", DARK, 5)
	_shelf(Vector3(35.2, 0, 20.98), Vector3(1.5, 1.65, 0.5), "goods")
	candle(Vector3(36.85, 0.905, 23.2), 0.12)
	candles.append([Vector3(36.4, 1.5, 23.5), 1.7, 5.5])
	mark("litter", Vector3(35.6, 0.035, 26.6), Vector3.UP, 1.3, 1.3)
	room = ""


# ---------------------------------------------------------------- behind the barangay hall
## It makes the light for main street. at: on the ground, at the wall. Its panel looks south.
func _generator(at: Vector3) -> void:
	var red := Color(0.62, 0.26, 0.20)
	box(at + Vector3(0, 0.07, 0), Vector3(2.5, 0.14, 1.1), "concrete", WHITE)
	box(at + Vector3(-0.35, 0.50, 0), Vector3(1.3, 0.62, 0.72), "paint", red)
	bar([at + Vector3(0.30, 0.48, 0), at + Vector3(0.72, 0.48, 0)], 0.27, "paint", Color(0.40, 0.42, 0.44), 10)
	box(at + Vector3(-0.35, 1.0, 0), Vector3(1.0, 0.3, 0.6), "paint", Color(0.74, 0.62, 0.26))
	bar([at + Vector3(-0.35, 1.15, 0.1), at + Vector3(-0.35, 1.21, 0.1)], 0.06, "rubber", WHITE, 8)
	bar([at + Vector3(-0.85, 0.75, -0.2), at + Vector3(-0.85, 1.5, -0.2), at + Vector3(-1.0, 1.62, -0.2)], 0.05, "paint", RUST, 6)
	for i in 6:
		box(at + Vector3(-0.85 + 0.2 * i, 0.5, 0.365), Vector3(0.10, 0.44, 0.02), "rubber", WHITE, {"leave": "z-"})
	# The box with the wires, on two legs, and what leads up the wall.
	for x: float in [0.72, 1.08]:
		box(at + Vector3(x, 0.55, 0.12), Vector3(0.05, 0.86, 0.05), "paint", DARK)
	box(at + Vector3(0.9, 1.25, 0.12), Vector3(0.66, 0.70, 0.22), "paint", Color(0.46, 0.52, 0.50))
	bar([at + Vector3(0.9, 1.6, 0.05), at + Vector3(0.9, 2.2, -0.4), at + Vector3(0.9, 5.4, -0.5)], 0.03, "rubber", WHITE, 5)
	bar([at + Vector3(0.4, 0.6, 0.1), at + Vector3(0.6, 0.35, 0.2), at + Vector3(0.75, 0.95, 0.15)], 0.03, "rubber", WHITE, 5)
	solid(at + Vector3(0, 0.75, 0), Vector3(2.5, 1.5, 1.0))
	for i in 2:
		bar([at + Vector3(-1.75 + 0.42 * i, 0, 0.1), at + Vector3(-1.75 + 0.42 * i, 0.5, 0.1)], 0.17, "paint", [Color(0.3, 0.42, 0.55), RUST][i], 9)
	mark("oil", at + Vector3(-0.2, 0.02, 1.1), Vector3.UP, 1.6, 1.6)
	mark("litter", at + Vector3(2.4, 0.02, 1.4), Vector3.UP, 1.6, 1.6, 0.8)
	# A tin roof over it.
	box(at + Vector3(0, 2.75, 0.55), Vector3(3.6, 0.05, 2.1), "tin", Color(0.8, 0.76, 0.7), {"turn": Basis(Vector3.RIGHT, 0.16), "leave": ""})
	for x: float in [-1.7, 1.7]:
		bar([at + Vector3(x, 0, 1.45), at + Vector3(x, 2.6, 1.45)], 0.05, "wood", WOOD, 5)
	candle(at + Vector3(-1.1, 0.14, 0.42), 0.12)
	candles.append([at + Vector3(-0.6, 1.1, 1.3), 0.9, 4.5])


# ---------------------------------------------------------------- what is shut
## A row of houses nobody gets into. side: where its front looks. title: a sign, or "".
func _shut(area: Rect2, high: float, side: String, title: String, kind := 0) -> void:
	var tint: Color = FAIR[dice.randi() % FAIR.size()]
	var c := area.get_center()
	box(Vector3(c.x, high / 2.0, c.y), Vector3(area.size.x, high, area.size.y), ["stucco", "block", "stucco", "brick"][kind % 4], tint if kind % 4 != 3 else WHITE, {"solid": true, "leave": "y-"})
	for one: Array in [[area.position, Vector2(area.end.x, area.position.y)], [area.end, Vector2(area.position.x, area.end.y)], [Vector2(area.end.x, area.position.y), area.end], [Vector2(area.position.x, area.end.y), area.position]]:
		var p: Vector2 = one[0].lerp(c, 0.04)
		var q: Vector2 = one[1].lerp(c, 0.04)
		hides.append([Vector3(p.x, 0, p.y), Vector3(q.x, 0, q.y), Vector3(q.x, high, q.y), Vector3(p.x, high, p.y)])
	if kind % 2 == 0:
		gable(area, high, high + 1.7, area.size.x > area.size.y, 0.5, "roof", [WHITE, ROOF_RED, Color(0.72, 0.86, 0.78)][dice.randi() % 3], "stucco", tint)
	else:
		box(Vector3(c.x, high + 0.12, c.y), Vector3(area.size.x + 0.5, 0.25, area.size.y + 0.5), "concrete")
	var out: Vector3 = {"n": Vector3.FORWARD, "s": Vector3.BACK, "e": Vector3.RIGHT, "w": Vector3.LEFT}[side]
	var right := Vector3(out.z, 0, -out.x)
	var long := area.size.x if absf(out.z) > 0.5 else area.size.y
	var front := Vector3(c.x, 0, c.y) + out * (area.size.y if absf(out.z) > 0.5 else area.size.x) / 2.0
	var turn := Basis(right, Vector3.UP, out)
	var many := maxi(1, int(long / 3.4))
	var each := long / many
	for i in many:
		var at := front + right * (-long / 2.0 + each * (i + 0.5))
		if title and i != many - 1 or title and many == 1:
			box(at + Vector3.UP * 1.3 + out * 0.03, Vector3(each * 0.84, 2.6, 0.06), "shutter", Color(0.86, 0.88, 0.86).darkened(dice.randf_range(0, 0.25)), {"turn": turn})
		elif i == many - 1 or i == 0 and not title:
			box(at + Vector3.UP * 1.05 + out * 0.03, Vector3(1.0, 2.1, 0.08), "wood", [Color(0.6, 0.45, 0.35), Color(0.45, 0.55, 0.5), Color(0.5, 0.42, 0.40)][dice.randi() % 3], {"turn": turn})
			box(at + Vector3.UP * 2.15 + out * 0.03, Vector3(1.2, 0.12, 0.12), "concrete", WHITE, {"turn": turn})
		else:
			mark("window", at + Vector3.UP * 1.5 + out * 0.03, out, 1.2, 1.35)
			if dice.randf() < 0.4:
				for k in 3:
					box(at + Vector3.UP * (1.1 + 0.4 * k) + out * 0.07, Vector3(1.5, 0.18, 0.04), "wood", Color(0.75, 0.6, 0.48), {"turn": turn * Basis(Vector3.BACK, dice.randf_range(-0.15, 0.15)), "leave": ""})
		if high > 4.4:
			mark("window_lit" if dice.randf() < 0.05 else "window", at + Vector3.UP * 4.3 + out * 0.02, out, 1.15, 1.3, 0.0, 0.0)
	if title:
		box(front + Vector3.UP * 3.05 + out * 0.08, Vector3(minf(long * 0.92, 6.4), 0.95, 0.12), "wood", Color(0.5, 0.44, 0.4), {"turn": turn})
		mark(title, front + Vector3.UP * 3.05 + out * 0.15, out, minf(long * 0.86, 4.2))
	if title or dice.randf() < 0.5:
		box(front + Vector3.UP * 2.66 + out * 0.6, Vector3(long * 0.96, 0.05, 1.3), "tin", tint.lightened(0.1), {"turn": turn * Basis(Vector3.RIGHT, 0.22), "leave": ""})


func _closed_fronts() -> void:
	# Main street, south side.
	_shut(Rect2(-58.5, 6, 7, 9), 5.6, "n", "bakery", 0)
	_shut(Rect2(-51, 6, 7.4, 8), 3.8, "n", "barber", 1)
	_shut(Rect2(-18.5, 6, 11.5, 7.5), 5.8, "n", "hall", 2)
	_shut(Rect2(-6.5, 6, 7.5, 7), 3.6, "n", "sari", 0)
	_shut(Rect2(11.8, 6, 6.7, 8), 3.8, "n", "pharmacy", 1)
	_shut(Rect2(45, 6, 7.4, 9), 3.8, "n", "repair", 1)
	_shut(Rect2(52.8, 6, 6.5, 10), 5.8, "n", "", 0)
	# South street, north side.
	_shut(Rect2(-58.5, 19.5, 9, 8.6), 3.4, "s", "", 0)
	_shut(Rect2(-48.5, 20, 10, 8), 5.6, "s", "", 2)
	_shut(Rect2(-37.5, 20.4, 9, 7.6), 3.4, "s", "", 0)
	# Here stands the health center. The dice must fall as before, or the whole town would look different.
	var kept := [faces, solids, hides, blocks_light]
	faces = {}
	solids = []
	hides = []
	_shut(HEALTH, 3.4, "s", "", 2)
	faces = kept[0]
	solids = kept[1]
	hides = kept[2]
	blocks_light = kept[3]
	_shut(Rect2(38.5, 20.5, 9.5, 7.6), 5.6, "s", "", 1)
	_shut(Rect2(49, 20, 10, 8), 3.4, "s", "", 0)
	_shut(Rect2(-18.4, 17, 7.4, 11), 5.4, "s", "", 3)
	# Its south side.
	for i in 10:
		var x := -60.0 + 12.0 * i
		if absf(absf(x + 5.5) - 23.0) < 2.0:
			continue
		_shut(Rect2(x, 37.8, 11.2, 7), [3.4, 5.6, 3.6, 5.8][i % 4], "n", ["", "", "eatery", "", "", "repair", "", "", "bakery", ""][i], i)
	# Behind the park and the school.
	for i in 3:
		_shut(Rect2(-18.4 + 12.4 * i, -47.5, 11.9, 6.6), [5.6, 3.8, 5.8][i], "s", "", i)
	# The alleys between the houses are shut off.
	for gap: Array in [[Vector2(-49.4, 24), 0.9], [Vector2(-43.6, 15.4), 0.0], [Vector2(-38, 24), 1.0], [Vector2(38, 24), 1.0], [Vector2(48.5, 24), 1.0], [Vector2(44.0, 7), 2.0], [Vector2(-43.3, 7), 0.6]]:
		if gap[1] > 0.0:
			box(Vector3(gap[0].x, 1.2, gap[0].y), Vector3(gap[1] + 0.3, 2.4, 0.12), "tin", Color(0.8, 0.76, 0.7), {"solid": true})
	for one: Array in [[-28.2, 17.0, 20.4], [-58.4, 15, 19.5], [28.6, 18, 20.5], [58.8, 16, 20], [-18.4, 13.5, 17.0], [18.0, 14, 18.0]]:
		box(Vector3(one[0], 1.2, (one[1] + one[2]) / 2.0), Vector3(0.12, 2.4, one[2] - one[1]), "tin", Color(0.8, 0.76, 0.7), {"solid": true})
	box(Vector3(17.7, 1.2, 27.9), Vector3(1.5, 2.4, 0.12), "tin", Color(0.72, 0.78, 0.74), {"solid": true})
	box(Vector3(-10.0, 1.2, 27.9), Vector3(2.0, 2.4, 0.12), "tin", Color(0.72, 0.78, 0.74), {"solid": true})
	# The yard between: laundry nobody took in, a well, a tree.
	_tree(Vector3(-13.5, 0, 15.2), 4.6)
	_tree(Vector3(5.6, 0, 16.6), 4.2)
	for z: float in [14.6]:
		bar([Vector3(5.2, 0, z), Vector3(5.2, 2.0, z)], 0.04, "wood", WOOD, 5)
		bar([Vector3(11.4, 0, z), Vector3(11.4, 2.0, z)], 0.04, "wood", WOOD, 5)
		bar([Vector3(5.2, 1.95, z), Vector3(8.3, 1.8, z), Vector3(11.4, 1.95, z)], 0.008, "rubber", WHITE, 4)
		opaque = false
		for i in 4:
			for back: bool in [false, true]:
				var x := 6.4 + 1.25 * i
				var p := [Vector3(x - 0.42, 0.85 + 0.1 * (i % 2), z + 0.06), Vector3(x + 0.42, 0.9, z - 0.05), Vector3(x + 0.42, 1.83, z), Vector3(x - 0.42, 1.83, z)]
				if back:
					p = [p[1], p[0], p[3], p[2]]
				face(p[0], p[1], p[2], p[3], "cloth", [Color(0.82, 0.8, 0.76), Color(0.5, 0.58, 0.7), Color(0.68, 0.42, 0.4), Color(0.78, 0.76, 0.6)][i])
		opaque = true
	bar([Vector3(-3.5, 0, 14.2), Vector3(-3.5, 0.8, 14.2)], 0.55, "stone", WHITE, 9)
	solid(Vector3(-3.5, 0.4, 14.2), Vector3(1.0, 0.8, 1.0))


# ---------------------------------------------------------------- where the town ends
func _edges() -> void:
	# Main street: a bus across it in the west, the gate of the town in the east.
	_bus(Vector3(-57.6, 0, 0), PI / 2.0 + 0.12)
	_rubble(Vector3(-57.5, 0, -5.2), 1.6)
	_rubble(Vector3(-57.6, 0, 5.3), 1.4)
	for z: float in [-5.0, 5.0]:
		box(Vector3(59.2, 2.6, z), Vector3(0.7, 5.2, 0.7), "concrete", WHITE, {"solid": true})
	box(Vector3(59.2, 5.0, 0), Vector3(0.4, 1.7, 10.7), "concrete")
	mark("welcome", Vector3(58.98, 5.0, 0), Vector3.LEFT, 7.0)
	mark("welcome", Vector3(59.42, 5.0, 0), Vector3.RIGHT, 7.0)
	for i in 4:
		box(Vector3(61.4, 0.45, -4.2 + 2.8 * i), Vector3(0.6, 0.9, 2.3), "concrete", WHITE, {"solid": true, "turn": Basis(Vector3.UP, 0.06 * (i - 1.5))})
	solid(Vector3(61.6, 2, 0), Vector3(0.4, 4, 13))
	for z: float in [-5.8, 5.8]:
		solid(Vector3(60.2, 2, z), Vector3(3, 4, 0.6))
	# South street and the two that cross.
	_jeepney(Vector3(-58.4, 0, 33), PI / 2.0 - 0.1, Color(0.62, 0.30, 0.24))
	_jeepney(Vector3(58.6, 0, 33.2), PI / 2.0 + 0.1, Color(0.32, 0.46, 0.62))
	for x: float in [-59.4, 59.4]:
		for z: float in [30.0, 36.4]:
			_rubble(Vector3(x, 0, z), 1.7)
		solid(Vector3(x * 1.01, 1.5, 33), Vector3(0.5, 3, 9))
	for side: float in [-1.0, 1.0]:
		var x := 23.0 * side
		for z: float in [-43.5, 40.5]:
			for i in 3:
				_rubble(Vector3(x - 2.8 + 2.8 * i, 0, z + 0.4 * (i % 2)), 2.0 + 0.3 * (i % 2))
			solid(Vector3(x, 1.6, z), Vector3(9.4, 3.2, 1.2))
		_shut(Rect2(x - 5, -52, 10, 7), 5.6, "s", "", 1)
		_shut(Rect2(x - 5, 42, 10, 7), 5.6, "n", "", 2)
	for one: Array in [[Vector3(-27.2, 1.5, -41), Vector3(0.6, 3, 7)], [Vector3(27.4, 1.5, -44), Vector3(0.6, 3, 7)], [Vector3(-18.8, 1.5, -43), Vector3(0.5, 3, 6)], [Vector3(18.9, 1.5, -43), Vector3(0.5, 3, 6)], [Vector3(-17.9, 1.5, 38.6), Vector3(0.5, 3, 4)], [Vector3(-28.1, 1.5, 38.6), Vector3(0.5, 3, 4)], [Vector3(17.9, 1.5, 38.6), Vector3(0.5, 3, 4)], [Vector3(28.1, 1.5, 38.6), Vector3(0.5, 3, 4)]]:
		box(one[0], one[1], "block", Color(0.85, 0.85, 0.8), {"solid": true})
	# Whatever is still open.
	for one: Array in [[Vector3(0, 2, -40.6), Vector3(37, 4, 0.3)], [Vector3(-60.4, 2, 0), Vector3(0.4, 4, 100)], [Vector3(62.4, 2, 0), Vector3(0.4, 4, 100)], [Vector3(0, 2, 38.0), Vector3(125, 4, 0.3)]]:
		solid(one[0], one[1])


func _rubble(at: Vector3, size: float) -> void:
	lump(at + Vector3(0, 0.1, 0), Vector3(1.0, 0.55, 0.85) * size, "concrete", Color(0.72, 0.70, 0.66), 0.3, 7, 4)
	for i in 4:
		var turn := Basis(Vector3(dice.randf_range(-1, 1), 1, dice.randf_range(-1, 1)).normalized(), dice.randf_range(0, 3))
		box(at + Vector3(dice.randf_range(-0.8, 0.8), dice.randf_range(0.2, 0.5), dice.randf_range(-0.7, 0.7)) * size, Vector3(dice.randf_range(0.4, 1.0), 0.18, dice.randf_range(0.3, 0.7)), ["block", "concrete", "brick"][i % 3], WHITE, {"turn": turn, "leave": ""})
	solid(at + Vector3(0, 0.6, 0), Vector3(1.7, 1.2, 1.4) * size)


# ---------------------------------------------------------------- what was left in the streets
func _wheels(at: Vector3, way: Basis, spots: Array, wide: float) -> void:
	for spot: Vector3 in spots:
		var p := at + way * spot
		var side := way * Vector3(signf(spot.x) * 0.11, 0, 0)
		bar([p - side, p + side], wide, "rubber", WHITE, 9)
		bar([p + side * 0.9, p + side * 1.12], wide * 0.5, "paint", Color(0.55, 0.52, 0.48), 7)


## Its nose looks to -z before it is turned.
func _jeepney(at: Vector3, turn: float, tint: Color) -> void:
	var way := Basis(Vector3.UP, turn)
	var put := func(p: Vector3, size: Vector3, stuff: String, color: Color, more := {}) -> void: box(at + way * p, size, stuff, color, {"turn": way, "leave": ""}.merged(more, true))
	put.call(Vector3(0, 0.85, 0.7), Vector3(1.8, 0.7, 3.6), "paint", tint)
	put.call(Vector3(0, 2.05, 0.6), Vector3(1.9, 0.12, 4.1), "paint", tint.lightened(0.15))
	put.call(Vector3(0, 0.85, -1.65), Vector3(1.35, 0.62, 1.2), "paint", tint.lightened(0.05))
	put.call(Vector3(0, 0.88, -2.28), Vector3(1.0, 0.5, 0.06), "paint", Color(0.72, 0.72, 0.68))
	for x: float in [-0.86, 0.86]:
		put.call(Vector3(x, 0.62, -1.7), Vector3(0.36, 0.14, 1.3), "paint", tint.darkened(0.3))
		for z: float in [-1.1, 0.2, 1.4, 2.4]:
			put.call(Vector3(x, 1.6, z), Vector3(0.07, 0.85, 0.07), "paint", Color(0.72, 0.72, 0.68))
		put.call(Vector3(x * 0.98, 1.3, 0.8), Vector3(0.04, 0.22, 3.2), "paint", Color(0.78, 0.62, 0.22))
		put.call(Vector3(x * 0.72, 0.98, -2.27), Vector3(0.22, 0.22, 0.08), "glass", Color(2.2, 2.2, 2.0))
		put.call(Vector3(x * 0.62, 0.95, 0.9), Vector3(0.42, 0.12, 3.0), "cloth", Color(0.42, 0.24, 0.2))
	put.call(Vector3(0, 1.62, -1.08), Vector3(1.66, 0.72, 0.03), "glass", Color(1.5, 1.6, 1.6))
	put.call(Vector3(0, 0.45, -2.4), Vector3(1.7, 0.16, 0.12), "paint", Color(0.7, 0.7, 0.66))
	put.call(Vector3(0, 2.2, 1.0), Vector3(1.2, 0.3, 1.2), "wood", Color(0.7, 0.55, 0.4), {"turn": way * Basis(Vector3.UP, 0.3)})
	mark("jeep", at + way * Vector3(0, 2.05, -1.46), way * Vector3.FORWARD, 1.5)
	_wheels(at, way, [Vector3(-0.8, 0.36, -1.7), Vector3(0.8, 0.36, -1.7), Vector3(-0.8, 0.36, 1.6), Vector3(0.8, 0.36, 1.6)], 0.36)
	solid(at + way * Vector3(0, 1.0, 0.1), Vector3(1.9, 2.1, 4.9), way)


func _tricycle(at: Vector3, turn: float, tint: Color) -> void:
	var way := Basis(Vector3.UP, turn)
	var put := func(p: Vector3, size: Vector3, stuff: String, color: Color) -> void: box(at + way * p, size, stuff, color, {"turn": way, "leave": ""})
	put.call(Vector3(0.55, 0.62, 0.1), Vector3(0.95, 0.65, 1.3), "paint", tint)
	put.call(Vector3(0.45, 1.72, 0.1), Vector3(1.4, 0.06, 1.6), "tin", tint.lightened(0.2))
	for x: float in [0.12, 0.98]:
		for z: float in [-0.5, 0.7]:
			put.call(Vector3(x, 1.3, z), Vector3(0.04, 0.84, 0.04), "paint", Color(0.7, 0.7, 0.66))
	put.call(Vector3(-0.45, 0.62, 0.0), Vector3(0.22, 0.3, 0.9), "paint", DARK)
	put.call(Vector3(-0.45, 0.82, 0.25), Vector3(0.24, 0.10, 0.6), "cloth", Color(0.2, 0.18, 0.18))
	put.call(Vector3(-0.45, 1.05, -0.55), Vector3(0.66, 0.05, 0.05), "rubber", WHITE)
	_wheels(at, way, [Vector3(-0.45, 0.28, -0.75), Vector3(-0.45, 0.28, 0.65), Vector3(1.05, 0.25, 0.2)], 0.28)
	solid(at + way * Vector3(0.3, 0.8, 0), Vector3(1.8, 1.7, 1.9), way)


func _car(at: Vector3, turn: float, tint: Color) -> void:
	var way := Basis(Vector3.UP, turn)
	var put := func(p: Vector3, size: Vector3, stuff: String, color: Color) -> void: box(at + way * p, size, stuff, color, {"turn": way, "leave": ""})
	put.call(Vector3(0, 0.62, 0), Vector3(1.62, 0.52, 4.0), "paint", tint)
	put.call(Vector3(0, 1.08, 0.25), Vector3(1.42, 0.46, 1.9), "glass", Color(1.4, 1.5, 1.5))
	put.call(Vector3(0, 1.34, 0.25), Vector3(1.40, 0.07, 1.8), "paint", tint)
	for z: float in [-0.7, 0.28, 1.2]:
		for x: float in [-0.7, 0.7]:
			put.call(Vector3(x, 1.1, z), Vector3(0.06, 0.5, 0.08), "paint", tint)
	for z: float in [-2.02, 2.02]:
		put.call(Vector3(0, 0.46, z), Vector3(1.6, 0.14, 0.1), "paint", Color(0.66, 0.66, 0.64))
	_wheels(at, way, [Vector3(-0.74, 0.31, -1.25), Vector3(0.74, 0.31, -1.25), Vector3(-0.74, 0.31, 1.25), Vector3(0.74, 0.31, 1.25)], 0.31)
	solid(at + way * Vector3(0, 0.7, 0), Vector3(1.7, 1.4, 4.1), way)


func _bus(at: Vector3, turn: float) -> void:
	var way := Basis(Vector3.UP, turn) * Basis()
	way = Basis(Vector3.UP, turn - PI / 2.0)
	var put := func(p: Vector3, size: Vector3, stuff: String, color: Color) -> void: box(at + way * p, size, stuff, color, {"turn": way, "leave": ""})
	put.call(Vector3(0, 0.95, 0), Vector3(2.4, 1.1, 9.4), "paint", Color(0.78, 0.70, 0.46))
	put.call(Vector3(0, 1.95, 0), Vector3(2.3, 0.9, 9.2), "glass", Color(1.3, 1.4, 1.4))
	put.call(Vector3(0, 2.55, 0), Vector3(2.4, 0.35, 9.4), "paint", Color(0.70, 0.32, 0.24))
	for x: float in [-1.17, 1.17]:
		for i in 7:
			put.call(Vector3(x, 1.95, -4.4 + 1.46 * i), Vector3(0.05, 0.95, 0.16), "paint", Color(0.78, 0.70, 0.46))
	mark("bus", at + way * Vector3(1.21, 2.55, 0), way * Vector3.RIGHT, 1.9)
	_wheels(at, way, [Vector3(-1.1, 0.45, -3), Vector3(1.1, 0.45, -3), Vector3(-1.1, 0.45, 2.9), Vector3(1.1, 0.45, 2.9)], 0.45)
	solid(at + Vector3(0, 1.4, 0), Vector3(2.6, 2.8, 9.6), way)


func _post(at: Vector3) -> void:
	bar([at, at + Vector3(0, 7.6, 0)], [0.15, 0.11], "wood", Color(0.52, 0.48, 0.44), 6)
	box(at + Vector3(0, 7.0, 0), Vector3(0.1, 0.1, 1.7), "wood", Color(0.5, 0.46, 0.42), {"leave": ""})
	solid(at + Vector3(0, 1.2, 0), Vector3(0.34, 2.4, 0.34))


func _streets() -> void:
	_jeepney(Vector3(-12.5, 0, 2.0), -1.9, Color(0.28, 0.48, 0.42))
	_jeepney(Vector3(10.5, 0, 33.8), 1.45, Color(0.70, 0.56, 0.26))
	_tricycle(Vector3(48.5, 0, 2.6), 1.1, Color(0.30, 0.46, 0.62))
	_tricycle(Vector3(-24.4, 0, -13.5), 0.4, Color(0.62, 0.30, 0.26))
	_tricycle(Vector3(-41, 0, -2.6), 2.4, Color(0.66, 0.60, 0.28))
	_tricycle(Vector3(-6.5, 0, 33.2), -0.8, Color(0.30, 0.50, 0.40))
	_car(Vector3(12.8, 0, -1.4), 1.75, Color(0.58, 0.60, 0.62))
	_car(Vector3(21.6, 0, 14), 0.12, Color(0.50, 0.28, 0.24))
	_car(Vector3(-36.5, 0, 1.6), 1.3, Color(0.36, 0.42, 0.50))
	_car(Vector3(24.4, 0, -22), 0.5, Color(0.62, 0.58, 0.46))
	_car(Vector3(-24.6, 0, 20), -0.2, Color(0.40, 0.46, 0.40))
	_car(Vector3(37, 0, 32.4), 1.5, Color(0.52, 0.52, 0.54))
	_car(Vector3(-39, 0, 34), 1.8, Color(0.60, 0.34, 0.28))
	for spot: Array in [[4, -3.2, 0.8], [-20.6, 3.2, 1.0], [26.2, 3.6, 0.9], [-29.2, -3.4, 0.7], [-48, 3.2, 0.9], [21, -34, 1.1], [-22, -36, 1.2], [20.8, 27.4, 0.9], [-21, 31, 1.0], [46, 34.8, 0.9], [-50, 31.4, 0.8]]:
		_rubble(Vector3(spot[0], 0, spot[1]), spot[2])
	# Things people carried out and dropped.
	for i in 10:
		var at := Vector3([40, 43.6, 17.5, 7.5, -5, -17, -31.6, -45.5, 2.5, 30][i], 0, [-2.8, 3.0, 2.6, 2.8, -2.6, -2.8, 3.0, -2.2, 34.6, 31.2][i])
		_crate(at, 0.42 + 0.12 * (i % 3), i * 0.9)
		mark("litter", at + Vector3(0.9, 0.02, 0.3), Vector3.UP, 1.7, 1.7, i * 0.7)
	for i in 26:
		var on_main := i % 2 == 0
		var x := -54.0 + 4.3 * i
		var z := dice.randf_range(-3.4, 3.4) if on_main else dice.randf_range(30.6, 35.4)
		mark(["litter", "black1", "veins", "oil", "litter", "blood", "veins"][i % 7], Vector3(x, 0.021 + 0.0007 * (i % 5), z), Vector3.UP, dice.randf_range(1.3, 2.4), 0.0, i * 1.9)
	for x: float in [-23.0, 23.0]:
		for i in 7:
			mark(["veins", "litter", "black1"][i % 3], Vector3(x + dice.randf_range(-2, 2), 0.021, [-38, -30, -24, -14, 10, 18, 24][i]), Vector3.UP, 1.9, 0.0, i * 1.3)
	# Bricks and paper everywhere.
	for i in 90:
		var x := dice.randf_range(-55, 56)
		var z: float = [dice.randf_range(-3.6, 3.6), dice.randf_range(30.4, 35.6)][i % 2]
		var size := dice.randf_range(0.07, 0.2)
		box(Vector3(x, size * 0.3, z), Vector3(size * 1.5, size * 0.6, size), ["brick", "concrete", "wood"][i % 3], WHITE, {"turn": Basis(Vector3.UP, i * 1.1)})
	# The wires over the streets, most of them still up.
	var posts := []
	for i in 9:
		posts.append(Vector3(-52.0 + 13.0 * i + (0.0 if i != 5 else 0.6), 0, 4.8))
	for i in posts.size():
		_post(posts[i])
		# A lamp over the street. They shine once the generator runs: assets/bagakay/daylight.gdshaderinc.
		bar([posts[i] + Vector3(0, 5.5, 0), posts[i] + Vector3(0, 5.95, -0.8), posts[i] + Vector3(0, 5.95, -1.5)], 0.035, "paint", DARK, 5)
		bar([posts[i] + Vector3(0, 6.02, -1.5), posts[i] + Vector3(0, 5.94, -1.5), posts[i] + Vector3(0, 5.78, -1.5)], [0.05, 0.10, 0.24], "paint", Color(0.40, 0.46, 0.44), 9, false)
		if i == 0:
			continue
		for z: float in [-0.7, 0.0, 0.7]:
			var a: Vector3 = posts[i - 1] + Vector3(0, 7.1, z)
			var b: Vector3 = posts[i] + Vector3(0, 7.1, z)
			if i == 4 and z == 0.7:
				bar([a, a.lerp(b, 0.3) - Vector3.UP * 2.0, a.lerp(b, 0.45) - Vector3.UP * 6.4, a.lerp(b, 0.62) - Vector3.UP * 7.07], 0.016, "rubber", WHITE, 3, false)
			else:
				bar([a, a.lerp(b, 0.25) - Vector3.UP * 0.5, a.lerp(b, 0.5) - Vector3.UP * 0.68, a.lerp(b, 0.75) - Vector3.UP * 0.5, b], 0.016, "rubber", WHITE, 3, false)
	for x: float in [-44.0, -14.0, 16.0, 42.0]:
		_post(Vector3(x, 0, 29.2))
	for x: float in [-19.4, 27.0]:
		for z: float in [-14.0, -34.0]:
			_lamp_post(Vector3(x, 0, z))
