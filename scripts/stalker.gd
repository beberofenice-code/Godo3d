class_name Stalker
extends Hunter
## The parasite amalgam of the third floor, sheet docs/sketches/characters/04_monster_symbiote_stalker.svg. It crawls over
## the floor, up the walls and along the ceiling, and sometimes stands up to its full 2.15 m.
##
## scripts/menace_director.gd says when it is out. It comes and goes through the holes in the ceiling. Out, it goes its
## round until it sees or hears somebody. It hisses, drops from the ceiling and hunts: faster than a walk, slower than a
## run. It gets into neither the chapel nor the padded cell, and stays on its floor.
##
## From the ceiling it does not hiss as long as he has not seen it. It creeps over his head, slower than he walks, drips on
## the floor before him for a while, and drops (State.AMBUSH). Or it lies flat on a dark wall and lets him pass, unless he
## wakes it (On.FLAT).
##
## In a hunt it throws the three snares of its right arm at somebody who runs, up to 9 m far: whoever they hit is slowed.
## They fly to where he will be if he runs on the same way. And if it has hunted him into the chapel, it hacks at the pews
## behind the doors (State.SMASH, scripts/pew_barricade.gd). Once they are gone, the chapel is no refuge any more.
##
## The body itself stays on the floor, where the walk map is. Up there only the model hangs from the ceiling above it, and
## nobody can bump into it.

## HOLE: on its way through a hole in the ceiling. GONE: above it, out of the game. FLAT: a black patch on a wall.
enum On { FLOOR, CLIMBING, CEILING, FALLING, HOLE, GONE, FLAT }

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

## Over him it hangs this far behind, so that its head is above his. Then it drips this long, in s, and lands this far off.
const HANGS_BEHIND := 0.35
const HANGS_FOR := 3.6
const LANDS := 2.4
## It gives up when it has not got over him in this time, or has lost sight of him for so long.
const CREEPS_FOR := 14.0
const LOST_FOR := 3.0
## Has he seen it? In the light of his lamp, or as near as this without it.
const LAMP_REACH := deg_to_rad(30.0)
## Its back, its head and its claws, in the space of the model.
const SHOWS: Array[Vector3] = [Vector3(0, 0.45, 0), Vector3(0, 0.42, 0.35), Vector3(0, 0.3, 1.0)]
const SEEN_IN_DARK := 4.0
## Louder than this, in m, he is running: no use in creeping any more.
const RUNS := 10.0
const STEPS_DB := -4.0
const CREEPS_DB := -18.0

## Flat on the wall: how high its middle is, how far off it grabs, how long that holds him.
const PATCH_HEIGHT := 1.92
const SWELLS := 0.8
const GRABS := 2.0
const SNAGS := 0.7
## What wakes it: running this near, or standing this near for so many seconds, his lamp on it from this near for so many
## seconds, or touching it.
const HEARS_RUNNING := 3.0
const STANDS_NEAR := 2.0
const STANDS_FOR := 1.2
const STARES_FROM := 4.0
const STARES_FOR := 1.5
const STARE := deg_to_rad(16.0)
const TOUCHES := 0.7
## Out of the wall it has its full size after this long, in s. The patch it leaves there is gone after this long.
const COMES_OUT := 0.4
const PATCH_FADES := 0.7

## The snares: how far they reach, and how far away he must be when it starts to throw. He runs on meanwhile, so from
## farther away they would fall short. Then how long they wind up and how fast they fly.
const SNARES_REACH := 9.0
const SNARES_FROM := 3.5
const SNARES_TO := 7.0
const WINDS_UP := 0.45
const SNARES_FLY := 26.0
## They hit whoever is this near to where they come down, in m.
const SNARES_WIDE := 0.9
## The first come so long after the hunt began, the next so long after the last, in s.
const FIRST_SNARES := 1.5
const NEXT_SNARES := 6.0
const PULLS_BACK := 0.22
## While it winds up it is slower.
const WINDING_PACE := 0.75

## Where it stands to hack at the pews, how long from one blow to the next, and what the blow is in the animation Strike.
const HACKS_FROM := Vector3(-26, 8, -13.05)
const HACKS_EVERY := 1.5
const HACK_AT := 0.5
## It only does it if it last saw him this near to the doors.
const SAW_HIM_FLEE := 4.0
## The pews are gone. He has no way out past it, so this one time it only screams at him for so long, and goes.
const LOOKS_IN := 1.8

