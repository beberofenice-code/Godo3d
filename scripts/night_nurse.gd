class_name NightNurse
extends Hunter
## The night nurse of the ward on the second floor, sheet 08b. It stands in the nurses' station until the player comes in.
## Then it walks round the linen lockers, stops at bed 7 with its back turned, and walks on.
##
## It sees the player in the moonlight, or by their own lamp. In the dark it only sees somebody very near. It hears running
## and loud floors, not walking. It hunts no farther than the ward doors, unless an alarm has called it out of the ward.

const WALK_SPEED := 0.8
## To an alarm or a sound, and back to the ward.
const HURRY_SPEED := 2.0
## Faster than the player walks, slower than the player runs.
const HUNT_SPEED := 2.8
const HUNT_PACE := 2.4

const EYES := 1.65
## How far it sees, in m: somebody in the light, in the dark, and in the dark when it is after them already.
const SEE_LIT := 13.0
const SEE_DARK := 2.0
const SEE_HUNTED := 3.5
const SEE_ANGLE := deg_to_rad(55.0)
## Nobody is this near without it noticing, not even behind it.
const FEELS := 0.8
## How far he pulls his head in when he crouches.
const DUCKS := 0.3
## It does not notice sounds that carry no farther than this, in m, such as walking.
const DEAF_TO := 6.0

const REACH := 1.25
const GRASP := 1.4
## Seconds into the Grab animation when the hands close.
const GRAB_START := 0.4
const GRAB_END := 0.65

## Which point of the round is at bed 7, counted from 0.
const BED_7 := 3
const AT_BED_7 := 6.0
const BED_7_IS_AT := Vector3(20, 4, -8.3)

const WARD := AABB(Vector3(14.15, 3, -15.85), Vector3(17.7, 3, 8.7))
## When an alarm has called it: the corridor and room 204 too, up to the landing.
const EAST_WING := AABB(Vector3(10.6, 3, -15.85), Vector3(21.3, 3, 13.1))

@export var ward: Ward

## The player has been in the ward, or an alarm has rung.
var awake := false
## An alarm called it out, and it is not back yet.
var called := false

@onready var _hum: AudioStreamPlayer3D = $Hum
@onready var _gasp: AudioStreamPlayer3D = $Gasp
@onready var _grab: AudioStreamPlayer3D = $Grab


func _init() -> void:
	walk_speed = WALK_SPEED
	search_speed = HURRY_SPEED
	hunt_speed = HUNT_SPEED
	walk_pace = WALK_SPEED
	hunt_pace = HUNT_PACE
	reach = REACH
	strike = "Grab"


func _ready() -> void:
	super()
	var tune: AudioStreamWAV = _hum.stream
	tune.loop_mode = AudioStreamWAV.LOOP_FORWARD
	tune.loop_end = int(tune.get_length() * tune.mix_rate)


func _physics_process(delta: float) -> void:
	if not awake:
		if not _is_in(WARD, player.global_position):
			return
		wake()
	super(delta)


func wake() -> void:
	awake = true
	_waited = 0.0
	_hum.play()


## An alarm: it leaves the ward and comes to see, unless it is after the player already.
func call_to(place: Vector3) -> void:
	if state == State.HUNT or state == State.SWING:
		return
	if not awake:
		wake()
	called = true
	var places: Array[Vector3] = [place]
	lure(places)


## Back in the station, waiting.
func reset() -> void:
	super()
	awake = false
	called = false
	_hum.stop()
	_animations.play("Idle")


func threat() -> float:
	return super() if awake and _is_in(EAST_WING, player.global_position) else 0.0


func hear(at: Vector3, carries: float) -> void:
	if carries > DEAF_TO and _is_in(_ground(), at):
		super(at, carries)


func can_see_player() -> bool:
	if player.is_away() or _ignoring > 0.0 or not _is_in(_ground(), player.global_position):
		return false
	var to := player.global_position - global_position
	var sight := SEE_DARK
	if player.flashlight.visible or ward.in_moonlight(player.global_position):
		sight = SEE_LIT
	elif state == State.HUNT:
		sight = SEE_HUNTED
	if to.length() > sight:
		return false
	to.y = 0.0
	if to.length() > FEELS and (-global_basis.z).angle_to(to) > SEE_ANGLE:
		return false
	var eye := global_position + Vector3.UP * EYES
	# Crouched, the lockers cover him.
	var head := player.head.global_position + Vector3.DOWN * (DUCKS if player.crouched else 0.0)
	return _clear(eye, head) or _clear(eye, player.global_position + Vector3.UP * (0.4 if player.crouched else 0.7))


## The station has glass walls. It looks through them.
func _clear(from: Vector3, to: Vector3) -> bool:
	var skip: Array[RID] = []
	for i in 4:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, skip))
		if hit.is_empty():
			return true
		if not ward.is_glass(hit.collider):
			return false
		skip.append(hit.rid)
	return false


func _ground() -> AABB:
	return EAST_WING if called else WARD


func _is_in(place: AABB, at: Vector3) -> bool:
	return place.has_point(at)


func _enter(next: State) -> void:
	super(next)
	match next:
		State.PATROL:
			if awake and not _hum.playing:
				_hum.play()
		State.LISTEN:
			_hum.stop()
			_gasp.play()
		State.SWING:
			_grab.play()


func _patrol() -> Vector3:
	if called and _is_in(WARD, global_position):
		called = false
	walk_speed = HURRY_SPEED if called else WALK_SPEED
	var target := patrol[_patrol_index]
	if _flat_distance(target) > 0.35 and _stuck < 3.0:
		_waited = 0.0
		return _toward(target, walk_speed)
	if _patrol_index == BED_7 and _waited < AT_BED_7 and _stuck < 3.0 + AT_BED_7:
		_turn_to(BED_7_IS_AT, get_physics_process_delta_time())
		return Vector3.ZERO
	_patrol_index = (_patrol_index + 1) % patrol.size()
	_waited = 0.0
	_stuck = 0.0
	return Vector3.ZERO


func _hunt(delta: float) -> Vector3:
	if not _is_in(_ground(), player.global_position):
		# Out of the ward doors, or back on the landing. It stops there.
		_unseen = INF
		_last_known = global_position
	return super(delta)


func _still() -> String:
	return "Tend" if state == State.PATROL and _patrol_index == BED_7 and _flat_distance(patrol[BED_7]) < 0.5 else "Idle"


func _strike(delta: float) -> void:
	var at := _animations.current_animation_position if _animations.current_animation == strike else INF
	if at < GRAB_START:
		_turn_to(player.global_position, delta)
	elif at <= GRAB_END:
		if not player.is_away() and _flat_distance(player.global_position) < GRASP and _angle_to(player.global_position) < 0.9 \
				and _clear(global_position + Vector3.UP * 1.3, player.global_position + Vector3.UP * 0.8):
			_ignoring = IGNORE_TIME
			_enter(State.PATROL)
			caught_player.emit()
	elif at == INF:
		_enter(State.HUNT)
