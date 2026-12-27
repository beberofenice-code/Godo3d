extends SceneTree
## Builds the places of the October 1988 clip, scenes/clip/october_sets.scn: the ward, the hallway, the operating theatre, the
## cellar and a road in the morning.
##   godot --headless --path . -s tools/build_october_sets.gd
## The beds, the operating table, the lamps and the gas cart are the ones of the game, clean and whole. Everything of one
## place with the same picture on it becomes one mesh, so that a phone has little to draw. Each place has its own middle:
## bed 7, the start of the hallway, the drain under the table, the pool, and the spot on the road where the camera waits.

const OUT := "res://scenes/clip/october_sets.scn"
const PICTURES := "res://assets/textures/%s.png"
const WARD_MIDDLE := Vector3(20, 4, -8.3)
const DRAIN := Vector3(22, 8, -8.2)

const CREAM := Color(0.90, 0.86, 0.74)
const GREEN := Color(0.50, 0.68, 0.60)
const DEEP_GREEN := Color(0.24, 0.38, 0.34)
const WHITE := Color(0.90, 0.91, 0.88)
const LINEN := Color(0.93, 0.93, 0.90)
const BLANKET := Color(0.40, 0.55, 0.66)
const ENAMEL := Color(0.86, 0.88, 0.85)
const STEEL := Color(0.66, 0.70, 0.72)
const RUBBER := Color(0.10, 0.11, 0.12)
const WOOD := Color(0.42, 0.29, 0.19)

var _groups := {}
var _out := Node3D.new()
var _dice := RandomNumberGenerator.new()


func _initialize() -> void:
	await process_frame
	_out.name = "Sets"
	_dice.seed = 1988
	await _ward()
	_hallway()
	_gurney()
	await _theatre()
	_cellar()
	_road()
	var scene := PackedScene.new()
	scene.pack(_out)
	DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
	print("saved: ", ResourceSaver.save(scene, OUT, ResourceSaver.FLAG_COMPRESS))
	_out.free()
	quit()


# ---------------------------------------------------------------- the places
func _ward() -> void:
	# The room, without the wall behind the camera.
	_box(Vector3(2.5, -0.05, -3.2), Vector3(18, 0.1, 8.8), Color(0.74, 0.78, 0.68), 0.45, 0.0, "oc_floor", 2.0)
	_box(Vector3(2.5, 3.25, -3.2), Vector3(18, 0.1, 8.8), Color(0.86, 0.85, 0.79), 0.95, 0.0, "oc_plaster", 3.0)
	for wall: Array in [[Vector3(2.5, 0, 1.20), Vector3(18, 0, 0.1)], [Vector3(-5.9, 0, -3.2), Vector3(0.1, 0, 8.8)], [Vector3(11.2, 0, -3.2), Vector3(0.1, 0, 8.8)]]:
		_wall(wall[0], wall[1], 3.2)
	# The lamps under the ceiling, and a fan.
	for x: float in [-3.0, 1.2, 5.4]:
		_box(Vector3(x, 3.15, -2.2), Vector3(1.3, 0.08, 0.32), WHITE, 0.6)
	_fan(Vector3(3.4, 3.2, -3.0))
	var room: Node3D = await _room("res://scenes/rooms/08b_ward.tscn")
	var near := func(at: Vector3) -> bool: return at.z > -3.0 and at.x > -3.0 and at.x < 11.0
	var at := Transform3D(Basis(), -WARD_MIDDLE)
	_from(room, "Beds/RoundFrames", at, ENAMEL, 0.35, 0.1, near)
	_from(room, "Beds/RoundRusty", at, ENAMEL.darkened(0.08), 0.35, 0.1, near)
	_from(room, "Beds/MattressCores", at, LINEN.darkened(0.12), 0.9, 0.0, near)
	_from(room, "Beds/SoftMattresses", at, LINEN.darkened(0.04), 0.9, 0.0, near)
	_from(room, "Beds/SoftPillows", at, LINEN, 0.9, 0.0, near)
	_from(room, "Beds/SheetsSoft", at, BLANKET, 0.95, 0.0, near)
	_from(room, "Beds/FreshBed", at, LINEN, 0.9, 0.0, near)
	_from(room, "Beds/FreshBlanket", at, BLANKET, 0.95, 0.0, near)
	_from(room, "Beds/BedWheels", at, RUBBER, 0.7, 0.0, near)
	_from(room, "Beds/Nightstands", at, Color(0.80, 0.82, 0.76), 0.5, 0.0, near)
	_from(room, "Beds/NightstandTops", at, STEEL, 0.4, 0.3, near)
	_from(room, "Beds/NightDrawers", at, Color(0.72, 0.76, 0.70), 0.5, 0.0, near)
	_from(room, "Beds/NightKnobs", at, STEEL, 0.3, 0.5, near)
	_from(room, "Beds/NumberPlates", at, WHITE, 0.5, 0.0, near)
	_from(room, "Beds/Cards", at, Color(0.92, 0.88, 0.74), 0.9, 0.0, near)
	_from(room, "Beds/CallCords", at, Color(0.35, 0.16, 0.13), 0.8, 0.0, near)
	_from(room, "Beds/CallSockets", at, WHITE, 0.6, 0.0, near)
	room.free()
	# What somebody has brought: flowers on the nightstand, a chart on the wall, a clock.
	_flowers(Vector3(2.88, 0.63, 0.84))
	for i in 4:
		_number(Vector3(2.0 * i, 1.75, 1.132), 7 + i)
	_box(Vector3(3.0, 1.95, 1.135), Vector3(0.62, 0.86, 0.02), Color(0.93, 0.91, 0.82), 0.9)
	for i in 5:
		_box(Vector3(2.98, 2.22 - 0.13 * i, 1.122), Vector3(0.44 - 0.05 * (i % 3), 0.018, 0.006), Color(0.32, 0.42, 0.5), 0.9)
	_clock(Vector3(-2.4, 2.45, 1.14), 0.17)
	_write("Ward")
	# He sits on it. Later it lies on its side.
	_stool()
	_write("Stool")
	_box(Vector3(0, 0, 0), Vector3(0.42, 0.015, 0.27), STEEL, 0.25, 0.6)
	for side: Array in [[Vector3(0, 0.012, 0.13), Vector3(0.42, 0.024, 0.012)], [Vector3(0, 0.012, -0.13), Vector3(0.42, 0.024, 0.012)], [Vector3(0.205, 0.012, 0), Vector3(0.012, 0.024, 0.26)], [Vector3(-0.205, 0.012, 0), Vector3(0.012, 0.024, 0.26)]]:
		_box(side[0], side[1], STEEL, 0.25, 0.6)
	_tube([Vector3(-0.11, 0.035, 0.03), Vector3(-0.05, 0.035, 0.03)], 0.030, LINEN, 9)
	_tube([Vector3(0.0, 0.035, -0.03), Vector3(0.06, 0.035, -0.03)], 0.028, LINEN, 9)
	_tube([Vector3(0.12, 0.012, 0.05), Vector3(0.12, 0.085, 0.05)], 0.022, Color(0.35, 0.2, 0.1), 8)
	_write("Tray")
	# The lantern in her hand hangs from the middle of its handle.
	for i in 6:
		var a := i * PI / 5.0
		var b := (i + 1) * PI / 5.0
		if i < 5:
			_tube([Vector3(0.075 * cos(a), -0.11 + 0.10 * sin(a), 0), Vector3(0.075 * cos(b), -0.11 + 0.10 * sin(b), 0)], 0.005, STEEL, 5)
	_tube([Vector3(0, -0.13, 0), Vector3(0, -0.10, 0)], 0.040, Color(0.35, 0.12, 0.08), 9)
	_tube([Vector3(0, -0.34, 0), Vector3(0, -0.29, 0)], 0.062, Color(0.35, 0.12, 0.08), 9)
	for i in 4:
		var way := Vector3(cos(i * PI / 2.0 + 0.4), 0, sin(i * PI / 2.0 + 0.4)) * 0.055
		_tube([way + Vector3(0, -0.29, 0), way + Vector3(0, -0.13, 0)], 0.004, STEEL, 5)
	_write("Lantern")


