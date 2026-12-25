extends SceneTree
## Makes what scripts/haunts.gd shows: the faces and shadows behind frosted glass, from the monsters themselves, a wet
## footprint, and the hand that comes out from under a bed. Needs a window (or xvfb):
##   godot --path . -s tools/build_ghosts.gd

const OUT := "res://assets/textures/"
const FACE := 128
const SHADOW := Vector2i(64, 128)

var view := SubViewport.new()
var camera := Camera3D.new()


func _initialize() -> void:
	await process_frame
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.size = Vector2i(512, 512)
	root.add_child(view)
	view.add_child(camera)
	camera.fov = 30.0
	var light := OmniLight3D.new()
	light.omni_range = 6.0
	light.light_energy = 2.2
	light.light_color = Color("dce8ee")
	view.add_child(light)
	for who: String in ["jose", "nurse"]:
		var model := await _pose(who)
		var head := _head_of(model)
		var ahead := Vector3(0, 0, 1)
		light.position = head + ahead * 1.0 + Vector3(0.4, 0.5, 0)
		camera.look_at_from_position(head + ahead * 0.86 + Vector3(0, 0.04, 0), head + Vector3(0, 0.05, 0))
		_save(_frosted(await _picture(Vector2i(512, 512))), "ghost_%s.png" % who)
		light.light_energy = 0.0
		camera.look_at_from_position(Vector3(0, 1.3, 6.0), Vector3(0, 1.3, 0))
		camera.fov = 25.0
		_save(_dark(await _picture(Vector2i(256, 512))), "ghost_%s_shadow.png" % who)
		light.light_energy = 2.2
		camera.fov = 30.0
		model.free()
	_save(_footprint(), "ghost_footprint.png")
	_build_hand()
	quit()


func _pose(who: String) -> Node3D:
	var model: Node3D = (load("res://assets/characters/%s/%s.glb" % [who, who]) as PackedScene).instantiate()
	view.add_child(model)
	var scene: Node = (load("res://scenes/characters/%s.tscn" % who) as PackedScene).instantiate()
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var materials: Array = scene.surface_materials
	for i in mini(materials.size(), mesh.get_surface_override_material_count()):
		mesh.set_surface_override_material(i, materials[i])
	scene.free()
	var moves: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	moves.play("Idle")
	moves.seek(0.5, true)
	moves.pause()
	for i in 3:
		await process_frame
	return model


func _head_of(model: Node3D) -> Vector3:
	var bones: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	return (bones.global_transform * bones.get_bone_global_pose(bones.find_bone("Head"))).origin


func _picture(size: Vector2i) -> Image:
	view.size = size
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()


## As through frosted glass: soft, pale, and gone toward the edge.
func _frosted(from: Image) -> Image:
	from.resize(44, 44, Image.INTERPOLATE_LANCZOS)
	from.resize(FACE, FACE, Image.INTERPOLATE_CUBIC)
	for y in FACE:
		for x in FACE:
			var color := from.get_pixel(x, y)
			var out := Vector2(x + 0.5, y + 0.5) / FACE * 2.0 - Vector2.ONE
			color = color.lerp(Color(0.72, 0.8, 0.8, color.a), 0.12)
			color.a *= 1.0 - smoothstep(0.72, 1.0, out.length())
			from.set_pixel(x, y, color)
	return from


func _dark(from: Image) -> Image:
	from.resize(20, 40, Image.INTERPOLATE_LANCZOS)
	from.resize(SHADOW.x, SHADOW.y, Image.INTERPOLATE_CUBIC)
	for y in SHADOW.y:
		for x in SHADOW.x:
			from.set_pixel(x, y, Color(0.01, 0.012, 0.016, clampf(from.get_pixel(x, y).a, 0.0, 1.0) * 0.86))
	return from


