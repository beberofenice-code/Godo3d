class_name Doc
extends Hunter
## Doc of Craben, sheet 05_monsters: whoever he did not treat has become a part of him. 2.7 m tall and 1.9 m wide. Walls do not
## hold him, but a door with one leaf does: he does not fit through. Nothing here kills him. He is slower to turn than Harry,
## and he hears his heart: who runs is heard from far away.
## In mission 20 he runs himself into the pool of the old cistern. There he can be killed, with the serum.

## In co-op every phone sees him run and break through walls by itself, and he falls for all at once.
const ORDERS := ["go_down"]

signal left
## Mission 20: a corner of his way, and how many are still to come. Awake again. Dead.
signal reached(left: int)
signal woke
signal died

const WALK := 1.6
const HUNT := 5.0
const HEARS := 20.0
const SEE := 15.0
const SEE_ANGLE := deg_to_rad(70.0)

const BLOW_START := 0.62
const BLOW_END := 0.92
const BLOW_REACH := 2.6
const BLOW_WIDE := 1.0
## After a blow he stands over Harry for so long, in s.
const LETS_UP := 3.2
## A door with two leaves holds him for so long.
const DOOR_HOLDS := 1.9
const BEATS := 0.62
## So near to a narrow door he is stuck, in m, and after so long he gives up.
const NARROW := 1.45
const GIVES_UP := 6.0

const COMES_OUT := 1.5
const ROARS := 1.3

## Straight ahead, in m/s. In the pool: how far he reaches, how often, and how little he feels without the serum.
const CHARGES := 8.0
const POOL_REACH := 3.1
const SWINGS_EVERY := 2.6
const THICK := 0.25
const LIFE := 100.0
const THICK_SAYS := "He hardly feels it. The serum first: go near when he has swung."

const DUST := Color(0.62, 0.57, 0.50, 0.75)

## Doors with one leaf, on all floors.
var narrow: Array[DoubleDoor] = []
## So long he hunts at most, in s.
var patience := INF

var _threw := false
var _lets_up := 0.0
var _beats_on: DoubleDoor
var _holds := 0.0
var _next_beat := 0.0
var _through := false
var _comes: Tween
var _hunted := 0.0
var _at_narrow := 0.0
var _felt := 0.0

var life := LIFE
var is_sunk := false
var is_dead := false
var calms := 0.0
var _charging := false
var _way := PackedVector3Array()
var _run_after := 0.0
var _step_felt := 0.0
var _since := 0.0
var _said_thick := false

@onready var _light: OmniLight3D = $Light
@onready var _roar: AudioStreamPlayer3D = $Roar
@onready var _breath: AudioStreamPlayer3D = $Breath
@onready var _sweep: AudioStreamPlayer3D = $Sweep
@onready var _chest := _skeleton.find_bone("Chest")


func _init() -> void:
	walk_speed = WALK
	search_speed = 2.2
	hunt_speed = HUNT
	walk_pace = 1.65
	hunt_pace = 5.2
	hunts_above = 2.6
	grip = 9.0
	turns = 2.6
	broad = true
	reach = 2.3
	comes_close = 1.4
	strike = "Grab"
	enough = 1000.0
	heals = 100.0
	cry = preload("res://assets/characters/doc/sounds/hurt.wav")


func _ready() -> void:
	super()
	for title: String in ["Smash", "Fall"]:
		_animations.get_animation(title).loop_mode = Animation.LOOP_NONE


func may_go() -> bool:
	return false


func roar() -> void:
	_roar.pitch_scale = randf_range(0.95, 1.04)
	_roar.play()
	if player.global_position.distance_to(global_position) < 14.0:
		player.jolt(Vector3(0.03, 0.02, 0.04))
		Settings.buzz(450)


func show_body(on: bool) -> void:
	super(on)
	_light.visible = on
	if on:
		_breath.play()


# ---------------------------------------------------------------- through a wall