## Along +z, 2.6 m wide. At its start are the doors the patient came through.
func _hallway() -> void:
	var far := 46.0
	_box(Vector3(0, -0.05, far / 2.0 - 3.0), Vector3(2.8, 0.1, far), Color(0.62, 0.68, 0.62), 0.3, 0.0, "oc_floor", 2.0)
	_box(Vector3(0, 2.85, far / 2.0 - 3.0), Vector3(2.8, 0.1, far), Color(0.72, 0.73, 0.70), 0.95, 0.0, "oc_plaster", 3.0)
	for x: float in [-1.35, 1.35]:
		_wall(Vector3(x, 0, far / 2.0 - 3.0), Vector3(0.1, 0, far), 2.8)
		# Rails to lean on.
		_tube([Vector3(x * 0.925, 0.92, -3.0), Vector3(x * 0.925, 0.92, far - 3.0)], 0.024, WOOD, 6)
	for i in 15:
		var z := 0.5 + 3.0 * i
		_box(Vector3(0, 2.77, z), Vector3(0.36, 0.05, 1.3), WHITE, 0.6)
	for i in 10:
		var side := -1.0 if i % 2 else 1.0
		_door(Vector3(1.295 * side, 0, 2.5 + 4.4 * i), side)
	# A bench, and boards with papers.
	for z: float in [9.0, 22.0, 35.0]:
		_box(Vector3(-1.12, 0.45, z), Vector3(0.32, 0.05, 1.7), WOOD, 0.7)
		for k: float in [-0.7, 0.7]:
			_box(Vector3(-1.12, 0.22, z + k), Vector3(0.28, 0.44, 0.05), STEEL, 0.4, 0.4)
		_box(Vector3(1.285, 1.75, z + 1.9), Vector3(0.02, 0.62, 0.9), Color(0.55, 0.42, 0.26), 0.9)
		for k in 4:
			_box(Vector3(1.27, 1.75 + 0.12 * (k % 2) - 0.06, z + 1.6 + 0.2 * k), Vector3(0.012, 0.24, 0.16), Color(0.92, 0.91, 0.84), 0.9)
	# The two leaves they came through, with round panes.
	_box(Vector3(0, 1.4, -3.05), Vector3(2.8, 2.8, 0.1), CREAM, 0.9, 0.0, "oc_plaster", 3.0)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0.56 * s, 1.05, -2.97), Vector3(1.08, 2.1, 0.06), Color(0.62, 0.70, 0.68), 0.5)
		_box(Vector3(0.56 * s, 0.16, -2.93), Vector3(1.0, 0.3, 0.02), STEEL, 0.3, 0.6)
		_box(Vector3(0.36 * s, 1.55, -2.935), Vector3(0.36, 0.44, 0.02), Color(0.03, 0.05, 0.07), 0.1)
	_write("Hallway")
	_lit()
	for i in 15:
		_box(Vector3(0, 2.735, 0.5 + 3.0 * i), Vector3(0.28, 0.02, 1.2), Color(0.92, 1.0, 0.95))
	_write("HallwayTubes")


## Its head end is at z 0, where he pushes, and the feet point the other way, +z. The mattress is 0.86 m high.
func _gurney() -> void:
	for x: float in [-0.31, 0.31]:
		_tube([Vector3(x, 0.72, 0.06), Vector3(x, 0.72, 1.96)], 0.018, STEEL, 6)
		_tube([Vector3(x, 0.30, 0.25), Vector3(x, 0.30, 1.75)], 0.016, STEEL, 6)
		_tube([Vector3(x, 0.98, 0.55), Vector3(x, 0.98, 1.55)], 0.013, STEEL, 6)
		for z: float in [0.55, 1.05, 1.55]:
			_tube([Vector3(x, 0.72, z), Vector3(x, 0.98, z)], 0.010, STEEL, 5)
		for z: float in [0.28, 1.72]:
			_tube([Vector3(x, 0.12, z), Vector3(x, 0.72, z)], 0.016, STEEL, 6)
			_wheel(Vector3(x, 0.08, z), 0.08)
	for z: float in [0.06, 0.28, 1.0, 1.72, 1.96]:
		_tube([Vector3(-0.31, 0.72, z), Vector3(0.31, 0.72, z)], 0.015, STEEL, 6)
	# The bar he holds.
	_tube([Vector3(-0.27, 0.72, 0.06), Vector3(-0.27, 0.92, -0.02), Vector3(-0.22, 0.945, -0.03), Vector3(0.22, 0.945, -0.03), Vector3(0.27, 0.92, -0.02), Vector3(0.27, 0.72, 0.06)], 0.015, STEEL, 6)
	_box(Vector3(0, 0.79, 1.01), Vector3(0.60, 0.13, 1.88), Color(0.30, 0.42, 0.42), 0.6)
	_box(Vector3(0, 0.875, 0.27), Vector3(0.46, 0.07, 0.30), LINEN, 0.9)
	# A bottle on a pole.
	_tube([Vector3(0.33, 0.72, 0.40), Vector3(0.33, 1.72, 0.40), Vector3(0.24, 1.74, 0.40)], 0.009, STEEL, 5)
	_tube([Vector3(0.24, 1.46, 0.40), Vector3(0.24, 1.69, 0.40)], 0.042, Color(0.80, 0.86, 0.82), 9)
	_tube([Vector3(0.24, 1.46, 0.40), Vector3(0.20, 1.2, 0.52), Vector3(0.22, 1.02, 0.72)], 0.004, Color(0.85, 0.86, 0.80), 4)
	_write("Gurney")
	var body := _case_14()
	_sheet(body, "res://assets/models/oc_sheet.res", false)
	_sheet(body, "res://assets/models/oc_cloth.res", true)


