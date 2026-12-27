extends SceneTree
## Draws the four floors for the map in the pause menu, out of what is solid in the level: assets/menu/map_*.png, one pixel
## for every 10 cm. Run it again after moving walls or furniture, one floor (0 to 3) or all:
##   godot --headless --path . -s tools/build_map.gd -- 1

const AREA := MapView.AREA
const CELL := 0.1
const FLOORS := GoalPlaces.FLOORS
## Above his head, and at his knees.
const WALL_AT := 1.75
const THINGS_AT := 0.55
const EDGE := Color("93a7b8")
const THING := Color("4a5a69")
const GROUND := Color("1c2630")
const STAIR := Color("2f4152")


func _initialize() -> void:
	var level: Node3D = load("res://scenes/greybox.tscn").instantiate()
	level.get_node("Things").free()
	level.set_script(null)
	root.add_child(level)
	for leaf: Node3D in level.find_children("Leaf*", "AnimatableBody3D", true, false):
		var door: DoubleDoor = leaf.get_parent()
		leaf.rotation.y = deg_to_rad(door.open_degrees if leaf.name == "LeafLeft" else -door.open_degrees)
	for door: SwingDoor in level.find_children("Door", "SwingDoor", true, false):
		door.rotation.y += deg_to_rad(door.degrees)
	for i in 4:
		await physics_frame
	var args := OS.get_cmdline_user_args()
	for floor in 4:
		if args.is_empty() or str(floor) in args:
			_draw(level.get_world_3d().direct_space_state, floor)
	quit()


func _draw(space: PhysicsDirectSpaceState3D, floor: int) -> void:
	var size := Vector2i((AREA.size / CELL).round())
	var picture := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var box := BoxShape3D.new()
	box.size = Vector3(CELL, 0.06, CELL)
	var at_wall := PhysicsShapeQueryParameters3D.new()
	at_wall.shape = box
	at_wall.collision_mask = 1
	var inside := _rooms(floor)
	var base: float = FLOORS[floor]
	for y in size.y:
		for x in size.x:
			var at := AREA.position + (Vector2(x, y) + Vector2.ONE * 0.5) * CELL
			if not inside.any(func(room: Rect2) -> bool: return room.has_point(at)):
				continue
			var color := Color.TRANSPARENT
			var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, base + 1.6, at.y), Vector3(at.x, base - 1.9, at.y), 1))
			if under:
				var high: float = under.position.y - base
				# Down there: the pit of the boiler room. Upstairs it is a roof, or where he fell.
				color = GROUND if absf(high) < 0.12 else THING if high > 0.0 else STAIR if floor == 0 else Color.TRANSPARENT
			at_wall.transform.origin = Vector3(at.x, base + THINGS_AT, at.y)
			if space.intersect_shape(at_wall, 1):
				color = THING
			at_wall.transform.origin.y = base + WALL_AT
			if space.intersect_shape(at_wall, 1):
				color = EDGE
			picture.set_pixel(x, y, color)
	var out := "res://assets/menu/map_%d.png" % floor
	picture.save_png(out)
	print(out, " ", size)


## Only what belongs to a room: behind the walls is nothing to see.
func _rooms(floor: int) -> Array[Rect2]:
	var all: Array[Rect2] = []
	var low: float = FLOORS[floor]
	for room: String in Hud.ROOMS:
		var box: AABB = Hud.ROOMS[room]
		if box.position.y < low + 0.5 and box.end.y > low + 1.5 and room != "15 CHUTE":
			all.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(0.35))
	return all
