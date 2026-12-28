class_name Teammate
extends Node3D
## Another survivor of a co-op match, as his phone says he moves. Nobody bumps into him, or a doorway would be a trap.

## Farther apart than this he did not walk, but was put there. In m.
const JUMP := 3.0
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
## In the ambulance: where he sits in the one on this phone. His own is a moment ahead or behind.
var seat: Node3D

## What he told: [place, turn, flags]
var _track := Track.new()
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
	body.dress(Looks.clean(who.character_id, GameSession.players.get(id, {}).get("look")))
	visible = false


func hear(place: Vector3, turn: Vector2, flags: int, at_ms: int) -> void:
	_track.hear([place, turn, flags], at_ms)
	if not is_here:
		is_here = true
		global_position = place
		rotation.y = turn.x


func has_lamp_on() -> bool:
	return is_here and _flags() & Flag.LAMP != 0


func is_crouched() -> bool:
	return is_here and _flags() & Flag.CROUCHED != 0


## Caught: he lies there and waits for help, or is out until the next lantern.
func is_down() -> bool:
	return is_here and _flags() & Flag.DOWN != 0


func _flags() -> int:
	return _track.last()[2]


func bleeds_for() -> int:
	return _flags() >> CLOCK


func is_hidden() -> bool:
	return is_here and _flags() & Flag.HIDDEN != 0


## Out of time. He watches the others.
func is_out() -> bool:
	return is_here and _flags() & Flag.OUT != 0


func _process(delta: float) -> void:
	if not is_here:
		return
	var step := _track.now()
	var from: Array = step[0]
	var to: Array = step[1]
	var part: float = step[2]
	if from[0].distance_to(to[0]) > JUMP:
		part = roundf(part)
	var was := global_position
	global_position = seat.global_position if seat else from[0].lerp(to[0], part)
	global_position.y = Elevator.height_at(global_position)
	rotation.y = lerp_angle(from[1].x, to[1].x, part)
	var look := lerpf(from[1].y, to[1].y, part)
	var flags: int = to[2] if part > 0.5 else from[2]
	var speed := (global_position - was) / maxf(delta, 0.001)
	if seat or was.distance_to(global_position) > JUMP:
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