func _theatre() -> void:
	_box(Vector3(0, -0.05, -0.8), Vector3(7.9, 0.1, 9.9), Color(0.66, 0.80, 0.74), 0.28, 0.0, "oc_floor", 2.0)
	_box(Vector3(0, 3.85, -0.8), Vector3(7.9, 0.1, 9.9), Color(0.74, 0.77, 0.73), 0.95, 0.0, "oc_plaster", 3.0)
	for wall: Array in [[Vector3(0, 1.9, 4.05), Vector3(7.9, 3.8, 0.1)], [Vector3(0, 1.9, -5.7), Vector3(7.9, 3.8, 0.1)], [Vector3(-3.9, 1.9, -0.8), Vector3(0.1, 3.8, 9.8)], [Vector3(3.9, 1.9, -0.8), Vector3(0.1, 3.8, 9.8)]]:
		_box(wall[0], wall[1], Color(0.94, 1.0, 0.97), 0.25, 0.0, "oc_tiles", 1.2)
		_box(wall[0] * Vector3(1, 0, 1) + Vector3(0, 0.06, 0) - Vector3(signf(wall[0].x) if wall[1].x < 1.0 else 0.0, 0, signf(wall[0].z) if wall[1].z < 1.0 else 0.0) * 0.06, Vector3(wall[1].x if wall[1].x > 1.0 else 0.02, 0.12, wall[1].z if wall[1].z > 1.0 else 0.02), DEEP_GREEN, 0.5)
	var room: Node3D = await _room("res://scenes/rooms/12_surgery_suite.tscn")
	var at := Transform3D(Basis(), -DRAIN)
	var any := func(_at: Vector3) -> bool: return true
	var brass := Color(0.70, 0.60, 0.36)
	# The drain, wider than in the game, or the foot of the table would hide it. One bar is out: that is the way down.
	_tube([Vector3(0, 0.0, 0), Vector3(0, 0.008, 0)], 0.50, Color(0.008, 0.01, 0.012), 28, 1.0)
	for i in 28:
		_tube([Basis(Vector3.UP, i * TAU / 28.0) * Vector3(0.50, 0.012, 0), Basis(Vector3.UP, (i + 1) * TAU / 28.0) * Vector3(0.50, 0.012, 0)], 0.022, brass, 5, 0.35, 0.5)
	for i in 11:
		var x := -0.40 + 0.08 * i
		if i != 5:
			var long := sqrt(0.25 - x * x)
			_box(Vector3(x, 0.018, 0), Vector3(0.020, 0.016, 2.0 * long), brass.darkened(0.2), 0.4, 0.5)
	_box(Vector3(0.30, 0.018, 0.62), Vector3(0.020, 0.016, 0.46), brass.darkened(0.2), 0.4, 0.5, "", 1.0, Basis(Vector3.UP, 1.1))
	_from(room, "Table/BasePlate", at, Color(0.62, 0.67, 0.67), 0.4, 0.3, any)
	_from(room, "Table/Column", at, STEEL, 0.3, 0.4, any)
	_from(room, "Table/ColumnFolds", at, RUBBER, 0.6, 0.0, any)
	_from(room, "Table/Pedals", at, STEEL, 0.25, 0.5, any)
	_from(room, "Table/Crank", at, STEEL, 0.25, 0.5, any)
	# Level and a little lower: in the game its head end hangs down.
	var table: Node3D = room.get_node("Table")
	var top: Node3D = room.get_node("Table/Top")
	var level := Transform3D(Basis(), Vector3(0, table.to_local(top.global_position).y - 0.07, 0)) * top.global_transform.affine_inverse()
	_from(room, "Table/Top/Frame", level, STEEL, 0.3, 0.4, any)
	_from(room, "Table/Top/SideRails", level, STEEL, 0.25, 0.5, any)
	_from(room, "Table/Top/Pads", level, Color(0.17, 0.24, 0.23), 0.45, 0.0, any)
	_from(room, "Rig/Column", at, ENAMEL, 0.3, 0.1, any)
	_from(room, "Rig/Arms", at, ENAMEL, 0.3, 0.1, any)
	_from(room, "Rig/Joints", at, STEEL, 0.4, 0.4, any)
	_from(room, "Rig/Domes", at, ENAMEL, 0.3, 0.1, any)
	_from(room, "Rig/HeadRims", at, STEEL, 0.3, 0.4, any)
	_from(room, "Rig/HeadRods", at, STEEL, 0.3, 0.4, any)
	_from(room, "Rig/Reflectors", at, STEEL, 0.4, 0.4, any)
	_from(room, "GasCart/Cabinet", at, Color(0.42, 0.62, 0.66), 0.4, 0.0, any)
	_from(room, "GasCart/Trim", at, STEEL, 0.3, 0.4, any)
	_from(room, "GasCart/Pulls", at, STEEL, 0.25, 0.5, any)
	_from(room, "GasCart/Casters", at, RUBBER, 0.6, 0.0, any)
	_from(room, "Theatre/Viewer", at, ENAMEL, 0.4, 0.1, any)
	_from(room, "Theatre/ClockCase", at, RUBBER, 0.5, 0.0, any)
	_from(room, "Theatre/ClockFace", at, Color(0.95, 0.95, 0.9), 0.6, 0.0, any)
	_from(room, "Theatre/ClockMarks", at, RUBBER, 0.8, 0.0, any)
	for side: String in ["LeafNorth", "LeafSouth"]:
		_from(room, "SterileDoors/%s/Leaf" % side, at, Color(0.58, 0.70, 0.67), 0.5, 0.0, any)
		_from(room, "SterileDoors/%s/Plates" % side, at, STEEL, 0.3, 0.5, any)
		_from(room, "SterileDoors/%s/Beads" % side, at, STEEL, 0.4, 0.4, any)
		_from(room, "SterileDoors/%s/Pane" % side, at, Color(0.03, 0.05, 0.06), 0.1, 0.0, any)
	# A table with instruments at the nurse's side, and the cart with the heart monitor.
	_table(Vector3(-1.05, 0, 0.72))
	_monitor_cart(Vector3(-1.85, 0, -0.95))
	_write("Theatre")
	_lit()
	_from(room, "Rig/DeadLenses", at, Color(0.80, 0.86, 0.84), 1.0, 0.0, any)
	_tube([Vector3(0.345, 2.935, -0.205), Vector3(0.345, 2.925, -0.205)], 0.385, Color(1.0, 1.0, 0.96), 20)
	_from(room, "Theatre/ViewerPanes", at, Color(0.50, 0.62, 0.66), 1.0, 0.0, any)
	_write("TheatreLights")
	room.free()


