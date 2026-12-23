class_name Jose
extends CharacterBody3D
## Dr. Jose, the first floor stalker. Sizes and speeds match his sheet, characters/03.
##
## He walks his round until he sees or hears the player, stops and listens, then comes.
## He pushes unlocked double doors open. Locked doors and the turnstiles stop him.

signal caught_player

enum State { PATROL, LISTEN, SEARCH, HUNT, SWING }

const WALK_SPEED := 1.9
const HUNT_SPEED := 3.4
const TURN_SPEED := 5.0
const BLEND := 0.25

## How far he sees, in m: his lamp's reach, or the outline he can make out when the player's light is off.
const SEE_LIT := 15.0
const SEE_DARK := 8.0
## Crouching makes the player harder to spot.
const SEE_CROUCHED := 0.6
const SEE_ANGLE := deg_to_rad(55.0)

const REACH := 1.6
## Seconds into the Swing animation when the saw cuts.
const CUT_START := 0.45
const CUT_END := 0.75

const LISTEN_TIME := 0.8
## He still knows where the player went for this long after losing sight.
const FOLLOW_TIME := 1.0
const SEARCH_TIME := 4.0
const PATROL_PAUSE := 1.5
## He gives up getting to a sound after this long. Lured, he may come from the far end of the floor.
const SEARCH_WALK := 20.0
const LURED_WALK := 45.0
## Stuck behind something for this long, he gives up and does not look for a while.
const GIVE_UP_TIME := 6.0
const IGNORE_TIME := 8.0
const DOOR_WAIT := 1.3

## He neither sees nor hears anything this far above him, so the second floor is safe.
const OTHER_FLOOR := 2.5

## Walking his round, he makes the player's heart beat faster from the first distance on, in m, up to the second.
const FELT_FROM := 16.0
const FELT_MOST := 4.0

const HEAD_TILT := deg_to_rad(15.0)

## Points he walks between, in world space.
@export var patrol := PackedVector3Array()
@export var player: Player
## Body, wet apron, metal and veins, in the order of the model's surfaces. The lamp keeps its own.
@export var surface_materials: Array[Material] = []

var state := State.PATROL

var _patrol_index := 0
var _last_known := Vector3.ZERO
var _unseen := INF
var _waited := 0.0
var _stuck := 0.0
var _ignoring := 0.0
var _lured := false
## Where he still has to look, after the place he is going to.
var _leads: Array[Vector3] = []
var _door_wait := 0.0
var _door_blocked := false
var _tilt := HEAD_TILT
var _step := 0
var _start: Transform3D
var _bone_head: int
var _bone_tilt: int
var _bone_saw: int
var _bone_glove: int

@onready var _agent: NavigationAgent3D = $Agent
@onready var _door_ray: RayCast3D = $DoorRay
@onready var _skeleton: Skeleton3D = $Model/Skeleton3D
@onready var _animations: AnimationPlayer = $Model/AnimationPlayer
@onready var _lamp: Node3D = $Lamp
@onready var _saw: Area3D = $Saw
@onready var _chain: JoseChain = $Chain
@onready var _steps: AudioStreamPlayer3D = $Steps
@onready var _scrape: AudioStreamPlayer3D = $Scrape
@onready var _snap: AudioStreamPlayer3D = $Snap
@onready var _swing: AudioStreamPlayer3D = $Swing


func _ready() -> void:
	_start = global_transform
	add_to_group("threats")
	_bone_head = _skeleton.find_bone("Head")
	_bone_tilt = _skeleton.find_bone("NeckTilt")
	_bone_saw = _skeleton.find_bone("RightHand")
	_bone_glove = _skeleton.find_bone("LeftHand")
	var mesh: MeshInstance3D = _skeleton.get_node("Jose")
	mesh.layers = 4
	for i in surface_materials.size():
		mesh.set_surface_override_material(i, surface_materials[i])
	for title in _animations.get_animation_list():
		if title != "Swing":
			_animations.get_animation(title).loop_mode = Animation.LOOP_LINEAR
	_animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_animations.play("Idle")
	_set_tilt(HEAD_TILT)
	var chain_sound: AudioStreamWAV = _scrape.stream
	chain_sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	chain_sound.loop_end = int(chain_sound.get_length() * chain_sound.mix_rate)
	_scrape.play()


## Back to where he started, with no memory of the player.
func reset() -> void:
	global_transform = _start
	velocity = Vector3.ZERO
	_patrol_index = 0
	_unseen = INF
	_ignoring = 0.0
	_enter(State.PATROL)


## A crash the whole floor hears. He searches these places in turn, unless he is after the player already.
func lure(places: Array[Vector3]) -> void:
	if state == State.HUNT or state == State.SWING:
		return
	_ignoring = 0.0
	_enter(State.LISTEN)
	_lured = true
	_leads = places.duplicate()
	_last_known = _leads.pop_front()


