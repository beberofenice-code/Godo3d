class_name TownPower
extends TownPart
## Mission 8, the generator behind the barangay hall. Its wires are torn out, and a note says how they belong. Once it runs
## the lamps over main street shine, and those who heard it come.

const ORDERS := ["start_it"]
const AT := Vector3(-15.6, 0, 14.1)
const PANEL := AT + Vector3(0.9, 1.25, 0.25)
const COME := 3
const FROM: Array[Vector3] = [Vector3(-5, 0, 0), Vector3(2.7, 0, 2), Vector3(5, 0, 24), Vector3(9, 0, 15.4)]
## The lamps: every so many m along main street. The one with the torn wire stays dark.
const FIRST := -52.0
const APART := 13.0
const LAMPS := 9
const BROKEN := 3
const LAMP := Color(1.0, 0.80, 0.50)
const LOUD := 30.0

var is_on := false

var _bulbs := Node3D.new()
var _engine := AudioStreamPlayer3D.new()

@onready var _screen: WiresScreen = $"../WiresScreen"


func lay_out() -> void:
	RenderingServer.global_shader_parameter_set("bagakay_lamps", 0.0)
	for i in COME:
		guest("Hears%d" % (i + 1), Vector3(-30 + i, 0, 40), 0.0, [Vector3(-8, 0, 15.4)], false)
	spot(PANEL, Vector3(0.8, 0.9, 0.3), "Panel", func() -> String: return "" if is_on else "Look at the wires", _work).alone = true
	_screen.solved.connect(func() -> void: SharedWorld.order(self, "start_it"))
	_engine.stream = preload("res://assets/sounds/engine_loop.wav")
	_engine.bus = &"SFX"
	_engine.unit_size = 3.0
	_engine.max_distance = 26.0
	_engine.volume_db = -7.0
	_engine.position = AT + Vector3.UP
	add_child(_engine)
	add_child(_bulbs)
	_bulbs.visible = false
	var bulb := SphereMesh.new()
	bulb.radius = 0.15
	bulb.height = 0.2
	bulb.radial_segments = 8
	bulb.rings = 4
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = Color(1.0, 0.90, 0.66)
	bulb.material = shine
	var glare := QuadMesh.new()
	glare.size = Vector2(3.4, 3.4)
	var halo := ShaderMaterial.new()
	halo.shader = preload("res://assets/bagakay/lamp_glare.gdshader")
	glare.material = halo
	for i in LAMPS:
		if i == BROKEN:
			continue
		var at := Vector3(FIRST + APART * i + (0.6 if i == 5 else 0.0), 5.8, 3.3)
		var shown := MeshInstance3D.new()
		shown.mesh = bulb
		shown.position = at
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bulbs.add_child(shown)
		var round_it := MeshInstance3D.new()
		round_it.mesh = glare
		round_it.position = at
		round_it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bulbs.add_child(round_it)
		# The town has its light from its shader. This one is for people and things.
		var light := OmniLight3D.new()
		light.light_color = LAMP
		light.light_energy = 1.6
		light.omni_range = 11.0
		light.light_cull_mask = 4 | LooseThings.LAYER
		light.light_specular = 0.2
		light.distance_fade_enabled = true
		light.distance_fade_begin = 26.0
		light.distance_fade_length = 8.0
		light.position = at
		_bulbs.add_child(light)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("bagakay_lamps", 0.0)


func _work() -> void:
	if not (_level.part("School") as School).has_told:
		_level.talk(["Harry: \"The generator of the town. Somebody tore the wires out.\""])
		return
	if alive().any(func(one: Infected) -> bool: return one.global_position.distance_to(player.global_position) < 8.0):
		_level.talk(["Not while they are here."])
		return
	_screen.open(player, PANEL)


func start_it() -> void:
	if is_on:
		return
	# Somebody else was at it, too.
	_screen.step_back()
	is_on = true
	Sounds.at(self, "engine_start", AT + Vector3.UP, 2.0, 60.0)
	await pause(1.6)
	if not is_inside_tree():
		return
	_light_up()
	_level.talk(["The lamps over Main Street shine.", "Harry: \"Light. And everybody has heard it.\""])
	for i in COME:
		await pause(1.6)
		if is_inside_tree() and not is_held_up():
			send(guests[i], FROM)
	_level.checkpoint("the generator")


## at_once: from a save.
func _light_up(at_once := false) -> void:
	_engine.play()
	_bulbs.visible = true
	if at_once:
		_shine(1.0)
		return
	var goes := create_tween()
	for one: Array in [[0.7, 0.06], [0.1, 0.10], [0.9, 0.05], [0.3, 0.16], [1.0, 0.5]]:
		goes.tween_method(_shine, one[0] * 0.8, one[0], one[1])


func _shine(how: float) -> void:
	RenderingServer.global_shader_parameter_set("bagakay_lamps", how)


func _physics_process(delta: float) -> void:
	if is_on and not alive().is_empty() and not is_held_up():
		call_all(delta)


func next_step() -> GoalKeeper.Step:
	if is_on:
		return null
	return GoalKeeper.Step.new("generator", 8, "Start the generator", "It stands behind the barangay hall. Go through the alley beside the sari-sari store, then turn right.",
			"Join the wires as the note says: yellow, white, blue, red, black, from the top.")


func save_state() -> Dictionary:
	return {"on": is_on}


func load_state(state: Dictionary) -> void:
	is_on = state.on


func after_resume() -> void:
	# A save from before there was a generator.
	is_on = is_on or (_level.part("Houses") as Houses).has_told
	if is_on:
		_light_up(true)