## A tunnel along -z, 2.6 m wide and 2.5 m high. The pool is at its middle.
func _cellar() -> void:
	_box(Vector3(0, -0.05, -5.0), Vector3(2.8, 0.1, 18), Color(0.55, 0.57, 0.56), 0.5, 0.0, "la_concrete", 2.4)
	_box(Vector3(0, 2.55, -5.0), Vector3(2.8, 0.1, 18), Color(0.50, 0.50, 0.50), 1.0, 0.0, "la_concrete", 2.4)
	for x: float in [-1.35, 1.35]:
		_box(Vector3(x, 1.25, -5.0), Vector3(0.1, 2.5, 18), Color(0.62, 0.64, 0.62), 0.9, 0.0, "la_concrete", 2.4)
	_box(Vector3(0, 1.25, -13.9), Vector3(2.8, 2.5, 0.1), Color(0.4, 0.42, 0.42), 1.0, 0.0, "la_concrete", 2.4)
	for pipe: Array in [[-0.95, 2.22, 0.15, Color(0.42, 0.30, 0.22)], [-0.55, 2.32, 0.08, Color(0.36, 0.40, 0.38)], [0.92, 2.18, 0.19, Color(0.30, 0.36, 0.36)], [1.16, 1.70, 0.07, Color(0.48, 0.33, 0.22)], [-1.20, 0.62, 0.09, Color(0.34, 0.38, 0.37)], [-1.20, 0.38, 0.06, Color(0.46, 0.32, 0.22)]]:
		_tube([Vector3(pipe[0], pipe[1], 4.0), Vector3(pipe[0], pipe[1], -13.9)], pipe[2], pipe[3], 9)
		for i in 9:
			var z := 3.2 - 2.0 * i + 0.4 * sin(i * 2.3)
			_tube([Vector3(pipe[0], pipe[1], z), Vector3(pipe[0], pipe[1], z - 0.09)], pipe[2] * 1.22, pipe[3].darkened(0.25), 9)
	# From the operating theatre, two floors up: the drain comes down here.
	_tube([Vector3(0.05, 2.55, -4.2), Vector3(0.05, 2.02, -4.2)], 0.16, Color(0.40, 0.29, 0.21), 10)
	_tube([Vector3(0.05, 2.08, -4.2), Vector3(0.05, 1.98, -4.2)], 0.20, Color(0.30, 0.21, 0.16), 10)
	for i in 6:
		var z := 2.0 - 2.7 * i
		_box(Vector3(0, 2.46, z), Vector3(2.7, 0.12, 0.16), Color(0.30, 0.31, 0.31), 1.0)
	_wheel_valve(Vector3(1.04, 1.30, -1.6))
	_write("Cellar")


## Along -z, into the sun. The camera waits at the middle.
func _road() -> void:
	var asphalt := Color(0.235, 0.225, 0.235)
	_box(Vector3(0, -0.10, -190), Vector3(7.4, 0.1, 620), asphalt, 0.85)
	for z in range(110, -480, -9):
		_box(Vector3(0, -0.047, z), Vector3(0.16, 0.01, 4.0), Color(0.86, 0.80, 0.62), 0.8)
	for x: float in [-3.35, 3.35]:
		_box(Vector3(x, -0.047, -190), Vector3(0.12, 0.01, 620), Color(0.80, 0.78, 0.70), 0.8)
		_box(Vector3(x * 1.40, -0.115, -190), Vector3(2.6, 0.1, 620), Color(0.36, 0.30, 0.22), 1.0)
	# Rice fields on both sides, with paths and water that shows the sky.
	for x: float in [-1.0, 1.0]:
		for i in 26:
			var z := 100.0 - 22.0 * i
			var wide := 34.0
			var field: Color = [Color(0.30, 0.36, 0.16), Color(0.36, 0.38, 0.17), Color(0.26, 0.33, 0.17), Color(0.40, 0.37, 0.20)][_dice.randi_range(0, 3)]
			_box(Vector3(x * (5.8 + wide / 2.0), -0.42 + _dice.randf_range(-0.04, 0.04), z), Vector3(wide, 0.3, 20.6), field, 0.95)
			_box(Vector3(x * (41.5 + wide), -0.42, z), Vector3(wide * 2.0, 0.3, 21.0), field.darkened(0.12), 0.95)
	_box(Vector3(0, -0.72, -190), Vector3(1100, 0.3, 700), Color(0.52, 0.42, 0.33), 0.35)
	# Poles with wires, palms, and a few houses far off.
	for i in 14:
		var z := 70.0 - 40.0 * i
		_tube([Vector3(6.3, -0.4, z), Vector3(6.3, 7.6, z)], 0.11, Color(0.20, 0.16, 0.13), 6)
		_box(Vector3(6.3, 7.0, z), Vector3(1.7, 0.10, 0.10), Color(0.20, 0.16, 0.13), 1.0)
		for x: float in [-0.75, 0.75]:
			var wire: Array[Vector3] = []
			for k in 7:
				var u := k / 6.0
				wire.append(Vector3(6.3 + x, 7.08 - 1.1 * 4.0 * u * (1.0 - u), z - 40.0 * u))
			_tube(wire, 0.014, Color(0.10, 0.09, 0.09), 3)
	for i in 46:
		var side := -1.0 if _dice.randf() < 0.6 else 1.0
		var away := _dice.randf_range(9.0, 60.0)
		_palm(Vector3(side * away, -0.4, _dice.randf_range(70.0, -430.0)), _dice.randf_range(5.0, 9.5))
	for i in 9:
		var at := Vector3((-1.0 if i % 2 else 1.0) * _dice.randf_range(26.0, 62.0), -0.4, 30.0 - 45.0 * i)
		_house(at, _dice.randf_range(-0.5, 0.5))
	# Hills all along the sky.
	for layer in 2:
		var far := 420.0 - 70.0 * layer
		var color := Color(0.33, 0.27, 0.33).lerp(Color(0.24, 0.20, 0.24), layer)
		var points: Array[Vector3] = []
		for k in 61:
			var u := k / 60.0
			var x := lerpf(-420.0, 420.0, u)
			var high := 9.0 + 24.0 * absf(sin(u * 7.0 + layer * 2.0)) + 9.0 * absf(sin(u * 23.0 + layer)) - 7.0 * layer
			# Low where the sun comes up.
			high *= smoothstep(0.0, 95.0, absf(x - 6.0)) * 0.85 + 0.15
			points.append(Vector3(x, high, -far + absf(x) * 0.22))
		for k in 60:
			_face([points[k], points[k + 1], points[k + 1] * Vector3(1, 0, 1) - Vector3(0, 3, 0), points[k] * Vector3(1, 0, 1) - Vector3(0, 3, 0)], color, 1.0)
	_write("Road")
	_escape()
	_night_growth()