## The west wing, and through the open gate the arrival, up to the doors of the surgery.
const GROUND: Array[AABB] = [AABB(Vector3(-32.2, 7.0, -15.4), Vector3(26.2, 5.0, 14.6)), AABB(Vector3(-6.2, 7.0, -14.0), Vector3(15.8, 5.0, 14.0))]
const CHAPEL := AABB(Vector3(-32.2, 7.0, -12.0), Vector3(12.0, 5.0, 12.0))
## It does not get in here, and waits at the door: the chapel, as long as the pews hold, and the padded cell.
const REFUGES: Dictionary[AABB, Vector3] = {
	CHAPEL: Vector3(-26, 8, -13.2),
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

## The pews in the chapel, and what joins the walk maps on both sides of them.
@export var pews: PewBarricade
@export var chapel_link: NavigationLink3D

## What the snares do.
enum Snares { REST, WIND_UP, FLY, HOLD, RETURN }

var on := On.GONE
var snares := Snares.REST
var stands := false
## On its way out, it takes no notice of anybody.
var leaving := false
## This time it does not come down on its round.
var stays_up := false
## How far it has swollen, from 0 to 1.
var swollen := 0.0

var _home := Vector3.ZERO
## The edge of the hole, which way it lies from there, and what is left of the step to the edge.
var _edge := Vector3.ZERO
var _into := Vector3.ZERO
var _goes_in := false
var _step_over := Vector3.ZERO
var _fell := 0.0
var _lets_go := Vector3.ZERO
var _lands := Vector3.ZERO
## In the ambush: how long it has hung over him, and what its way there looks like.
var _hung := 0.0
var _way_check := 0.0
var _way_is_clear := false
## On the wall.
var _stood_near := 0.0
var _stared := 0.0
var _out_of_wall := 1.0
var _patch_left := 0.0
var _grabbed := 0.0
## The snares: since when they do what they do, how long until the next, where they fly to and where their claws are.
var _snared := 0.0
var _snares_wait := 0.0
var _snares_aim := Vector3.ZERO
var _snares_end := Vector3.ZERO
## The blows still to come this time, and how long until the next.
var _blows_left := 0
var _blow_wait := 0.0
var _has_hit := false
var _anger := 0.0
## Driven off, see Hunter.hurt().
var _flees := false
var _wall_check := 0.0
## The climb: the foot of the wall, the way out of it, how high, how far along it is, and whether it goes up.
## Of a puppet, as its keeper sees it.
var _told_model := Transform3D.IDENTITY
## Is the player of its keeper on this floor?
var _keeper_is_here := true

var _foot := Vector3.ZERO
var _normal := Vector3.ZERO
var _height := 3.2
var _along := 0.0
var _up := true
var _getting_there := 0.0
var _climb_pace := 0.0

@onready var _model: Node3D = $Model
@onready var _menace: MenaceDirector = $Director
@onready var _shape: CollisionShape3D = $Collision
@onready var _breath: AudioStreamPlayer3D = $Breath
@onready var _hiss: AudioStreamPlayer3D = $Hiss
@onready var _thud: AudioStreamPlayer3D = $Thud
@onready var _slither: AudioStreamPlayer3D = $Slither
@onready var _slash: AudioStreamPlayer3D = $Slash
@onready var _tendrils: SpringBoneSimulator3D = _grow_tendrils()
@onready var _patch: MeshInstance3D = $Patch
@onready var _patch_look: ShaderMaterial = _patch.material_override
@onready var _grab: MeshInstance3D = $Grab
@onready var _snare_look: MeshInstance3D = $Snares
@onready var _lash: AudioStreamPlayer3D = $Lash
@onready var _right_hand := _skeleton.find_bone("RightHand")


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
	cry = preload("res://assets/characters/stalker/sounds/hurt.wav")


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
	_model.visible = on != On.GONE and on != On.FLAT
	_show_patch(delta)
	if chapel_link.enabled != pews.is_broken:
		chapel_link.enabled = pews.is_broken
	if puppet:
		_show_snares()
		_snare_look.visible = _snare_look.visible and snares != Snares.REST
	else:
		_work_snares(delta)
	if (here and on != On.FLAT) != _breath.playing:
		_breath.playing = here and on != On.FLAT
	if not here:
		_tendrils.active = false
		return
	_tendrils.active = on != On.HOLE and on != On.FLAT and _flat_distance(player.global_position) < TENDRILS_LIVE
	_wall_check = maxf(0.0, _wall_check - delta)
	_show_anger(delta)
	if puppet:
		_notice()
		_hack_along(delta)
		_animate()
		_place_parts(delta)
		return
	match on:
		On.CLIMBING:
			_climb(delta)
		On.FALLING:
			_fall(delta)
		On.HOLE:
			_pass_hole(delta)
		On.FLAT:
			_lie(delta)
		_:
			super(delta)
			return
	if on != On.GONE:
		_animate()
		_place_parts(delta)


## Back into the ceiling at once, and it remembers nothing.
func reset() -> void:
	if puppet:
		return
	super()
	vanish()


func vanish() -> void:
	on = On.GONE
	leaving = false
	_flees = false
	wounds = 0.0
	_lean = 0.0
	stays_up = false
	swollen = 0.0
	_out_of_wall = 1.0
	_patch_left = 0.0
	_grabbed = 0.0
	_patch.visible = false
	_grab.visible = false
	_snare_look.visible = false
	snares = Snares.REST
	_snares_wait = 0.0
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
	if on == On.FLAT:
		vanish()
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


## Flat on the wall that is nearest to this place on the floor. False when there is no good wall.
func lie_in_wait(at: Vector3) -> bool:
	vanish()
	global_position = at
	if not _find_wall():
		return false
	on = On.FLAT
	global_position = _foot + _normal * CORNER
	rotation.y = atan2(-_normal.x, -_normal.z)
	_stood_near = 0.0
	_stared = 0.0
	_patch_look.set_shader_parameter("swell", 0.0)
	_patch.global_transform = _facing(patch_place(), Vector3.UP, _normal)
	_patch.visible = true
	_place_parts(0.0)
	return true


## The middle of the patch.
func patch_place() -> Vector3:
	return _foot + Vector3.UP * PATCH_HEIGHT


## Something calls it away from the wall.
func peel_off() -> void:
	if on == On.FLAT:
		_come_out_of_wall()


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


# ---------------------------------------------------------------- hurt

func can_be_hurt() -> bool:
	return super() and is_out() and not leaving and _model != null


func middle() -> Vector3:
	return patch_place() if on == On.FLAT else place() + _model.global_basis.y.normalized() * MIDDLE


## It is long and low.
func passes_by(from: Vector3, to: Vector3) -> float:
	return Geometry3D.get_closest_point_to_segment(middle(), from, to).distance_to(middle()) - 0.2


## Off the wall or the ceiling it falls down to him first. On its way in or out it only cries.
func hurt(much: float, from: Vector3) -> bool:
	if not can_be_hurt() or puppet:
		return super(much, from)
	if on in [On.CLIMBING, On.HOLE, On.FALLING]:
		wounds += much
		_cry_player.play()
		return true
	if on == On.FLAT:
		_come_out_of_wall()
	elif on == On.CEILING and wounds + much < ENOUGH * Difficulty.of("tough"):
		_let_go(_landing_place() if _flat_distance(player.global_position) < LANDS * 0.7 else global_position)
	super(much, from)
	_last_known = door_of(_last_known)
	return true


## To the nearest hole, and this time it does not creep.
func _run_off() -> void:
	player.hud.show_message("It has had enough. For now.")
	_menace.drive_off()
	_flees = true
	_cry_player.pitch_scale = 1.12
	_cry_player.play()


func _bend_back() -> void:
	pass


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
	var sight := (SEE_LIT if player.flashlight.visible else SEE_DARK) * Difficulty.of("sight")
	if player.crouched:
		sight *= SEE_CROUCHED
	if to.length() > sight:
		return false
	to.y = 0.0
	if to.length() > FEELS and (-global_basis.z).angle_to(to) > SEE_ANGLE:
		return false
	return _clear(eye, player.head.global_position) or _clear(eye, at + Vector3.UP * 0.7)


func is_in_refuge(at: Vector3) -> bool:
	return door_of(at) != at


## To somebody in a refuge it can only go as far as the door.
func door_of(at: Vector3) -> Vector3:
	for refuge in REFUGES:
		if refuge.has_point(at) and not (refuge == CHAPEL and pews.is_broken):
			return REFUGES[refuge]
	return at


func _way_to(target: Vector3) -> Vector3:
	return door_of(target)


func _enter(next: State) -> void:
	super(next)
	_steps.volume_db = CREEPS_DB if next == State.AMBUSH else STEPS_DB
	match next:
		State.LISTEN:
			_hiss.play()
		State.AMBUSH:
			_hung = 0.0
			_way_check = 0.0
		State.HUNT:
			_stand(false)
			_snares_wait = maxf(_snares_wait, FIRST_SNARES)
		State.SWING:
			_slash.play()
		State.SMASH:
			_blows_left = PewBarricade.EACH_TIME
			_blow_wait = 0.3
			_has_hit = false
			_hiss.play()


# ---------------------------------------------------------------- the ambush from the ceiling

func _on_seen() -> void:
	if on == On.CEILING and not leaving and not is_seen() and player.noise() < RUNS and _gets_over_him():
		_enter(State.AMBUSH)
	else:
		super()


## Does he look at any part of it? In the dark only from near.
func is_seen() -> bool:
	var eyes := get_viewport().get_camera_3d()
	if eyes == null:
		return false
	for part in SHOWS:
		var at := _model.global_transform * part
		var to := at - eyes.global_position
		var lit := player.flashlight.visible and to.length() < SEE_LIT and (-eyes.global_basis.z).angle_to(to) < LAMP_REACH
		if (lit or to.length() < SEEN_IN_DARK) and eyes.is_position_in_frustum(at) and _clear(eyes.global_position, at):
			return true
	return false


## Behind him, with its head over his. Right above him where there is a wall behind him.
func _over_him() -> Vector3:
	var at := player.global_position
	var behind := at + player.global_basis.z * HANGS_BEHIND
	return behind if _clear(at + Vector3.UP * 0.9, behind + Vector3.UP * 0.9 + player.global_basis.z * 0.4) else at


## Along the ceiling, with no wall over a door in between.
func _gets_over_him() -> bool:
	if not is_equal_approx(snappedf(_ceiling_over(player.global_position), 0.05), snappedf(_height, 0.05)):
		return false
	var path := NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, _over_him(), true, _agent.navigation_layers)
	var up := Vector3.UP * (_height - MIDDLE)
	for i in range(1, path.size()):
		if _ray(path[i - 1] + up, path[i] + up):
			return false
	return not path.is_empty()


