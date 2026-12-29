class_name Kettle
extends Sleepless
## A cook of Craben who has become a kettle, sheet 08_fighting: he waddles, and spits hot coffee from 7 m away. His belly is
## where it hurts him. Hit from afar, or by fire, he bursts, and scalds whoever stands near him, his own kind too.

const FAR := 7.0
const LOADS := 1.7
const SPITS_AT := 0.80
## He does not come nearer than this by himself, in m.
const KEEPS := 3.6
## The tip of the spout, seen from his head bone, in m.
const TIP := Vector3(0, 0.155, 0.35)
const BURSTS_AFTER := 0.36
const BURST_WIDE := 2.1
const BURST_HURTS := 5.0
## Hit from farther than this he bursts, in m.
const FROM_AFAR := 2.7

var _loads := 0.0
var _bursts := -1.0
## The last hit came from afar, or was fire.
var _from_afar := false

@onready var _bone_head := _skeleton.find_bone("Head")


func _init() -> void:
	super()
	walk_speed = 0.92
	search_speed = 1.2
	hunt_speed = 1.5
	walk_pace = 0.92
	hunt_pace = 1.5
	hunts_above = 1.25
	reach = FAR
	comes_close = KEEPS
	life = 5.0
	light_at = Vector3(0, -0.31, 0.47)
	light_wide = 0.34
	light_energy = 1.5
	lies = 1.4
	cry = preload("res://assets/characters/kettle/sounds/hurt.wav")


func first_hit() -> String:
	return "He is full to the brim. From afar he bursts."


func _physics_process(delta: float) -> void:
	_loads = maxf(0.0, _loads - delta)
	super(delta)
	if _bursts >= 0.0:
		_bursts -= delta
		if _bursts < 0.0:
			_burst()


func _hunt(delta: float) -> Vector3:
	if _loads > 0.0 and _unseen == 0.0 and _flat_distance(player.global_position) < FAR and not player.is_floored():
		_stuck = 0.0
		_turn_to(player.global_position, delta)
		return _follow_through() if _flat_distance(player.global_position) > KEEPS + 1.0 else Vector3.ZERO
	return super(delta)


func _strike(delta: float) -> Vector3:
	var at := _animations.current_animation_position if _animations.current_animation == strike else INF
	if at < SPITS_AT:
		_turn_to(player.global_position, delta)
	elif at == INF:
		_loads = LOADS
		_enter(State.HUNT)
	elif not _threw:
		_threw = true
		_spit()
	return Vector3.ZERO


func _spit() -> void:
	var tip := _bone(_bone_head).orthonormalized() * TIP
	var to := player.global_position + Vector3.UP * (0.55 if player.crouched else 1.0)
	spit_there(tip, to)
	SharedHunters.act(self, "spit_there", [tip, to])


func shows() -> Array[String]:
	return ["spit_there"]


## On each phone it scalds only the player of that phone.
func spit_there(tip: Vector3, to: Vector3) -> void:
	HotCoffee.spit(get_parent(), player, tip, to)


## Close by he only falls over.
func hurt(much: float, from: Vector3) -> bool:
	_from_afar = from.distance_to(global_position) > FROM_AFAR or _near_flames(from)
	var did := super(much, from)
	if did and dead and _bursts < 0.0 and _from_afar and not scripted:
		_bursts = BURSTS_AFTER
	return did


func how_it_falls() -> int:
	return int(_from_afar)


func fall_at(at: Vector3, facing: float, how := 0) -> void:
	var before := dead
	super(at, facing, how)
	if how and not before:
		_bursts = BURSTS_AFTER


func _near_flames(from: Vector3) -> bool:
	return get_tree().get_nodes_in_group("flames").any(func(one: Node3D) -> bool: return one.global_position.distance_to(from) < 0.1)


func _burst() -> void:
	_bursts = -INF
	var at := global_position + Vector3.UP * 0.9
	Puffs.burst(get_parent(), at, Color(0.85, 0.80, 0.72, 0.7), 26, 1.1, 1.3, 3.2)
	LooseThings.it.burst(at, false)
	for one: Hunter in get_tree().get_nodes_in_group("hunters"):
		if one != self and not one.puppet and one.can_be_hurt() and one.global_position.distance_to(global_position) < BURST_WIDE:
			one.hurt(BURST_HURTS, global_position)
	if player.global_position.distance_to(global_position) < BURST_WIDE:
		player.bite(global_position)
	player.jolt(Vector3(0.05, 0.0, 0.03))

