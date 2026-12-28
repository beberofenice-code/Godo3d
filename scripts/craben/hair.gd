class_name Hair
extends Node3D
## The Mother's hair. It has grown over doors and stairs of Craben, and holds them. Steam makes it shrink and let go, see
## scripts/craben/steam_room.gd.

const HAIRS := 230
const SHRINKS := 2.6

var _mesh: MeshInstance3D


## Over a door, so wide and so high, before it on its +Z side.
static func over(wide: float, high: float) -> Hair:
	var one := Hair.new()
	one._mesh = MeshInstance3D.new()
	one._mesh.mesh = curtain(wide, high, false)
	one._mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one._mesh.visibility_range_end = 30.0
	one.add_child(one._mesh)
	return one


## It draws back to where it came from, and is gone.
static func burn(mesh: MeshInstance3D, high: float) -> void:
	var paint: StandardMaterial3D = mesh.mesh.surface_get_material(0).duplicate()
	mesh.material_override = paint
	var way := mesh.create_tween().set_parallel()
	way.tween_property(paint, "albedo_color", Color(3.2, 1.5, 0.8), SHRINKS * 0.3)
	way.tween_property(mesh, "scale", Vector3(0.86, 0.04, 0.5), SHRINKS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	way.tween_property(mesh, "position:y", mesh.position.y + high, SHRINKS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	way.chain().tween_callback(mesh.queue_free)


func shrink(high: float) -> void:
	burn(_mesh, high)


## Strands from the top to the floor, their middle at 0, seen from both sides. deep: some of it comes down on the floor.
static func curtain(wide: float, high: float, deep: bool) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 1988
	var hair := SurfaceTool.new()
	hair.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_wide := wide / 2.0
	for i in int(HAIRS * wide / 1.9):
		var x := random.randf_range(-half_wide, half_wide)
		var z := random.randf_range(-0.10, 0.22) if deep else random.randf_range(0.0, 0.07)
		var top := high if i % 4 else random.randf_range(high * 0.4, high * 0.85)
		var low := 0.0 if i % 3 else random.randf_range(0.2, 1.2)
		var bend := random.randf_range(-0.45, 0.45)
		var sway := random.randf_range(0.5, 2.0)
		var broad := random.randf_range(0.035, 0.10)
		var tone := random.randf_range(0.012, 0.045)
		var before: Array[Vector3] = []
		for k in 8:
			var t := k / 7.0
			var at := Vector3(clampf(x + bend * sin(t * PI * sway) * t, -half_wide, half_wide), lerpf(top, low, t), z + (0.07 if deep else 0.03) * sin(t * 5.0 + i) - (0.28 * t * t if deep and i % 5 == 0 else 0.0))
			before = _strand(hair, before, at, Vector3(broad * (1.0 - 0.75 * t), 0, 0.03 * sin(i * 1.7)), tone, Vector3(0, 0.15, -1 if deep else 1))
	for i in 40 if deep else 16:
		var from := Vector3(random.randf_range(-half_wide + 0.05, half_wide - 0.05), 0.006 + 0.0004 * i, -0.05 if deep else 0.02)
		var way := Vector3(random.randf_range(-0.4, 0.6), 0, -1 if deep else 1).normalized() * (1.0 if deep else 0.6)
		var before: Array[Vector3] = []
		for k in 6:
			var t := k / 5.0
			var at := from + way * t * random.randf_range(0.5, 1.0) + way.cross(Vector3.UP) * 0.12 * sin(t * 6.0 + i)
			before = _strand(hair, before, at, way.cross(Vector3.UP) * 0.035 * (1.0 - t), 0.02, Vector3.UP)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.42
	paint.metallic_specular = 0.6
	hair.index()
	var mesh := hair.commit()
	mesh.surface_set_material(0, paint)
	return mesh


static func _strand(hair: SurfaceTool, before: Array[Vector3], at: Vector3, half: Vector3, tone: float, look: Vector3) -> Array[Vector3]:
	var now: Array[Vector3] = [at - half, at + half]
	if before:
		for p: Vector3 in [before[0], before[1], now[1], before[0], now[1], now[0]]:
			hair.set_color(Color(tone, tone * 0.85, tone * 0.8))
			hair.set_normal((look + Vector3(0.5 * signf(p.x - at.x), 0, 0) * (1.0 - absf(look.y))).normalized())
			hair.add_vertex(p)
	return now
