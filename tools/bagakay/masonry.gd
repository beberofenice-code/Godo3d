extends SceneTree
## What tools/bagakay/build_town.gd builds with: faces, boxes, bars, walls with holes in them, signs and doors. In m, +x east,
## +z south. It works out how much of the sky and of the candles reaches each corner, and cuts all of it into squares, so
## that a phone draws only what is near.

const LOOK := "res://assets/bagakay/"
## So wide is a square, in m.
const SQUARE := 24.0
## Longer faces are cut, or the light on them would be wrong.
const CELL := 3.0
const RAYS := 64
const FAR := 26.0
const SUN := Vector3(0.45, 0.62, -0.60)
const SUN_SHARE := 0.22
## What comes back from walls and ground.
const BOUNCE := 0.10
## In the darkest corner of a room there is still so much more, so that a phone shows its walls.
const GLOOM := 0.26
## Where the light of a door is taken from, seen from it.
const WHITE := Color.WHITE

var looks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bagakay/look.json"))
## Name of the square or room and kind of picture: the corners.
var faces := {}
var solids: Array[Array] = []
var hides: Array[Array] = []
var blocks_light := PackedVector3Array()
## Position, how strong, how far.
var candles: Array[Array] = []
## Empty: by where it stands. Otherwise only drawn near this room.
var room := ""
## Off: light goes through, as through glass.
var opaque := true
var dice := RandomNumberGenerator.new()
var scene := Node3D.new()

var _known := {}
var _rays := PackedVector3Array()
var _materials := {}


func layer(stuff: String) -> Array:
	return looks.layers[stuff]


# ---------------------------------------------------------------- faces
## Four corners, against the clock seen from its front: a to b is right, a to d is up. uvs: four, or none for a picture that
## goes on over all walls.
func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, stuff: String, tint := WHITE, uvs: Array = [], glow := 0.0, cell := CELL) -> void:
	var u := b - a
	var v := d - a
	if u.length() < 0.001 and (c - d).length() < 0.001 or v.length() < 0.001 and (c - b).length() < 0.001:
		return
	var n := (c - a).cross(d - b).normalized()
	if uvs.is_empty():
		uvs = _laid(a, b, c, d, n, layer(stuff)[1])
	var across := maxi(1, ceili(maxf(u.length(), (c - d).length()) / cell - 0.05))
	var up := maxi(1, ceili(maxf(v.length(), (c - b).length()) / cell - 0.05))
	var here: PackedVector3Array = [a, b, c, d]
	var its: Array = _bin((a + b + c + d) / 4.0, "town")
	for i in across:
		for k in up:
			var at := []
			for corner: Vector2 in [Vector2(i, k), Vector2(i + 1, k), Vector2(i + 1, k + 1), Vector2(i, k + 1)]:
				var s := corner.x / across
				var t := corner.y / up
				at.append([here[0].lerp(here[1], s).lerp(here[3].lerp(here[2], s), t), (uvs[0] as Vector2).lerp(uvs[1], s).lerp((uvs[3] as Vector2).lerp(uvs[2], s), t)])
			for q: int in [0, 2, 1, 0, 3, 2]:
				its.append([at[q][0], n, at[q][1], tint, layer(stuff)[0], glow])
	if opaque:
		blocks_light.append_array([a, b, c, a, c, d])


func three(a: Vector3, b: Vector3, c: Vector3, stuff: String, tint := WHITE) -> void:
	face(a, b, c, c, stuff, tint)


## The picture lies on the world, so that it goes on from one wall to the next.
func _laid(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, wide: float) -> Array:
	var all := []
	var flat := absf(n.y) > 0.7
	var side := Vector3(n.z, 0, -n.x).normalized()
	var high := n.cross(side)
	for p: Vector3 in [a, b, c, d]:
		all.append(Vector2(p.x, p.z) / wide if flat else Vector2(p.dot(side), -p.dot(high)) / wide)
	return all


func _bin(at: Vector3, kind: String) -> Array:
	var title := room if room else "%d %d" % [floori(at.x / SQUARE), floori(at.z / SQUARE)]
	return faces.get_or_add(title + "|" + kind, [])