## The wall gives way here, and he comes out of it. facing: away from the wall.
func break_through(at: Vector3, facing: float, hole := true) -> void:
	var out := Vector3(-sin(facing), 0, -cos(facing))
	turn_up(at - out * 1.1, facing)
	_through = true
	_set_solid()
	if hole:
		WallHole.make(get_parent(), at, facing + PI)
	Sounds.at(self, "wall_breaks", Vector3.UP, 5.0, 70.0)
	Puffs.burst(get_parent(), at + Vector3.UP * 1.3 + out * 0.4, DUST, 34, 1.9, 2.6, 3.4)
	player.jolt(Vector3(0.10, 0.04, 0.08))
	Settings.buzz(700)
	_animations.speed_scale = 1.0
	_animations.play("Smash")
	var way := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_comes = way
	way.tween_interval(0.35)
	way.tween_property(self, "global_position", at + out * 1.1, COMES_OUT).set_trans(Tween.TRANS_SINE)
	way.tween_callback(roar)
	way.tween_interval(ROARS)
	way.tween_callback(_is_out)


func is_coming_through() -> bool:
	return _through


func _is_out() -> void:
	if away:
		return
	_through = false
	_start = global_transform
	_set_solid()
	chase()


func _set_solid() -> void:
	super()
	if _through or _charging:
		set_collision_layer_value(3, false)
		set_collision_mask_value(2, false)


func go_away() -> void:
	_through = false
	_charging = false
	_beats_on = null
	_hunted = 0.0
	_lets_up = 0.0
	patience = INF
	super()


func chase() -> void:
	if away or puppet or _through or state in [State.HUNT, State.SWING, State.HURT]:
		return
	_last_known = player.global_position
	_unseen = 0.0
	_enter(State.HUNT)


## Slowly past here, and he has not noticed anybody.
func stroll(from: Vector3, places: PackedVector3Array) -> void:
	var way := places[0] - from
	turn_up(from, atan2(-way.x, -way.z))
	_start = global_transform
	patrol = places
	_patrol_index = 0
	_ignoring = 0.0
	_hunted = 0.0
	_enter(State.PATROL)


func has_strolled() -> bool:
	return _patrol_index == patrol.size() - 1 and _flat_distance(patrol[_patrol_index]) < 0.8


# ---------------------------------------------------------------- what he notices

func _other_floor(at: Vector3) -> bool:
	return absf(at.y - global_position.y) > 5.5


func shows() -> Array[String]:
	return ["beat_there", "sweep", "has_life"]


func beat_there(door: String) -> void:
	_beats_on = get_node(door)
	_holds = DOOR_HOLDS
	_next_beat = 0.1


func sweep() -> void:
	_since = 0.0
	_threw = false
	_animations.play(strike, 0.1)
	_sweep.play()


func has_life(now: float) -> void:
	life = now


## What every phone does by itself does not come from the one that has him.
func follow(from: Array, to: Array, part: float, delta: float) -> void:
	if _through or _charging or is_dead:
		return
	if is_sunk:
		rotation.y = lerp_angle(from[1], to[1], part)
		return
	super(from, to, part, delta)


func lets_go(far: float) -> bool:
	return not (_through or _charging or is_sunk or is_dead) and super(far)


func is_gone_for_good() -> bool:
	return is_dead


## How far off he hears a heart: it beats loudest when Harry runs, or has run.
func hears_heart() -> float:
	return HEARS * (1.0 if player.winded or player.noise() > 8.0 else 0.45 if player.noise() > 3.0 else 0.15)


func can_see_player() -> bool:
	if away or _through or player == null or player.is_away() or _ignoring > 0.0 or _other_floor(player.global_position):
		return false
	var to := player.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	if to.length() > SEE * Difficulty.of("sight") * (0.6 if player.crouched else 1.0) or flat.length() > 0.8 and (-global_basis.z).angle_to(flat) > SEE_ANGLE:
		return false
	return _clear(global_position + Vector3.UP * 1.9, player.head.global_position)


