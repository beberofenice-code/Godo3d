class_name Stalker
extends Hunter
## The parasite amalgam of the third floor, sheet docs/sketches/characters/04_monster_symbiote_stalker.svg. It crawls over
## the floor, up the walls and along the ceiling, and sometimes stands up to its full 2.15 m.
##
## scripts/menace_director.gd says when it is out. It comes and goes through the holes in the ceiling. Out, it goes its
## round until it sees or hears somebody. It hisses, drops from the ceiling and hunts: faster than a walk, slower than a
## run. It gets into neither the chapel nor the padded cell, and stays on its floor.
##
## The body itself stays on the floor, where the walk map is. Up there only the model hangs from the ceiling above it, and
## nobody can bump into it.

## HOLE: on its way through a hole in the ceiling. GONE: above it, out of the game.
enum On { FLOOR, CLIMBING, CEILING, FALLING, HOLE, GONE }

const WALK_SPEED := 1.3
const CRAWL_SPEED := 3.0
const CHASE_SPEED := 4.85

const STANDS := 4.0
const RISES := 0.7
## How high it is on all fours and standing, in m.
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

## Through a hole: how far it is round the edge, how much of it has to follow, how fast, and how narrow it makes itself.
const EDGE := 0.6
const LONG := 2.8
const POURS := 2.7
const NARROW := 0.45
const HOLE_HALF := 0.5
## It starts to go in from this far off the middle, in m.
const AT_HOLE := 0.6
const GOES_ANYWAY := 5.0
## How often it stays on the ceiling until it leaves.
const STAYS_UP := 0.5

## Let go of the ceiling: seconds to the floor, and how high its middle is over its feet.
const FALLS := 0.5
const MIDDLE := 0.45

## How far it sees, in m: a lamp, or somebody without one. Crouching makes him harder to spot, as for Dr. Jose.
const SEE_LIT := 15.0
const SEE_DARK := 8.0
const SEE_CROUCHED := 0.6
const SEE_ANGLE := deg_to_rad(55.0)
## Nobody is this near without it noticing.
const FEELS := 1.2
const EYES := 0.6
## It strikes from farther off than the others: its head is far ahead of its feet.
const REACH := 2.2
const STAYS_OFF := 2.1
const GRIP := 24.0
const GRASP := 2.3
## Seconds into the Strike animation when the blade comes down.
const CUT_START := 0.42
const CUT_END := 0.62

## The west wing, and through the open gate the arrival, up to the doors of the surgery.
const GROUND: Array[AABB] = [AABB(Vector3(-32.2, 7.0, -15.4), Vector3(26.2, 5.0, 14.6)), AABB(Vector3(-6.2, 7.0, -14.0), Vector3(15.8, 5.0, 14.0))]
## It does not get in here, and waits at the door: the chapel and the padded cell.
const REFUGES: Dictionary[AABB, Vector3] = {
	AABB(Vector3(-32.2, 7.0, -12.0), Vector3(12.0, 5.0, 12.0)): Vector3(-26, 8, -13.2),
	AABB(Vector3(-16.2, 7.0, -7.35), Vector3(4.0, 5.0, 7.0)): Vector3(-14.25, 8, -8.6),
}

## Farther than this from the player, in m, its tendrils hang still.
const TENDRILS_LIVE := 14.0

## Which points of the round it goes to along the ceiling, which standing up, and at which it stops and looks about.
@export var over_ceiling := PackedInt32Array()
@export var upright := PackedInt32Array()
@export var stops := PackedInt32Array()
## The holes in the ceiling, as points on the floor under their middle.
@export var holes := PackedVector3Array()

var on := On.GONE
var stands := false
## On its way out, it takes no notice of anybody.
var leaving := false
## This time it does not come down on its round.
var stays_up := false

var _home := Vector3.ZERO
## The edge of the hole, which way it lies from there, and what is left of the step to the edge.
var _edge := Vector3.ZERO
var _into := Vector3.ZERO
var _goes_in := false
var _step_over := Vector3.ZERO
var _fell := 0.0
var _anger := 0.0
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
@onready var _thud: AudioStreamPlayer3D = $Thud
@onready var _slither: AudioStreamPlayer3D = $Slither
@onready var _slash: AudioStreamPlayer3D = $Slash
@onready var _tendrils: SpringBoneSimulator3D = _grow_tendrils()