## leave: the sides nobody sees, of "x+ x- y+ y- z+ z-". whole: one picture on the z sides, for shelves.
func box(at: Vector3, size: Vector3, stuff: String, tint := WHITE, more := {}) -> void:
	var turn: Basis = more.get("turn", Basis())
	var leave: String = more.get("leave", "y-" if at.y - size.y / 2.0 < 0.02 else "")
	var stuffs: Dictionary = more.get("stuffs", {})
	var tints: Dictionary = more.get("tints", {})
	for axis in 3:
		for way: float in [1.0, -1.0]:
			var its_name: String = "xyz"[axis] + ("+" if way > 0.0 else "-")
			if its_name in leave:
				continue
			var n := Vector3.ZERO
			n[axis] = way
			var side := Vector3(n.z, 0, -n.x) if axis != 1 else Vector3(way, 0, 0)
			var up := n.cross(side)
			var u := side * absf(side.dot(size)) / 2.0
			var v := up * absf(up.dot(size)) / 2.0
			var m := n * size[axis] / 2.0
			var its_stuff: String = stuffs.get(its_name, stuff)
			var uvs := []
			if its_name in more.get("whole", ""):
				uvs = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			elif turn != Basis() or more.get("loose", false):
				var w: float = layer(its_stuff)[1]
				var far := Vector2(2.0 * u.length(), 2.0 * v.length()) / w
				uvs = [Vector2(0, 0), Vector2(far.x, 0), Vector2(far.x, -far.y), Vector2(0, -far.y)]
			face(at + turn * (m - u - v), at + turn * (m + u - v), at + turn * (m + u + v), at + turn * (m - u + v), its_stuff, tints.get(its_name, tint), uvs, more.get("glow", 0.0), more.get("cell", CELL))
	if more.get("solid", false):
		solid(at, size, turn)


func solid(at: Vector3, size: Vector3, turn := Basis()) -> void:
	solids.append([at, size, turn])


## A round bar through these points. radii: one, or one per point.
func bar(points: Array, radii: Variant, stuff: String, tint := WHITE, sides := 6, ends := true) -> void:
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
			ring.append(points[i] + (side * cos(k * TAU / sides) + up * sin(k * TAU / sides)) * (radii if radii is float else radii[i]))
		rings.append(ring)
	for i in rings.size() - 1:
		for k in sides:
			var next := (k + 1) % sides
			face(rings[i][k], rings[i][next], rings[i + 1][next], rings[i + 1][k], stuff, tint)
	if ends:
		for i: int in [0, rings.size() - 1]:
			var ring: Array = rings[i].duplicate()
			if i == 0:
				ring.reverse()
			for k in range(1, sides - 1):
				three(ring[0], ring[k], ring[k + 1], stuff, tint)


## A lump, such as the crown of a tree or a heap: a rough ball with flat faces.
func lump(at: Vector3, size: Vector3, stuff: String, tint := WHITE, rough := 0.18, sides := 7, rings := 4) -> void:
	var all := []
	for j in rings + 1:
		var tall := cos(PI * j / rings)
		var wide := sin(PI * j / rings)
		var ring := []
		for k in sides:
			var a := (k + 0.5 * (j % 2)) * TAU / sides
			ring.append(at + Vector3(cos(a) * wide, tall, sin(a) * wide) * size * (1.0 + dice.randf_range(-rough, rough) if wide > 0.01 else 1.0))
		all.append(ring)
	for j in rings:
		for k in sides:
			var next := (k + 1) % sides
			face(all[j + 1][k], all[j][k], all[j][next], all[j + 1][next], stuff, tint)


# ---------------------------------------------------------------- walls
## Along x or z. Who walks from one end to the other has its outside on the left. holes: [from, to, bottom, top], along
## it. Holes that go down to the floor are doors.
func wall(from: Vector2, to: Vector2, low: float, high: float, thick: float, outside: String, inside: String, out_tint := WHITE, in_tint := WHITE, holes: Array = [], more := {}) -> void:
	var along := (to - from).normalized()
	var out := Vector3(along.y, 0, -along.x)
	var way := Vector3(along.x, 0, along.y)
	var start := Vector3(from.x, 0, from.y)
	var long := from.distance_to(to)
	var out_name := ("x" if absf(out.x) > 0.5 else "z") + ("+" if out.x + out.z > 0.0 else "-")
	var stops := [0.0, long]
	for hole: Array in holes:
		stops.append_array([hole[0], hole[1]])
	stops.sort()
	for i in stops.size() - 1:
		var a: float = stops[i]
		var b: float = stops[i + 1]
		if b - a < 0.01:
			continue
		var cuts := holes.filter(func(hole: Array) -> bool: return hole[0] < (a + b) / 2.0 and hole[1] > (a + b) / 2.0)
		cuts.sort_custom(func(one: Array, two: Array) -> bool: return one[2] < two[2])
		var y := low
		for hole: Array in cuts + [[0, 0, high, high]]:
			if hole[2] > y + 0.01:
				var size: Vector3 = way.abs() * (b - a) + out.abs() * thick + Vector3.UP * (hole[2] - y)
				var middle: Vector3 = start + way * (a + b) / 2.0 + Vector3.UP * (hole[2] + y) / 2.0 - out * thick / 2.0
				box(middle, size, inside, in_tint, {"stuffs": {out_name: outside}, "tints": {out_name: out_tint}, "solid": true, "leave": "y-" if y < 0.02 else "", "cell": more.get("cell", CELL)})
			y = maxf(y, hole[3])
	if long > 2.5 and high - low > 2.4:
		# What a wall hides, without its holes: in between them.
		var last := 0.0
		var spots := holes.duplicate()
		spots.sort_custom(func(one: Array, two: Array) -> bool: return one[0] < two[0])
		for hole: Array in spots + [[long, long]]:
			if hole[0] - last > 1.4:
				var a := start + way * last - out * thick / 2.0
				var b: Vector3 = start + way * float(hole[0]) - out * thick / 2.0
				hides.append([a + Vector3.UP * low, b + Vector3.UP * low, b + Vector3.UP * high, a + Vector3.UP * high])
			last = maxf(last, hole[1])