func _physics_process(delta: float) -> void:
	if away:
		return
	if _through:
		_animate_through()
		_place_parts(delta)
		return
	if is_dead:
		_place_parts(delta)
		return
	if _charging or is_sunk:
		if _charging:
			_charge(delta)
		else:
			_in_the_pool(delta)
		_place_parts(delta)
		return
	if not puppet and state in [State.HUNT, State.SWING]:
		_hunted += delta
		if not player.is_away() and global_position.distance_to(player.global_position) < hears_heart():
			_unseen = minf(_unseen, 0.5)
			_last_known = player.global_position
	if _beats_on:
		_beat(delta)
	super(delta)
	_shake(delta)


# ---------------------------------------------------------------- mission 20: he runs straight ahead, see last_run.gd

## Straight ahead from where he stands, through everything. He sinks in where the way ends.
func charge(along: PackedVector3Array) -> void:
	_way = along
	_charging = true
	_threw = false
	_step_felt = 0.0
	roar()
	_animations.speed_scale = 1.0
	_animations.play("Idle", 0.2)
	_run_after = ROARS
	_set_solid()


func is_charging() -> bool:
	return _charging


func _charge(delta: float) -> void:
	_run_after -= delta
	if _run_after > 0.0:
		return
	_animations.play("Hunt", 0.1)
	_animations.speed_scale = CHARGES / hunt_pace
	_step_felt -= delta
	if _step_felt <= 0.0:
		_step_felt = 0.24
		_steps.play()
		player.jolt(Vector3(0.012, 0.0, 0.012 if randf() < 0.5 else -0.012))
	var to := _way[0] - global_position
	var left := CHARGES * delta
	if to.length() <= left:
		global_position = _way[0]
		_way.remove_at(0)
		reached.emit(_way.size())
		if _way.is_empty():
			_charging = false
		return
	global_position += to.normalized() * left
	if Vector2(to.x, to.z).length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-12.0 * delta))
	var him := player.global_position - global_position
	if not _threw and not player.is_away() and Vector2(him.x, him.z).length() < 1.35 and absf(him.y) < 1.4:
		_threw = true
		# To the side, and not before his feet again.
		var side := him - to.normalized() * him.dot(to.normalized())
		player.throw_down(player.global_position - (side if side.length() > 0.1 else to.cross(Vector3.UP)).normalized())


## The host's Doc is in there already, and this phone is a little behind.
func be_in_pool(at: Vector3) -> void:
	if is_sunk or is_dead:
		return
	if _comes:
		_comes.kill()
	_through = false
	away = false
	visible = true
	global_position = at
	sink_in()


## In the pool, up to the knees. He cannot get out, but he reaches far.
func sink_in() -> void:
	is_sunk = true
	state = State.SWING
	_charging = false
	_since = 0.0
	velocity = Vector3.ZERO
	_animations.speed_scale = 1.0
	_animations.play("Idle", 0.2)
	add_to_group("threats")
	_set_solid()


func calm(seconds: float) -> void:
	calms = seconds
	_animations.play("Idle", 0.4)
	_animations.speed_scale = 0.35
	_since = 0.0


func _in_the_pool(delta: float) -> void:
	state = State.SWING
	if calms > 0.0:
		calms -= delta
		if calms <= 0.0:
			roar()
			_since = 0.0
			woke.emit()
		return
	_animations.speed_scale = 1.0
	_since += delta
	var at := _animations.current_animation_position if _animations.current_animation == strike else INF
	if at == INF:
		_animations.play("Idle", 0.25)
		if puppet:
			return
		_turn_to(player.global_position, delta)
		if _since > 0.8:
			_go_for_the_nearest()
		if _since > SWINGS_EVERY and _flat_distance(player.global_position) < POOL_REACH + 0.4 and not player.is_floored():
			sweep()
			SharedHunters.act(self, "sweep")
	elif at < BLOW_START:
		if not puppet:
			_turn_to(player.global_position, delta * 0.6)
	elif at <= BLOW_END and not _threw and not player.is_away() and _flat_distance(player.global_position) < POOL_REACH and _angle_to(player.global_position) < 1.1:
		_threw = true
		player.throw_down(global_position)
		Settings.buzz(600)


