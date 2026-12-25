extends SceneTree
## Looks for places where a knife, a bottle, a dish or a pipe can lie: flat, free, and near enough to a spot where he can
## stand and reach it. Prints the best spot of every table, bed and floor corner, for LooseThings.PLACES.
##
##   godot --headless --path . --fixed-fps 60 -s tools/place_arms.gd [-- "part of a room's name" ...]
##   godot --headless --path . --fixed-fps 60 -s tools/place_arms.gd -- check     goes through the places there are

const STEP := 0.2
## It needs so much free room around it, in m.
const ROOM := 0.13
const FLAT := 0.012
## His eyes, and how far he reaches.
const EYES := 1.66
const REACH := 1.75
const STANDS := 0.4

var _space: PhysicsDirectSpaceState3D
var _taken: Array[Vector3] = []


func _initialize() -> void:
	change_scene_to_file("res://scenes/greybox.tscn")
	for i in 40:
		await physics_frame
	var level := current_scene
	level.get_node("Player").global_position = Vector3(0, -80, 0)
	for hunter in get_nodes_in_group("hunters"):
		hunter.process_mode = Node.PROCESS_MODE_DISABLED
		hunter.global_position = Vector3(0, -90, 0)
	for i in 4:
		await physics_frame
	_space = level.get_world_3d().direct_space_state
	for body: Node in level.find_children("*", "CollisionObject3D", true, false):
		if body.has_method("interact") and not body.get_parent() is LooseThings:
			_taken.append(body.global_position)
	var asked := OS.get_cmdline_user_args()
	if "check" in asked:
		_check()
	else:
		for room: String in Hud.ROOMS:
			if asked.is_empty() or Array(asked).any(func(part: String) -> bool: return part in room):
				_look_through(room, Hud.ROOMS[room])
	quit()


func _check() -> void:
	for place: Array in LooseThings.PLACES:
		var at: Vector3 = place[1]
		var down := _ray(at + Vector3.UP * 0.12, at + Vector3.DOWN * 0.2)
		var gap: float = at.y - down.position.y if down else 9.0
		var stand := _stand_for(at)
		print("%s %s %s %s: %s" % ["ok " if gap > -0.005 and gap < 0.07 and stand != Vector3.INF else "BAD", Hud.room_at(at), place[0], at,
				"%.3f above %s, reached from %s" % [gap, down.collider.name if down else &"nothing", stand.snappedf(0.01)]])


func _look_through(room: String, box: AABB) -> void:
	var best := {}
	var x := box.position.x + STEP
	while x < box.end.x:
		var z := box.position.z + STEP
		while z < box.end.z:
			for start: float in [2.2, 3.4, 6.2, 7.4]:
				if start > box.size.y + 0.3:
					continue
				var hit := _ray(Vector3(x, box.position.y + start, z), Vector3(x, box.position.y, z))
				if hit and hit.normal.y > 0.98 and _is_flat(hit.position):
					var stand := _stand_for(hit.position)
					if stand != Vector3.INF:
						var high: float = hit.position.y - stand.y
						var key := "%s %.2f" % [current_scene.get_path_to(hit.collider), high]
						var far := Vector2(stand.x - x, stand.z - z).length()
						if not best.has(key) or far < best[key][1]:
							best[key] = [hit.position, far, stand]
			z += STEP
		x += STEP
	for key: String in best:
		print("%s | %s | %s | from %s" % [room, key, best[key][0].snappedf(0.01), best[key][2].snappedf(0.1)])


func _is_flat(at: Vector3) -> bool:
	for taken in _taken:
		if taken.distance_to(at) < 0.4:
			return false
	for side: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var by := at + Vector3(side.x, 0, side.y) * ROOM
		var hit := _ray(by + Vector3.UP * 0.4, by + Vector3.DOWN * 0.1)
		if not hit or absf(hit.position.y - at.y) > FLAT:
			return false
	return true


## Where he stands to take it, or Vector3.INF.
func _stand_for(at: Vector3) -> Vector3:
	var man := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.7
	man.shape = shape
	man.collision_mask = 1
	for far: float in [0.5, 0.7, 0.9, 1.1, 1.3]:
		for i in 12:
			var by := at + Vector3(far, 0, 0).rotated(Vector3.UP, TAU * i / 12.0)
			var floor_hit := _ray(by + Vector3.UP * 0.5, by + Vector3.DOWN * STANDS * 3.2)
			if not floor_hit or floor_hit.normal.y < 0.98:
				continue
			var stand: Vector3 = floor_hit.position
			# He stands on one of the floors, not on the table.
			if absf(stand.y - roundf(stand.y / 4.0) * 4.0) > 0.06 or at.y - stand.y < -0.05 or at.y - stand.y > 1.25:
				continue
			man.transform.origin = stand + Vector3.UP * (shape.height / 2.0 + 0.03)
			var eyes := stand + Vector3.UP * EYES
			var target := at + Vector3.UP * 0.08
			if eyes.distance_to(target) < REACH and _space.intersect_shape(man, 1).is_empty() and not _ray(eyes, target):
				return stand
	return Vector3.INF


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
