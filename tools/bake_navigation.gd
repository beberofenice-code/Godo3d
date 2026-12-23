extends SceneTree
## Bakes where Dr. Jose can walk. Run it again after moving walls or furniture:
##   godot --headless --path . -s tools/bake_navigation.gd

const OUT := "res://scenes/greybox_navigation.res"


func _initialize() -> void:
	var level: Node3D = load("res://scenes/greybox.tscn").instantiate()
	for name: String in ["Player", "Jose"]:
		var body := level.get_node_or_null(name)
		if body:
			level.remove_child(body)
			body.free()
	level.set_script(null)
	root.add_child(level)
	# Doors stand open in the bake. Jose opens or stops at them himself.
	for leaf: Node3D in level.find_children("Leaf*", "AnimatableBody3D", true, false):
		var door: DoubleDoor = leaf.get_parent()
		leaf.rotation.y = deg_to_rad(door.open_degrees if leaf.name == "LeafLeft" else -door.open_degrees)
	for i in 3:
		await physics_frame

	var map := NavigationMesh.new()
	map.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	map.geometry_collision_mask = 1
	map.cell_size = 0.05
	map.cell_height = 0.05
	map.agent_radius = 0.45
	map.agent_height = 1.9
	map.agent_max_climb = 0.25
	map.agent_max_slope = 45.0
	map.region_min_size = 20.0
	# First floor only. The card gates count as shut, so he never goes up.
	map.filter_baking_aabb = AABB(Vector3(-20, -1, -30), Vector3(80, 4.9, 40))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(map, source, level)
	NavigationServer3D.bake_from_source_geometry_data(map, source)
	print("%d polygons, %d corners" % [map.get_polygon_count(), map.get_vertices().size()])
	ResourceSaver.save(map, OUT)
	quit(0 if map.get_polygon_count() else 1)
