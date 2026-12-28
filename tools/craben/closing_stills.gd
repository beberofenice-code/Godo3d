extends SceneTree
## Takes the two pictures of the end of Craben, scripts/craben/closing.gd: the ambulance on the road at night, and the front of
## Waipu Hospital. Needs a screen:
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --rendering-method gl_compatibility --resolution 1600x900 -s tools/craben/closing_stills.gd

const SETS := "res://scenes/clip/october_sets.scn"
const CAR := "res://scenes/props/rescue_ambulance.tscn"
const FRONT := "res://scenes/rooms/00_exterior.tscn"
const DARK := Color(0.045, 0.06, 0.075)
const LIT := Color(1.0, 0.72, 0.36)
const OUT := "res://assets/craben/closing_%s.jpg"

var _stage: Node3D
var _eye := Camera3D.new()


func _initialize() -> void:
	await process_frame
	root.add_child(_eye)
	_night(0.004, Color(0.035, 0.05, 0.085), 0.55)
	var road: Node3D = load(SETS).instantiate()
	for place in road.get_children():
		if place.name != "Road":
			place.free()
		else:
			place.show()
	_stage.add_child(road)
	_car(Vector3(1.6, 0, -9.0), 0.0)
	_shut(_stage.get_child(-1))
	for x: float in [0.85, 2.35]:
		_lamp(Vector3(x, 0.95, -12.6), Vector3(x * 0.4, 0.0, -30.0), Color(1.0, 0.88, 0.66), 7.0, 34.0, 26.0)
		_glow(Vector3(x, 0.95, -12.9), Color(1.0, 0.86, 0.62), 2.6, 2.6)
	_glow(Vector3(1.6, 3.5, -11.0), Color(1.0, 0.12, 0.08), 1.6, 9.0)
	await _take("road", Vector3(0.9, 1.25, -21.5), Vector3(0.2, 1.75, -10.0), 46.0)
	_night(0.008, Color(0.035, 0.05, 0.08), 0.7)
	var front: Node3D = load(FRONT).instantiate()
	var places: PackedVector3Array = front.window_places
	front.set_script(null)
	_stage.add_child(front)
	# They still work there.
	var panes: MultiMesh = (front.get_node("Windows") as MultiMeshInstance3D).multimesh
	for i in panes.instance_count:
		panes.set_instance_color(i, LIT if places[i].y < 9.0 and hash(i * 7) % 5 < 2 else DARK)
	_car(Vector3(3.2, 0, 8.5), -145.0)
	_shut(_stage.get_child(-1))
	_glow(Vector3(3.2, 3.6, 8.5), Color(1.0, 0.12, 0.08), 3.0, 12.0)
	_glow(Vector3(0, 2.6, 2.0), LIT, 2.4, 9.0)
	front.show()
	await _take("waipu", Vector3(-5.5, 1.8, 27.0), Vector3(1.0, 4.6, 0.0), 58.0)
	quit()


func _night(fog: float, sky: Color, light: float) -> void:
	if _stage:
		_stage.free()
	_stage = Node3D.new()
	root.add_child(_stage)
	var world := WorldEnvironment.new()
	var look := Environment.new()
	look.background_mode = Environment.BG_COLOR
	look.background_color = sky
	look.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	look.ambient_light_color = Color(0.45, 0.55, 0.75)
	look.ambient_light_energy = light
	look.fog_enabled = true
	look.fog_light_color = sky
	look.fog_density = fog
	look.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = look
	_stage.add_child(world)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.72, 1.0)
	moon.light_energy = 0.28
	moon.rotation_degrees = Vector3(-38, 50, 0)
	_stage.add_child(moon)


func _car(at: Vector3, turn: float) -> void:
	var car: Node3D = load(CAR).instantiate()
	car.set_script(null)
	_stage.add_child(car)
	car.position = at
	car.rotation_degrees.y = turn


## The doors at the back stand open in the game.
func _shut(car: Node3D) -> void:
	for one in car.find_children("*", "MultiMeshInstance3D", true, false):
		if one.name in ["RearGlass", "RearRims"]:
			one.hide()


func _glow(at: Vector3, color: Color, much: float, far: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = much
	light.omni_range = far
	_stage.add_child(light)
	light.position = at


func _lamp(at: Vector3, to: Vector3, color: Color, much: float, far: float, wide: float) -> void:
	var light := SpotLight3D.new()
	light.light_color = color
	light.light_energy = much
	light.spot_range = far
	light.spot_angle = wide
	_stage.add_child(light)
	light.look_at_from_position(at, to)


func _take(title: String, from: Vector3, to: Vector3, wide: float) -> void:
	_eye.fov = wide
	_eye.look_at_from_position(from, to)
	_eye.make_current()
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	print(title, " ", error_string(root.get_texture().get_image().save_jpg(OUT % title, 0.86)))
