class_name Stalker
extends Hunter
## The parasite amalgam of the third floor, sheet docs/sketches/characters/04_monster_symbiote_stalker.svg. It crawls round
## the west wing, over the floor, up the walls and along the ceiling, and sometimes stands up to its full 2.15 m.
##
## So far it only moves. It neither sees nor hears and does no harm: somebody who comes near it on the floor drives it up
## the wall, and it crawls away over his head.
##
## The body itself stays on the floor, where the walk map is. Up there only the model hangs from the ceiling above it, and
## nobody can bump into it.

enum On { FLOOR, CLIMBING, CEILING }

const WALK_SPEED := 1.3
const CRAWL_SPEED := 3.0
const CHASE_SPEED := 4.85

const STANDS := 4.0
const RISES := 0.7
## Half its width, and how high it is on all fours and standing, in m.
const LOW := 0.95
const TALL := 2.1

## How it goes round the corner between floor and wall, in m.
const CORNER := 0.9
## It needs a flat, solid wall this wide to climb, no farther off than this, in m.
const WALL_WIDTH := 1.1
const WALL_AWAY := 2.6
const LOOKS_FOR_WALL := 0.25
const GETS_THERE := 2.5
## Under a lower ceiling than this it stays on the floor.
const LOWEST_CEILING := 2.7

## Nearer than the first, in m, it goes up. It does not come down on somebody nearer than the second.
const SHY := 6.0
const COMES_DOWN := 8.0
const STAYS_UP := 5.0

## Farther than this from the player, in m, its tendrils hang still.
const TENDRILS_LIVE := 14.0

## Which points of the round it goes to along the ceiling, which standing up, and at which it stops and looks about.
@export var over_ceiling := PackedInt32Array()
@export var upright := PackedInt32Array()
@export var stops := PackedInt32Array()

var on := On.FLOOR
var stands := false

var _alarmed := 0.0
var _wall_check := 0.0
## The climb: the foot of the wall, the way out of it, how high, how far along it is, and whether it goes up.
var _foot := Vector3.ZERO
var _normal := Vector3.ZERO
var _height := 3.2
var _along := 0.0
var _up := true
var _getting_there := 0.0
var _climb_pace := 0.0

@onready var _model: Node3D = $Model
@onready var _shape: CollisionShape3D = $Collision
@onready var _breath: AudioStreamPlayer3D = $Breath
@onready var _hiss: AudioStreamPlayer3D = $Hiss
@onready var _tendrils: SpringBoneSimulator3D = _grow_tendrils()


func _init() -> void:
	walk_speed = CRAWL_SPEED
	search_speed = CRAWL_SPEED
	hunt_speed = CHASE_SPEED
	walk_pace = CRAWL_SPEED
	hunt_pace = CHASE_SPEED
	hunts_above = (CRAWL_SPEED + CHASE_SPEED) / 2.0


func _ready() -> void:
	super()
	var air: AudioStreamWAV = _breath.stream
	air.loop_mode = AudioStreamWAV.LOOP_FORWARD
	air.loop_end = int(air.get_length() * air.mix_rate)
	_animations.play("Cling")


func _physics_process(delta: float) -> void:
	var here := not _other_floor(player.global_position)
	_animations.active = here
	if here != _breath.playing:
		_breath.playing = here
	if not here:
		# Nobody is up here. It waits.
		_tendrils.active = false
		return
	_tendrils.active = _flat_distance(player.global_position) < TENDRILS_LIVE
	_alarmed = maxf(0.0, _alarmed - delta)
	_wall_check = maxf(0.0, _wall_check - delta)
	if on == On.CLIMBING:
		_climb(delta)
		_animate()
		_place_parts(delta)
		return
	super(delta)


func reset() -> void:
	on = On.FLOOR
	_alarmed = 0.0
	_solid(true)
	super()
	_stand(false)
	_place_parts(0.0)


## Does it hang from the ceiling, or is it on its way up or down?
func is_off_floor() -> bool:
	return on != On.FLOOR


## Where its back is, in the room.
func place() -> Vector3:
	return _model.global_position


# ---------------------------------------------------------------- the round

