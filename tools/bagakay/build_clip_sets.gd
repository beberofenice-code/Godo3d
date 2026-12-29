extends "res://tools/bagakay/build_town.gd"
## Builds Nicole's house as it was on the evening it began, for the clip: scenes/clip/bagakay_sets.scn. Its lamps are on, and
## behind the frame of the mirror there is the bathroom once more, the other way round.
##     godot --headless --path . -s tools/bagakay/build_clip_sets.gd

const SETS := "res://scenes/clip/bagakay_sets.scn"
const MIRROR_Z := 16.2


func _initialize() -> void:
	clean = true
	scene.name = "BagakaySets"
	dice.seed = 1992
	doors = add(Node3D.new(), "Doors")
	_her_house()
	_behind_the_mirror()
	_lamps()
	await put_up()
	var house: Node3D = scene.get_node("Look")
	house.name = "HerHouse"
	for one in ["Solid", "Hides"]:
		scene.get_node(one).free()
	# Of a door only what is seen.
	for one: Node3D in doors.get_children():
		var leaf := add(Node3D.new(), "Leaf" + one.name, house) as Node3D
		var body: Node3D = one.get_node("LeafLeft")
		leaf.transform = one.transform * body.transform
		var shown: MeshInstance3D = add(MeshInstance3D.new(), "Mesh", leaf)
		shown.mesh = (body.get_node("Mesh") as MeshInstance3D).mesh
	doors.free()
	var made := PackedScene.new()
	made.pack(scene)
	print(SETS, " ", error_string(ResourceSaver.save(made, SETS, ResourceSaver.FLAG_COMPRESS)))
	quit()


func _behind_the_mirror() -> void:
	var inside := Color(0.8, 0.9, 0.92)
	var z := MIRROR_Z - 5.6
	box(Vector3(-7.1, 1.5, z - 0.05), Vector3(3.6, 3.0, 0.1), "plaster", inside, {"leave": "z-"})
	for x: float in [-8.95, -5.25]:
		box(Vector3(x, 1.5, MIRROR_Z - 2.9), Vector3(0.1, 3.0, 5.6), "plaster", inside)
	box(Vector3(-7.1, 3.0, MIRROR_Z - 2.9), Vector3(3.6, 0.1, 5.6), "plaster", Color(0.74, 0.72, 0.66), {"leave": "y+"})
	flat(Rect2(-8.9, z, 3.6, 5.6), 0.025, "tiles", Color(0.9, 1.0, 1.0))
	box(Vector3(-7.27, 1.09, z + 0.03), Vector3(1.1, 2.18, 0.05), "wood", Color(0.80, 0.78, 0.70))


func _lamps() -> void:
	for at: Vector3 in [Vector3(-4.6, 2.55, 24.6), Vector3(0.6, 2.55, 25.0)]:
		box(at + Vector3.UP * 0.22, Vector3(0.02, 0.4, 0.02), "rubber", WHITE, {"leave": ""})
		box(at, Vector3(0.42, 0.16, 0.42), "cloth", Color(1.0, 0.86, 0.62), {"glow": 1.1, "leave": ""})
		candles.append([at - Vector3.UP * 0.25, 3.0, 9.0])
	for z: float in [16.34, 2.0 * MIRROR_Z - 16.34]:
		box(Vector3(-7.1, 2.36, z), Vector3(0.6, 0.07, 0.10), "paint", Color(1, 1, 0.94), {"glow": 1.6})
		candles.append([Vector3(-7.1, 2.3, z + signf(z - MIRROR_Z) * 0.4), 1.5, 7.0])