## Four walls round x0, z0 to x1, z1, of its outside. holes: of the sides "n", "e", "s", "w", counted from the west or the north.
func walls(area: Rect2, high: float, thick: float, outside: String, inside: String, out_tint := WHITE, in_tint := WHITE, holes := {}, more := {}) -> void:
	var a := area.position
	var b := area.end
	var turned := func(side: String, long: float) -> Array: return holes.get(side, []).map(func(hole: Array) -> Array: return [long - hole[1], long - hole[0], hole[2], hole[3]])
	wall(a, Vector2(b.x, a.y), 0, high, thick, outside, inside, out_tint, in_tint, holes.get("n", []), more)
	wall(Vector2(b.x, a.y), b, 0, high, thick, outside, inside, out_tint, in_tint, holes.get("e", []), more)
	wall(b, Vector2(a.x, b.y), 0, high, thick, outside, inside, out_tint, in_tint, turned.call("s", area.size.x), more)
	wall(Vector2(a.x, b.y), a, 0, high, thick, outside, inside, out_tint, in_tint, turned.call("w", area.size.y), more)


func flat(area: Rect2, y: float, stuff: String, tint := WHITE, down := false, cell := CELL) -> void:
	var a := Vector3(area.position.x, y, area.position.y)
	var b := Vector3(area.end.x, y, area.position.y)
	var c := Vector3(area.end.x, y, area.end.y)
	var d := Vector3(area.position.x, y, area.end.y)
	if down:
		face(a, b, c, d, stuff, tint, [], 0.0, cell)
	else:
		face(d, c, b, a, stuff, tint, [], 0.0, cell)


## Two slopes, its ridge along x or along z.
func gable(area: Rect2, low: float, high: float, along_x: bool, over: float, stuff: String, tint := WHITE, ends := "stucco", end_tint := WHITE, inset := 0.0) -> void:
	var c := area.get_center()
	var half := (area.size.y if along_x else area.size.x) / 2.0
	var long := (area.size.x if along_x else area.size.y) + 2.0 * over
	var rise := high - low
	var slope := atan2(rise, half)
	var far := half / cos(slope) + over
	for s: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.RIGHT, slope * s) if along_x else Basis(Vector3.BACK, -slope * s)
		var out := Vector3(0, 0, s) if along_x else Vector3(s, 0, 0)
		var down := turn * out
		box(Vector3(c.x, high + 0.05, c.y) + down * far / 2.0, Vector3(long, 0.1, far) if along_x else Vector3(far, 0.1, long), stuff, tint, {"turn": turn, "leave": ""})
		if ends:
			var e := area.size.x / 2.0 - inset if along_x else area.size.y / 2.0 - inset
			var at := func(k: float, y: float) -> Vector3: return Vector3(c.x + s * e, y, c.y + k * half * s) if along_x else Vector3(c.x - k * half * s, y, c.y + s * e)
			for back: bool in [false, true]:
				if back:
					three(at.call(-1.0, low), at.call(1.0, low), at.call(0.0, high), ends, end_tint)
				else:
					three(at.call(1.0, low), at.call(-1.0, low), at.call(0.0, high), ends, end_tint)


