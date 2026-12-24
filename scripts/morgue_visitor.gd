class_name MorgueVisitor
extends Node3D
## Who comes when the key is taken from drawer 14. Nobody sees it: there are bare feet on the tiles, the mist parts round
## them, and the lamp goes weak when they are near. It walks through the tables, but not through walls.

signal caught_player
## It has looked, and is gone.
signal left

const ORDERS := ["step_at", "show_gone"]

enum State { AWAY, COMING, SEARCHING }

const FLOOR := -4.0
const COMES_FROM := Vector3(21.0, FLOOR, -3.0)
const DOOR := Vector3(30.1, FLOOR, -3.0)
const GOES_TO := Vector3(27.5, FLOOR, -3.0)
## In front of the drawers.
const LOOKS_AT := Vector3(36.8, FLOOR, -8.3)

const WAITS := 1.5
const WALK := 1.5
const HUNT := 4.4
## It hurries from this near on, if he has not hidden.
const FINDS := 6.0
const REACH := 1.1
const NEAR := 3.5
## The search, from the moment he hides: at the drawers by then, away from them again, out of the room.
const ARRIVES := 5.0
const TURNS := 10.5
const SEARCH := 15.0
const STRIDE := 0.8
const LAMP_FROM := 5.0

@export var player: Player
@export var drawer: MorgueDrawer

var state := State.AWAY

var _time := 0.0
var _speed := 0.0
var _walked := 0.0
var _at_drawer := false

@onready var _steps: AudioStreamPlayer3D = $Steps
@onready var _breath: AudioStreamPlayer3D = $Breath
@onready var _rattle: AudioStreamPlayer3D = $Rattle


func _ready() -> void:
	add_to_group("threats")
	global_position = COMES_FROM


func come() -> void:
	global_position = COMES_FROM
	_walked = 0.0
	_enter(State.COMING)


func go() -> void:
	if state != State.AWAY:
		SharedWorld.tell(self, "show_gone")
	_enter(State.AWAY)
	global_position = COMES_FROM
	_breath.stop()
	player.lamp.smothered = 0.0


## In co-op it is after whoever took the key, on his phone. The others hear the feet and see the mist part.
func step_at(at: Vector3) -> void:
	if state == State.AWAY:
		global_position = at
		_steps.play()


func show_gone() -> void:
	if state == State.AWAY:
		global_position = COMES_FROM


## How much he should fear it, for Heart and for hiding places.
func threat() -> float:
	if state == State.AWAY:
		return 0.0
	return 1.0 if _flat(player.global_position) < NEAR else 0.65


func _enter(next: State) -> void:
	state = next
	_time = 0.0
	_at_drawer = false


func _physics_process(delta: float) -> void:
	if state == State.AWAY:
		return
	_time += delta
	player.lamp.smothered = clampf(inverse_lerp(LAMP_FROM, REACH, _flat(player.global_position)), 0.0, 1.0)
	if state == State.COMING:
		_come(delta)
	else:
		_search(delta)


func _come(delta: float) -> void:
	if drawer.holds():
		_enter(State.SEARCHING)
		_speed = maxf(WALK, _way_to(LOOKS_AT) / ARRIVES)
		return
	if _time < WAITS:
		return
	var to := player.global_position
	_speed = HUNT if _flat(to) < FINDS else WALK
	if _flat(to) < REACH and not player.is_away():
		go()
		caught_player.emit()
		return
	_step_to(to, delta)


func _search(delta: float) -> void:
	if not drawer.holds():
		# Out too early. It stops and listens, long enough to climb back in.
		_breath.stop()
		_enter(State.COMING)
		return
	if _time < TURNS:
		if _step_to(LOOKS_AT, delta) and not _at_drawer:
			_at_drawer = true
			_rattle.play()
			_breath.play()
		return
	_breath.stop()
	_speed = _way_to(GOES_TO) / maxf(SEARCH - _time, 0.1)
	if _step_to(GOES_TO, delta) or _time >= SEARCH:
		go()
		left.emit()


## True once it is there. From one side of the wall to the other through the door.
func _step_to(to: Vector3, delta: float) -> bool:
	to.y = FLOOR
	var next := DOOR if _through_door(to) else to
	var before := global_position
	global_position = before.move_toward(next, _speed * delta)
	_walked += before.distance_to(global_position)
	if _walked > STRIDE:
		_walked = 0.0
		_steps.pitch_scale = randf_range(0.88, 1.08)
		_steps.play()
		SharedWorld.tell(self, "step_at", [global_position])
	return global_position.is_equal_approx(to)


func _through_door(to: Vector3) -> bool:
	return (global_position.x < DOOR.x - 0.01) != (to.x < DOOR.x) and absf(global_position.x - DOOR.x) > 0.01


func _way_to(to: Vector3) -> float:
	return global_position.distance_to(DOOR) + DOOR.distance_to(to) if _through_door(to) else global_position.distance_to(to)


func _flat(at: Vector3) -> float:
	return INF if absf(at.y - FLOOR) > 1.8 else Vector2(at.x - global_position.x, at.z - global_position.z).length()
