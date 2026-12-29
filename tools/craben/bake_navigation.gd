extends SceneTree
## Bakes where the monsters of Craben can walk. Doors count as open: who comes to one opens it, or stops at a locked one.
## Run it again after tools/craben/build_floor.gd and tools/craben/hiding.py:
##   godot --headless --path . -s tools/craben/bake_navigation.gd

## The floors and how high they lie, and the stairs between them. One map for all, so that they can come after him.
const FLOORS := {"B1": -4.0, "1F": 0.0, "2F": 4.0, "3F": 8.0}
const STAIRS: Array[String] = ["stairs_a", "stairs_c"]
const OUT := "res://scenes/craben/navigation.res"
const RADIUS := 0.3
const HEIGHT := 1.8


func _initialize() -> void:
	var house := Node3D.new()
	root.add_child(house)
	for title: String in FLOORS:
		var floor: Node3D = load("res://scenes/craben/%s.scn" % title).instantiate()
		floor.position.y = FLOORS[title]
		house.add_child(floor)
		for leaf in floor.find_children("Leaf*", "AnimatableBody3D", true, false):
			leaf.free()
	for title in STAIRS:
		var stairs: Node3D = load("res://scenes/craben/%s.scn" % title).instantiate()
		house.add_child(stairs)
		for shut: String in ["Hair", "Gate"]:
			if stairs.has_node(shut):
				stairs.get_node(shut).free()
	for place: Array in HidingPlaces.ALL:
		if place[0] == "locker":
			house.add_child(CrabenHiding.solid(place))
	for i in 3:
		await physics_frame
	var map := NavigationMesh.new()
	map.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	map.geometry_collision_mask = 1
	map.cell_size = 0.05
	map.cell_height = 0.05
	map.agent_radius = RADIUS
	map.agent_height = HEIGHT
	map.agent_max_climb = 0.1
	map.region_min_size = 20.0
	map.filter_baking_aabb = AABB(Vector3(-34, -4.6, -42), Vector3(68, FLOORS.values().max() + 4.6 + 2.1, 44))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(map, source, house)
	NavigationServer3D.bake_from_source_geometry_data(map, source)
	print("%s: %d polygons, %d corners" % [OUT, map.get_polygon_count(), map.get_vertices().size()])
	ResourceSaver.save(map, OUT)
	house.free()
	quit(0 if map.get_polygon_count() > 0 else 1)
