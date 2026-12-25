class_name ChainedDoors
extends StaticBody3D
## Fire doors that are chained shut for a whole quarantine shift. They stand in front of the doors that are there anyway,
## so neither he nor anything that hunts gets through. The origin is the middle of the doorway, on the floor.

const HIGH := 2.2
const THICK := 0.16


## leaves: there are no doors behind it, so it brings its own.
static func make(parent: Node3D, node_name: String, at: Vector3, yaw: float, wide: float, layer: int, leaves := false) -> ChainedDoors:
	var one := ChainedDoors.new()
	one.name = node_name
	one.position = at
	one.rotation.y = yaw
	ShiftProp.solid(one, Vector3(wide, HIGH, THICK), Vector3(0, HIGH / 2.0, 0))
	if leaves:
		for side: float in [-1.0, 1.0]:
			ShiftProp.box(one, Vector3(wide / 2.0 - 0.01, HIGH, 0.06), Vector3(side * wide / 4.0, HIGH / 2.0, 0), ShiftProp.STEEL, layer)
			ShiftProp.box(one, Vector3(0.16, 0.5, 0.07), Vector3(side * wide / 4.0, 1.5, 0), ShiftProp.DARK, layer)
	for face: float in [-1.0, 1.0]:
		var out := face * (THICK / 2.0 + 0.01)
		for tilt: float in [-1.0, 1.0]:
			ShiftProp.chain(one, Vector3(-wide * 0.42, 1.05 - tilt * 0.38, out), Vector3(wide * 0.42, 1.05 + tilt * 0.38, out), layer)
		var lock := Node3D.new()
		lock.position = Vector3(0, 1.02, out + face * 0.03)
		lock.rotation.y = 0.0 if face > 0.0 else PI
		one.add_child(lock)
		ShiftProp.box(lock, Vector3(0.11, 0.12, 0.05), Vector3.ZERO, ShiftProp.AMBER, layer)
		ShiftProp.box(lock, Vector3(0.44, 0.17, 0.012), Vector3(0, 0.62, 0), ShiftProp.RED, layer)
		ShiftProp.text(lock, "QUARANTINE", Vector3(0, 0.62, 0.009), 90, Color.WHITE, layer)
	var wall := OccluderInstance3D.new()
	var form := BoxOccluder3D.new()
	form.size = Vector3(wide, HIGH, 0.02)
	wall.occluder = form
	wall.position.y = HIGH / 2.0
	one.add_child(wall)
	parent.add_child(one)
	return one


func get_prompt(_player: Player) -> String:
	return "Chained"


func interact(player: Player) -> void:
	player.hud.show_message("Chained for this shift. There is another way round.")
	Sounds.on(player, "chain_pull", -5.0)


## Takes the doorway out of a walk map, so whatever hunts goes the other way round, too. Every polygon that crosses the
## door is cut in two along it, with a gap between.
static func cut(region: NavigationRegion3D, at: Vector3, yaw: float, wide: float) -> void:
	const GAP := 0.3
	var old := region.navigation_mesh
	var way := Transform3D(Basis(Vector3.UP, yaw), at).affine_inverse() * region.global_transform
	var corners := old.get_vertices()
	var fresh := old.duplicate() as NavigationMesh
	fresh.clear_polygons()
	var made := {}
	for i in old.get_polygon_count():
		var polygon := old.get_polygon(i)
		var shape: Array[Vector3] = []
		for corner in polygon:
			shape.append(way * corners[corner])
		if not _crosses(shape, wide):
			fresh.add_polygon(polygon)
			continue
		for side: float in [-1.0, 1.0]:
			var piece := PackedInt32Array()
			for k in shape.size():
				var a := shape[k]
				var b := shape[(k + 1) % shape.size()]
				if a.z * side >= GAP:
					piece.append(polygon[k])
				if (a.z * side >= GAP) != (b.z * side >= GAP):
					var on_edge := (way.affine_inverse() * a.lerp(b, (GAP * side - a.z) / (b.z - a.z))).snappedf(0.001)
					if not made.has(on_edge):
						made[on_edge] = corners.size()
						corners.append(on_edge)
					piece.append(made[on_edge])
			if piece.size() > 2:
				fresh.add_polygon(piece)
	fresh.vertices = corners
	region.navigation_mesh = fresh


static func _crosses(shape: Array[Vector3], wide: float) -> bool:
	var box := AABB(shape[0], Vector3.ZERO)
	for corner in shape:
		box = box.expand(corner)
	return box.position.z < 0.3 and box.end.z > -0.3 and box.position.x < wide / 2.0 and box.end.x > -wide / 2.0 and absf(box.get_center().y) < 1.0
