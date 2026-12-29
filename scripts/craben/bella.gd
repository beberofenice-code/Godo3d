class_name Bella
extends Sleepless
## Doctor Bella, mission 14, sheet 05_monsters. She walks, and she never runs. Under her coat are six mouths. They are open
## only while she screams, and one that is hit then closes for good. Shut, they feel hardly anything.

signal screams
signal mouth_shut(left: int)

const MOUTHS := 6
const EACH := 5.0
## Shut mouths feel only this part.
const SHUT_FEELS := 0.2
const SCREAMS_EVERY := 6.0
const SCREAMS_FOR := 3.4
const NEAR := 9.0

const SHUT_SAYS := "Her mouths are shut. Wait until she screams."
const OPEN_SAYS := "One mouth has closed. Five are left."

## She rings instead of screaming when the story wants it.
var is_open := false
var fights := false

var _until := 3.0
var _opens := 0.0
var _of_this := 0.0
var _mouths: Array[ShaderMaterial] = []
var _told := false

@onready var _scream: AudioStreamPlayer3D = $Scream
@onready var _bell: AudioStreamPlayer3D = $Bell


func _init() -> void:
	super()
	walk_speed = 0.9
	search_speed = 1.1
	hunt_speed = 1.45
	walk_pace = 0.90
	hunt_pace = 1.80
	hunts_above = 1.25
	reach = 1.7
	comes_close = 1.0
	blow_start = 0.72
	blow_end = 1.0
	blow_reach = 1.85
	blow_wide = 0.7
	life = MOUTHS * EACH
	light_at = Vector3(0, 0.053, 0.126)
	light_wide = 0.36
	light_energy = 0.8
	reels = 0.5
	eyes = 2.1
	lies = 2.4
	length = 2.5
	cry = preload("res://assets/characters/bella/sounds/hurt.wav")


func _ready() -> void:
	for i in MOUTHS:
		var one: ShaderMaterial = surface_materials[2 + i].duplicate()
		_mouths.append(one)
	var body := surface_materials[0]
	surface_materials.assign([body, surface_materials[1]])
	super()
	var mesh: MeshInstance3D = _skeleton.find_children("*", "MeshInstance3D", false, false)[0]
	for i in MOUTHS:
		mesh.set_surface_override_material(2 + i, _mouths[i])
	_animations.get_animation("Scream").loop_mode = Animation.LOOP_NONE


func left() -> int:
	return clampi(MOUTHS - int((wounds + 0.01) / (EACH * Difficulty.of("tough"))), 0, MOUTHS)


## In co-op: how many the phone that has her still counts.
func show_left(now: int) -> void:
	if puppet:
		wounds = (MOUTHS - now) * EACH * Difficulty.of("tough")


func shows() -> Array[String]:
	return ["_open_up"]


func ring() -> void:
	_bell.play()


func _physics_process(delta: float) -> void:
	if not dead and not away and fights:
		if is_open:
			_opens -= delta
			if _opens <= 0.0:
				_shut_up()
		elif state != State.SWING:
			_until = maxf(_until - delta, 0.0)
			if not puppet and _until <= 0.0 and _flat_distance(player.global_position) < NEAR:
				_open_up()
				SharedHunters.act(self, "_open_up")
	super(delta)


func _open_up() -> void:
	is_open = true
	_opens = SCREAMS_FOR
	_of_this = 0.0
	_scream.play()
	if _flat_distance(player.global_position) < NEAR * 1.6 and not _other_floor(player.global_position):
		player.startle(0.7)
		Settings.buzz(400)
	screams.emit()


func _shut_up() -> void:
	is_open = false
	_until = SCREAMS_EVERY


func _hunt(delta: float) -> Vector3:
	if is_open:
		_stuck = 0.0
		_unseen = 0.0
		_turn_to(player.global_position, delta)
		return Vector3.ZERO
	return super(delta)


func _reel(delta: float) -> Vector3:
	return super(delta)


func _animate() -> void:
	if is_open and state != State.SWING:
		if _animations.current_animation != "Scream":
			_animations.play("Scream", 0.15)
		_animations.speed_scale = 1.0
		return
	super()


func hurt(much: float, from: Vector3) -> bool:
	if not can_be_hurt():
		return false
	if not is_open and not _told:
		_told = true
		player.hud.show_message(SHUT_SAYS)
	if puppet:
		SharedHunters.it.pass_on(self, "hurt", [much, from])
		_flare = 1.0
		return true
	if not is_open:
		much *= SHUT_FEELS
	var each := EACH * Difficulty.of("tough")
	var before := left()
	# Two mouths at a time at most, or one shotgun of bullets ends it.
	much = minf(much, 2.0 * each)
	var did := super(much, from)
	if dead:
		mouth_shut.emit(0)
	elif left() < before:
		mouth_shut.emit(left())
	return did


func first_hit() -> String:
	return "She felt that. A mouth that is hit while she screams closes for good."


func _place_parts(delta: float) -> void:
	super(delta)
	var now := left() if not dead else 0
	for i in MOUTHS:
		var open := (1.5 + 0.4 * sin(Time.get_ticks_msec() / 45.0 + i)) if is_open else 0.22
		_mouths[i].set_shader_parameter("bright", open if i < now else 0.0)
	if not dead:
		_light.light_energy = light_energy * (2.2 if is_open else 0.35)
		(_halo.material_override as ShaderMaterial).set_shader_parameter("bright", 1.4 if is_open else 0.12)


func _run_off() -> void:
	is_open = false
	_scream.stop()
	super()