# ---------------------------------------------------------------- pieces
## Green below, cream above, with a white line between them.
func _wall(at: Vector3, size: Vector3, high: float) -> void:
	var low := 1.32
	_box(at + Vector3(0, low / 2.0, 0), size + Vector3(0, low, 0), GREEN, 0.5, 0.0, "oc_plaster", 3.0)
	_box(at + Vector3(0, (high + low) / 2.0, 0), size + Vector3(0, high - low, 0), CREAM, 0.95, 0.0, "oc_plaster", 3.0)
	_box(at + Vector3(0, low, 0), size + Vector3(0.012, 0.035, 0.012), WHITE, 0.6)
	_box(at + Vector3(0, 0.06, 0), size + Vector3(0.024, 0.12, 0.024), DEEP_GREEN, 0.5)


func _door(at: Vector3, side: float) -> void:
	_box(at + Vector3(0, 1.08, 0), Vector3(0.05, 2.16, 1.12), WHITE, 0.6)
	_box(at + Vector3(-0.022 * side, 1.05, 0), Vector3(0.04, 2.08, 0.96), WOOD.lightened(0.12), 0.6)
	_box(at + Vector3(-0.045 * side, 1.56, 0.14), Vector3(0.012, 0.52, 0.30), Color(0.04, 0.06, 0.07), 0.1)
	_box(at + Vector3(-0.06 * side, 1.02, -0.38), Vector3(0.05, 0.03, 0.12), STEEL, 0.3, 0.6)
	_box(at + Vector3(-0.03 * side, 2.30, 0), Vector3(0.02, 0.17, 0.62), DEEP_GREEN, 0.7)


func _fan(at: Vector3) -> void:
	_tube([at, at + Vector3(0, -0.34, 0)], 0.018, STEEL, 6)
	_tube([at + Vector3(0, -0.32, 0), at + Vector3(0, -0.44, 0)], 0.10, ENAMEL, 10)
	for i in 4:
		_box(at + Vector3(0, -0.40, 0) + Basis(Vector3.UP, i * PI / 2.0 + 0.3) * Vector3(0.42, 0, 0), Vector3(0.62, 0.012, 0.14), WOOD.lightened(0.25), 0.7, 0.0, "", 1.0, Basis(Vector3.UP, i * PI / 2.0 + 0.3))


func _flowers(at: Vector3) -> void:
	_tube([at, at + Vector3(0, 0.16, 0)], 0.045, Color(0.55, 0.70, 0.74), 9)
	for i in 7:
		var way := Vector3(_dice.randf_range(-0.10, 0.10), _dice.randf_range(0.26, 0.38), _dice.randf_range(-0.09, 0.07))
		_tube([at + Vector3(0, 0.14, 0), at + way], 0.006, Color(0.25, 0.45, 0.2), 4)
		_tube([at + way - Vector3(0, 0.022, 0), at + way + Vector3(0, 0.022, 0)], 0.036, [Color(0.95, 0.78, 0.25), Color(0.93, 0.9, 0.84), Color(0.86, 0.35, 0.28)][i % 3], 7)


func _clock(at: Vector3, wide: float) -> void:
	_tube([at, at - Vector3(0, 0, 0.05)], wide, RUBBER, 16)
	_tube([at - Vector3(0, 0, 0.045), at - Vector3(0, 0, 0.055)], wide * 0.88, WHITE, 16)
	_box(at + Vector3(0.02, 0.045, -0.06), Vector3(0.012, 0.10, 0.004), RUBBER, 0.8, 0.0, "", 1.0, Basis(Vector3.BACK, -0.45))
	_box(at + Vector3(-0.045, -0.03, -0.06), Vector3(0.010, 0.12, 0.004), RUBBER, 0.8, 0.0, "", 1.0, Basis(Vector3.BACK, 2.15))


func _stool() -> void:
	_tube([Vector3(0, 0.40, 0), Vector3(0, 0.45, 0)], 0.17, WHITE, 14)
	_tube([Vector3(0, 0.37, 0), Vector3(0, 0.40, 0)], 0.15, STEEL, 14)
	for i in 4:
		var way := Vector3(cos(i * PI / 2.0 + 0.78), 0, sin(i * PI / 2.0 + 0.78))
		_tube([way * 0.12 + Vector3(0, 0.38, 0), way * 0.20], 0.013, STEEL, 6)
		var next := Vector3(cos((i + 1) * PI / 2.0 + 0.78), 0, sin((i + 1) * PI / 2.0 + 0.78))
		_tube([way * 0.17 + Vector3(0, 0.14, 0), next * 0.17 + Vector3(0, 0.14, 0)], 0.009, STEEL, 5)


## Over a bed, made of bars. Seen from the room, where +x is on the left.
func _number(at: Vector3, number: int) -> void:
	var bars := {0: "abcdef", 1: "bc", 7: "abc", 8: "abcdefg", 9: "abcdfg"}
	var text := str(number)
	for i in text.length():
		var x := 0.035 * (text.length() - 1) - 0.07 * i
		for bar in bars[int(text[i])]:
			var place: Array = {"a": [0, 1, true], "b": [-1, 0.5, false], "c": [-1, -0.5, false], "d": [0, -1, true], "e": [1, -0.5, false], "f": [1, 0.5, false], "g": [0, 0, true]}[bar]
			_box(at + Vector3(x + 0.022 * place[0], 0.052 * place[1], 0), Vector3(0.050 if place[2] else 0.011, 0.011 if place[2] else 0.058, 0.004), Color(0.12, 0.16, 0.18), 0.8)


## With what a surgeon needs, on green cloth.
func _table(at: Vector3) -> void:
	_box(at + Vector3(0, 0.90, 0), Vector3(0.72, 0.03, 0.44), STEEL, 0.25, 0.6)
	_box(at + Vector3(0, 0.919, 0), Vector3(0.66, 0.008, 0.38), Color(0.24, 0.46, 0.40), 0.95)
	for x: float in [-0.33, 0.33]:
		for z: float in [-0.19, 0.19]:
			_tube([at + Vector3(x, 0.06, z), at + Vector3(x, 0.89, z)], 0.012, STEEL, 5)
			_wheel(at + Vector3(x, 0.03, z), 0.03)
	_box(at + Vector3(0, 0.30, 0), Vector3(0.68, 0.02, 0.40), STEEL, 0.25, 0.6)
	for i in 8:
		_box(at + Vector3(-0.26 + 0.065 * i, 0.93, 0.02 * (i % 3)), Vector3(0.012, 0.008, 0.16 + 0.03 * (i % 2)), Color(0.85, 0.88, 0.9), 0.15, 0.8)
	_tube([at + Vector3(0.26, 0.925, 0.05), at + Vector3(0.26, 0.985, 0.05)], 0.075, STEEL, 12)


