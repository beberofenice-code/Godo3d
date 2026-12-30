extends SceneTree
## Bakes where the infected of Bagakay can walk, and where Nicole can: she is too tall for the doors of houses, not for the
## church. Doors count as open. Run it again after tools/bagakay/build_town.gd:
##   godot --headless --path . -s tools/bagakay/bake_navigation.gd

const TOWN := "res://scenes/bagakay/town.scn"
## Name, how wide, how high.
const MAPS := [["navigation", 0.3, 1.8], ["navigation_tall", 0.5, 2.15]]

const TOWER := Rect2(7.2, -16.3, 6.6, 6.6)
const OPEN_TO_HER: Array[StringName] = [&"Church", &"SchoolGate"]


func _initialize() -> void:
	var town: Node3D = load(TOWN).instantiate()
	root.add_child(town)
	for leaf in town.find_children("Leaf*", "AnimatableBody3D", true, false):
		leaf.free()
	for i in 3:
		await physics_frame
	for one: Array in MAPS:
		if one[0] == "navigation_tall":
			for door in town.get_node("Doors").get_children():
				if door.name in OPEN_TO_HER:
					continue
				var shut := StaticBody3D.new()
				var part := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(2.4, 2.4, 0.5)
				part.shape = box
				part.position.y = 1.2
				shut.add_child(part)
				door.add_child(shut)
			for i in 3:
				await physics_frame
		var map := NavigationMesh.new()
		map.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
		map.geometry_collision_mask = 1
		map.cell_size = 0.1
		map.cell_height = 0.05
		map.agent_radius = one[1]
		map.agent_height = one[2]
		map.agent_max_climb = 0.1
		map.region_min_size = 20.0
		map.filter_baking_aabb = AABB(Vector3(-62, -0.6, -48), Vector3(124, 3.0 if one[0] == "navigation_tall" else 7.2, 88))
		var source := NavigationMeshSourceGeometryData3D.new()
		NavigationServer3D.parse_source_geometry_data(map, source, town)
		NavigationServer3D.bake_from_source_geometry_data(map, source)
		if one[0] != "navigation_tall":
			_only_tower_above(map)
		print("%s: %d polygons" % [one[0], map.get_polygon_count()])
		ResourceSaver.save(map, "res://scenes/bagakay/%s.res" % one[0])
	quit()


## Up there one can stand on the tower in the park, and on no roof.
func _only_tower_above(map: NavigationMesh) -> void:
	var points := map.get_vertices()
	var kept: Array[PackedInt32Array] = []
	for i in map.get_polygon_count():
		var one := map.get_polygon(i)
		var highest := -INF
		var is_there := true
		for k in one:
			highest = maxf(highest, points[k].y)
			is_there = is_there and TOWER.has_point(Vector2(points[k].x, points[k].z))
		if highest < 1.6 or is_there and highest < 5.0:
			kept.append(one)
	map.clear_polygons()
	for one in kept:
		map.add_polygon(one)