## Slower than he walks, so it only gets there when he stops. Then black drops fall before him. If he sees it, or runs, it
## hisses and comes down.
func _ambush(delta: float) -> Vector3:
	_way_check -= delta
	if _way_check <= 0.0:
		_way_check = 0.3
		_way_is_clear = _gets_over_him()
	if is_seen() or player.noise() >= RUNS or not _way_is_clear and _unseen == 0.0:
		_last_known = player.global_position
		_enter(State.LISTEN)
		return Vector3.ZERO
	if _unseen > LOST_FOR or not _way_is_clear or _waited > CREEPS_FOR and _hung == 0.0:
		_ignoring = IGNORE_TIME / 2.0
		_resume_patrol()
		return Vector3.ZERO
	var to := _over_him()
	var off := _flat_distance(to)
	if off > 0.8:
		return _toward(to, CRAWL_SPEED)
	if off > (0.12 if _hung == 0.0 else 0.6):
		var way := to - global_position
		way.y = 0.0
		return way.normalized() * minf(CRAWL_SPEED, off * 5.0)
	_hung += delta
	rotation.y = rotate_toward(rotation.y, player.rotation.y, 2.0 * delta)
	if _hung > HANGS_FOR:
		_last_known = player.global_position
		_enter(State.HUNT)
		_hiss.play()
		_let_go(_landing_place())
	return Vector3.ZERO