func _monitor_cart(at: Vector3) -> void:
	for x: float in [-0.24, 0.24]:
		for z: float in [-0.18, 0.18]:
			_tube([at + Vector3(x, 0.05, z), at + Vector3(x, 1.02, z)], 0.014, STEEL, 5)
			_wheel(at + Vector3(x, 0.035, z), 0.035)
	for y: float in [0.28, 1.02]:
		_box(at + Vector3(0, y, 0), Vector3(0.54, 0.025, 0.42), ENAMEL, 0.4)
	_box(at + Vector3(0, 1.22, 0), Vector3(0.48, 0.38, 0.36), Color(0.78, 0.79, 0.72), 0.6)
	_box(at + Vector3(0, 1.24, 0.182), Vector3(0.42, 0.28, 0.01), RUBBER, 0.4)
	for i in 4:
		_tube([at + Vector3(-0.15 + 0.10 * i, 1.065, 0.18), at + Vector3(-0.15 + 0.10 * i, 1.065, 0.20)], 0.016, RUBBER, 7)
	_tube([at + Vector3(0.2, 1.1, 0.18), at + Vector3(0.6, 0.75, 0.42), at + Vector3(1.1, 0.95, 0.78)], 0.006, RUBBER, 4)


func _wheel(at: Vector3, wide: float) -> void:
	_tube([at - Vector3(0.014, 0, 0), at + Vector3(0.014, 0, 0)], wide, RUBBER, 9)


func _wheel_valve(at: Vector3) -> void:
	for i in 10:
		var a := i * TAU / 10.0
		var b := (i + 1) * TAU / 10.0
		_tube([at + Vector3(0, 0.15 * cos(a), 0.15 * sin(a)), at + Vector3(0, 0.15 * cos(b), 0.15 * sin(b))], 0.014, Color(0.46, 0.12, 0.09), 5)
	for i in 3:
		var way := Vector3(0, cos(i * PI / 3.0), sin(i * PI / 3.0)) * 0.15
		_tube([at - way, at + way], 0.009, Color(0.46, 0.12, 0.09), 5)
	_tube([at, at + Vector3(0.18, 0, 0)], 0.02, STEEL, 6)


func _palm(at: Vector3, high: float) -> void:
	var lean := Vector3(_dice.randf_range(-1.0, 1.0), 0, _dice.randf_range(-0.6, 0.6))
	var top := at + lean + Vector3.UP * high
	_tube([at, at + lean * 0.3 + Vector3.UP * high * 0.5, top], 0.13, Color(0.20, 0.15, 0.11), 5)
	var leaf := Color(0.15, 0.19, 0.09).lightened(_dice.randf_range(0.0, 0.06))
	for i in 9:
		var way := Basis(Vector3.UP, i * TAU / 9.0 + _dice.randf_range(-0.2, 0.2)) * Vector3.RIGHT
		var side := way.cross(Vector3.UP) * 0.30
		var long := _dice.randf_range(1.7, 2.4)
		var middle := top + way * long * 0.5 + Vector3.UP * 0.35
		var tip := top + way * long + Vector3.DOWN * _dice.randf_range(0.5, 1.0)
		_face([top, middle + side, tip, middle - side], leaf, 1.0)


func _house(at: Vector3, turn: float) -> void:
	var way := Basis(Vector3.UP, turn)
	_box(at + Vector3(0, 1.3, 0), Vector3(5.0, 2.6, 4.0), Color(0.42, 0.34, 0.27), 1.0, 0.0, "", 1.0, way)
	for s: float in [-1.0, 1.0]:
		_box(at + way * Vector3(0, 3.1, 1.15 * s), Vector3(5.8, 0.10, 2.9), Color(0.30, 0.19, 0.15), 1.0, 0.0, "", 1.0, way * Basis(Vector3.RIGHT, 0.55 * s))
	_box(at + way * Vector3(1.0, 1.2, 2.02), Vector3(0.9, 0.9, 0.05), Color(0.95, 0.72, 0.36), 1.0, 0.0, "", 1.0, way)


## Over case 14, from his chest to past his feet. In the space of the gurney. COLOR.r: how far it gives way.
## operation: it lies over the edge of the operating table instead of over the rails.
func _sheet(body: PackedVector3Array, path: String, operation: bool) -> void:
	var props := body.duplicate()
	var edge := 0.375 if operation else 0.335
	for i in 50:
		for side: float in [-1.0, 1.0]:
			if operation:
				props.append(Vector3(0.30 * side, 0.875, 0.30 + 0.04 * i))
				props.append(Vector3(0.355 * side, 0.80, 0.30 + 0.04 * i))
			elif i < 26:
				props.append(Vector3(0.31 * side, 0.995, 0.54 + 0.04 * i))
	var across := 22
	var along := 44
	var width := 2.0 * (edge + 0.24)
	var high := PackedFloat32Array()
	for j in along + 1:
		for i in across + 1:
			# Held up by whatever is highest near it, like a tent.
			var x := clampf(width * (float(i) / across - 0.5), -edge, edge)
			var z := lerpf(0.52, 2.07, float(j) / along)
			var top := 0.872 if absf(x) < 0.31 else 0.70
			for point in props:
				top = maxf(top, point.y + 0.020 - 0.75 * Vector2(point.x - x, point.z - z).length())
			# Beyond the feet it falls down to where they lie, or everybody could look in there.
			top = lerpf(top, minf(top, 0.874), smoothstep(1.90, 2.03, z))
			high.append(top)
	for turn in 2:
		var smooth := high.duplicate()
		for j in range(1, along):
			for i in range(1, across):
				var a := j * (across + 1) + i
				smooth[a] = maxf(high[a] - 0.006, (high[a] * 2.0 + high[a - 1] + high[a + 1] + high[a - across - 1] + high[a + across + 1]) / 6.0)
		high = smooth
	var points := []
	for j in along + 1:
		var z := lerpf(0.52, 2.07, float(j) / along)
		for i in across + 1:
			var u := width * (float(i) / across - 0.5)
			var over := maxf(absf(u) - edge, 0.0)
			var fold := 0.012 * sin(z * 34.0 + signf(u)) * minf(over / 0.1, 1.0)
			var at := Vector3(signf(u) * (minf(absf(u), edge) + 0.10 * over + fold), high[j * (across + 1) + i] - over, z)
			points.append([at, exp(-pow(u / 0.20, 2.0)) * smoothstep(0.55, 0.75, z) * smoothstep(1.45, 1.15, z)])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in along:
		for i in across:
			var a: int = j * (across + 1) + i
			for k: int in [a, a + 1, a + across + 2, a, a + across + 2, a + across + 1]:
				tool.set_color(Color(points[k][1], 0, 0))
				tool.set_uv(Vector2(points[k][0].x, points[k][0].z))
				tool.add_vertex(points[k][0])
	tool.index()
	tool.generate_normals()
	_keep(tool, path)


