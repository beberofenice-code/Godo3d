class_name Sleepless
extends Hunter
## A doctor of Craben who drank the coffee, sheet 08_fighting. He is slow, he never stops, and he can be killed: the light
## in his chest is where it hurts him. Until he notices somebody he drinks from his empty cup. He does not catch Harry, he
## throws him down. Killed is killed.

signal died

const WALK := 1.1
const HUNT := 2.3
const SEARCHES := 1.5

const SEE_LIT := 11.0
const SEE_DARK := 6.5
const SEE_CROUCHED := 0.6
const SEE_ANGLE := deg_to_rad(80.0)
## Drinking he hears only this much of it.
const HEARS_DRINKING := 0.35

## Whoever is built like him has his own: the kettle, the orderly, Bella.
## The blow lands between these, in s of the animation, and only this near, in m, and this far to the side.
var blow_start := 0.62
var blow_end := 0.95
var blow_reach := 1.45
var blow_wide := 0.75
## He waits so long in front of Harry on the floor, and then so much longer, in s.
const LETS_UP := 0.7

## A blow makes him stagger for so long, in s. The next ones he shrugs off until so long after it: step back.
var reels := 0.8
var shrugs := 2.2

## Where the light sits on his chest, and how near to it he has to look, in m.
var light_at := Vector3(0, 0.045, 0.110)
var light_wide := 0.24
## After the three X-rays he knows what the light is, and hits it more easily. In his lamp it shines all the more.
const KNOWN_WIDE := 1.5
const KNOWN_SHINES := 0.9
const LAMP_REACHES := 12.0

## In s, after his death: the light is out, he lies, the coffee has run out of him.
const GOES_OUT := 1.7
var lies := 1.9
const RUNS_OUT := 5.0
const RESTS := 8.0
## Lying down takes so much room behind him, in m.
var length := 2.0
const SHOULDERS := 0.28
## Dying he does not slide as far as from a blow that he survives.
const SLIDES := 0.35

var light_energy := 1.1
## How high his eyes are, in m, and how far he sees, against the others.
var eyes := 1.62
var sharp := 1.0

static var is_known := false

## On his round once he has noticed somebody. Until then he stands still.
@export var walks: PackedVector3Array = []
## How much it takes to kill him. 5 is the rule, see sheet 08.
@export var life := 5.0

var drinks := true
var dead := false

## The paddles have hit him: he stands stiff for so long, in s.
var shocked := 0.0

var _flare := 0.0
var _since_reel := INF
var _threw := false
var _lets_up := 0.0
var _dead_for := 0.0
var _glow: ShaderMaterial

@onready var _bone_chest := _skeleton.find_bone("Chest")
@onready var _light: OmniLight3D = $Light
@onready var _halo: MeshInstance3D = $Halo
@onready var _puddle: MeshInstance3D = $Puddle
@onready var _gulp: AudioStreamPlayer3D = $Gulp
@onready var _wake: AudioStreamPlayer3D = $Wake
@onready var _grab: AudioStreamPlayer3D = $Grab
@onready var _die_sound: AudioStreamPlayer3D = $Die


func _init() -> void:
	walk_speed = WALK
	search_speed = SEARCHES
	hunt_speed = HUNT
	walk_pace = WALK
	hunt_pace = HUNT
	hunts_above = 1.8
	grip = 7.0
	reach = 1.35
	comes_close = 0.85
	strike = "Grab"
	cry = preload("res://assets/characters/sleepless/sounds/hurt.wav")


func _ready() -> void:
	# His own, so that each has his own light.
	_glow = surface_materials[1].duplicate()
	surface_materials = [surface_materials[0], _glow]
	enough = life
	heals = 0.0
	super()
	_animations.get_animation("Fall").loop_mode = Animation.LOOP_NONE
	_halo.material_override = _halo.material_override.duplicate()
	_animations.play("Drink")
	_animations.seek(randf_range(0.0, 1.0))
	_gulp.play()


func _physics_process(delta: float) -> void:
	_flare = move_toward(_flare, 0.0, 1.6 * delta)
	_since_reel += delta
	if dead:
		_lie(delta)
		return
	if shocked > 0.0 and not away:
		_stand_stiff(delta)
		return
	super(delta)


## Every muscle at once.
func shock(seconds: float) -> void:
	if not can_be_hurt():
		return
	if drinks:
		_wake_up()
	shocked = seconds
	_enter(State.HUNT)
	_animations.play("Idle", 0.05)


func _stand_stiff(delta: float) -> void:
	shocked -= delta
	_move(Vector3.ZERO, delta)
	_animations.speed_scale = 0.0
	_flare = maxf(_flare, 0.5 + 0.5 * sin(shocked * 40.0))
	($Model as Node3D).position.x = 0.012 * sin(shocked * 70.0) * minf(1.0, shocked)
	_place_parts(delta)
	_last_known = player.global_position
	_unseen = 0.0