## Is it over him, and drips?
func hangs_over_him() -> bool:
	return state == State.AMBUSH and _hung > 0.0


## In front of him, where he sees it. If there is no room, beside or behind him.
func _landing_place() -> Vector3:
	var at := player.global_position
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:
		var spot := at - player.global_basis.z.rotated(Vector3.UP, turn) * LANDS
		var ground := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, spot)
		if Vector2(ground.x - spot.x, ground.z - spot.z).length() < 0.2 and not is_in_refuge(spot) and way_length(at, spot) < LANDS * 1.4 \
				and _clear(at + Vector3.UP * 0.8, spot + Vector3.UP * 0.8):
			return Vector3(spot.x, global_position.y, spot.z)
	return global_position


func _let_go(to: Vector3) -> void:
	on = On.FALLING
	_fell = 0.0
	_lets_go = global_position
	_lands = to


# ---------------------------------------------------------------- flat on a wall

## He may walk past. It wakes when he runs past it, stops beside it, keeps his lamp on it or touches it.
func _lie(delta: float) -> void:
	if swollen > 0.0:
		swollen = minf(1.0, swollen + delta / SWELLS)
		if swollen == 1.0:
			_erupt()
		return
	if player.is_away() or is_in_refuge(player.global_position):
		return
	var at := player.global_position
	var far := Vector2(at.x - _foot.x, at.z - _foot.z).length()
	if far > STARES_FROM + 1.0 or not _clear(patch_place() + _normal * 0.15, player.head.global_position):
		_stood_near = 0.0
		_stared = 0.0
		return
	var moves := Vector2(player.velocity.x, player.velocity.z).length() > 0.5
	_stood_near = _stood_near + delta if far < STANDS_NEAR and not moves else 0.0
	var to := patch_place() - player.head.global_position
	var stares := player.flashlight.visible and far < STARES_FROM and (-player.head.global_basis.z).angle_to(to) < STARE
	_stared = _stared + delta if stares else maxf(0.0, _stared - delta)
	if _stood_near > STANDS_FOR or _stared > STARES_FOR or far < TOUCHES or far < HEARS_RUNNING and player.noise() >= RUNS:
		wake_up()