## In the pool he turns to whoever stands nearest to him.
func _go_for_the_nearest() -> void:
	var least := INF if player.is_down() else global_position.distance_to(player.global_position) - 0.5
	var to: Teammate = null
	for mate in Team.others():
		var far := mate.global_position.distance_to(global_position)
		if not mate.is_down() and not mate.is_out() and far < least:
			least = far
			to = mate
	if to:
		SharedHunters.it.pass_to(self, to.peer)


func go_down() -> void:
	if is_dead:
		return
	is_dead = true
	calms = 0.0
	remove_from_group("threats")
	remove_from_group("hunters")
	set_collision_layer_value(3, false)
	set_collision_mask_value(2, false)
	_breath.stop()
	roar()
	_animations.speed_scale = 1.0
	_animations.play("Fall", 0.2)
	died.emit()


## As he lies after that, when the level begins again.
func _lie_dead() -> void:
	_set_solid()
	set_collision_layer_value(3, false)
	remove_from_group("threats")
	remove_from_group("hunters")
	_breath.stop()
	_animations.play("Fall")
	_animations.seek(_animations.current_animation_length, true)
	_animations.pause()


func _animate_through() -> void:
	if not _animations.is_playing():
		_animations.play("Idle", 0.2)


## His steps go through the floor.
func _shake(delta: float) -> void:
	_felt -= delta
	var far := global_position.distance_to(player.global_position)
	if _speed() > 1.0 and far < 11.0 and _felt <= 0.0 and not player.frozen:
		_felt = 0.35 if _speed() > 3.0 else 0.55
		var much := 0.010 * (1.0 - far / 11.0)
		player.jolt(Vector3(much, 0, much * (1.0 if randf() < 0.5 else -1.0)))


# ---------------------------------------------------------------- doors

func _check_door() -> void:
	_door_blocked = false
	var leaf := _door_ray.get_collider() as Node
	var door := leaf.get_parent() as DoubleDoor if leaf else null
	if door == null or door.is_open or door == _beats_on or door in narrow:
		return
	if door.is_locked() or not door.opens_by_hand and not door.was_opened:
		_door_blocked = true
		return
	_beats_on = door
	_holds = DOOR_HOLDS
	_next_beat = 0.1
	SharedHunters.act(self, "beat_there", [str(get_path_to(door))])


func _beat(delta: float) -> void:
	if _beats_on.is_open or _flat_distance(_beats_on.global_position) > 2.6:
		_beats_on = null
		return
	_door_wait = 0.1
	_next_beat -= delta
	if _next_beat <= 0.0:
		_next_beat = BEATS
		Sounds.at(_beats_on, "door_bang", DoubleDoor.MIDDLE, 3.0, 55.0)
	_holds -= delta
	if _holds <= 0.0 and not puppet:
		var door := _beats_on
		_beats_on = null
		_door_wait = 0.2
		door._way = 1.0 if door.to_local(global_position).z > 0.0 else -1.0
		door.open()
		Sounds.at(door, "door_burst", DoubleDoor.MIDDLE, 3.0, 60.0)


## A narrow door before him, on his way.
func _is_too_narrow(wanted: Vector3) -> bool:
	if wanted == Vector3.ZERO:
		return false
	for door in narrow:
		var to := (door.global_position - global_position)
		if absf(to.y) < 1.0 and Vector2(to.x, to.z).length() < NARROW and Vector3(to.x, 0, to.z).normalized().dot(wanted.normalized()) > 0.25:
			return true
	return false


