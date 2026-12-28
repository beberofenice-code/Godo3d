extends SceneTree
## Bakes where the monsters of Craben can walk. Doors count as open: who comes to one opens it, or stops at a locked one.
## Run it again after tools/craben/build_floor.gd:
##   godot --headless --path . -s tools/craben/bake_navigation.gd -- 1F

## Stairs that belong to a floor.
const STAIRS := {"1F": "res://scenes/craben/stairs_c.scn"}
const RADIUS := 0.3
const HEIGHT := 1.8


func _initialize() -> void:
	var done := true
	for title in OS.get_cmdline_user_args():
		var floor: Node3D = load("res://scenes/craben/%s.scn" % title).instantiate()
		root.add_child(floor)
		if STAIRS.has(title):
			floor.add_child(load(STAIRS[title]).instantiate())
			for leaf in floor.find_children("Leaf*", "AnimatableBody3D", true, false):
				leaf.free()
		await process_frame
		for leaf in floor.find_children("Leaf*", "AnimatableBody3D", true, false):
			leaf.free()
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
		map.filter_baking_aabb = AABB(Vector3(-34, floor.position.y - 4.6, -42), Vector3(68, 6.7, 44))
		var source := NavigationMeshSourceGeometryData3D.new()
		NavigationServer3D.parse_source_geometry_data(map, source, floor)
		NavigationServer3D.bake_from_source_geometry_data(map, source)
		var out := "res://scenes/craben/%s_navigation.res" % title
		print("%s: %d polygons, %d corners" % [out, map.get_polygon_count(), map.get_vertices().size()])
		ResourceSaver.save(map, out)
		done = map.get_polygon_count() > 0 and done
		floor.queue_free()
	quit(0 if done else 1)