## Something made a sound that carries this many metres.
func hear(at: Vector3, carries: float) -> void:
	if _ignoring > 0.0 or _door_wait > 0.0 or global_position.distance_to(at) > carries or _other_floor(at):
		return
	if state == State.PATROL:
		_last_known = at
		_enter(State.LISTEN)
	elif state == State.LISTEN or state == State.SEARCH:
		_last_known = at
		_waited = 0.0


## How much the player should fear him now, from 0 to 1. Up to a half on his round, 1 when he hunts.
func threat() -> float:
	if player == null or _other_floor(player.global_position):
		return 0.0
	match state:
		State.HUNT, State.SWING:
			return 1.0
		State.LISTEN, State.SEARCH:
			return 0.65
	return 0.5 * clampf(inverse_lerp(FELT_FROM, FELT_MOST, global_position.distance_to(player.global_position)), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_ignoring = maxf(0.0, _ignoring - delta)
	_door_wait = maxf(0.0, _door_wait - delta)
	var sees := can_see_player()
	if sees:
		_last_known = player.global_position
		_unseen = 0.0
	else:
		_unseen += delta
		var noise := player.noise() if player else 0.0
		if noise > 0.0:
			hear(player.global_position, noise)
	_waited += delta

	var wanted := Vector3.ZERO
	match state:
		State.PATROL:
			if sees:
				_enter(State.LISTEN)
			else:
				wanted = _patrol()
		State.LISTEN:
			_turn_to(_last_known, delta)
			if _waited > LISTEN_TIME:
				_enter(State.HUNT if sees else State.SEARCH)
		State.SEARCH:
			if sees:
				_enter(State.HUNT)
			else:
				wanted = _search(delta)
		State.HUNT:
			wanted = _hunt(delta)
		State.SWING:
			_cut(delta)

	_move(wanted, delta)
	_animate()
	_place_parts(delta)


func can_see_player() -> bool:
	if player == null or player.is_away() or _ignoring > 0.0 or _other_floor(player.global_position):
		return false
	var eye := global_position + Vector3.UP * 1.93
	var to := player.global_position - global_position
	var sight := SEE_LIT if player.flashlight.visible else SEE_DARK
	if player.crouched:
		sight *= SEE_CROUCHED
	if to.length() > sight:
		return false
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length() > 0.5 and (-global_basis.z).angle_to(flat) > SEE_ANGLE:
		return false
	return _clear(eye, player.head.global_position) or _clear(eye, player.global_position + Vector3.UP * 0.7)


func _other_floor(at: Vector3) -> bool:
	return absf(at.y - _start.origin.y) > OTHER_FLOOR


## No wall or door between two points.
func _clear(from: Vector3, to: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()


func _enter(next: State) -> void:
	state = next
	_waited = 0.0
	_stuck = 0.0
	if next != State.LISTEN and next != State.SEARCH:
		_lured = false
		_leads.clear()
	match next:
		State.LISTEN:
			_set_tilt(-_tilt)
			_snap.play()
		State.SWING:
			_animations.play("Swing", 0.1)
			_swing.play(0.0)


func _patrol() -> Vector3:
	if patrol.is_empty():
		return Vector3.ZERO
	var target := patrol[_patrol_index]
	if _flat_distance(target) < 0.5 or _stuck > 3.0:
		if _waited > PATROL_PAUSE:
			_patrol_index = (_patrol_index + 1) % patrol.size()
			_waited = 0.0
			_stuck = 0.0
		return Vector3.ZERO
	_waited = 0.0
	return _toward(target, WALK_SPEED)


## Goes to where he last saw or heard the player, then looks about.
func _search(delta: float) -> Vector3:
	if _flat_distance(_last_known) > 0.6 and _stuck < 1.5 and _waited < (LURED_WALK if _lured else SEARCH_WALK):
		if not _agent.is_navigation_finished() or _agent.target_position.distance_to(_last_known) > 0.5:
			return _toward(_last_known, WALK_SPEED)
	_stuck += delta
	rotation.y += sin(_stuck * 2.2) * 0.9 * delta
	if _stuck > SEARCH_TIME:
		if _leads:
			_last_known = _leads.pop_front()
			_stuck = 0.0
			_waited = 0.0
		else:
			_resume_patrol()
	return Vector3.ZERO


func _hunt(delta: float) -> Vector3:
	if _unseen > FOLLOW_TIME:
		if _flat_distance(_last_known) < 0.6 or _agent.is_navigation_finished() or _stuck > 1.5:
			_enter(State.SEARCH)
			return Vector3.ZERO
	else:
		_last_known = player.global_position
		if _unseen == 0.0 and global_position.distance_to(player.global_position) < REACH:
			_turn_to(player.global_position, delta)
			if _angle_to(player.global_position) < 0.5:
				_enter(State.SWING)
			return Vector3.ZERO
	var wanted := _toward(_last_known, HUNT_SPEED)
	if _agent.is_navigation_finished():
		# As close as he can get, for example at the turnstiles. He stands and stares.
		_turn_to(_last_known, delta)
		wanted = Vector3.ZERO
	if _stuck > GIVE_UP_TIME:
		_ignoring = IGNORE_TIME
		_resume_patrol()
	return wanted


func _cut(delta: float) -> void:
	var at := _animations.current_animation_position if _animations.current_animation == "Swing" else INF
	if at < CUT_START:
		_turn_to(player.global_position, delta)
	elif at <= CUT_END:
		if _saw.overlaps_body(player) and _clear(global_position + Vector3.UP * 1.4, player.global_position + Vector3.UP * 0.9):
			_ignoring = IGNORE_TIME
			_enter(State.PATROL)
			caught_player.emit()
	elif at == INF:
		_enter(State.HUNT)


func _resume_patrol() -> void:
	_enter(State.PATROL)
	var nearest := INF
	for i in patrol.size():
		var distance := _flat_distance(patrol[i])
		if distance > 1.0 and distance < nearest:
			nearest = distance
			_patrol_index = i


## The velocity that follows the path to a point. Zero while he waits for a door.
func _toward(target: Vector3, speed: float) -> Vector3:
	if _agent.target_position.distance_to(target) > 0.25:
		_agent.target_position = target
	_check_door()
	if _door_wait > 0.0 or _door_blocked:
		return Vector3.ZERO
	var to := _agent.get_next_path_position() - global_position
	to.y = 0.0
	if to.length() < 0.02:
		return Vector3.ZERO
	return to.normalized() * speed


func _check_door() -> void:
	_door_blocked = false
	var leaf := _door_ray.get_collider() as Node
	var door := leaf.get_parent() as DoubleDoor if leaf else null
	if door == null or door.is_open:
		return
	if door.required_item or door.bars(self):
		_door_blocked = true
	else:
		# Set first, so he ignores the sound of his own door.
		_door_wait = DOOR_WAIT
		door.open()


func _move(wanted: Vector3, delta: float) -> void:
	if wanted != Vector3.ZERO:
		var angle := atan2(-wanted.x, -wanted.z)
		rotation.y = rotate_toward(rotation.y, angle, TURN_SPEED * delta)
		# Slow down for corners instead of walking sideways.
		wanted *= clampf(cos(angle_difference(rotation.y, angle)), 0.0, 1.0)
	velocity.x = move_toward(velocity.x, wanted.x, 12.0 * delta)
	velocity.z = move_toward(velocity.z, wanted.z, 12.0 * delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	if state == State.PATROL or state == State.HUNT or (state == State.SEARCH and wanted != Vector3.ZERO):
		if _speed() > 0.3 or _door_wait > 0.0:
			_stuck = 0.0
		else:
			_stuck += delta


func _animate() -> void:
	if state == State.SWING:
		return
	var speed := _speed()
	var title := "Idle"
	var pace := 1.0
	if speed > (WALK_SPEED + HUNT_SPEED) / 2.0:
		title = "Hunt"
		pace = speed / HUNT_SPEED
	elif speed > 0.25:
		title = "Walk"
		pace = speed / WALK_SPEED
	if _animations.current_animation != title:
		_animations.play(title, BLEND)
	_animations.speed_scale = pace
	# The left foot lands at the start of each loop, the right one halfway.
	var step := int(_animations.current_animation_position / _animations.current_animation_length * 2.0) % 2
	if title != "Idle" and step != _step:
		_steps.pitch_scale = randf_range(0.92, 1.05) if step else randf_range(0.82, 0.92)
		_steps.play()
	_step = step


## Things that ride on his bones.
func _place_parts(delta: float) -> void:
	_scrape.volume_db = linear_to_db(clampf(_speed() / HUNT_SPEED, 0.001, 1.0)) - 4.0
	var head := _bone(_bone_head)
	_lamp.global_transform = Transform3D(head.basis * Basis(Vector3.UP, PI), head * Vector3(0.0, 0.168, 0.135)).orthonormalized()
	_saw.global_transform = _bone(_bone_saw).orthonormalized()
	_chain.drag(_bone(_bone_glove) * Vector3(0.012, -0.09, 0.0), global_position.y, delta)


func _bone(index: int) -> Transform3D:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(index)


## His head hangs to one side. The animations leave this bone alone.
func _set_tilt(angle: float) -> void:
	_tilt = angle
	_skeleton.set_bone_pose_rotation(_bone_tilt, Quaternion(Vector3.BACK, angle))


func _turn_to(at: Vector3, delta: float) -> void:
	var to := at - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = rotate_toward(rotation.y, atan2(-to.x, -to.z), TURN_SPEED * delta)


func _angle_to(at: Vector3) -> float:
	var to := at - global_position
	return absf(angle_difference(rotation.y, atan2(-to.x, -to.z)))


func _flat_distance(at: Vector3) -> float:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length()


func _speed() -> float:
	return Vector2(get_real_velocity().x, get_real_velocity().z).length()
