class_name Overgrown
extends Infected
## Mission 17, the large one in the yard of the school. Small bolts hardly scratch it, the big shot does. From a distance it
## roars, lowers its shoulder and runs straight ahead: whoever steps aside lets it run into a wall, and as long as it sways
## everything hurts it twice. Each third of its life the glass comes off it once. The last time all of it breaks.

enum Ram { NONE, WARNS, RUNS, DAZED }

const SMALL := 0.5
const BIG_FROM := 5.0
const DAZED_HURTS := 2.0
## How far away it begins, in m, and how often, in s.
const RAM_FROM := 4.5
const RAM_TO := 15.0
const RAM_EVERY := 6.5
const WARNS_FOR := 1.0
const RUNS_FOR := 2.1
const RUNS_AT := 7.0
const RUN_GRIP := 26.0
## Until here it still turns after him, in s of its warning.
const AIMS_FOR := 0.7
const HITS_AT := 1.35
const DAZED_FOR := 3.4
const MISSED_FOR := 0.9
const STEP_EVERY := 0.2
const THIRDS := 3
const CRACK_HOLDS := 1.3

signal dazed

var ram := Ram.NONE

var _for := 0.0
## It sways for so long.
var _ends := 0.0
var _until_ram := 2.5
var _ahead := Vector3.FORWARD
var _has_hit := false
var _until_step := 0.0
var _cracked := 0
var _crack_glass: ShaderMaterial
var _cracks_for := 0.0


func _init() -> void:
	super()
	walk_speed = 1.05
	search_speed = 1.4
	hunt_speed = 2.0
	walk_pace = 1.0 * 1.3
	hunt_pace = 2.4 * 1.3
	hunts_above = 1.75
	turns = 3.6
	broad = true
	life = 26.0
	reach = 2.0
	comes_close = 1.3
	blow_start = 0.80
	blow_end = 1.14
	blow_reach = 2.2
	light_wide = 0.42
	light_energy = 0.2
	reels = 0.45
	shrugs = 4.0
	eyes = 2.0
	length = 2.4


func first_hit() -> String:
	return "Small bolts hardly scratch it. SCOPE, and hold FIRE for the big shot."


func _physics_process(delta: float) -> void:
	_until_ram -= delta
	if _cracks_for > 0.0:
		_wear_crack(delta)
	if puppet and not dead and not away:
		_be_shown(delta)
		return
	if ram != Ram.NONE and not dead and not away and shocked <= 0.0:
		_flare = move_toward(_flare, 0.0, 1.6 * delta)
		_since_reel += delta
		_do_ram(delta)
		return
	super(delta)
	if state == State.HUNT and _until_ram <= 0.0 and not dead and not away and shocked <= 0.0 and _may_ram():
		_begin_ram()


## Straight at him, with nothing between them.
func _may_ram() -> bool:
	if player.is_floored() or player.is_away():
		return false
	var far := _flat_distance(player.global_position)
	if far < RAM_FROM or far > RAM_TO or absf(player.global_position.y - global_position.y) > 0.6:
		return false
	var side := (player.global_position - global_position).cross(Vector3.UP).normalized() * 0.4
	return _clear(global_position + side + Vector3.UP * 0.5, player.global_position + side + Vector3.UP * 0.5) \
			and _clear(global_position - side + Vector3.UP * 0.5, player.global_position - side + Vector3.UP * 0.5)


func _begin_ram() -> void:
	ram = Ram.WARNS
	_for = 0.0
	_has_hit = false
	velocity = Vector3.ZERO
	_animations.speed_scale = 1.0
	_animations.play("Warns", 0.15)
	Sounds.at(self, "big_roars", Vector3.UP * 1.9, 4.0, 60.0)


func _do_ram(delta: float) -> void:
	_for += delta
	_unseen = 0.0
	_stuck = 0.0
	_last_known = player.global_position
	match ram:
		Ram.WARNS:
			if _for < AIMS_FOR:
				_turn_to(player.global_position, delta * 1.6)
			_move(Vector3.ZERO, delta)
			if _for >= WARNS_FOR:
				ram = Ram.RUNS
				_for = 0.0
				_ahead = -global_basis.z
				_animations.play("Ram", 0.12)
				_animations.speed_scale = RUNS_AT / (4.6 * 1.3)
		Ram.RUNS:
			_run(delta)
		Ram.DAZED:
			_move(Vector3.ZERO, delta)
			_flare = maxf(_flare, 0.6)
			if _for >= _ends:
				_stop_ram()
	_place_parts(delta)


