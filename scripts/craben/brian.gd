class_name Brian
extends Hunter
## Brian of Craben, sheet 05_monsters. He runs on his hands and feet with his belly up, faster than Harry walks. Behind him he
## sees nothing. A shut door holds him for a while: he beats on it until it gives way. Nothing here kills him yet, two shots
## only daze him. He does not catch Harry, he throws him down, and gives him a moment to run.

const WALK := 1.8
const HUNT := 4.7
const SEARCHES := 2.8

const SEE_LIT := 14.0
const SEE_DARK := 8.0
const SEE_CROUCHED := 0.6
const SEE_ANGLE := deg_to_rad(72.0)
const HEARS := 1.0

## How long a shut door holds him, in s, and when he beats on it.
const DOOR_HOLDS := 4.6
const BEATS := 0.46
## So near he stays at it, in m.
const AT_DOOR := 2.0

## His hands come down between these, in s of the animation.
const BLOW_START := 0.40
const BLOW_END := 0.66
const BLOW_REACH := 1.75
const BLOW_WIDE := 0.7
## He waits so long after Harry is on his feet again, in s.
const LETS_UP := 1.8
const STORMS := 1.8

## Where the light sits in his mouth, seen from the head, and how near to it he has to look, in m.
const MOUTH := Vector3(0, -0.09, 0.21)
const MOUTH_WIDE := 0.26
## From his middle to his head and his feet, in m.
const LONG := 0.75
const BACK_UP := 1.0

## He wants in there, and nothing opens it: he beats on it for ever.
var shut_out: DoubleDoor

var _beats_on: DoubleDoor
var _holds := 0.0
var _next_beat := 0.0
var _threw := false
var _lets_up := 0.0
## Through a door he storms here first, for so long at most.
var _storms_to := Vector3.ZERO
var _storms := 0.0

@onready var _light: OmniLight3D = $Light
@onready var _roar: AudioStreamPlayer3D = $Roar
@onready var _lunge: AudioStreamPlayer3D = $Lunge
@onready var _bone_head := _skeleton.find_bone("Head")


func _init() -> void:
	walk_speed = WALK
	search_speed = SEARCHES
	hunt_speed = HUNT
	walk_pace = WALK
	hunt_pace = HUNT
	hunts_above = 2.4
	grip = 26.0
	reach = 1.7
	comes_close = 1.0
	strike = "Lunge"
	enough = 10.0
	heals = 0.4
	cry = preload("res://assets/characters/brian/sounds/hurt.wav")


## The story decides when he goes.
func may_go() -> bool:
	return false


func roar() -> void:
	_roar.pitch_scale = randf_range(0.94, 1.05)
	_roar.play()


## Here he is, and he knows where Harry is.
func come(at: Vector3, facing: float) -> void:
	turn_up(at, facing)
	_beats_on = null
	_lets_up = 0.0


func chase() -> void:
	if away or puppet or state in [State.HUNT, State.SWING, State.HURT]:
		return
	_last_known = player.global_position
	_unseen = 0.0
	_enter(State.HUNT)


## The door has given way: right into the room.
func storm(to: Vector3) -> void:
	chase()
	_storms_to = to
	_storms = STORMS


func go_away() -> void:
	super()
	_storms = 0.0
	shut_out = null
	_beats_on = null


func show_body(on: bool) -> void:
	super(on)
	_light.visible = on


func is_beating() -> bool:
	return _beats_on != null


func first_hit() -> String:
	return "It only makes him angry. Run!"


# ---------------------------------------------------------------- what he notices

## He comes down the stairs too.
func _other_floor(_at: Vector3) -> bool:
	return false


func can_see_player() -> bool:
	if player == null or player.is_away() or _ignoring > 0.0:
		return false
	var to := player.global_position - global_position
	var sight := (SEE_LIT if player.flashlight.visible else SEE_DARK) * Difficulty.of("sight")
	if player.crouched:
		sight *= SEE_CROUCHED
	if to.length() > sight:
		return false
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length() > 0.6 and (-global_basis.z).angle_to(flat) > SEE_ANGLE:
		return false
	var eye := global_position + Vector3.UP * 0.95
	return _clear(eye, player.head.global_position) or _clear(eye, player.global_position + Vector3.UP * 0.6)


# ---------------------------------------------------------------- doors

func _check_door() -> void:
	_door_blocked = false
	var leaf := _door_ray.get_collider() as Node
	var door := leaf.get_parent() as DoubleDoor if leaf else null
	if door == null or door.is_open or door == _beats_on:
		return
	if door != shut_out and (door.is_locked() or not door.opens_by_hand and not door.was_opened):
		_door_blocked = true
		return
	beat_on(door)
	SharedHunters.act(self, "beat_there", [str(get_path_to(door)), DOOR_HOLDS])