func _patrol() -> Vector3:
	if patrol.is_empty():
		return Vector3.ZERO
	if on == On.FLOOR and _flat_distance(player.global_position) < SHY:
		_alarmed = STAYS_UP
	var overhead := _alarmed > 0.0 or _patrol_index in over_ceiling
	if on == On.CEILING and not overhead and _flat_distance(player.global_position) < COMES_DOWN:
		overhead = true
	if overhead != (on == On.CEILING) and _wall_check == 0.0:
		_wall_check = LOOKS_FOR_WALL
		if _find_wall():
			_start_climb(overhead)
			return Vector3.ZERO
	var target := patrol[_patrol_index]
	if _flat_distance(target) < 0.6 or _stuck > 3.0:
		var stop := _patrol_index in stops and _alarmed == 0.0
		_stand(stop and on == On.FLOOR)
		if not stop or _waited > STANDS:
			_patrol_index = (_patrol_index + 1) % patrol.size()
			_waited = 0.0
			_stuck = 0.0
			if not stop:
				return _toward(patrol[_patrol_index], _pace())
		return Vector3.ZERO
	_waited = 0.0
	_stand(on == On.FLOOR and not overhead and _patrol_index in upright)
	return _toward(target, _pace())


func _pace() -> float:
	return WALK_SPEED if stands else CRAWL_SPEED


func _stand(up: bool) -> void:
	if up == stands:
		return
	stands = up
	var shape: CapsuleShape3D = _shape.shape
	shape.height = TALL if up else LOW
	_shape.position.y = shape.height / 2.0
	if up:
		_hiss.play()


func _solid(yes: bool) -> void:
	set_collision_layer_value(3, yes)
	set_collision_mask_value(2, yes)


# ---------------------------------------------------------------- walls and the ceiling

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## The nearest wall that is flat and solid from the floor to the ceiling. False when there is none here.
func _find_wall() -> bool:
	var feet := global_position
	var ceiling := _ray(feet + Vector3.UP, feet + Vector3.UP * 5.0)
	if ceiling.is_empty() or ceiling.position.y - feet.y < LOWEST_CEILING:
		return false
	var height: float = ceiling.position.y - feet.y
	var best := WALL_AWAY
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var away := _wall_away(feet, way, height)
		if away < best:
			best = away
			_foot = feet + way * away
			_normal = -way
			_height = height
	return best < WALL_AWAY


func _wall_away(feet: Vector3, way: Vector3, height: float) -> float:
	var along := way.cross(Vector3.UP) * WALL_WIDTH / 2.0
	var least := INF
	var most := 0.0
	for side: float in [0.0, -1.0, 1.0]:
		for up: float in [0.3, 1.0, 1.7, 2.4, height - 0.2]:
			var from := feet + along * side + Vector3.UP * up
			var hit := _ray(from, from + way * WALL_AWAY)
			if hit.is_empty() or hit.normal.dot(way) > -0.95 or hit.collider is AnimatableBody3D:
				return INF
			var away := from.distance_to(hit.position)
			least = minf(least, away)
			most = maxf(most, away)
			if most - least > 0.12:
				return INF
	return least


func _start_climb(up: bool) -> void:
	_stand(false)
	on = On.CLIMBING
	_up = up
	_along = 0.0
	_getting_there = 0.0
	_solid(false)


## The length of the way over both corners.
func _climb_length() -> float:
	return PI * CORNER + _height - 2.0 * CORNER


## First to the foot of the wall, or on the ceiling to the top of it. Then the body waits there while the model climbs.
func _climb(delta: float) -> void:
	if _along == 0.0:
		var to := _foot + _normal * CORNER - global_position
		to.y = 0.0
		var angle := atan2(_normal.x, _normal.z)
		rotation.y = rotate_toward(rotation.y, angle, TURN_SPEED * 1.4 * delta)
		_climb_pace = minf(to.length() / delta, CRAWL_SPEED * 0.6)
		velocity = to.normalized() * _climb_pace
		move_and_slide()
		_getting_there += delta
		if to.length() > 0.06 or absf(angle_difference(rotation.y, angle)) > 0.05:
			if _getting_there > GETS_THERE:
				# Something is in the way.
				_arrive(not _up)
			return
		global_position.x = _foot.x + _normal.x * CORNER
		global_position.z = _foot.z + _normal.z * CORNER
		velocity = Vector3.ZERO
	_climb_pace = move_toward(_climb_pace, CRAWL_SPEED, 9.0 * delta)
	_along += _climb_pace * delta
	if _along >= _climb_length():
		# Out of the corner it faces away from the wall.
		rotation.y = atan2(-_normal.x, -_normal.z)
		_arrive(_up)


func _arrive(up: bool) -> void:
	on = On.CEILING if up else On.FLOOR
	_solid(not up)
	_climb_pace = 0.0
	_wall_check = 1.0
	_stuck = 0.0


