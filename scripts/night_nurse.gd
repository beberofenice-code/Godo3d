class_name NightNurse
extends Hunter
## The night nurse of the ward on the second floor, sheet 08b. It is not there all the time, see scripts/visit_director.gd.
## When it comes, it walks round the linen lockers, stops at bed 7 with its back turned, and walks on.
##
## It sees the player in the moonlight, or by their own lamp. In the dark it only sees somebody very near. It hears running
## and loud floors, not walking. It hunts no farther than the ward doors, unless an alarm has called it out of
## the ward. The squeal of the third floor gate calls it out onto the landing, sheet 01b. Locked out, it stands at the bars
## and watches the player climb.

const WALK_SPEED := 0.8
## To an alarm or a sound, and back to the ward.
const HURRY_SPEED := 2.0
## Faster than the player walks, slower than the player runs.
const HUNT_SPEED := 3.8
const HUNT_PACE := 3.2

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
## Of the same animation once she has him.
const CATCH_PACE := 0.55
const GRAB_START := 0.4
const GRAB_END := 0.65

## Which point of the round is at bed 7, counted from 0.
const BED_7 := 3
const AT_BED_7 := 6.0
const BED_7_IS_AT := Vector3(20, 4, -8.3)

const WARD := AABB(Vector3(14.15, 3, -15.85), Vector3(17.7, 3, 8.7))
## When an alarm has called it: the corridor and room 204 too, up to the landing.
const EAST_WING := AABB(Vector3(10.6, 3, -15.85), Vector3(21.3, 3, 13.1))

## When the third floor gate has squealed: the landing, and the stairs behind the gate up to the half landing.
const LANDING := AABB(Vector3(-9.9, 3, -15.85), Vector3(41.8, 3.4, 15.9))
## It comes from beside the ward doors, however far off it was, so that it takes as long as on the sheet.
const BESIDE_DOORS := Vector3(15.1, 4.02, -11.5)
const AT_GATE := Vector3(4.15, 4, -7.9)
const AT_BARS := Vector3(4.15, 4, -8.12)
## It watches until he is this high up or this long gone, but not for ever.
const LOST_ABOVE := 7.0
const WATCHES_ON := 2.5
const WATCHES_MOST := 25.0
const HEAD_TURNS := Vector2(1.1, 0.8)

@export var ward: Ward
## Which gate it is that squeals.
@export var gate_upstairs: StairGate

## The player has been in the ward, or an alarm has rung.
var awake := false
## An alarm called it out, and it is not back yet.
var called := false

## In m, from the turnstile to a man at the boards.
const TAKES_FROM := 1.6

## The ending, sheet 01d: it comes down the stairs, but only while `walks` is set, and stands like a statue otherwise.
var walks := false
var coming := false

var _way: Curve3D
var _points: Array[Vector3] = []
var _come := 0.0
var _lane := Vector3.ZERO
var _lane_time := 0.0
var _in_lane := 0.0
var _took := false
var _gate: StairGate
var _alone := 0.0
var _bone_turn := -1
var _look := Vector2.ZERO

@onready var _hum: AudioStreamPlayer3D = $Hum
@onready var _gasp: AudioStreamPlayer3D = $Gasp
@onready var _grab: AudioStreamPlayer3D = $Grab


func _init() -> void:
	walk_speed = WALK_SPEED
	search_speed = HURRY_SPEED
	hunt_speed = HUNT_SPEED
	walk_pace = WALK_SPEED
	hunt_pace = HUNT_PACE
	hunts_above = (WALK_SPEED + HURRY_SPEED) / 2.0
	reach = REACH
	strike = "Grab"
	cry = preload("res://assets/characters/nurse/sounds/hurt.wav")


func _ready() -> void:
	super()
	_bone_turn = _skeleton.find_bone("HeadTurn")
	var tune: AudioStreamWAV = _hum.stream
	tune.loop_mode = AudioStreamWAV.LOOP_FORWARD
	tune.loop_end = int(tune.get_length() * tune.mix_rate)