## It swells for 0.8 s. That is his chance to get away.
func wake_up() -> void:
	if on == On.FLAT and swollen == 0.0:
		swollen = 0.001
		_last_known = player.global_position
		_unseen = 0.0
		_enter(State.LISTEN)
		Settings.buzz(60)


## Who is within 2 m is held for a moment. Then it hunts.
func _erupt() -> void:
	var at := player.global_position
	if not player.is_away() and not is_in_refuge(at) and Vector2(at.x - _foot.x, at.z - _foot.z).length() < GRABS and _clear(patch_place() + _normal * 0.15, at + Vector3.UP):
		player.snag(SNAGS)
		_grabbed = SNAGS
		_grab.visible = true
		_slash.play()
	_come_out_of_wall()
	_enter(State.HUNT)


## Head first down the wall.
func _come_out_of_wall() -> void:
	_patch_left = PATCH_FADES
	swollen = maxf(swollen, 0.3)
	_out_of_wall = 0.0
	on = On.CLIMBING
	_up = false
	_along = _climb_length() - CORNER * PI / 2.0 - (PATCH_HEIGHT - CORNER)
	_climb_pace = CRAWL_SPEED * 0.5
	_model.visible = true


## The patch on the wall, and the tendrils between it and him.
func _show_patch(delta: float) -> void:
	_out_of_wall = minf(1.0, _out_of_wall + delta / COMES_OUT)
	if _patch_left > 0.0:
		_patch_left -= delta
		swollen = maxf(0.0, swollen - delta / PATCH_FADES)
	var there := on == On.FLAT or _patch_left > 0.0
	if _patch.visible != there:
		_patch.visible = there
	if there:
		_patch_look.set_shader_parameter("swell", smoothstep(0.0, 1.0, swollen))
		_patch.scale = Vector3.ONE * (1.0 if on == On.FLAT else maxf(0.01, sqrt(_patch_left / PATCH_FADES)))
	elif on != On.FLAT:
		swollen = 0.0
	_grabbed = maxf(0.0, _grabbed - delta)
	var holds := _grabbed > 0.0
	if _grab.visible != holds:
		_grab.visible = holds
	if holds:
		var from := patch_place() + _normal * 0.15
		var to := player.head.global_position + Vector3.DOWN * 0.32 - player.head.global_basis.z * 0.25 - from
		# Out in no time, and slack again at the end.
		var reached := minf(1.0, (SNAGS - _grabbed) / 0.09) * smoothstep(0.0, 0.18, _grabbed)
		_grab.global_transform = Transform3D(Basis.looking_at(-to, Vector3.UP) * Basis.from_scale(Vector3(1, 1, maxf(0.05, to.length() * reached))), from)


# ---------------------------------------------------------------- the snares

## Only at somebody who runs, in sight, and neither too near nor too far.
func _may_throw() -> bool:
	if snares != Snares.REST or _snares_wait > 0.0 or on != On.FLOOR or _unseen > 0.0 or player.snagged > 0.0 or player.noise() < RUNS:
		return false
	var far := _flat_distance(player.global_position)
	return far > SNARES_FROM and far < SNARES_TO and _angle_to(player.global_position) < 0.6


## They fly to where he is by then, if he runs on as he does now. A wall on the way stops him in this guess.
func _throw() -> void:
	snares = Snares.WIND_UP
	_snared = 0.0
	var at := player.global_position + Vector3.UP
	var way := player.get_real_velocity()
	way.y = 0.0
	_snares_aim = at + way * (WINDS_UP + _flat_distance(at) / SNARES_FLY)
	var wall := _ray(at, _snares_aim)
	if wall:
		_snares_aim = wall.position - way.normalized() * 0.3
	_lash.play()