## Where it is on the wall after so many metres of the way up: the point under it, and the way it faces.
func _on_wall(gone: float) -> Transform3D:
	var bend := CORNER * PI / 2.0
	var straight := _height - 2.0 * CORNER
	var at: Vector3
	var out: Vector3
	var ahead: Vector3
	if gone < bend:
		var a := gone / CORNER
		out = _normal * sin(a) + Vector3.UP * cos(a)
		ahead = -_normal * cos(a) + Vector3.UP * sin(a)
		at = _foot + (_normal + Vector3.UP) * CORNER - out * CORNER
	elif gone < bend + straight:
		out = _normal
		ahead = Vector3.UP
		at = _foot + Vector3.UP * (CORNER + gone - bend)
	else:
		var a := minf((gone - bend - straight) / CORNER, PI / 2.0)
		out = _normal * cos(a) - Vector3.UP * sin(a)
		ahead = Vector3.UP * cos(a) + _normal * sin(a)
		at = _foot + _normal * CORNER + Vector3.UP * (_height - CORNER) - out * CORNER
	return _facing(at, out, ahead)


## The model looks along its own +Z.
func _facing(at: Vector3, up: Vector3, ahead: Vector3) -> Transform3D:
	return Transform3D(Basis(up.cross(ahead), up, ahead).orthonormalized(), at)


func _place_parts(_delta: float) -> void:
	var ahead := -global_basis.z
	match on:
		On.FLOOR:
			_model.global_transform = _facing(global_position, Vector3.UP, ahead)
		On.CEILING:
			_model.global_transform = _facing(global_position + Vector3.UP * _height, Vector3.DOWN, ahead)
		On.CLIMBING:
			if _along == 0.0:
				_model.global_transform = _facing(global_position + (Vector3.ZERO if _up else Vector3.UP * _height), Vector3.UP if _up else Vector3.DOWN, ahead)
			elif _up:
				_model.global_transform = _on_wall(_along)
			else:
				var there := _on_wall(_climb_length() - _along)
				_model.global_transform = _facing(there.origin, there.basis.y, -there.basis.z)
	for sound: Node3D in [_steps, _breath, _hiss]:
		sound.global_position = _model.global_transform * Vector3(0, 0.6, 0)


# ---------------------------------------------------------------- looks

func _speed() -> float:
	return _climb_pace if on == On.CLIMBING else super()


func _animate() -> void:
	var speed := _speed()
	var title := "Idle" if stands else "Cling"
	var pace := 1.0
	if speed > 0.25:
		if stands:
			title = "Walk"
			pace = speed / WALK_SPEED
		elif speed > hunts_above:
			title = "Chase"
			pace = speed / CHASE_SPEED
		else:
			title = "Crawl"
			pace = speed / CRAWL_SPEED
	var now := _animations.current_animation
	if now != title:
		var rises := (now in ["Idle", "Walk"]) != stands
		_animations.play(title, RISES if rises else BLEND)
	_animations.speed_scale = pace
	_sound_steps(speed)


## What hangs from it swings along: the wisps on its back, its tongue and the snares. Down is down, on a ceiling too.
func _grow_tendrils() -> SpringBoneSimulator3D:
	var springs := SpringBoneSimulator3D.new()
	springs.name = "Tendrils"
	# First and last bone, how stiff, how heavy, how much it drags.
	var chains: Array = [["Tongue1", "Tongue4", 0.5, 1.2, 0.35]]
	for i in range(1, 9):
		chains.append(["Wisp%d1" % i, "Wisp%d3" % i, 0.7, 0.45, 0.3])
	for i in range(1, 4):
		chains.append(["Snare%d2" % i, "Snare%d5" % i, 2.4, 0.3, 0.4])
	springs.setting_count = chains.size()
	for i in chains.size():
		var chain: Array = chains[i]
		springs.set_root_bone_name(i, chain[0])
		springs.set_end_bone_name(i, chain[1])
		springs.set_extend_end_bone(i, true)
		springs.set_end_bone_length(i, 0.12)
		springs.set_stiffness(i, chain[2])
		springs.set_gravity(i, chain[3])
		springs.set_gravity_direction(i, Vector3.DOWN)
		springs.set_drag(i, chain[4])
		springs.set_radius(i, 0.02)
		springs.set_enable_all_child_collisions(i, true)
	# They lie on whatever it crawls over, and do not go through it.
	springs.add_child(SpringBoneCollisionPlane3D.new())
	($Model/Skeleton3D as Skeleton3D).add_child(springs)
	return springs