func _run(delta: float) -> void:
	velocity.x = move_toward(velocity.x, _ahead.x * RUNS_AT, RUN_GRIP * delta)
	velocity.z = move_toward(velocity.z, _ahead.z * RUNS_AT, RUN_GRIP * delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	_until_step -= delta
	if _until_step <= 0.0:
		_until_step = STEP_EVERY
		_steps.play()
	if not _has_hit and _flat_distance(player.global_position) < HITS_AT and absf(player.global_position.y - global_position.y) < 1.2 and not player.is_away():
		_has_hit = true
		player.throw_down(global_position)
		_sway(MISSED_FOR)
		return
	for i in get_slide_collision_count():
		var met := get_slide_collision(i)
		if met.get_collider() is Player or met.get_normal().y > 0.6:
			continue
		if met.get_normal().dot(_ahead) < -0.55:
			_meet_wall(met.get_position())
			return
	if _for > RUNS_FOR:
		_sway(MISSED_FOR)


func _meet_wall(at: Vector3) -> void:
	Sounds.at(self, "wall_bang", to_local(at), 3.0, 45.0)
	if player.global_position.distance_to(global_position) < 14.0:
		player.jolt(Vector3(0.03, 0.01, 0.03))
		Settings.buzz(90)
	_sway(DAZED_FOR)
	dazed.emit()


func _sway(seconds: float) -> void:
	ram = Ram.DAZED
	_for = 0.0
	_ends = seconds
	velocity = Vector3.ZERO
	_animations.speed_scale = 1.0
	_animations.play("Dazed" if seconds > 1.0 else "Idle", 0.2)


func _stop_ram() -> void:
	ram = Ram.NONE
	_until_ram = RAM_EVERY
	_enter(State.HUNT)


func is_swaying() -> bool:
	return ram == Ram.DAZED and _ends > 1.0


func hurt(much: float, from: Vector3) -> bool:
	if dead:
		return false
	if puppet:
		# The phone that has it knows how much of that it feels.
		return super(much, from)
	if much < BIG_FROM:
		much *= SMALL
	if is_swaying():
		much *= DAZED_HURTS
	var goes := velocity
	if not super(much, from):
		return false
	if not dead and ram != Ram.NONE:
		# Nothing holds it up now.
		velocity = goes
	return true


func _run_off() -> void:
	ram = Ram.NONE
	super()


func part_left() -> float:
	return clampf(1.0 - wounds / (enough * Difficulty.of("tough")), 0.0, 1.0) if not dead else 0.0


## The glass comes off it, and there is less of it each time.
func struck(storm: StormEffects, big: bool) -> void:
	_storm = storm
	if dead:
		super(storm, big)
		return
	var gone := int((1.0 - part_left()) * THIRDS)
	if gone <= _cracked:
		return
	SharedHunters.act(self, "show_crack", [gone])
	_put_crack_on(gone)
	ram = Ram.NONE
	_until_ram = 2.0
	shock(CRACK_HOLDS)


## The others see it, too.
func show_crack(gone: int) -> void:
	_storm = StormEffects.it
	_put_crack_on(gone)


func _put_crack_on(gone: int) -> void:
	_cracked = gone
	_crack_glass = ShaderMaterial.new()
	_crack_glass.shader = GLASS
	_wear([_crack_glass])
	_cracks_for = CRACK_HOLDS


func _wear_crack(delta: float) -> void:
	_cracks_for -= delta
	if dead:
		_cracks_for = 0.0
		return
	_crack_glass.set_shader_parameter("spread", clampf((CRACK_HOLDS - _cracks_for) / 0.35, 0.0, 1.0))
	if _cracks_for > 0.0:
		return
	_wear(surface_materials)
	if not away:
		_storm.crack(global_position, rotation.y)
		Sounds.at(self, "big_roars", Vector3.UP * 1.9, 2.0, 60.0)


# ---------------------------------------------------------------- co-op

## What it does cannot be told from its speed: which animation, how fast, and how much it has had.
const POSES: Array[String] = ["", "Warns", "Ram", "Dazed", "Idle", "Grab", "Leans", "Opens", "Walk"]


## Once the storm was in it, it breaks, whatever comes last.
func how_it_falls() -> int:
	return 1 if _storm else super()


func shows() -> Array[String]:
	return ["show_crack"]


func tell() -> Array:
	return super() + [_pose(), snappedf(_animations.speed_scale, 0.05), snappedf(wounds, 0.1)]


## 0: as all the others, by its speed.
func _pose() -> int:
	return 0 if ram == Ram.NONE and shocked <= 0.0 else maxi(0, POSES.find(String(_animations.current_animation)))


func _take(says: Array) -> void:
	super(says)
	if says.size() < 8:
		return
	wounds = says[7]
	_shown_speed = says[6]
	if says[5] != _shown:
		_shown = says[5]
		_begin_shown(POSES[_shown])


var _shown := 0
var _shown_speed := 1.0


func _begin_shown(title: String) -> void:
	if title:
		_animations.play(title, 0.15)
	if title == "Warns":
		Sounds.at(self, "big_roars", Vector3.UP * 1.9, 4.0, 60.0)
	elif title == "Dazed":
		dazed.emit()


## On the phones that do not have it.
func _be_shown(delta: float) -> void:
	if _shown == 0:
		super._physics_process(delta)
		return
	_notice()
	_flare = move_toward(_flare, 0.6 if POSES[_shown] == "Dazed" else 0.0, 1.6 * delta)
	_animations.speed_scale = _shown_speed
	if POSES[_shown] == "Ram":
		_until_step -= delta
		if _until_step <= 0.0:
			_until_step = STEP_EVERY
			_steps.play()
	_place_parts(delta)


func lets_go(far: float) -> bool:
	return ram == Ram.NONE and shocked <= 0.0 and super(far)


func take_over(from: Dictionary) -> void:
	super(from)
	ram = Ram.NONE
	_shown = 0
	_until_ram = 2.5


## Whatever he struck it with at last: it is so full of the black that it breaks like the others.
func _lie(delta: float) -> void:
	if not is_glass and _storm and _dead_for > 0.05:
		super.struck(_storm, true)
	super(delta)


## It stands in its yard again, and nothing has hurt it.
func begin_again(at: Vector3, facing: float) -> void:
	ram = Ram.NONE
	_cracked = 0
	_until_ram = 2.5
	wounds = 0.0
	_shown = 0
	turn_up(at, facing)
