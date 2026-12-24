extends SceneTree
## The stalker flat on a wall, sheet docs/sketches/characters/04_monster_symbiote_stalker.svg, "Camouflage", and the
## tendrils it grabs with:
##   godot --headless --path . -s tools/build_tar_patch.gd
##
## The patch lies in the XY plane and faces +Z, in m. assets/characters/stalker/patch.gdshader makes it swell:
##   COLOR.r  how much of the swelling this point takes part in, 1 in the middle and 0 at the rim
##   UV       where on the patch, from -1 to 1 packed into 0 to 1
##   UV2      which way the surface leans there, for each m of thickness
## The tendrils run along +Z and are 1 m long. So are the snares of its right arm, with a claw at the end of each. Their
## second surface is the claws, and their shader (snares.gdshader) lets them wave.

const PATCH := "res://assets/models/tar_patch.res"
const TENDRILS := "res://assets/models/tar_tendrils.res"
const SNARES := "res://assets/models/tar_snares.res"
const HALF := Vector2(0.6, 0.66)
const RINGS := 9
const AROUND := 44
## Where the drips hang, how long and how wide they are, in m.
const DRIPS: Array[Vector3] = [Vector3(-0.27, 0.34, 0.035), Vector3(0.31, 0.42, 0.042), Vector3(0.05, 0.16, 0.028)]


func _initialize() -> void:
	print("patch ", ResourceSaver.save(_patch(), PATCH), ", tendrils ", ResourceSaver.save(_tendrils(), TENDRILS), ", snares ", ResourceSaver.save(_snares(), SNARES))
	quit()


## How far out the rim is, by its angle.
func _rim(angle: float) -> float:
	return 0.9 + 0.1 * sin(2.0 * angle + 0.6) + 0.08 * sin(3.0 * angle + 2.1) + 0.045 * sin(5.0 * angle + 0.4) + 0.03 * sin(9.0 * angle)


func _patch() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_point(tool, Vector2.ZERO, 1.0, Vector2.ZERO)
	for ring in range(1, RINGS + 1):
		var t := float(ring) / RINGS
		for i in AROUND:
			var angle := TAU * i / AROUND
			var out := Vector2(cos(angle), sin(angle))
			var at := out * _rim(angle) * t * HALF
			# A dome. It leans outward, most at the rim.
			_point(tool, at, 1.0 - t * t, out * 2.0 * t / HALF.x)
	for i in AROUND:
		_triangle(tool, 0, 1 + i, 1 + (i + 1) % AROUND)
	for ring in range(1, RINGS):
		var inner := 1 + (ring - 1) * AROUND
		for i in AROUND:
			var next := (i + 1) % AROUND
			_triangle(tool, inner + i, inner + AROUND + i, inner + AROUND + next)
			_triangle(tool, inner + i, inner + AROUND + next, inner + next)
	var first := 1 + RINGS * AROUND
	for drip in DRIPS:
		first = _drip(tool, drip, first)
	return tool.commit()


## It starts inside the patch, gets thin, and ends in a bead.
func _drip(tool: SurfaceTool, drip: Vector3, first: int) -> int:
	# Just inside the lower rim there.
	var top := 0.0
	for i in 720:
		var angle := PI + PI * i / 720.0
		var rim := Vector2(cos(angle), sin(angle)) * _rim(angle) * HALF
		if absf(rim.x - drip.x) < 0.01:
			top = rim.y + 0.1
	var length := drip.y + 0.1
	var widths: Array[float] = [1.5, 0.8, 0.55, 0.5, 1.0, 1.15, 0.6, 0.0]
	var places: Array[float] = [0.0, 0.25, 0.5, 0.8, 0.88, 0.94, 0.985, 1.0]
	for i in widths.size():
		for side: float in [-1.0, 0.0, 1.0]:
			_point(tool, Vector2(drip.x + side * widths[i] * drip.z, top - places[i] * length), 0.12 if side == 0.0 else 0.0, Vector2(side * 8.0, 0.0))
	for i in widths.size() - 1:
		for side in 2:
			var a := first + i * 3 + side
			_triangle(tool, a, a + 3, a + 4)
			_triangle(tool, a, a + 4, a + 1)
	return first + widths.size() * 3


func _point(tool: SurfaceTool, at: Vector2, takes_part: float, leans: Vector2) -> void:
	tool.set_color(Color(takes_part, 0, 0))
	tool.set_uv(at / HALF * 0.5 + Vector2(0.5, 0.5))
	tool.set_uv2(leans)
	tool.set_normal(Vector3.BACK)
	tool.add_vertex(Vector3(at.x, at.y, 0.0))


## Godot draws the side from which the corners go round clockwise.
func _triangle(tool: SurfaceTool, a: int, b: int, c: int) -> void:
	tool.add_index(a)
	tool.add_index(c)
	tool.add_index(b)


## Three of them, twisted round each other, thick at the wall and thin at the end.
func _tendrils() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LONG := 14
	const SIDES := 6
	var first := 0
	for one in 3:
		for i in LONG + 1:
			var t := float(i) / LONG
			var angle := TAU * (one / 3.0 + t * 0.55)
			var spread := 0.2 * (1.0 - t) + 0.05 + 0.05 * sin(t * 9.0 + one * 2.0)
			var middle := Vector3(cos(angle), sin(angle), 0.0) * spread + Vector3(0, 0, t)
			var thick := lerpf(0.035, 0.009, t)
			for side in SIDES:
				var out := Vector3(cos(TAU * side / SIDES), sin(TAU * side / SIDES), 0.0)
				tool.set_normal(out)
				tool.add_vertex(middle + out * thick)
		for i in LONG:
			for side in SIDES:
				var next := (side + 1) % SIDES
				var a := first + i * SIDES
				_triangle(tool, a + side, a + next, a + SIDES + next)
				_triangle(tool, a + side, a + SIDES + next, a + SIDES + side)
		first += (LONG + 1) * SIDES
	return tool.commit()


## Three strands side by side. COLOR.r: which one. The shader sets how far apart they are: along +Z this mesh is stretched
## up to nine times, across it is not.
func _snares() -> ArrayMesh:
	const LONG := 36
	const SIDES := 6
	var mesh := ArrayMesh.new()
	for claws: bool in [false, true]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var first := 0
		for one in 3:
			var rings := 4 if claws else LONG
			for i in rings + 1:
				var t := float(i) / rings
				# The claw is a hook of 14 cm. The shader puts it at the end.
				var thick := 0.026 * (1.0 - t) if claws else lerpf(0.04, 0.019, t)
				var middle := Vector3(0.0, -0.05 * t * t, t * 0.14) if claws else Vector3(0.0, 0.0, t)
				for side in SIDES:
					var out := Vector3(cos(TAU * side / SIDES), sin(TAU * side / SIDES), 0.0)
					tool.set_color(Color(one / 2.0, 1.0 if claws else 0.0, 0.0))
					tool.set_normal(out)
					tool.add_vertex(middle + out * thick)
			for i in rings:
				for side in SIDES:
					var next := (side + 1) % SIDES
					var a := first + i * SIDES
					_triangle(tool, a + side, a + next, a + SIDES + next)
					_triangle(tool, a + side, a + SIDES + next, a + SIDES + side)
			first += (rings + 1) * SIDES
		tool.commit(mesh)
	return mesh