## A bare left foot, toes up.
func _footprint() -> Image:
	var size := Vector2i(48, 96)
	var picture := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	# Middle and half axes, from 0 to 1.
	var spots: Array[Rect2] = [Rect2(0.5, 0.86, 0.2, 0.11), Rect2(0.42, 0.62, 0.12, 0.2), Rect2(0.5, 0.36, 0.3, 0.14),
			Rect2(0.76, 0.14, 0.1, 0.07), Rect2(0.58, 0.11, 0.065, 0.045), Rect2(0.43, 0.13, 0.055, 0.04), Rect2(0.3, 0.17, 0.05, 0.036), Rect2(0.18, 0.23, 0.045, 0.032)]
	for y in size.y:
		for x in size.x:
			var at := Vector2((x + 0.5) / size.x, (y + 0.5) / size.y)
			var wet := 0.0
			for spot in spots:
				wet = maxf(wet, 1.0 - smoothstep(0.72, 1.08, ((at - spot.position) / spot.size).length()))
			picture.set_pixel(x, y, Color(1, 1, 1, wet * (0.8 + 0.2 * sin(x * 0.31 + y * 0.13) * cos(y * 0.23))))
	picture.generate_mipmaps()
	return picture


func _save(picture: Image, name: String) -> void:
	print(name, " ", picture.save_png(ProjectSettings.globalize_path(OUT + name)))


# ---------------------------------------------------------------- the hand, palm down, it reaches toward -Z

const SKIN := Color("87948f")
const SKIN_DARK := Color("56615e")
const NAIL := Color("2c2320")

var tool := SurfaceTool.new()


func _build_hand() -> void:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube([Vector3(0, 0.05, 0.62), Vector3(0, 0.055, 0.3), Vector3(0, 0.07, 0.06), Vector3(0, 0.075, 0.0)], [0.052, 0.048, 0.03, 0.034], SKIN_DARK, 0.85)
	_tube([Vector3(0, 0.075, 0.01), Vector3(0, 0.068, -0.05), Vector3(0, 0.05, -0.105)], [0.036, 0.05, 0.046], SKIN, 0.42)
	for finger in 4:
		var x := (finger - 1.5) * 0.026
		var long: float = [0.082, 0.098, 0.093, 0.07][finger]
		var spread := (finger - 1.5) * 0.16
		var way := Vector3(sin(spread), 0, -cos(spread))
		var root_at := Vector3(x, 0.052, -0.1)
		var knuckle := root_at + way * long * 0.52 + Vector3.UP * 0.02
		var joint := knuckle + way * long * 0.5 + Vector3.DOWN * 0.026
		var tip := joint + way * long * 0.34 + Vector3.DOWN * 0.036
		_tube([root_at, knuckle, joint, tip], [0.0125, 0.0125, 0.0105, 0.006], SKIN, 1.0)
		_tube([joint + Vector3.UP * 0.006, tip + way * 0.012 + Vector3.UP * 0.001], [0.0075, 0.003], NAIL, 0.7)
	var side := Vector3(-0.045, 0.055, -0.03)
	var bend := side + Vector3(-0.035, 0.0, -0.045)
	_tube([side, bend, bend + Vector3(-0.004, -0.03, -0.045)], [0.017, 0.014, 0.007], SKIN, 1.0)
	tool.generate_normals()
	var mesh := tool.commit()
	mesh.resource_name = "ReachingHand"
	print("hand ", ResourceSaver.save(mesh, "res://assets/models/reaching_hand.res", ResourceSaver.FLAG_COMPRESS), " ", mesh.get_faces().size() / 3, " triangles")


## Rings of six around these points. flat: how high it is for its width.
func _tube(points: Array, wide: Array, color: Color, flat: float) -> void:
	const SIDES := 6
	tool.set_smooth_group(-1)
	for i in points.size() - 1:
		for side in SIDES:
			var corners: Array[Vector3] = []
			for one: Vector2i in [Vector2i(i, side), Vector2i(i + 1, side), Vector2i(i + 1, side + 1), Vector2i(i, side + 1)]:
				var angle := TAU * one.y / SIDES
				corners.append((points[one.x] as Vector3) + Vector3(cos(angle), sin(angle) * flat, 0) * (wide[one.x] as float))
			tool.set_color(color.darkened(0.06 * (side % 3)))
			for corner: int in [0, 2, 1, 0, 3, 2]:
				tool.add_vertex(corners[corner])
	# The far end is shut.
	var last := points.size() - 1
	for side in SIDES:
		tool.set_color(color)
		for corner: Vector3 in [Vector3.ZERO, Vector3(cos(TAU * (side + 1) / SIDES), sin(TAU * (side + 1) / SIDES) * flat, 0), Vector3(cos(TAU * side / SIDES), sin(TAU * side / SIDES) * flat, 0)]:
			tool.add_vertex((points[last] as Vector3) + corner * (wide[last] as float))