func _init() -> void:
	walk_speed = CRAWL_SPEED
	search_speed = CRAWL_SPEED
	hunt_speed = CHASE_SPEED
	walk_pace = CRAWL_SPEED
	hunt_pace = CHASE_SPEED
	hunts_above = (CRAWL_SPEED + CHASE_SPEED) / 2.0
	reach = REACH
	comes_close = STAYS_OFF
	grip = GRIP
	strike = "Strike"


func _ready() -> void:
	super()
	var air: AudioStreamWAV = _breath.stream
	air.loop_mode = AudioStreamWAV.LOOP_FORWARD
	air.loop_end = int(air.get_length() * air.mix_rate)
	_animations.play("Cling")
	_solid(false)


func _physics_process(delta: float) -> void:
	var here := on != On.GONE and not _other_floor(player.global_position)
	_animations.active = here
	# Until the first frame it stays in sight, for scripts/warm_up.gd.
	_model.visible = on != On.GONE
	if here != _breath.playing:
		_breath.playing = here
	if not here:
		_tendrils.active = false
		return
	_tendrils.active = on != On.HOLE and _flat_distance(player.global_position) < TENDRILS_LIVE
	_wall_check = maxf(0.0, _wall_check - delta)
	_show_anger(delta)
	match on:
		On.CLIMBING:
			_climb(delta)
		On.FALLING:
			_fall(delta)
		On.HOLE:
			_pass_hole(delta)
		_:
			super(delta)
			return
	if on != On.GONE:
		_animate()
		_place_parts(delta)


## Back into the ceiling at once, and it remembers nothing.
func reset() -> void:
	super()
	vanish()


func vanish() -> void:
	on = On.GONE
	leaving = false
	stays_up = false
	_climb_pace = 0.0
	velocity = Vector3.ZERO
	_stand(false)
	_solid(false)
	_unseen = INF
	_ignoring = 0.0
	_enter(State.PATROL)
	_model.visible = false


## On the floor or under the ceiling here, on its round to this place. The tests use it too.
func put(at: Vector3, next: int, overhead := false) -> void:
	vanish()
	global_position = at
	_patrol_index = next
	var way := patrol[next] - at
	if Vector2(way.x, way.z).length() > 0.1:
		rotation.y = atan2(-way.x, -way.z)
	if overhead:
		_height = _ceiling_over(at)
	on = On.CEILING if overhead else On.FLOOR
	_solid(not overhead)
	_model.visible = true
	_place_parts(0.0)


## Out of a hole, and on along the ceiling toward a place.
func come_out(hole: Vector3, toward: Vector3) -> void:
	vanish()
	var path := NavigationServer3D.map_get_path(get_world_3d().navigation_map, hole, toward, true, _agent.navigation_layers)
	var way := (path[mini(path.size() - 1, 4)] if path else toward) - hole
	var out := _along_axis(way)
	_into = -out
	_edge = hole + out * HOLE_HALF
	_height = _ceiling_over(hole)
	global_position = _edge
	rotation.y = atan2(-out.x, -out.z)
	_step_over = Vector3.ZERO
	_goes_in = false
	_along = 0.0
	on = On.HOLE
	_slither.play()
	stays_up = randf() < STAYS_UP
	_go_round_from(toward)
	_place_parts(0.0)
	_model.visible = true


## Whatever it does, it stops, goes to the nearest hole and is gone.
func leave() -> void:
	if on == On.GONE or leaving:
		return
	leaving = true
	_home = holes[0]
	var nearest := INF
	for hole in holes:
		var far := way_length(global_position, hole)
		if far < nearest:
			nearest = far
			_home = hole
	_unseen = INF
	_ignoring = INF
	_enter(State.PATROL)


## In m along the floor. INF when there is no way.
func way_length(from: Vector3, to: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(get_world_3d().navigation_map, from, to, true, _agent.navigation_layers)
	if path.is_empty() or path[-1].distance_to(to) > 1.0:
		return INF
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i].distance_to(path[i - 1])
	return length


## How long it has not seen him, in s.
func unseen_for() -> float:
	return _unseen


## Does it hang from the ceiling, or is it on its way up or down?
func is_off_floor() -> bool:
	return on != On.FLOOR


func is_out() -> bool:
	return on != On.GONE