## Points all over case 14 on the gurney, where scripts/october_clip.gd lays him, while he breathes.
func _case_14() -> PackedVector3Array:
	var one: Node3D = (load("res://assets/characters/october/case14.glb") as PackedScene).instantiate()
	root.add_child(one)
	one.transform = OctoberClip.ON_GURNEY
	var player: AnimationPlayer = one.find_children("*", "AnimationPlayer", true, false)[0]
	player.play("Lie")
	var skeleton: Skeleton3D = one.find_children("*", "Skeleton3D", true, false)[0]
	var body: MeshInstance3D = one.find_children("*", "MeshInstance3D", true, false)[0]
	var arrays := body.mesh.surface_get_arrays(0)
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var each := bones.size() / corners.size()
	var found := {}
	for moment: float in [0.0, 0.4, 1.1, 1.9, 2.6]:
		player.seek(moment, true)
		var poses: Array[Transform3D] = []
		for i in body.skin.get_bind_count():
			var bone := body.skin.get_bind_bone(i)
			if bone < 0:
				bone = skeleton.find_bone(body.skin.get_bind_name(i))
			poses.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone) * body.skin.get_bind_pose(i))
		var skin := PackedVector3Array()
		for i in corners.size():
			var at := Vector3.ZERO
			for k in each:
				at += poses[bones[i * each + k]] * corners[i] * weights[i * each + k]
			skin.append(at)
		for t in range(0, order.size(), 3):
			var a := skin[order[t]]
			var b := skin[order[t + 1]]
			var c := skin[order[t + 2]]
			var steps := ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 0.025)
			for i in steps + 1:
				for k in steps + 1 - i:
					var at := a + (b - a) * i / steps + (c - a) * k / steps
					# Only what is on top and not at his head.
					var cell := Vector2i(roundi(at.x / 0.02), roundi(at.z / 0.02))
					if at.z > 0.4 and at.y > 0.9 and at.y > found.get(cell, 0.0):
						found[cell] = at.y
	one.free()
	var points := PackedVector3Array()
	for cell: Vector2i in found:
		points.append(Vector3(cell.x * 0.02, found[cell], cell.y * 0.02))
	return points


## What comes out of case 14, in the space of the theatre: up from his belly into the light, over the side of the table and
## down its foot into the drain. UV.x is how far along it lies, UV2.x how thick it is, COLOR.r how much it sways.
func _escape() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var way := i * TAU / 7.0
		var off := Vector3(cos(way), 0, sin(way))
		var high := 1.62 + 0.20 * sin(i * 2.1)
		var path: Array[Vector3] = [
			Vector3(-0.05, 0.98, 0) + off * 0.03, Vector3(-0.05, 1.16, 0) + off * 0.07, Vector3(-0.05, 1.38, 0) + off * 0.17, Vector3(-0.03, high, 0) + off * 0.27,
			Vector3(-0.02, high + 0.10, 0.10) + off * 0.30, Vector3(0, high - 0.12, 0.26) + off * 0.22, Vector3(0.02, 1.34, 0.38) + Vector3(off.x * 0.24, 0.05 * off.z, 0), Vector3(0.03, 1.04, 0.42) + Vector3(off.x * 0.25, 0, 0.02 * off.z),
			Vector3(0.03, 0.80, 0.42) + Vector3(off.x * 0.24, 0, 0.03 * off.z), Vector3(0.04, 0.55, 0.42) + Vector3(off.x * 0.21, 0, 0.05 * off.z), Vector3(0.05, 0.30, 0.46) + Vector3(off.x * 0.17, 0, 0.08 * off.z), Vector3(0.10, 0.07, 0.62) + off * 0.16,
			Vector3(0.06, 0.035, 0.68) + off * 0.13, Vector3(0.01, 0.04, 0.54) + off * 0.06, Vector3(0.0, 0.0, 0.40) + off * 0.03, Vector3(0.0, -0.25, 0.36) + off * 0.02,
		]
		_cord(tool, path, 0.022 + 0.007 * (i % 3), func(part: float) -> float: return smoothstep(0.06, 0.22, part) * smoothstep(0.50, 0.36, part))
	_keep(tool, "res://assets/models/oc_escape.res")


## In the ward at night, round the nurse: along the wall behind her from both sides, and down from the ceiling. UV.x is how
## far along it lies, as in assets/shaders/growth.gdshader.
func _night_growth() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var side := 1.0 if i % 2 else -1.0
		var from := Vector3(1.05 + side * _dice.randf_range(6.0, 6.9), _dice.randf_range(0.9, 3.0), 1.12)
		var to := Vector3(1.05 + side * _dice.randf_range(0.0, 1.0), _dice.randf_range(1.25, 2.9), 1.12)
		var path: Array[Vector3] = []
		for k in 11:
			path.append(from.lerp(to, k / 10.0) + Vector3(0, 0.24 * sin(k * 1.7 + i * 2.1) * sin(k * PI / 10.0), 0))
		_cord(tool, path, 0.042, Callable(), 6, 4, 0.0, _dice.randf_range(0.78, 0.95), 0.010)
		for k: int in [5, 7, 8, 9]:
			var twig: Array[Vector3] = [path[k]]
			var up := 1.0 if (k + i) % 2 else -1.0
			for n in range(1, 5):
				twig.append(path[k] + Vector3(-side * 0.13 * n, up * (0.09 * n + 0.05 * sin(n * 2.0 + i)), 0))
			var starts := 0.85 * k / 10.0
			_cord(tool, twig, 0.018, Callable(), 5, 3, starts, starts + 0.17, 0.004)
	for i in 6:
		var x := 0.2 + 0.36 * i
		var path: Array[Vector3] = [Vector3(x + 0.5 * sin(i * 2.0), 3.0, 1.1), Vector3(x + 0.2, 3.17, 0.7), Vector3(x, 3.17, -0.4), Vector3(lerpf(x, 1.05, 0.4), 3.15, -1.3), Vector3(lerpf(x, 1.05, 0.5), 2.85, -1.75 + 0.1 * (i % 3)), Vector3(lerpf(x, 1.05, 0.55), 2.40 - 0.12 * (i % 3), -1.72 + 0.1 * (i % 3)), Vector3(lerpf(x, 1.05, 0.7), 2.02 - 0.10 * (i % 2), -1.70 + 0.08 * (i % 3))]
		_cord(tool, path, 0.034, Callable(), 6, 5, 0.30, 0.95, 0.008)
	_keep(tool, "res://assets/models/oc_ward_growth.res")


## A round cord through these points. sways(part): how much it moves. from, to: where it lies along the whole growth. thin: at
## its end, or -1 for as thick as at its start.
func _cord(tool: SurfaceTool, path: Array[Vector3], thick: float, sways: Callable, sides := 6, steps := 5, from := 0.0, to := 1.0, thin := -1.0) -> void:
	var line: Array[Vector3] = []
	for i in path.size() - 1:
		for k in steps:
			line.append(path[i].cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], float(k) / steps))
	line.append(path[-1])
	var side := Vector3.RIGHT
	var rings := []
	for i in line.size():
		var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		side = (side - along * side.dot(along)).normalized()
		var up := along.cross(side)
		var part := float(i) / (line.size() - 1)
		var ring := []
		for k in sides:
			var way := side * cos(k * TAU / sides) + up * sin(k * TAU / sides)
			var wide := lerpf(thick, thin, part) if thin >= 0.0 else thick
			ring.append([line[i] + way * wide, way, lerpf(from, to, part), sways.call(part) if sways.is_valid() else 0.0, wide, float(k) / sides])
		rings.append(ring)
	for i in rings.size() - 1:
		for k in sides:
			var next := (k + 1) % sides
			for corner: Array in [rings[i][k], rings[i + 1][k], rings[i + 1][next], rings[i][k], rings[i + 1][next], rings[i][next]]:
				tool.set_normal(corner[1])
				tool.set_uv(Vector2(corner[2], corner[5]))
				tool.set_uv2(Vector2(corner[4], 0))
				tool.set_color(Color(corner[3], 0, 0))
				tool.add_vertex(corner[0])


