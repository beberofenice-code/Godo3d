class_name Jose
extends Hunter
## Dr. Jose, the first floor stalker. Sizes match his sheet, characters/03. He is slower than the player's run and
## faster than his walk, but not as fast as the creature on sheet characters/04.
##
## He walks his round until he sees or hears the player, stops and listens, then comes.
## He pushes unlocked double doors open. Locked doors and the turnstiles stop him.

const WALK_SPEED := 2.7
const HUNT_SPEED := 4.4

## How far he sees, in m: his lamp's reach, or the outline he can make out when the player's light is off.
const SEE_LIT := 15.0
const SEE_DARK := 8.0
## Crouching makes the player harder to spot.
const SEE_CROUCHED := 0.6
const SEE_ANGLE := deg_to_rad(55.0)

const REACH := 1.6
## The half landing of the lobby stairs is behind the card gates, which stop him. The rear corridor is as near to it, but
## on the other side of a wall. So he goes to the nearer gate, mirrored for the west flight.
const HALF_LANDING := AABB(Vector3(-4.85, 1.7, -14.0), Vector3(9.7, 2.6, 5.3))
const GATE := Vector3(4.15, 1.5, -11.2)
## Seconds into the Swing animation when the saw cuts.
const CUT_START := 0.45
const CUT_END := 0.75
## Once he has him, the saw goes up this slowly, in s.
const CATCH_LASTS := 1.35

## In the ending the tone still holds on to him. He is slower than the player walks, and never stops.
const SLOWED_WALK := 1.9
const SLOWED_HUNT := 3.1
## South of this, in the ending, nobody is his any more.
const TURNSTILES := -1.9

const HEAD_TILT := deg_to_rad(15.0)
## How far it hangs while he sleeps.
const HEAD_HANGS := deg_to_rad(38.0)

## His own round, while he guards another place, and for how long he still does, in s.
var _round := PackedVector3Array()
var _guards_for := 0.0

## In the ending he walks round in the lobby, whoever is there. See scripts/exterior.gd.
var loose := false

var _tilt := HEAD_TILT
var _bone_head: int
var _bone_tilt: int
var _bone_saw: int
var _bone_glove: int

@onready var _lamp: Node3D = $Lamp
@onready var _saw: Area3D = $Saw
@onready var _chain: JoseChain = $Chain
@onready var _scrape: AudioStreamPlayer3D = $Scrape
@onready var _snap: AudioStreamPlayer3D = $Snap
@onready var _swing: AudioStreamPlayer3D = $Swing


func _init() -> void:
	walk_speed = WALK_SPEED
	search_speed = WALK_SPEED
	hunt_speed = HUNT_SPEED
	walk_pace = WALK_SPEED
	hunt_pace = HUNT_SPEED
	hunts_above = (WALK_SPEED + HUNT_SPEED) / 2.0
	reach = REACH
	strike = "Swing"
	cry = preload("res://assets/characters/jose/sounds/hurt.wav")


func _ready() -> void:
	super()
	_bone_head = _skeleton.find_bone("Head")
	_bone_tilt = _skeleton.find_bone("NeckTilt")
	_bone_saw = _skeleton.find_bone("RightHand")
	_bone_glove = _skeleton.find_bone("LeftHand")
	_set_tilt(HEAD_TILT)
	var chain_sound: AudioStreamWAV = _scrape.stream
	chain_sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	chain_sound.loop_end = int(chain_sound.get_length() * chain_sound.mix_rate)
	if not away:
		_scrape.play()


func _physics_process(delta: float) -> void:
	if not puppet and _guards_for > 0.0 and state != State.HUNT and state != State.SWING:
		_guards_for -= delta
		if _guards_for <= 0.0:
			_leave_post()
	super(delta)


func reset() -> void:
	if not puppet:
		_leave_post()
	super()


## He goes to the first of these places and then walks round them, instead of his own round.
func guard(places: PackedVector3Array, seconds: float) -> void:
	if puppet:
		SharedHunters.it.pass_on(self, "guard", [places, seconds])
		return
	if asleep:
		return
	if _round.is_empty():
		_round = patrol
	patrol = places
	_patrol_index = 0
	_guards_for = seconds
	var first: Array[Vector3] = [places[0]]
	lure(first)


func _show_away(on: bool) -> void:
	super(on)
	if not on and not still:
		_scrape.play()


## Waiting for him to turn round he keeps his lamp dark.
func show_body(on: bool) -> void:
	super(on)
	_lamp.visible = on and not still
	_chain.visible = on


func may_go() -> bool:
	return not is_guarding() and not loose


## His own round, wherever he is on guard.
func comes_from() -> PackedVector3Array:
	return _round if is_guarding() else patrol


## His lamp goes on, right in his eyes.
func show_face() -> void:
	super()
	_lamp.visible = true
	_set_tilt(-_tilt)
	_snap.play()
	_swing.play()


func _breathe_in() -> void:
	_set_tilt(-_tilt)
	_snap.play()


func make_him_turn() -> void:
	_snap.play()


## Into the lobby in the ending, slowed by the tone. He walks round there until somebody drives off, and nothing makes him go.
func break_in(at: Vector3, facing: float, places: PackedVector3Array) -> void:
	loose = true
	_slow(true)
	visits.set_physics_process(false)
	if puppet:
		return
	_leave_post()
	holds = false
	still = false
	sleep(false)
	wounds = 0.0
	turn_up(at, facing)
	guard(places, INF)
	_ignoring = 0.0
	_last_known = places[0]
	_enter(State.LISTEN)