## Where its back is, in the room.
func place() -> Vector3:
	return _model.global_position


func threat() -> float:
	return super() if is_out() and not leaving else 0.0


# ---------------------------------------------------------------- eyes and ears

func can_see_player() -> bool:
	var at := player.global_position
	if player.is_away() or asleep or _ignoring > 0.0 or _other_floor(at) or is_in_refuge(at) or not GROUND.any(func(place: AABB) -> bool: return place.has_point(at)):
		return false
	var eye := place() + _model.global_basis.y.normalized() * EYES
	var to := at - global_position
	var sight := SEE_LIT if player.flashlight.visible else SEE_DARK
	if player.crouched:
		sight *= SEE_CROUCHED
	if to.length() > sight:
		return false
	to.y = 0.0
	if to.length() > FEELS and (-global_basis.z).angle_to(to) > SEE_ANGLE:
		return false
	return _clear(eye, player.head.global_position) or _clear(eye, at + Vector3.UP * 0.7)


static func is_in_refuge(at: Vector3) -> bool:
	return REFUGES.keys().any(func(place: AABB) -> bool: return place.has_point(at))


## To somebody in the chapel or the cell it can only go as far as the door.
static func door_of(at: Vector3) -> Vector3:
	for refuge in REFUGES:
		if refuge.has_point(at):
			return REFUGES[refuge]
	return at


func _way_to(target: Vector3) -> Vector3:
	return door_of(target)


func _enter(next: State) -> void:
	super(next)
	match next:
		State.LISTEN:
			_hiss.play()
		State.HUNT:
			_stand(false)
		State.SWING:
			_slash.play()


# ---------------------------------------------------------------- the round

## On the round it goes on from the point that is nearest to here.
func _go_round_from(here: Vector3) -> void:
	here = door_of(here)
	for i in patrol.size():
		if patrol[i].distance_to(here) < patrol[_patrol_index].distance_to(here):
			_patrol_index = i


func _patrol() -> Vector3:
	if leaving:
		return _go_home()
	if patrol.is_empty():
		return Vector3.ZERO
	var overhead := stays_up or _patrol_index in over_ceiling
	if overhead != (on == On.CEILING) and _wall_check == 0.0:
		_wall_check = LOOKS_FOR_WALL
		if _find_wall():
			_start_climb(overhead)
			return Vector3.ZERO
	var target := patrol[_patrol_index]
	if _flat_distance(target) < 0.6 or _stuck > 3.0:
		var stop := _patrol_index in stops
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


func _go_home() -> Vector3:
	_stand(false)
	if on == On.FLOOR:
		if _wall_check == 0.0:
			_wall_check = LOOKS_FOR_WALL
			if _find_wall():
				_start_climb(true)
				return Vector3.ZERO
	elif _flat_distance(_home) < AT_HOLE or _waited > GOES_ANYWAY and _stuck > 1.0:
		_into = _along_axis(-global_basis.z)
		_edge = _home - _into * HOLE_HALF
		_step_over = global_position - _edge
		_step_over.y = 0.0
		_goes_in = true
		_along = 0.0
		on = On.HOLE
		_slither.play()
		return Vector3.ZERO
	return _toward(_home, CRAWL_SPEED)


## Down to him first.
func _hunt(delta: float) -> Vector3:
	if on == On.CEILING:
		on = On.FALLING
		_fell = 0.0
		return Vector3.ZERO
	return super(delta)


func _strike(delta: float) -> Vector3:
	var at := _animations.current_animation_position if _animations.current_animation == strike else INF
	if at < CUT_START:
		_turn_to(player.global_position, delta)
		return _follow_through()
	if at <= CUT_END:
		if not player.is_away() and not is_in_refuge(player.global_position) and _flat_distance(player.global_position) < GRASP \
				and _angle_to(player.global_position) < 0.9 and _clear(global_position + Vector3.UP * 0.9, player.global_position + Vector3.UP * 0.8):
			_ignoring = IGNORE_TIME
			_enter(State.PATROL)
			caught_player.emit()
	elif at == INF:
		_enter(State.HUNT)
	return Vector3.ZERO


func _pace() -> float:
	return WALK_SPEED if stands else CRAWL_SPEED


func _stand(up: bool) -> void:
	if up == stands:
		return
	stands = up
	var shape: CapsuleShape3D = _shape.shape
	shape.height = TALL if up else LOW
	_shape.position.y = shape.height / 2.0