func _keep(tool: SurfaceTool, path: String) -> void:
	tool.index()
	var mesh := tool.commit()
	print(path, " ", mesh.surface_get_array_index_len(0) / 3, " triangles, saved: ", ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS))


# ---------------------------------------------------------------- how it is put together
## A real room of the game. None of its scripts run on.
func _room(path: String) -> Node3D:
	var room: Node3D = (load(path) as PackedScene).instantiate()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(room)
	for i in 3:
		await process_frame
	return room


## A piece of the room in one clean color. keep(place): which of its copies.
func _from(room: Node3D, path: String, at: Transform3D, color: Color, rough: float, metal: float, keep: Callable) -> void:
	var piece: MultiMeshInstance3D = room.get_node(path)
	for place in StaticLook.places(piece.multimesh):
		var put := at * piece.global_transform * place
		for i in piece.multimesh.mesh.get_surface_count():
			var arrays := piece.multimesh.mesh.surface_get_arrays(i)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var middle := Vector3.ZERO
			for point in points:
				middle += point / points.size()
			if absf(put.basis.determinant()) < 1e-12 or not keep.call(put * middle):
				continue
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
			var turn := put.basis.inverse().transposed()
			for t in range(0, order.size(), 3):
				var corners := [order[t], order[t + 1], order[t + 2]]
				if put.basis.determinant() < 0.0:
					corners = [order[t], order[t + 2], order[t + 1]]
				for c: int in corners:
					_corner(put * points[c], (turn * normals[c]).normalized(), color, rough, metal, "", 1.0)


func _box(at: Vector3, size: Vector3, color: Color, rough := 0.8, metal := 0.0, picture := "", tile := 1.0, turn := Basis()) -> void:
	for axis in 3:
		for way: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = way
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(axis + 1) % 3] = size[(axis + 1) % 3] / 2.0
			v[(axis + 2) % 3] = size[(axis + 2) % 3] / 2.0
			var middle := n * size[axis] / 2.0
			var corners := [middle - u - v, middle + u - v, middle + u + v, middle - u + v]
			if way > 0.0:
				corners.reverse()
			for k: int in [0, 1, 2, 0, 2, 3]:
				_corner(at + turn * corners[k], turn * n, color, rough, metal, picture, tile)


## A round bar through these points, closed at its ends.
func _tube(points: Array, thick: float, color: Color, sides := 6, rough := 0.5, metal := 0.0) -> void:
	var rings := []
	var side := Vector3.RIGHT
	for i in points.size():
		var along: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		if absf(side.dot(along)) > 0.95:
			side = Vector3.UP if absf(along.y) < 0.9 else Vector3.BACK
		side = (side - along * side.dot(along)).normalized()
		var up := along.cross(side)
		var ring := []
		for k in sides:
			ring.append(side * cos(k * TAU / sides) + up * sin(k * TAU / sides))
		rings.append(ring)
	if color == STEEL:
		rough = 0.28
		metal = 0.5
	for i in points.size() - 1:
		for k in sides:
			var next := (k + 1) % sides
			for c: Array in [[i, k], [i + 1, k], [i + 1, next], [i, k], [i + 1, next], [i, next]]:
				_corner(points[c[0]] + rings[c[0]][c[1]] * thick, rings[c[0]][c[1]], color, rough, metal, "", 1.0)
	for end: Array in [[0, points[0] - points[1]], [points.size() - 1, points[-1] - points[-2]]]:
		var out: Vector3 = end[1].normalized()
		for k in range(1, sides - 1):
			var corners := [0, k, k + 1] if end[0] > 0 else [0, k + 1, k]
			corners.reverse()
			for c: int in corners:
				_corner(points[end[0]] + rings[end[0]][c] * thick, out, color, rough, metal, "", 1.0)


## Seen from both sides.
func _face(corners: Array, color: Color, rough: float) -> void:
	var n: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	for k: int in [0, 1, 2, 0, 2, 3]:
		_corner(corners[k], n, color, rough, 0.0, "", 1.0)
	for k: int in [0, 2, 1, 0, 3, 2]:
		_corner(corners[k], -n, color, rough, 0.0, "", 1.0)


## From here on it shines by itself.
func _lit() -> void:
	_groups["lit"] = _tool()


func _corner(at: Vector3, normal: Vector3, color: Color, rough: float, metal: float, picture: String, tile: float) -> void:
	var key := "lit" if _groups.has("lit") else picture
	if not _groups.has(key):
		_groups[key] = _tool()
	var tool: SurfaceTool = _groups[key]
	tool.set_normal(normal)
	tool.set_color(color)
	if key != "lit":
		var axis := normal.abs().max_axis_index()
		tool.set_uv(([Vector2(at.z, -at.y), Vector2(at.x, at.z), Vector2(at.x, -at.y)][axis] as Vector2) / tile)
		tool.set_uv2(Vector2(rough, metal))
	tool.add_vertex(at)


func _tool() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


## One mesh with one surface for each picture.
func _write(title: String) -> void:
	var mesh := ArrayMesh.new()
	var keys := _groups.keys()
	keys.sort()
	for key: String in keys:
		(_groups[key] as SurfaceTool).index()
		(_groups[key] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _material(key))
	_groups = {}
	var thing := MeshInstance3D.new()
	thing.name = title
	thing.mesh = mesh
	if keys == ["lit"]:
		thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_out.add_child(thing)
	thing.owner = _out
	var triangles := 0
	for i in mesh.get_surface_count():
		triangles += mesh.surface_get_array_index_len(i) / 3
	print("%s: %d triangles, drawn in %d parts" % [title, triangles, mesh.get_surface_count()])


var _materials := {}


func _material(key: String) -> Material:
	if not _materials.has(key):
		if key == "lit":
			var lit := StandardMaterial3D.new()
			lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			lit.vertex_color_use_as_albedo = true
			lit.vertex_color_is_srgb = true
			_materials[key] = lit
		else:
			var paint := ShaderMaterial.new()
			paint.shader = load("res://assets/shaders/static_picture.gdshader" if key else "res://assets/shaders/static_paint.gdshader")
			if key:
				paint.set_shader_parameter("picture", load(PICTURES % key))
			_materials[key] = paint
	return _materials[key]