## Gone, as if he had never been there.
func leave_lobby() -> void:
	loose = false
	_slow(false)
	visits.set_physics_process(true)
	if puppet:
		return
	holds = false
	_leave_post()
	go_away()


## The last they see of him: he stands in the front doors, with his lamp on, and does not come after them.
func look_after(at: Vector3) -> void:
	visits.set_physics_process(false)
	if puppet:
		return
	holds = false
	sleep(false)
	turn_up(at, PI)
	still = true
	_set_solid()
	_lamp.visible = true


func _slow(on: bool) -> void:
	walk_speed = SLOWED_WALK if on else WALK_SPEED
	search_speed = walk_speed
	hunt_speed = SLOWED_HUNT if on else HUNT_SPEED


func is_guarding() -> bool:
	return not _round.is_empty()


## He gives it up after this many seconds at the latest.
func guard_no_longer_than(seconds: float) -> void:
	if puppet:
		SharedHunters.it.pass_on(self, "guard_no_longer_than", [seconds])
		return
	_guards_for = minf(_guards_for, seconds)


## One more place on his own round.
func add_to_round(place: Vector3) -> void:
	if is_guarding():
		if not _round.has(place):
			_round.append(place)
	elif not patrol.has(place):
		patrol.append(place)


func hand_over() -> Dictionary:
	return super().merged({"patrol": patrol, "round": _round, "guards": _guards_for})


func take_over(from: Dictionary) -> void:
	if from:
		patrol = from.patrol
		_round = from.round
		_guards_for = from.guards
	super(from)


func _leave_post() -> void:
	_guards_for = 0.0
	if not is_guarding():
		return
	patrol = _round
	_round = PackedVector3Array()
	_patrol_index = 0
	if state == State.PATROL:
		_resume_patrol()


func sleep(on: bool) -> void:
	super(on)
	_set_tilt(HEAD_HANGS if on else HEAD_TILT)


func can_see_player() -> bool:
	if player == null or player.is_away() or asleep or _ignoring > 0.0 or _other_floor(player.global_position):
		return false
	# The turnstiles stop him, and what is beyond them.
	if loose and player.global_position.z > TURNSTILES:
		return false
	var eye := global_position + Vector3.UP * 1.93
	var to := player.global_position - global_position
	var sight := (SEE_LIT if player.flashlight.visible else SEE_DARK) * Difficulty.of("sight")
	if player.crouched:
		sight *= SEE_CROUCHED
	if to.length() > sight:
		return false
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length() > 0.5 and (-global_basis.z).angle_to(flat) > SEE_ANGLE:
		return false
	return _clear(eye, player.head.global_position) or _clear(eye, player.global_position + Vector3.UP * 0.7)


func _way_to(target: Vector3) -> Vector3:
	if not HALF_LANDING.has_point(target):
		return target
	return Vector3(GATE.x if target.x > 0.0 else -GATE.x, GATE.y, GATE.z)


func _enter(next: State) -> void:
	super(next)
	match next:
		State.LISTEN:
			_set_tilt(-_tilt)
			_snap.play()
		State.HURT:
			_set_tilt(-_tilt)
		State.SWING:
			_swing.play(0.0)


func _strike(delta: float) -> Vector3:
	var at := _animations.current_animation_position if _animations.current_animation == "Swing" else INF
	if at < CUT_START:
		_turn_to(player.global_position, delta)
		return _follow_through()
	if at <= CUT_END:
		if _saw.overlaps_body(player) and _clear(global_position + Vector3.UP * 1.4, player.global_position + Vector3.UP * 0.9):
			_ignoring = IGNORE_TIME
			_enter(State.PATROL)
			caught_player.emit()
	elif at == INF:
		_enter(State.HUNT)
	return Vector3.ZERO


## He lifts him with one hand, and the saw goes up. The lamp is brighter than ever.
func _play_catch() -> void:
	super()
	_animations.speed_scale = CUT_START / CATCH_LASTS
	_snap.play()
	_scrape.stop()


func lamp_at() -> Vector3:
	return _lamp.global_position


## In a catch: his head shakes a little. In rad.
func sway(by: float) -> void:
	_skeleton.set_bone_pose_rotation(_bone_tilt, Quaternion(Vector3.BACK, _tilt * 0.4 + by))


## Things that ride on his bones.
func _place_parts(delta: float) -> void:
	_scrape.volume_db = linear_to_db(clampf(_speed() / HUNT_SPEED, 0.001, 1.0)) - 4.0
	var head := _bone(_bone_head)
	_lamp.global_transform = Transform3D(head.basis * Basis(Vector3.UP, PI), head * Vector3(0.0, 0.168, 0.135)).orthonormalized()
	_saw.global_transform = _bone(_bone_saw).orthonormalized()
	_chain.drag(_bone(_bone_glove) * Vector3(0.012, -0.09, 0.0), global_position.y, delta)


## His head hangs to one side. The animations leave this bone alone.
func _set_tilt(angle: float) -> void:
	_tilt = angle
	_skeleton.set_bone_pose_rotation(_bone_tilt, Quaternion(Vector3.BACK, angle))