func _hand() -> Vector3:
	return _bone(_right_hand).origin


func _work_snares(delta: float) -> void:
	_snares_wait = maxf(0.0, _snares_wait - delta)
	if snares == Snares.REST:
		if _snare_look.visible:
			_snare_look.visible = false
		return
	_snared += delta
	if on != On.FLOOR or (snares != Snares.RETURN and state != State.HUNT):
		_pull_back()
	match snares:
		Snares.WIND_UP:
			_snares_end = _hand()
			if _snared >= WINDS_UP:
				snares = Snares.FLY
				_snared = 0.0
				# No farther than they are long, and not through a wall.
				var to := _snares_aim - _hand()
				_snares_aim = _hand() + to.limit_length(SNARES_REACH)
				var wall := _ray(_hand(), _snares_aim)
				if wall:
					_snares_aim = wall.position
		Snares.FLY:
			_snares_end = _snares_end.move_toward(_snares_aim, SNARES_FLY * delta)
			if _snares_end.distance_to(_snares_aim) < 0.05:
				if _snares_hit():
					snares = Snares.HOLD
					_snared = 0.0
					player.snag(SNAGS)
				else:
					_pull_back()
		Snares.HOLD:
			_snares_end = _his_chest()
			if _snared > SNAGS or player.is_away() or _ray(_hand(), _snares_end):
				_pull_back()
		Snares.RETURN:
			_snares_end = _snares_end.lerp(_hand(), clampf(_snared / PULLS_BACK, 0.0, 1.0))
			if _snared > PULLS_BACK:
				snares = Snares.REST
	_show_snares()


func _pull_back() -> void:
	snares = Snares.RETURN
	_snared = 0.0
	_snares_wait = NEXT_SNARES


func _snares_hit() -> bool:
	var at := player.global_position
	return not player.is_away() and not is_in_refuge(at) and Vector2(at.x - _snares_aim.x, at.z - _snares_aim.z).length() < SNARES_WIDE \
			and _ray(_hand(), at + Vector3.UP * (0.6 if player.crouched else 1.1)).is_empty()


## They close round him, so their ends come into his view.
func _his_chest() -> Vector3:
	return player.head.global_position + Vector3.DOWN * 0.3 - player.global_basis.z * 0.42


func _show_snares() -> void:
	var from := _hand()
	var to := _snares_end - from
	var there := snares != Snares.WIND_UP and to.length() > 0.2
	if _snare_look.visible != there:
		_snare_look.visible = there
	if there:
		_snare_look.global_transform = Transform3D(Basis.looking_at(-to, Vector3.UP), from)
		var look: ShaderMaterial = _snare_look.material_override
		look.set_shader_parameter("reach", to.length())
		look.set_shader_parameter("slack", 0.05 if snares == Snares.HOLD else 0.22)


# ---------------------------------------------------------------- the pews in the chapel

## It has seen him run to the chapel, and now he is in there behind the pews.
func _he_is_behind_pews() -> bool:
	return not pews.is_broken and CHAPEL.has_point(player.global_position) and _last_known.distance_to(REFUGES[CHAPEL]) < SAW_HIM_FLEE


## A few blows, and then it looks for him elsewhere. When the pews burst it goes, too, but the next time it comes in.
func _smash(delta: float) -> Vector3:
	_turn_to(pews.global_position, delta)
	if can_see_player() and not CHAPEL.has_point(player.global_position):
		_enter(State.HUNT)
		return Vector3.ZERO
	_blow_wait -= delta
	if _animations.current_animation == strike:
		if _animations.current_animation_position >= HACK_AT and not _has_hit:
			_has_hit = true
			_blows_left -= 1
			_blow_wait = HACKS_EVERY - (strike_length() - HACK_AT)
			pews.hit()
			if _flat_distance(player.global_position) < 14.0:
				Settings.buzz(120 if pews.is_broken else 60)
				player.jolt(Vector3(-0.02, 0.0, 0.02) * (2.5 if pews.is_broken else 1.0))
			if CHAPEL.has_point(player.global_position):
				_tell_him()
			if pews.is_broken:
				_blow_wait = LOOKS_IN
				_hiss.play()
	elif _blow_wait <= 0.0:
		if pews.is_broken:
			leave()
		elif _blows_left <= 0:
			_enter(State.SEARCH)
		else:
			_has_hit = false
			_animations.speed_scale = 1.0
			_animations.play(strike, 0.1)
	return Vector3.ZERO