## In front of the place where Harry hides.
func _breathe_in() -> void:
	_wake.pitch_scale = randf_range(0.72, 0.84)
	_wake.play()


func _still() -> String:
	return "Drink" if drinks else "Idle"


func _enter(next: State) -> void:
	if drinks and next != State.PATROL:
		_wake_up()
	super(next)
	if next == State.SWING:
		_threw = false
		_grab.pitch_scale = randf_range(0.92, 1.06)
		_grab.play()


func _wake_up() -> void:
	drinks = false
	patrol = walks
	_gulp.stop()
	_wake.play()


## This is his floor from now on: he does not care for the others.
func turn_up(at: Vector3, facing: float) -> void:
	super(at, facing)
	_start = global_transform


func is_resting() -> bool:
	return drinks and state == State.PATROL


## The alarm has woken him, wherever he comes from.
func come(at: Vector3, facing: float) -> void:
	turn_up(at, facing)
	if drinks:
		_wake_up()


func show_body(on: bool) -> void:
	super(on)
	_light.visible = on
	_halo.visible = on


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	return {"dead": dead, "at": [global_position.x, global_position.y, global_position.z], "facing": rotation.y}


## Killed is killed. The others stand where they stood at first.
func load_state(state: Dictionary) -> void:
	if not state.dead:
		return
	if away:
		_show_away(false)
	global_position = Vector3(state.at[0], state.at[1], state.at[2])
	rotation.y = state.facing
	dead = true
	drinks = false
	_lie_at_once()
	set_physics_process(false)


func _lie_at_once() -> void:
	remove_from_group("threats")
	remove_from_group("hunters")
	set_collision_layer_value(3, false)
	set_collision_mask_value(2, false)
	_gulp.stop()
	_steps.stop()
	_light.visible = false
	_halo.visible = false
	_glow.set_shader_parameter("bright", 0.0)
	_animations.speed_scale = 1.0
	_animations.play("Fall")
	_animations.seek(_animations.current_animation_length, true)
	_animations.pause()
	_spill()
	(_puddle.material_override as ShaderMaterial).set_shader_parameter("grown", 1.0)


# ---------------------------------------------------------------- what he notices

func hear(at: Vector3, carries: float) -> void:
	# Drinking he does not care for what goes on above and below him.
	if not dead and not (drinks and absf(at.y - global_position.y) > 2.6):
		super(at, carries * (HEARS_DRINKING if drinks else 1.0))


func can_see_player() -> bool:
	if dead or player == null or player.is_away() or _ignoring > 0.0 or _other_floor(player.global_position):
		return false
	var to := player.global_position - global_position
	var sight := (SEE_LIT if player.flashlight.visible else SEE_DARK) * sharp * Difficulty.of("sight")
	if player.crouched:
		sight *= SEE_CROUCHED
	if to.length() > sight:
		return false
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length() > 0.5 and (-global_basis.z).angle_to(flat) > SEE_ANGLE:
		return false
	var eye := global_position + Vector3.UP * eyes
	return _clear(eye, player.head.global_position) or _clear(eye, player.global_position + Vector3.UP * 0.7)


# ---------------------------------------------------------------- what he does to Harry

func _hunt(delta: float) -> Vector3:
	if player.is_floored():
		_lets_up = LETS_UP
	_lets_up -= delta
	if _lets_up > 0.0:
		# He stands over him.
		_unseen = 0.0
		_stuck = 0.0
		_turn_to(player.global_position, delta)
		return Vector3.ZERO
	return super(delta)


func _strike(delta: float) -> Vector3:
	var at := _animations.current_animation_position if _animations.current_animation == strike else INF
	if at < blow_start:
		_turn_to(player.global_position, delta)
		return _follow_through()
	if at <= blow_end:
		if not _threw and _reaches():
			_threw = true
			_land()
	elif at == INF:
		_enter(State.HUNT)
	return Vector3.ZERO


## The blow has met Harry.
func _land() -> void:
	player.throw_down(global_position)


func _reaches() -> bool:
	return not player.is_away() and _flat_distance(player.global_position) < blow_reach and _angle_to(player.global_position) < blow_wide \
			and absf(player.global_position.y - global_position.y) < 1.0 \
			and _clear(global_position + Vector3.UP * 1.3, player.global_position + Vector3.UP * 0.9)


# ---------------------------------------------------------------- what Harry does to him

func can_be_hurt() -> bool:
	return not dead and super()


## Does this blow, seen from there, go into the light?
func hits_home(from: Vector3, ahead: Vector3) -> bool:
	var light := _light_place()
	var to := light.origin - from
	if to.dot(light.basis.z) > 0.0:
		return false
	return to.length() < 0.1 or (to - ahead * maxf(to.dot(ahead), 0.0)).length() < light_wide * (KNOWN_WIDE if is_known else 1.0)