# ---------------------------------------------------------------- signs
## at: its middle, out: where it looks. turn: in its plane, in rad.
func mark(title: String, at: Vector3, out: Vector3, wide: float, high := 0.0, turn := 0.0, glow := 0.0, tint := WHITE) -> void:
	var spot: Array = looks.signs[title]
	var uv := Rect2(spot[0], spot[1], spot[2], spot[3])
	if high == 0.0:
		high = wide * uv.size.y / uv.size.x
	var side := Vector3(out.z, 0, -out.x).normalized() if absf(out.y) < 0.9 else Vector3.RIGHT
	var up := out.cross(side)
	var way := Basis(out, turn)
	var u := way * side * wide / 2.0
	var v := way * up * high / 2.0
	at += out * 0.012
	var its := _bin(at, "signs")
	var corners := [[at - u - v, Vector2(uv.position.x, uv.end.y)], [at + u - v, uv.end], [at + u + v, Vector2(uv.end.x, uv.position.y)], [at - u + v, uv.position]]
	for q: int in [0, 2, 1, 0, 3, 2]:
		its.append([corners[q][0], out, corners[q][1], tint, 0, glow])


# ---------------------------------------------------------------- light
func _prepare() -> RID:
	for i in RAYS:
		# Even over the half ball above.
		var y := 1.0 - (i + 0.5) / RAYS
		var wide := sqrt(1.0 - y * y)
		_rays.append(Vector3(cos(i * 2.399963) * wide, y, sin(i * 2.399963) * wide))
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(blocks_light)
	shape.backface_collision = true
	var body := StaticBody3D.new()
	body.collision_layer = 1 << 20
	var one := CollisionShape3D.new()
	one.shape = shape
	body.add_child(one)
	root.add_child(body)
	return body.get_world_3d().space


## How much of the sky, and how much of the candles.
func _light(at: Vector3, n: Vector3, space: PhysicsDirectSpaceState3D) -> Vector2:
	var key := Vector3i((at * 100.0).round())
	var its := "%s %s" % [key, Vector3i((n * 10.0).round())]
	if _known.has(its):
		return _known[its]
	var from := at + n * 0.04
	var ask := PhysicsRayQueryParameters3D.create(from, from, 1 << 20)
	ask.hit_back_faces = true
	var open := 0.0
	var all := 0.0
	for ray in _rays:
		var share := ray.dot(n)
		if share <= 0.02:
			continue
		all += share
		ask.to = from + ray * FAR
		if space.intersect_ray(ask).is_empty():
			open += share * (0.55 + 0.45 * ray.y)
	# What looks at the ground sees no sky, but what the ground throws back.
	var sky := open / 24.0
	var sun := SUN.normalized()
	if n.dot(sun) > 0.0:
		ask.to = from + sun * FAR * 2.0
		if space.intersect_ray(ask).is_empty():
			sky += SUN_SHARE * n.dot(sun)
	sky += BOUNCE + 0.24 * sqrt(open / 24.0)
	if n.y < -0.5:
		sky = BOUNCE + 0.5 * sqrt(open / 24.0)
	sky += GLOOM * exp(-4.0 * sky)
	var warm := 0.0
	for one: Array in candles:
		var to: Vector3 = one[0] - from
		var far := to.length()
		if far > one[2]:
			continue
		ask.to = one[0]
		var hit := space.intersect_ray(ask)
		if hit.is_empty() or hit.position.distance_to(one[0]) < 0.16:
			warm += one[1] * maxf(0.12, to.normalized().dot(n)) / (0.35 + far * far) * smoothstep(one[2], one[2] * 0.6, far)
	_known[its] = Vector2(minf(sky, 1.6), minf(warm, 2.0))
	return _known[its]


# ---------------------------------------------------------------- into the scene
func add(node: Node, its_name: String, to: Node = scene) -> Node:
	node.name = its_name
	to.add_child(node, true)
	node.owner = scene
	return node


func material(kind: String) -> ShaderMaterial:
	if not _materials.has(kind):
		var one := ShaderMaterial.new()
		one.shader = load(LOOK + kind + ".gdshader")
		one.set_shader_parameter(kind, load(LOOK + kind + ".png"))
		if kind == "signs":
			one.render_priority = 1
		_materials[kind] = one
	return _materials[kind]


func mesh(corners: Array, kind: String, light: Callable) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_HALF)
	for corner: Array in corners:
		tool.set_normal(corner[1])
		tool.set_uv(corner[2])
		tool.set_color(corner[3])
		var lit: Vector2 = light.call(corner[0], corner[1])
		tool.set_custom(0, Color(corner[4], corner[5], lit.x, lit.y))
		tool.add_vertex(corner[0])
	tool.index()
	var made := tool.commit()
	made.surface_set_material(0, material(kind))
	return made