func strike_length() -> float:
	return _animations.get_animation(strike).length


func _tell_him() -> void:
	if pews.is_broken:
		player.hud.show_message("The pews are gone. Nothing keeps it out of here any more.")
	elif pews.blows == PewBarricade.BLOWS - PewBarricade.EACH_TIME:
		player.hud.show_message("The pews are splintering. They will not hold another time.")
	elif pews.blows == PewBarricade.EACH_TIME:
		player.hud.show_message("It hacks at the pews. They hold, for now.")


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
	return _toward(_home, CHASE_SPEED if _flees else CRAWL_SPEED)


## Down to him first.
func _hunt(delta: float) -> Vector3:
	if on == On.CEILING:
		_let_go(_landing_place() if _flat_distance(player.global_position) < LANDS * 0.7 else global_position)
		return Vector3.ZERO
	if _he_is_behind_pews():
		if _flat_distance(HACKS_FROM) < 0.45:
			_enter(State.SMASH)
			return Vector3.ZERO
		return _toward(HACKS_FROM, hunt_speed)
	if _may_throw():
		_throw()
	return super(delta) * (WINDING_PACE if snares == Snares.WIND_UP else 1.0)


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


## In a catch: it hangs with its feet up, and its face is here. toward: whom it looks at.
func hang_before(place: Vector3, toward: Vector3) -> void:
	var ahead := (toward - place) * Vector3(1, 0, 1)
	var stands_so := _facing(Vector3.ZERO, Vector3.DOWN, ahead.normalized())
	var head := _model.global_transform.affine_inverse() * face()
	_model.global_transform = Transform3D(stands_so.basis, place - stands_so.basis * head)


func ceiling_over(at: Vector3) -> float:
	return _ceiling_over(at)


## From hanging there it falls on its feet.
func lose_him() -> void:
	put(global_position, _patrol_index)
	super()


func _play_catch() -> void:
	on = On.FLOOR
	_patch.visible = false
	_model.visible = true
	_animations.play("Idle", 0.0)
	_hiss.play()
	_lash.play()


func _ceiling_over(at: Vector3) -> float:
	var hit := _ray(at + Vector3.UP, at + Vector3.UP * 5.0)
	return hit.position.y - _start.origin.y if hit else _height


## The way along a wall that is nearest to this one.
static func _along_axis(way: Vector3) -> Vector3:
	return Vector3(signf(way.x), 0, 0) if absf(way.x) > absf(way.z) else Vector3(0, 0, -1 if way.z <= 0.0 else 1)


## The nearest wall that is flat and solid from the floor to the ceiling. False when there is none here.
func _find_wall() -> bool:
	var feet := global_position
	if CHAPEL.has_point(feet):
		# The ceiling there is higher, and there is no way out along it.
		return false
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
	# Away from over his head first.
	var gone := 1.0 - pow(1.0 - minf(1.0, _fell / FALLS), 2.0)
	global_position.x = lerpf(_lets_go.x, _lands.x, gone)
	global_position.z = lerpf(_lets_go.z, _lands.z, gone)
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
	if puppet:
		_model.global_transform = _told_model
	elif not holds:
		_place_model(ahead)
	var middle_of_it := _model.global_position + _model.global_basis.y.normalized() * MIDDLE
	for sound: Node3D in [_steps, _breath, _hiss, _thud, _slither, _slash, _lash]:
		sound.global_position = middle_of_it


func _place_model(ahead: Vector3) -> void:
	match on:
		On.FLOOR:
			_model.global_transform = _facing(global_position, Vector3.UP, ahead)
			_model.global_basis = _model.global_basis * Basis(Vector3.RIGHT, _lean)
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
			if _out_of_wall < 1.0:
				_model.global_basis = _model.global_basis * Basis.from_scale(Vector3.ONE * lerpf(0.35, 1.0, smoothstep(0.0, 1.0, _out_of_wall)))
		On.FLAT:
			_model.global_transform = _facing(patch_place(), _normal, Vector3.DOWN)


# ---------------------------------------------------------------- looks

func _speed() -> float:
	return _climb_pace if not puppet and (on == On.CLIMBING or on == On.HOLE) else super()