## He stands before it, and it is shut.
func beat_on(door: DoubleDoor, holds := DOOR_HOLDS) -> void:
	_beats_on = door
	_holds = holds
	_next_beat = 0.15


func shows() -> Array[String]:
	return ["beat_there"]


func beat_there(door: String, holds: float) -> void:
	beat_on(get_node(door), holds)


func _physics_process(delta: float) -> void:
	if _beats_on and not (away or still or holds) and state != State.HURT:
		_beat(delta)
	super(delta)


func _beat(delta: float) -> void:
	if _beats_on.is_open or _flat_distance(_beats_on.global_position) > AT_DOOR:
		_beats_on = null
		return
	# Neither lost nor stuck.
	_door_wait = 0.1
	_unseen = 0.0
	_last_known = player.global_position
	_next_beat -= delta
	if _next_beat <= 0.0:
		_next_beat = BEATS * randf_range(0.85, 1.2)
		Sounds.at(_beats_on, "door_bang", DoubleDoor.MIDDLE, 0.0, 45.0)
		if player.global_position.distance_to(global_position) < 9.0:
			Settings.buzz(60)
	if _beats_on == shut_out:
		return
	_holds -= delta
	if _holds <= 0.0:
		burst(_beats_on)


## It gives way.
func burst(door: DoubleDoor) -> void:
	_beats_on = null
	_door_wait = 0.3
	door._way = 1.0 if door.to_local(global_position).z > 0.0 else -1.0
	door.open()
	Sounds.at(door, "door_burst", DoubleDoor.MIDDLE, 2.0, 60.0)
	roar()


func _still() -> String:
	return "Bang" if _beats_on else "Idle"


# ---------------------------------------------------------------- what he does to Harry

func _enter(next: State) -> void:
	if next == State.HUNT and state not in [State.HUNT, State.SWING, State.HURT]:
		roar()
	super(next)
	if next == State.SWING:
		_threw = false
		_lunge.pitch_scale = randf_range(0.94, 1.05)
		_lunge.play()


func _hunt(delta: float) -> Vector3:
	if player.is_floored():
		_lets_up = LETS_UP
	_lets_up -= delta
	if _lets_up > 0.0:
		_unseen = 0.0
		_stuck = 0.0
		_turn_to(player.global_position, delta)
		return Vector3.ZERO
	if _storms > 0.0:
		_storms -= delta
		_unseen = 0.0
		_last_known = player.global_position
		if _flat_distance(_storms_to) < 0.7 or global_position.distance_to(player.global_position) < reach:
			_storms = 0.0
		return _toward(_storms_to, hunt_speed)
	return super(delta)


func _strike(delta: float) -> Vector3:
	var at := _animations.current_animation_position if _animations.current_animation == strike else INF
	if at < BLOW_START:
		_turn_to(player.global_position, delta)
		return _follow_through()
	if at <= BLOW_END:
		if not _threw and _reaches():
			_threw = true
			player.throw_down(global_position)
	elif at == INF:
		_enter(State.HUNT)
	return Vector3.ZERO


func _reaches() -> bool:
	return not player.is_away() and _flat_distance(player.global_position) < BLOW_REACH and _angle_to(player.global_position) < BLOW_WIDE \
			and absf(player.global_position.y - global_position.y) < 1.2 \
			and _clear(global_position + Vector3.UP * 1.0, player.global_position + Vector3.UP * 0.9)


# ---------------------------------------------------------------- what Harry does to him

func hits_home(from: Vector3, ahead: Vector3) -> bool:
	var to := _mouth() - from
	return to.dot(ahead) > 0.0 and (-global_basis.z).dot(to) < 0.0 and (to - ahead * to.dot(ahead)).length() < MOUTH_WIDE


func _mouth() -> Vector3:
	return _bone(_bone_head).orthonormalized() * MOUTH


func middle() -> Vector3:
	return global_position + Vector3.UP * BACK_UP - global_basis.z * 0.25


## He is long, and not high.
func passes_by(from: Vector3, to: Vector3) -> float:
	var back := global_position + Vector3.UP * BACK_UP
	var ends := Geometry3D.get_closest_points_between_segments(from, to, back - global_basis.z * LONG, back + global_basis.z * LONG)
	return ends[0].distance_to(ends[1])


func _place_parts(_delta: float) -> void:
	_light.global_position = _mouth() - global_basis.z * 0.12
	_light.light_energy = 0.9 + 0.12 * sin(Time.get_ticks_msec() / 90.0)