func _physics_process(delta: float) -> void:
	if coming:
		if puppet:
			_show_coming(delta)
		else:
			_come_on(delta)
		return
	if not awake:
		if not _is_in(WARD, player.global_position):
			return
		wake()
	if _gate and not puppet:
		# Unlocked again, it swings into the nurse. That must not shove it out of the way.
		if _gate.is_open:
			add_collision_exception_with(_gate)
		else:
			remove_collision_exception_with(_gate)
	if _gate and not puppet and state not in [State.WATCH, State.SWING, State.HURT, State.FLEE] and _gate.keeps_from(player):
		_enter(State.WATCH)
	super(delta)


## Along these points at walking speed, then so long in the turnstile, and then it has him.
func come_down(way: Array[Vector3], lane: Vector3, in_turnstile: float) -> void:
	if away or still:
		still = false
		turn_up(way[0], PI)
	asleep = false
	coming = true
	_hum.stop()
	_points = way
	_way = Curve3D.new()
	for point in way:
		_way.add_point(point)
	_lane = lane
	_lane_time = in_turnstile
	_come = 0.0
	_in_lane = 0.0
	_took = false
	collision_layer = 0
	global_position = way[0]
	rotation.y = PI
	_animations.play("Walk", 0.0)
	_gasp.play()


## In m, from here to the turnstile.
func way_left() -> float:
	return _way.get_baked_length() - _come


func _come_on(delta: float) -> void:
	if _took:
		if not _animations.is_playing():
			coming = false
			if Network.in_match():
				# The others may saw on. It comes again, from the top of the stairs.
				come_down(_points, _lane, _lane_time)
			caught_player.emit()
		return
	_animations.speed_scale = 1.0 if walks else 0.0
	if not walks:
		_place_parts(delta)
		return
	var before := global_position
	if way_left() > 0.0:
		_come = minf(_way.get_baked_length(), _come + WALK_SPEED * delta)
		global_position = _way.sample_baked(_come)
	elif _in_lane < _lane_time:
		_in_lane = minf(_lane_time, _in_lane + delta)
		global_position = _way.sample_baked(_come).lerp(_lane, _in_lane / _lane_time)
	elif _flat_distance(player.global_position) > TAKES_FROM:
		# He has walked away from the doors. The way of Dr. Jose leads round the desk.
		_agent.navigation_layers = 1
		_agent.target_position = player.global_position
		global_position = global_position.move_toward(_agent.get_next_path_position() * Vector3(1, 0, 1), WALK_SPEED * delta)
	else:
		_took = true
		player.frozen = true
		_turn_to(player.global_position, 1.0)
		_animations.speed_scale = 1.0
		_animations.play(strike, 0.1)
		_grab.play()
		return
	var step := global_position - before
	if Vector2(step.x, step.z).length() > 0.0001:
		rotation.y = rotate_toward(rotation.y, atan2(-step.x, -step.z), 3.0 * delta)
	_place_parts(delta)
	_sound_walk()


## A teammate saws, and his phone says where it is.
func _show_coming(delta: float) -> void:
	if not _took:
		_animations.speed_scale = 1.0 if walks else 0.0
		if walks:
			_sound_walk()
	_place_parts(delta)


func _sound_walk() -> void:
	var foot := int(_animations.current_animation_position / _animations.current_animation_length * 2.0) % 2
	if foot != _step:
		_step = foot
		_steps.play()


func wake() -> void:
	if puppet:
		SharedHunters.it.pass_on(self, "wake", [])
		return
	awake = true
	_waited = 0.0
	if not away:
		_hum.play()


## An alarm: it leaves the ward and comes to see, unless it is after the player already.
func call_to(place: Vector3) -> void:
	if puppet:
		SharedHunters.it.pass_on(self, "call_to", [place])
		return
	if state == State.HUNT or state == State.SWING:
		return
	if not awake:
		wake()
	called = true
	var places: Array[Vector3] = [place]
	lure(places)


func _flags() -> int:
	return super() | (Flag.AWAKE if awake else 0) | (Flag.CALLED if called else 0) | (Flag.AT_GATE if _gate else 0) | (Flag.TAKES if coming and _took else 0)