## Its ribs beat faster in a hunt.
func _show_anger(delta: float) -> void:
	var to := 1.0 if state == State.HUNT or state == State.SWING or state == State.SMASH else 0.0
	if _anger != to:
		_anger = move_toward(_anger, to, delta / 0.6)
		(surface_materials[1] as ShaderMaterial).set_shader_parameter("hunts", _anger)


func _animate() -> void:
	if state == State.SWING or state == State.SMASH and _animations.current_animation == strike:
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
	if speed > 0.25 and snares != Snares.REST and snares != Snares.RETURN:
		title = "Lash"
		pace = speed / CHASE_SPEED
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


# ---------------------------------------------------------------- co-op, see scripts/net/shared_hunters.gd

func _notice() -> void:
	if on != On.FLAT:
		super()
	elif not player.is_away():
		var far := _from_foot(player.global_position)
		if far < STARES_FROM + 1.0:
			SharedHunters.it.ask_for(self, far)


func _from_foot(at: Vector3) -> float:
	return Vector2(at.x - _foot.x, at.z - _foot.z).length()


func lets_go(far: float) -> bool:
	if leaving or snares != Snares.REST or on in [On.CLIMBING, On.FALLING, On.HOLE] or state == State.SWING:
		return false
	if _menace.nobody_is_here():
		return true
	if on == On.FLAT:
		return swollen == 0.0 and far < _from_foot(player.global_position)
	return far < INF and on != On.GONE and super(far)


## The keeper's player has left the floor, and this phone's is on it.
func is_wanted() -> void:
	if not _keeper_is_here:
		SharedHunters.it.ask_for(self, INF)


func tell() -> Array:
	return super() + [on, _model.global_transform, snares, _snares_end, swollen, _foot, _normal, stands, _menace.part, not _menace.nobody_is_here()]


func follow(from: Array, to: Array, part: float, delta: float) -> void:
	super(from, to, part, delta)
	var a: Transform3D = from[6]
	var b: Transform3D = to[6]
	var was := _told_model.origin
	_told_model = a.interpolate_with(b, part) if a.origin.distance_to(b.origin) < JUMP else b
	_snares_end = from[8].lerp(to[8], part)
	if on == On.CLIMBING or on == On.HOLE:
		# Up a wall it also moves.
		_told_speed = lerpf(_told_speed, minf(was.distance_to(_told_model.origin) / delta, CHASE_SPEED), 1.0 - exp(-14.0 * delta))


func _take(says: Array) -> void:
	swollen = says[9]
	_foot = says[10]
	_normal = says[11]
	_menace.show_part(says[13])
	_keeper_is_here = says[14]
	if says[7] != snares:
		snares = says[7]
		if snares == Snares.WIND_UP:
			_lash.play()
	if says[5] != on:
		_show_turn(says[5])
	_stand(says[12])
	super(says)


## It drops, climbs, or is in the wall now.
func _show_turn(next: On) -> void:
	match next:
		On.HOLE:
			_slither.play()
		On.FLOOR:
			if on == On.FALLING:
				_thud.play()
				if _flat_distance(player.global_position) < 6.0:
					Settings.buzz(60)
		On.FLAT:
			_patch_look.set_shader_parameter("swell", 0.0)
			_patch.global_transform = _facing(patch_place(), Vector3.UP, _normal)
	if on == On.FLAT and next == On.CLIMBING:
		_patch_left = PATCH_FADES
		_slash.play()
	elif next == On.GONE:
		_patch_left = 0.0
	on = next
	_solid(on == On.FLOOR)


## At the pews in the chapel. When they break is told by themselves.
func _hack_along(delta: float) -> void:
	if state != State.SMASH:
		return
	_blow_wait -= delta
	if _blow_wait <= 0.0:
		_blow_wait = HACKS_EVERY
		_animations.speed_scale = 1.0
		_animations.play(strike, 0.1)


func hand_over() -> Dictionary:
	return super().merged({
		"on": on, "height": _height, "foot": _foot, "normal": _normal, "stays_up": stays_up, "stands": stands, "menace": _menace.hand_over()})


func take_over(from: Dictionary) -> void:
	super(from)
	if from.is_empty():
		vanish()
		_menace.restart()
		return
	if on != from.on:
		_show_turn(from.on)
	_height = from.height
	_foot = from.foot
	_normal = from.normal
	stays_up = from.stays_up
	_stand(from.stands)
	leaving = false
	snares = Snares.REST
	swollen = 0.0
	_climb_pace = 0.0
	_along = 0.0
	_stood_near = 0.0
	_stared = 0.0
	_wall_check = LOOKS_FOR_WALL
	_menace.take_over(from.menace)
