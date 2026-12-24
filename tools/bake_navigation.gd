extends SceneTree
## Nobody walks in the yard. Bakes where Dr. Jose can walk on the first floor, the night nurse on the second and the stalker on the third. Run it again after moving walls or furniture:
##   godot --headless --path . -s tools/bake_navigation.gd

const FIRST_FLOOR := "res://scenes/greybox_navigation.res"
const EAST_WING := "res://scenes/ward_navigation.res"
const THIRD_FLOOR := "res://scenes/third_floor_navigation.res"


func _initialize() -> void:
	var level: Node3D = load("res://scenes/greybox.tscn").instantiate()
	for name: String in ["Player", "Jose", "Nurse", "Stalker", "Yard", "RoomKeeper"]:
		var body := level.get_node_or_null(name)
		if body:
			level.remove_child(body)
			body.free()
	level.set_script(null)
	root.add_child(level)
	# Doors stand open in the bake. Who walks there opens them or stops at them.
	for leaf: Node3D in level.find_children("Leaf*", "AnimatableBody3D", true, false):
		var door: DoubleDoor = leaf.get_parent()
		if door.bolted and door.remove_on_open:
			# Chained. A NavigationLink3D joins the two sides once the chain is off.
			continue
		leaf.rotation.y = deg_to_rad(door.open_degrees if leaf.name == "LeafLeft" else -door.open_degrees)
	for door: SwingDoor in level.find_children("Door", "SwingDoor", true, false):
		door.rotation.y += deg_to_rad(door.degrees)
	for i in 3:
		await physics_frame

	# The card gates count as shut, so he never goes up.
	var done := _bake(level, FIRST_FLOOR, AABB(Vector3(-33, -1, -30), Vector3(93, 4.9, 40)), 0.45, 1.9)
	# From the landing on, with the third floor gate open, up to the half landing. It is thin enough for the gap behind bed A.
	var gate: Gate = level.get_node("Landing/ThirdFloorGate")
	gate.rotation.y = deg_to_rad(gate.open_degrees)
	for i in 3:
		await physics_frame
	done = _bake(level, EAST_WING, AABB(Vector3(-10, 3.9, -16), Vector3(42, 2.6, 16)), 0.3, 1.8) and done
	# The sliding gate to the arrival counts as shut.
	done = _bake(level, THIRD_FLOOR, AABB(Vector3(-34, 7.9, -16), Vector3(60, 2.6, 17)), 0.45, 1.9) and done
	quit(0 if done else 1)


func _bake(level: Node3D, out: String, place: AABB, radius: float, height: float) -> bool:
	var map := NavigationMesh.new()
	map.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	map.geometry_collision_mask = 1
	map.cell_size = 0.05
	map.cell_height = 0.05
	map.agent_radius = radius
	map.agent_height = height
	map.agent_max_climb = 0.25
	map.agent_max_slope = 45.0
	map.region_min_size = 20.0
	map.filter_baking_aabb = place
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(map, source, level)
	NavigationServer3D.bake_from_source_geometry_data(map, source)
	print("%s: %d polygons, %d corners" % [out, map.get_polygon_count(), map.get_vertices().size()])
	ResourceSaver.save(map, out)
	return map.get_polygon_count() > 0