func _toward(target: Vector3, speed: float) -> Vector3:
	var wanted := super(target, speed)
	if not _is_too_narrow(wanted):
		_at_narrow = 0.0
		return wanted
	_at_narrow += get_physics_process_delta_time()
	_turn_to(player.global_position, get_physics_process_delta_time())
	_stuck = 0.0
	if _at_narrow > GIVES_UP:
		give_up()
	return Vector3.ZERO


## He has lost him, and goes.
func give_up() -> void:
	_at_narrow = 0.0
	_ignoring = IGNORE_TIME
	_hunted = 0.0
	left.emit()
	if not away:
		_resume_patrol()


# ---------------------------------------------------------------- what he does to Harry

func _enter(next: State) -> void:
	if next == State.HUNT and state not in [State.HUNT, State.SWING, State.HURT]:
		roar()
	super(next)
	if next == State.SWING:
		_threw = false
		_sweep.play()


func _hunt(delta: float) -> Vector3:
	if player.is_floored():
		_lets_up = LETS_UP
	_lets_up -= delta
	if _lets_up > 0.0:
		_unseen = 0.0
		_stuck = 0.0
		_turn_to(player.global_position, delta)
		return Vector3.ZERO
	if _hunted > patience:
		give_up()
		return Vector3.ZERO
	return super(delta)


func _strike(delta: float) -> Vector3:
	var at := _animations.current_animation_position if _animations.current_animation == strike else INF
	if at < BLOW_START:
		_turn_to(player.global_position, delta)
		return _follow_through() * 0.5
	if at <= BLOW_END:
		if not _threw and _reaches():
			_threw = true
			player.throw_down(global_position)
			Settings.buzz(600)
	elif at == INF:
		_enter(State.HUNT)
	return Vector3.ZERO


func _reaches() -> bool:
	return not player.is_away() and _flat_distance(player.global_position) < BLOW_REACH and _angle_to(player.global_position) < BLOW_WIDE \
			and absf(player.global_position.y - global_position.y) < 1.5 and _clear(global_position + Vector3.UP * 1.3, player.global_position + Vector3.UP * 0.9)


# ---------------------------------------------------------------- what Harry does to him

## It does not even make him stop.
func hurt(_much: float, _from: Vector3) -> bool:
	if not can_be_hurt():
		return false
	if puppet:
		SharedHunters.it.pass_on(self, "hurt", [_much, _from])
		if is_sunk and calms <= 0.0 and not _said_thick:
			_said_thick = true
			player.hud.show_message(THICK_SAYS)
		return true
	if is_sunk:
		life -= _much * (1.0 if calms > 0.0 else THICK) / Difficulty.of("tough")
		if not _cry_player.playing:
			_cry_player.play()
		if calms <= 0.0 and not _said_thick:
			_said_thick = true
			player.hud.show_message(THICK_SAYS)
		SharedHunters.act(self, "has_life", [life])
		if life <= 0.0:
			SharedWorld.order(self, "go_down")
		return true
	if not _cry_player.playing:
		_cry_player.play()
		player.hud.show_message("Nothing stops him. Run!")
	chase()
	return true


func can_be_hurt() -> bool:
	return not _through and not _charging and not is_dead and super()


func middle() -> Vector3:
	return global_position + Vector3.UP * 1.75


func _place_parts(_delta: float) -> void:
	var chest := _bone(_chest).orthonormalized()
	_light.global_position = chest * Vector3(0, 0.1, 0.85)
	_light.light_energy = 1.3 + 0.2 * sin(Time.get_ticks_msec() / 210.0)


## He goes there, and nothing interests him on the way.
func retreat(places: PackedVector3Array) -> void:
	patrol = places
	_patrol_index = 0
	_hunted = 0.0
	_ignoring = 40.0
	_enter(State.PATROL)