func hurt(much: float, from: Vector3) -> bool:
	var steady := _since_reel < shrugs
	var did := state
	var waited := _waited
	if not super(much, from):
		return false
	_flare = 1.0
	if dead:
		return true
	if steady and did != State.PATROL:
		state = did
		_waited = waited
	else:
		_staggers = reels
		_since_reel = 0.0
	return true


func first_hit() -> String:
	return "It hurts him! Step back when he lifts his arm, then hit again."


## He has had enough. He does not run.
func _run_off() -> void:
	dead = true
	state = State.PATROL
	remove_from_group("threats")
	remove_from_group("hunters")
	set_collision_layer_value(3, false)
	set_collision_mask_value(2, false)
	for sound: AudioStreamPlayer3D in [_steps, _wake, _grab, _gulp]:
		sound.stop()
	velocity *= SLIDES
	_die_sound.play()
	_animations.speed_scale = 1.0
	_animations.play("Fall", 0.15)
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(self, "rotation:y", rotation.y + _room_behind(), 0.35)


## On his back, wherever nothing stands in the way. In rad.
func _room_behind() -> float:
	var most := 0.0
	var best := 0.0
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6, 2.2, -2.2]:
		var back := global_basis.z.rotated(Vector3.UP, turn)
		var room := length
		for side: float in [-SHOULDERS, SHOULDERS]:
			room = minf(room, _room_from(global_position + back.cross(Vector3.UP) * side, back, length))
		if room > most + 0.05:
			most = room
			best = turn
	return best


func _room_from(at: Vector3, way: Vector3, most: float) -> float:
	var from := at + Vector3.UP * 0.35
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * most, 1))
	return most if hit.is_empty() else from.distance_to(hit.position)


func _lie(delta: float) -> void:
	var before := _dead_for
	_dead_for += delta
	velocity.x = move_toward(velocity.x, 0.0, grip * delta)
	velocity.z = move_toward(velocity.z, 0.0, grip * delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	_show_lean(delta)
	_place_parts(delta)
	if before < lies - 0.4 and _dead_for >= lies - 0.4:
		_spill()
	if before < lies and _dead_for >= lies:
		died.emit()
	if _dead_for > RESTS:
		_light.visible = false
		_halo.visible = false
		set_physics_process(false)


## The coffee runs out of him.
func _spill() -> void:
	var hips := _bone(_bone_chest).origin
	_puddle.top_level = true
	_puddle.global_position = Vector3(hips.x, global_position.y + 0.012, hips.z)
	_puddle.global_rotation = Vector3(0, randf() * TAU, 0)
	_puddle.visible = true
	var coffee: ShaderMaterial = _puddle.material_override.duplicate()
	_puddle.material_override = coffee
	coffee.set_shader_parameter("grown", 0.0)
	if _dead_for > 0.0:
		create_tween().tween_property(coffee, "shader_parameter/grown", 1.0, RUNS_OUT).from(0.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Beside him, on the floor, on the side where there is more room: for what he drops.
func beside() -> Vector3:
	var hips := _bone(_skeleton.find_bone("Hips")).origin
	hips.y = global_position.y
	var best := hips
	var most := 0.0
	for side: float in [1.0, -1.0]:
		var way := global_basis.x * side
		var room := _room_from(hips, way, 1.6)
		if room > most:
			most = room
			best = hips + way * 0.62 + Vector3.UP * 0.016
	return best


# ---------------------------------------------------------------- his light

func _light_place() -> Transform3D:
	var chest := _bone(_bone_chest).orthonormalized()
	return Transform3D(chest.basis, chest * light_at)


func middle() -> Vector3:
	return _light_place().origin


func _in_his_lamp() -> bool:
	if not player.flashlight.visible:
		return false
	var to := global_position + Vector3.UP * 1.2 - player.head.global_position
	return to.length() < LAMP_REACHES and (-player.head.global_basis.z).angle_to(to) < 0.4


func _place_parts(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var bright := 0.86 + 0.14 * sin(now * 2.4) + 1.3 * _flare
	if is_known and _in_his_lamp():
		bright += KNOWN_SHINES
	if dead:
		# It stutters and goes out.
		bright = maxf(0.0, 1.0 - _dead_for / GOES_OUT) * (1.0 if sin(now * 37.0) + sin(now * 23.0) > -0.4 else 0.25)
	_glow.set_shader_parameter("bright", bright)
	(_halo.material_override as ShaderMaterial).set_shader_parameter("bright", bright)
	_light.light_energy = light_energy * bright
	var place := _light_place()
	_light.global_position = place * Vector3(0, 0, 0.16)
	_halo.global_position = place * Vector3(0, 0, 0.05)