## All of it. ends: from where on a room is not drawn, in m.
func put_up(ends := {}) -> void:
	await process_frame
	var world := _prepare()
	await physics_frame
	await physics_frame
	var space := PhysicsServer3D.space_get_direct_state(world)
	var looks_like := add(Node3D.new(), "Look")
	var count := 0
	for title: String in faces:
		if title.begins_with("door "):
			continue
		var part := title.split("|")
		var shown: MeshInstance3D = add(MeshInstance3D.new(), title.replace("|", " ").replace(" ", "_"), looks_like)
		shown.mesh = mesh(faces[title], part[1], _light.bind(space))
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if part[1] == "town" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if ends.has(part[0]):
			# Measured from its middle.
			shown.visibility_range_end = ends[part[0]] + shown.mesh.get_aabb().size.length() / 2.0
		elif part[1] == "signs":
			shown.visibility_range_end = 62.0
		count += faces[title].size() / 3
	var body := add(StaticBody3D.new(), "Solid")
	for one: Array in solids:
		var shape := BoxShape3D.new()
		shape.size = one[1]
		var solid_part: CollisionShape3D = add(CollisionShape3D.new(), "Box", body)
		solid_part.shape = shape
		solid_part.transform = Transform3D(one[2], one[0])
	var points := PackedVector3Array()
	var index := PackedInt32Array()
	for one: Array in hides:
		var first := points.size()
		points.append_array(one)
		index.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var occluder := ArrayOccluder3D.new()
	occluder.set_arrays(points, index)
	(add(OccluderInstance3D.new(), "Hides") as OccluderInstance3D).occluder = occluder
	print("%d meshes, %d triangles, %d boxes, %d places with light" % [looks_like.get_child_count(), count, solids.size(), _known.size()])


## A door that swings, with one leaf or two. facing: in rad, 0: along x. build: draws one leaf, whose hinge is at 0 and which
## goes toward +x, or toward -x for the right one.
func door(title: String, at: Vector3, facing: float, wide: float, leaves: int, stuff: String, tint: Color, doors: Node, light := Vector2(0.4, 0), high := 2.18) -> DoubleDoor:
	var one: DoubleDoor = add(DoubleDoor.new(), title, doors)
	one.position = at
	one.rotation.y = facing
	one.swings_away = true
	one.prompt = "Open the door" if leaves == 1 else "Open the doors"
	var its_wide := wide / leaves
	for i in leaves:
		var way := 1.0 if i == 0 else -1.0
		var kept := faces
		faces = {}
		room = "leaf"
		opaque = false
		var m := its_wide / 2.0 * way
		box(Vector3(m, high / 2.0, 0), Vector3(its_wide - 0.02, high, 0.05), stuff, tint, {"loose": true, "leave": ""})
		for y: float in [0.28, 1.0, high - 0.16]:
			box(Vector3(m, y, 0), Vector3(its_wide - 0.06, 0.13, 0.075), stuff, tint.darkened(0.22), {"loose": true, "leave": ""})
		for x: float in [0.08, its_wide - 0.08]:
			box(Vector3(x * way, high / 2.0, 0), Vector3(0.11, high - 0.06, 0.07), stuff, tint.darkened(0.12), {"loose": true, "leave": ""})
		for z: float in [-0.055, 0.055]:
			bar([Vector3((its_wide - 0.1) * way, 1.02, z), Vector3((its_wide - 0.22) * way, 1.02, z)], 0.014, "paint", Color(0.5, 0.45, 0.32), 5)
		var body: AnimatableBody3D = add(AnimatableBody3D.new(), "LeafLeft" if i == 0 else "LeafRight", one)
		body.sync_to_physics = false
		body.position = Vector3(-wide / 2.0 * way, 0.01, 0)
		var shown: MeshInstance3D = add(MeshInstance3D.new(), "Mesh", body)
		shown.mesh = mesh(faces["leaf|town"], "town", func(_at: Vector3, _n: Vector3) -> Vector2: return light)
		var shape := BoxShape3D.new()
		shape.size = Vector3(its_wide, high, 0.06)
		var solid_part: CollisionShape3D = add(CollisionShape3D.new(), "Collision", body)
		solid_part.shape = shape
		solid_part.position = Vector3(m, high / 2.0, 0)
		faces = kept
		room = ""
		opaque = true
	var occluder: OccluderInstance3D = add(OccluderInstance3D.new(), "Occluder", one)
	var hides_it := BoxOccluder3D.new()
	hides_it.size = Vector3(wide, high, 0.05)
	occluder.occluder = hides_it
	occluder.position.y = high / 2.0
	return one
