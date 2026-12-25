class_name Teammate
extends Node3D
## Another survivor of a co-op match, as his phone says he moves. Nobody bumps into him, or a doorway would be a trap.

## Shown so many ms late, so that there are nearly always two places to walk between.
const LATE := 120
## Farther apart than this he did not walk, but was put there. In m.
const JUMP := 3.0
const KEEPS := 12
## Beyond this he is not drawn, in m.
const SEEN_TO := 45.0
const LAMP_RANGE := 18.0
## His lamp throws no shadows, that costs too much on a phone. So it ends a little behind the first wall it hits.
const LAMP_PAST_WALL := 2.5
## Caught: how long he falls, in s, and how high the middle of his back lies.
const FALLS := 0.45
## Meters from one boot that is heard to the next, and from what speed on he runs.
const BOOT_EVERY := 2.0 / Player.STEPS_PER_METER
const RUNS_FROM := 4.2
const LIES_AT := 0.13

enum Flag { CROUCHED = 1, LAMP = 2, DOWN = 4, HIDDEN = 8, OUT = 16 }

## The seconds he still has stand above the flags, from this bit on.
const CLOCK := 8

var peer := 0
var character: CharacterData
var body: SurvivorBody
## Nothing heard of him yet.
var is_here := false

## What he told, the oldest first: [his clock in ms, place, turn, flags]
var _told: Array[Array] = []
## Our clock minus his, by the quickest of his messages.
var _lag := 0.0
var _speed := Vector3.ZERO
var _walked := 0.0
## 1 when he lies on the floor.
var _lies := 0.0

@onready var _light: SpotLight3D = $Light
@onready var _wall: RayCast3D = $Light/Wall


func setup(id: int, who: CharacterData) -> void:
	peer = id
	character = who
	name = "Teammate_%d" % who.character_id.hash()
	body = who.body_scene.instantiate()
	add_child(body)
	body.set_layer(SurvivorBody.OTHERS_LAYER)
	visible = false


func hear(place: Vector3, turn: Vector2, flags: int, at_ms: int) -> void:
	var lag := float(Time.get_ticks_msec() - at_ms)
	# The two clocks do not run quite alike, so it may creep up again.
	_lag = minf(_lag + 0.2, lag) if is_here else lag
	if _told and at_ms <= _told.back()[0]:
		return
	_told.append([at_ms, place, turn, flags])
	if _told.size() > KEEPS:
		_told.pop_front()
	if not is_here:
		is_here = true
		global_position = place
		rotation.y = turn.x


func has_lamp_on() -> bool:
	return is_here and _told.back()[3] & Flag.LAMP != 0


func is_crouched() -> bool:
	return is_here and _told.back()[3] & Flag.CROUCHED != 0


## Caught: he lies there and waits for help, or is out until the next lantern.
func is_down() -> bool:
	return is_here and _told.back()[3] & Flag.DOWN != 0


func bleeds_for() -> int:
	return _told.back()[3] >> CLOCK


func is_hidden() -> bool:
	return is_here and _told.back()[3] & Flag.HIDDEN != 0


## Out of time. He watches the others.
func is_out() -> bool:
	return is_here and _told.back()[3] & Flag.OUT != 0


func _process(delta: float) -> void:
	if not is_here:
		return
	var when := Time.get_ticks_msec() - _lag - LATE
	while _told.size() > 2 and _told[1][0] <= when:
		_told.pop_front()
	var from := _told[0]
	var to: Array = _told[1] if _told.size() > 1 else from
	var part := clampf(inverse_lerp(from[0], to[0], when), 0.0, 1.0) if to[0] > from[0] else 1.0
	if from[1].distance_to(to[1]) > JUMP:
		part = roundf(part)
	var was := global_position
	global_position = from[1].lerp(to[1], part)
	rotation.y = lerp_angle(from[2].x, to[2].x, part)
	var look := lerpf(from[2].y, to[2].y, part)
	var flags: int = to[3] if part > 0.5 else from[3]
	var speed := (global_position - was) / maxf(delta, 0.001)
	if was.distance_to(global_position) > JUMP:
		speed = Vector3.ZERO
	_speed = _speed.lerp(speed, 1.0 - exp(-14.0 * delta))
	_walk(flags, delta)
	body.move(global_basis.inverse() * _speed, flags & Flag.CROUCHED != 0, delta)
	body.look(look)
	_shine(flags & Flag.LAMP != 0, look, delta)
	_lies = move_toward(_lies, 1.0 if flags & Flag.DOWN else 0.0, delta / FALLS)
	# On his back, with the feet where he stood.
	body.rotation.x = smoothstep(0.0, 1.0, _lies) * PI / 2.0
	body.position.y = LIES_AT * _lies
	if flags & Flag.OUT:
		visible = false
		return
	var eyes := get_viewport().get_camera_3d()
	visible = eyes == null or eyes.global_position.distance_to(global_position) < SEEN_TO


## His boots, as he hears his own.
func _walk(flags: int, delta: float) -> void:
	if flags & (Flag.DOWN | Flag.OUT | Flag.HIDDEN) or absf(_speed.y) > 2.0:
		return
	var fast := Vector2(_speed.x, _speed.z).length()
	_walked += fast * delta
	if _walked >= BOOT_EVERY:
		_walked = fmod(_walked, BOOT_EVERY)
		Sounds.at(self, Sounds.boot(), Vector3.ZERO, Sounds.step_db(flags & Flag.CROUCHED != 0, fast > RUNS_FROM) + 5.0, 16.0)


func _shine(on: bool, look: float, delta: float) -> void:
	_light.visible = on
	body.set_lamp(on)
	if not on:
		return
	_light.global_position = body.lamp_place()
	_light.rotation = Vector3(look, 0.0, 0.0)
	var clear := LAMP_RANGE
	if _wall.is_colliding():
		clear = minf(clear, _light.global_position.distance_to(_wall.get_collision_point()) + LAMP_PAST_WALL)
	_light.spot_range = lerpf(_light.spot_range, clear, 1.0 - exp(-12.0 * delta))