func tell() -> Array:
	return super() + [_come, _in_lane]


func _take(says: Array) -> void:
	var flags: int = says[3]
	_come = says[5]
	_in_lane = says[6]
	if coming:
		var takes := flags & Flag.TAKES != 0
		if takes != _took:
			_took = takes
			_animations.speed_scale = 1.0
			_animations.play(strike if takes else "Walk", 0.1)
			if takes:
				_grab.play()
		return
	if awake != (flags & Flag.AWAKE != 0):
		if awake:
			awake = false
			_hum.stop()
		else:
			wake()
	called = flags & Flag.CALLED != 0
	_gate = gate_upstairs if flags & Flag.AT_GATE else null
	super(says)


func hand_over() -> Dictionary:
	return super().merged({"awake": awake, "called": called, "gate": _gate != null, "come": _come, "in_lane": _in_lane})


func take_over(from: Dictionary) -> void:
	awake = from.get("awake", awake)
	called = from.get("called", called)
	_gate = gate_upstairs if from.get("gate", _gate != null) else null
	if coming:
		puppet = false
		_took = false
		_come = from.get("come", _come)
		_in_lane = from.get("in_lane", _in_lane)
		_animations.play("Walk", 0.1)
		return
	super(from)


func _forget_gate() -> void:
	if _gate:
		remove_collision_exception_with(_gate)
	_gate = null


## The squeal of the third floor gate. It comes, whatever it was doing.
func come_to_gate(gate: StairGate) -> void:
	if puppet:
		# Its keeper hears the gate, too.
		return
	if not awake:
		wake()
	if away or still:
		still = false
		turn_up(BESIDE_DOORS, rotation.y)
	if global_position.x > BESIDE_DOORS.x or global_position.z > WARD.end.z and global_position.x > WARD.position.x:
		global_position = BESIDE_DOORS
		velocity = Vector3.ZERO
	_gate = gate
	called = true
	if state == State.WATCH or state == State.HUNT or state == State.SWING:
		return
	var places: Array[Vector3] = [AT_GATE]
	lure(places)


func _show_away(on: bool) -> void:
	super(on)
	if not on and not still and awake:
		_hum.play()


func may_visit() -> bool:
	return awake


func can_be_hurt() -> bool:
	return super() and not coming


func can_lose_him() -> bool:
	return not coming


func hurt(much: float, from: Vector3) -> bool:
	if not awake and not puppet and can_be_hurt():
		wake()
	return super(much, from)


## Not on its way to an alarm or the gate, nor back from there, nor with its back turned at bed 7.
func may_go() -> bool:
	return not called and _gate == null and not coming


func comes_from() -> PackedVector3Array:
	return patrol + PackedVector3Array([_start.origin])


## It goes to bed 7 and lets him come.
func look_round(_near: Array[Vector3]) -> void:
	_patrol_index = BED_7


func show_face() -> void:
	super()
	_gasp.play()


func _breathe_in() -> void:
	_gasp.play()


func make_him_turn() -> void:
	_steps.play()


## Back in the station, waiting.
func reset() -> void:
	coming = false
	walks = false
	_agent.navigation_layers = 2
	collision_layer = 4
	if puppet:
		return
	super()
	awake = false
	called = false
	_forget_gate()
	_hum.stop()
	_animations.play("Idle")


func threat() -> float:
	if coming:
		return 1.0 if walks else 0.65
	return super() if awake and (_is_in(_ground(), player.global_position) or _is_in(EAST_WING, player.global_position)) else 0.0


func hear(at: Vector3, carries: float) -> void:
	if carries > DEAF_TO and _is_in(_ground(), at):
		super(at, carries)


## It hums no more, and its head sinks.
func sleep(on: bool) -> void:
	super(on)
	if on:
		_hum.stop()


