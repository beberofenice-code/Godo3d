extends SceneTree
## The pictures for the page of the game: the cover, 630 x 500, and five screenshots, 1920 x 1080, into docs/store.
## Everything in them is the game itself, as the phones draw it, with the best graphics settings. One at a time, on a
## computer with a screen or with xvfb-run:
##   xvfb-run -s "-screen 0 1920x1080x24" godot --path . --rendering-method gl_compatibility --resolution 1920x1080 \
##     -s tools/take_store_pictures.gd -- cover | doctor | nurse | films | patient | friends [folder]

const LEVEL := "res://scenes/greybox.tscn"
const COVER := Vector2i(630, 500)

var _folder := ProjectSettings.globalize_path("res://docs/store")

var level: Node3D
var player: Player


func _initialize() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	Settings.path = "user://settings_test_%d.cfg" % OS.get_process_id()
	Settings.change("preset", "high")
	ProjectSettings.set_setting("application/config/test_build", 0)
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		_folder = args[1]
	await call("_" + args[0])
	quit()


## Dr. Jose in front of the chained doors of the main menu, and the logo.
func _cover() -> void:
	# Drawn twice as large, which makes the edges smooth.
	var view := SubViewport.new()
	view.size = COVER * 2
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var corridor: Node3D = (load("res://scenes/ui/menu_corridor.tscn") as PackedScene).instantiate()
	view.add_child(corridor)
	corridor.set_process(false)
	view.msaa_3d = Viewport.MSAA_4X
	corridor.get_node("Jose").visible = false
	corridor.get_node("Lamp").visible = false

	var jose: Jose = (load("res://scenes/characters/jose.tscn") as PackedScene).instantiate()
	view.add_child(jose)
	jose.get_node("Visits").process_mode = Node.PROCESS_MODE_DISABLED
	_pose(jose, "Swing", 0.25, Vector3(-0.3, 0.0, -4.3), PI - deg_to_rad(4.0))

	var front := SpotLight3D.new()
	front.light_color = Color(0.72, 0.86, 1.0)
	front.light_energy = 4.5
	front.spot_range = 7.0
	front.spot_angle = 24.0
	front.spot_angle_attenuation = 1.6
	front.shadow_enabled = true
	front.shadow_bias = 0.4
	front.shadow_normal_bias = 3.0
	view.add_child(front)
	front.look_at_from_position(Vector3(-0.9, 1.9, -1.4), jose.global_position + Vector3(0.0, 1.35, 0.0))

	# The corridor vanishes on the right, as in the main menu. The logo is on the left.
	var vanish := 0.68
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.position = Vector3(0.0, 1.45, -1.6)
	camera.rotation.x = deg_to_rad(2.0)
	var high := 2.0 * 0.05 * tan(deg_to_rad(26.0))
	camera.set_frustum(high, Vector2((0.5 - vanish) * high * COVER.x / COVER.y, 0.0), 0.05, 14.0)
	camera.make_current()

	var night := Color(0.02, 0.022, 0.032)
	var edges := _shade(view, [0.0, 0.5, 1.0], [Color(night, 0.0), Color(night, 0.12), Color(night, 0.92)], Rect2(Vector2.ZERO, view.size))
	edges.fill = GradientTexture2D.FILL_RADIAL
	edges.fill_from = Vector2(vanish, 0.36)
	edges.fill_to = Vector2(vanish + 0.62, 0.36)
	_shade(view, [0.0, 0.45, 1.0], [Color(night, 0.0), Color(night, 0.32), Color(night, 0.97)], Rect2(0.0, view.size.y * 0.42, view.size.x, view.size.y * 0.58))
	var logo := TextureRect.new()
	logo.texture = load("res://assets/menu/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size = Vector2(620.0, 420.0)
	logo.position = Vector2(46.0, 485.0)
	view.add_child(logo)
	await _frames(6)
	await _save(view, "cover.png", COVER)


## He comes down the main hallway.
func _doctor() -> void:
	await _enter()
	(level.get_node("Emergency/Quarantine/Doors") as DoubleDoor).open(true)
	await _stand(Vector3(11.6, 0.02, -8.5), Vector3(14.6, 1.35, -8.45))
	var jose: Jose = level.get_node("Jose")
	jose.turn_up(Vector3(14.3, 0.02, -8.1), PI / 2.0)
	jose.state = Hunter.State.HUNT
	_pose(jose, "Hunt", 0.2, Vector3(14.3, 0.02, -8.1), PI / 2.0 + 0.1)
	await _save(root, "1_dr_jose.jpg")


## The night nurse between the beds, in the light of the moon.
func _nurse() -> void:
	await _enter()
	await _stand(Vector3(18.6, 4.02, -9.4), Vector3(17.4, 5.3, -13.0))
	var nurse: NightNurse = level.get_node("Nurse")
	nurse.awake = true
	nurse.turn_up(Vector3(17.85, 4.02, -11.6), PI)
	nurse.state = Hunter.State.HUNT
	_pose(nurse, "Grab", 0.25, Vector3(17.85, 4.02, -11.6), PI + 0.32)
	await _save(root, "2_night_nurse.jpg")


## The X-ray films of mission 4.
func _films() -> void:
	await _enter()
	for path: String in ["Emergency/Quarantine/Doors", "Pharmacy/CorridorDoor", "Hallway/Doors/DiagnosticsDoors"]:
		(level.get_node(path) as DoubleDoor).open(true)
	var films: XrayFilms = level.get_node("Radiology/Lightboxes/Puzzle")
	await _stand(Vector3(16.9, 0.02, -12.5), films.global_position + Vector3(-0.2, -0.1, 0.0))
	await _save(root, "3_x_ray_films.jpg")


## Santos, strapped to his bed in room 204.
func _patient() -> void:
	await _enter()
	await _stand(Vector3(29.4, 4.02, -3.6), Vector3(28.3, 4.9, -5.4))
	await _save(root, "4_patient.jpg")


## Three on three phones, at the start.
func _friends() -> void:
	Network.port = 31871
	RoomFinder.port = 31870
	RoomFinder.call_to = "127.0.0.1"
	var net := Network.it
	net.host(load("res://maps/waipu_hospital.tres"))
	GameSession.players[77] = {"name": "Player_Two", "character_id": "pedro", "slot": 1, "ready": true, "ping": 34}
	GameSession.players[78] = {"name": "Player_Three", "character_id": "jose", "slot": 2, "ready": true, "ping": 41}
	net.start_match()
	net.phase = Network.Phase.MATCH
	await _enter()
	net.voice._turn(Voice.Mic.ON)
	var at := Vector3(31.4, 0.02, -10.5)
	await _stand(at, at + Vector3(-3.0, 1.5, 0.0))
	for i in 24:
		var now := Time.get_ticks_msec()
		net.teammate_moved.emit(77, at + Vector3(-2.3, 0.0, -0.62), Vector2(-PI / 2.0 - 0.35, 0.0), 2, now)
		net.teammate_moved.emit(78, at + Vector3(-2.5, 0.0, 0.98), Vector2(-PI / 2.0 + 0.5, 0.05), 2, now)
		await create_timer(0.05).timeout
	await _save(root, "5_co_op.jpg")


func _enter() -> void:
	change_scene_to_file(LEVEL)
	while not current_scene or not current_scene.has_node("Player"):
		await process_frame
	level = current_scene
	player = level.get_node("Player")
	for hunter: Hunter in level.find_children("*", "Hunter", true, false):
		hunter.set_physics_process(false)
		hunter.get_node(^"Visits" if hunter.has_node(^"Visits") else ^"Director").process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(10)
	# With the buttons of a phone.
	player.hud.touch.switch_on(true)


func _stand(at: Vector3, look: Vector3) -> void:
	player.wake_at(at, 0.0, false)
	player.flashlight.visible = true
	await physics_frame
	var to := look - player.head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	for i in 20:
		await physics_frame


## Holds one of them still in the middle of a movement.
func _pose(hunter: Hunter, movement: String, when: float, at: Vector3, facing: float) -> void:
	hunter.set_physics_process(false)
	hunter.show_body(true)
	hunter.global_position = at
	hunter.rotation.y = facing
	hunter._animations.active = true
	hunter._animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	hunter._animations.play(movement, 0.0)
	hunter._animations.advance(when)
	for i in 6:
		hunter._place_parts(0.05)


func _shade(on: Node, offsets: Array[float], colors: Array[Color], where: Rect2) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(offsets)
	gradient.colors = PackedColorArray(colors)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 256
	texture.fill_to = Vector2(0.0, 1.0)
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.position = where.position
	rect.size = where.size
	on.add_child(rect)
	return texture


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _save(from: Viewport, title: String, size := Vector2i.ZERO) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var picture := from.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	if size:
		picture.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(_folder)
	var path := _folder.path_join(title)
	var result := picture.save_png(path) if title.ends_with("png") else picture.save_jpg(path, 0.92)
	print("%s: %s, %d x %d" % [path, error_string(result), picture.get_width(), picture.get_height()])
