extends SceneTree
## Takes the picture that hangs in the ambulance doorway when he is far off, see scripts/yard.gd. Needs a screen:
##   godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 -s tools/doorway_picture.gd

const PICTURE := "res://assets/textures/ex_doorway.png"
## In front of the middle of the opening.
const FROM := Vector3(39.0, 1.35, 8.2)
const AWAY := 14.0
const NEAR := 13.0


func _initialize() -> void:
	change_scene_to_file("res://scenes/greybox.tscn")
	await create_timer(0.6).timeout
	var player: Player = current_scene.get_node("Player")
	player.set_physics_process(false)
	(current_scene.get_node("Yard") as Yard).doors.open(true)
	player.global_position = Vector3(39, 0.02, 4)
	await create_timer(2.0).timeout
	player.flashlight.visible = false
	var view := SubViewport.new()
	view.size = Vector2i(768, 768)
	view.world_3d = root.world_3d
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_FRUSTUM
	# Without the player.
	camera.cull_mask = (player.get_node("Head/Camera") as Camera3D).cull_mask & ~4
	camera.global_position = FROM
	camera.near = NEAR
	camera.far = 60.0
	# 3.2 m high and wide at the doors.
	camera.size = 3.2 * NEAR / AWAY
	camera.current = true
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	# Only the opening, 2.8 x 2.58 m.
	picture = picture.get_region(Rect2i(50, 84, 670, 619))
	picture.resize(256, 236, Image.INTERPOLATE_LANCZOS)
	picture.save_png(PICTURE)
	print("saved ", PICTURE)
	quit()