func can_see_player() -> bool:
	if player.is_away() or asleep or _ignoring > 0.0 or not _is_in(_ground(), player.global_position):
		return false
	var to := player.global_position - global_position
	var sight := SEE_DARK
	if player.flashlight.visible or ward.in_moonlight(player.global_position):
		sight = SEE_LIT
	elif state == State.HUNT:
		sight = SEE_HUNTED
	if to.length() > sight * Difficulty.of("sight"):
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
	if _gate:
		return LANDING
	return EAST_WING if called else WARD


func _is_in(place: AABB, at: Vector3) -> bool:
	return place.has_point(at)


func _enter(next: State) -> void:
	super(next)
	match next:
		State.PATROL:
			if awake and not away and not _hum.playing:
				_hum.play()
		State.LISTEN:
			_hum.stop()
			_gasp.play()
		State.HURT, State.FLEE:
			_hum.stop()
		State.WATCH:
			_hum.stop()
			_alone = 0.0
		State.SWING:
			_grab.play()


func _patrol() -> Vector3:
	if called and _is_in(WARD, global_position):
		called = false
		_forget_gate()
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
	if state == State.WATCH:
		return "Bars" if _flat_distance(AT_BARS) < 0.2 else "Idle"
	return "Tend" if state == State.PATROL and _patrol_index == BED_7 and _flat_distance(patrol[BED_7]) < 0.5 else "Idle"


## At the bars, until he is out of sight. If he unlocks the gate again, it is on him.
func _watch(delta: float) -> Vector3:
	if not _gate.is_open and _gate.is_on_stairs(player) and player.global_position.y < LOST_ABOVE:
		_alone = 0.0
	else:
		_alone += delta
	if _gate.is_open or _alone > 0.0 and _is_in(LANDING, player.global_position) and not _gate.is_on_stairs(player):
		_last_known = player.global_position
		_unseen = 0.0
		_enter(State.HUNT)
		return Vector3.ZERO
	if _alone > WATCHES_ON or _waited > WATCHES_MOST:
		_leave()
		return Vector3.ZERO
	var far := _flat_distance(AT_BARS)
	if far > 0.6:
		return _toward(AT_BARS, HURRY_SPEED)
	if far > 0.06 and _stuck < 1.0:
		return (AT_BARS - global_position * Vector3(1, 0, 1) - Vector3(0, AT_BARS.y, 0)).normalized() * WALK_SPEED
	_turn_to(AT_BARS + Vector3.FORWARD, delta)
	return Vector3.ZERO


## Back to the ward. He may stay on the stairs, it has seen enough.
func _leave() -> void:
	_forget_gate()
	_resume_patrol()


## At the bars its head follows him up the stairs.
func _place_parts(delta: float) -> void:
	var to := Vector2.ZERO
	if state == State.WATCH and _flat_distance(AT_BARS) < 0.4:
		var way := global_basis.inverse() * (player.head.global_position - (global_position + Vector3.UP * EYES))
		to = Vector2(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length())).clamp(-HEAD_TURNS, HEAD_TURNS)
	elif asleep or coming and not walks:
		to = Vector2(0.0, -0.7)
	_look = _look.lerp(to, 1.0 - exp(-4.0 * delta))
	# The model faces the other way round.
	_skeleton.set_bone_pose_rotation(_bone_turn, Quaternion(Vector3.UP, _look.x) * Quaternion(Vector3.RIGHT, -_look.y))


## Her arms come up on both sides of his face, slowly.
func _play_catch() -> void:
	super()
	_animations.speed_scale = CATCH_PACE
	_gasp.play()


func _strike(delta: float) -> Vector3:
	var at := _animations.current_animation_position if _animations.current_animation == strike else INF
	if at < GRAB_START:
		_turn_to(player.global_position, delta)
		return _follow_through()
	if at <= GRAB_END:
		if not player.is_away() and _flat_distance(player.global_position) < GRASP and _angle_to(player.global_position) < 0.9 \
				and _clear(global_position + Vector3.UP * 1.3, player.global_position + Vector3.UP * 0.8):
			_ignoring = IGNORE_TIME
			_enter(State.PATROL)
			caught_player.emit()
	elif at == INF:
		_enter(State.HUNT)
	return Vector3.ZERO