func _solid(yes: bool) -> void:
	set_collision_layer_value(3, yes)
	set_collision_mask_value(2, yes)


# ---------------------------------------------------------------- walls and the ceiling

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


func _ceiling_over(at: Vector3) -> float:
	var hit := _ray(at + Vector3.UP, at + Vector3.UP * 5.0)
	return hit.position.y - _start.origin.y if hit else _height


## The way along a wall that is nearest to this one.
static func _along_axis(way: Vector3) -> Vector3:
	return Vector3(signf(way.x), 0, 0) if absf(way.x) > absf(way.z) else Vector3(0, 0, -1 if way.z <= 0.0 else 1)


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


## It lets go of the ceiling, turns over and lands on its feet.
func _fall(delta: float) -> void:
	velocity = Vector3.ZERO
	_turn_to(player.global_position, delta * 0.5)
	_fell += delta
	if _fell < FALLS:
		return
	on = On.FLOOR
	_solid(true)
	_thud.play()
	_wall_check = 1.0
	_stuck = 0.0
	if _flat_distance(player.global_position) < 6.0:
		Settings.buzz(60)


## Head first over the edge and up, or out again.
func _pass_hole(delta: float) -> void:
	_step_over = _step_over.move_toward(Vector3.ZERO, 2.5 * delta)
	global_position = Vector3(_edge.x, global_position.y, _edge.z) + _step_over
	rotation.y = atan2(-_into.x, -_into.z) if _goes_in else atan2(_into.x, _into.z)
	_along += POURS * delta
	_climb_pace = POURS
	if _along < EDGE + LONG:
		return
	_climb_pace = 0.0
	if _goes_in:
		vanish()
	else:
		on = On.CEILING
		_wall_check = 1.0
		_stuck = 0.0


func _in_hole(gone: float) -> Transform3D:
	var a := clampf(gone / EDGE, 0.0, 1.0) * PI / 2.0
	var at := _edge + _step_over + Vector3.UP * (_height + maxf(0.0, gone - EDGE))
	at.y += _start.origin.y - _edge.y
	var there := _facing(at, Vector3.DOWN * cos(a) + _into * sin(a), _into * cos(a) + Vector3.UP * sin(a))
	if not _goes_in:
		there = _facing(there.origin, there.basis.y, -there.basis.z)
	there.basis = there.basis * Basis.from_scale(Vector3(lerpf(1.0, NARROW, smoothstep(0.0, EDGE, gone)), 1, 1))
	return there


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
		On.FALLING:
			var done := clampf(_fell / FALLS, 0.0, 1.0)
			var up := Vector3.DOWN.rotated(ahead, PI * smoothstep(0.0, 0.85, done))
			var middle := global_position + Vector3.UP * lerpf(_height - MIDDLE, MIDDLE, done * done)
			_model.global_transform = _facing(middle - up * MIDDLE, up, ahead)
		On.HOLE:
			_model.global_transform = _in_hole(_along if _goes_in else EDGE + LONG - _along)
		On.CLIMBING:
			if _along == 0.0:
				_model.global_transform = _facing(global_position + (Vector3.ZERO if _up else Vector3.UP * _height), Vector3.UP if _up else Vector3.DOWN, ahead)
			elif _up:
				_model.global_transform = _on_wall(_along)
			else:
				var there := _on_wall(_climb_length() - _along)
				_model.global_transform = _facing(there.origin, there.basis.y, -there.basis.z)
	var middle_of_it := _model.global_position + _model.global_basis.y.normalized() * MIDDLE
	for sound: Node3D in [_steps, _breath, _hiss, _thud, _slither, _slash]:
		sound.global_position = middle_of_it


# ---------------------------------------------------------------- looks

func _speed() -> float:
	return _climb_pace if on == On.CLIMBING or on == On.HOLE else super()


## Its ribs beat faster in a hunt.
func _show_anger(delta: float) -> void:
	var to := 1.0 if state == State.HUNT or state == State.SWING else 0.0
	if _anger != to:
		_anger = move_toward(_anger, to, delta / 0.6)
		(surface_materials[1] as ShaderMaterial).set_shader_parameter("hunts", _anger)


func _animate() -> void:
	if state == State.SWING:
		return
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
