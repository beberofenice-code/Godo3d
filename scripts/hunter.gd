class_name Hunter
extends CharacterBody3D
## What Dr. Jose, the night nurse and the stalker have in common: a round, ears and eyes, a search, a hunt, doors, and steps that
## follow the animation. scripts/jose.gd, scripts/night_nurse.gd and scripts/stalker.gd say how each of them does it.

signal caught_player

enum State { PATROL, LISTEN, SEARCH, HUNT, SWING, WATCH, AMBUSH, SMASH, HURT, FLEE }

## Walls, doors and furniture, and the cover over the cafeteria tables, which only stops eyes.
const SIGHT_STOPS := 1 | 16
const TURN_SPEED := 5.0
const BLEND := 0.25

const LISTEN_TIME := 0.8
## It still knows where the player went for this long after losing sight.
const FOLLOW_TIME := 1.0
const SEARCH_TIME := 4.0
const PATROL_PAUSE := 1.5
## It gives up getting to a sound after this long. Lured, it may come from the far end of the floor.
const SEARCH_WALK := 20.0
const LURED_WALK := 45.0
## Stuck behind something for this long, it gives up and does not look for a while.
const GIVE_UP_TIME := 6.0
const IGNORE_TIME := 8.0
## Stuck for this long, it looks for the way again.
const ASKS_AGAIN := 0.4
const DOOR_WAIT := 1.3
## In front of the place he hides in, in s, and when it makes a sound there. Farther off than this, in m, it did not get there.
const LISTENS_THERE := 5.0
const BREATHES_IN: Array[float] = [0.9, 3.2]
const LISTENS_FROM := 1.6
const IN_THERE := 0.5
## Woken by the end of the tone, it needs this long to see and hear again.
const COMES_ROUND := 3.0

## He fights back, see scripts/fight.gd. Nothing kills it: it staggers for so long, in s, and longer for a worse hit.
const STAGGERS := 0.8
const STAGGERS_MORE := 0.35
## So badly hurt it has had enough, and runs off. What the story needs here only stands dazed for so long, in s.
const ENOUGH := 5.0
const DAZED := 4.0
## So far it steps back when he tears himself loose, in m.
const TORN_OFF := 0.35
## A second heals this much.
const HEALS := 0.1
## How a hit throws it back, in m/s, and how far it leans, in rad.
const KNOCKED := 2.8
const LEANS := 0.42
## It runs this long at most, in s, and stays away so many times as long.
const RUNS_OFF := 9.0
const CORNERED := 1.4
const AWAY_LONGER := 1.6

## It neither sees nor hears anything this far above it, so the other floors are safe.
const OTHER_FLOOR := 2.5

## On its round, it makes the player's heart beat faster from the first distance on, in m, up to the second.
const FELT_FROM := 16.0
const FELT_MOST := 4.0

enum Flag { ASLEEP = 1, IGNORES = 2, AWAKE = 4, CALLED = 8, AT_GATE = 16, TAKES = 32, AWAY = 64, STILL = 128, FREE = 256 }

## In co-op it leaves the one it sees for another only if that one is this much nearer.
const NEARER := 0.5
## Farther than this it did not walk, in m.
const JUMP := 3.0

## Points it walks between, in world space.
@export var patrol := PackedVector3Array()
@export var player: Player
## In the order of the model's surfaces.
@export var surface_materials: Array[Material] = []

var state := State.PATROL
## The tone of the MRI holds it, see scripts/mri_tuner.gd.
var asleep := false
## Co-op: another phone keeps it, see scripts/net/shared_hunters.gd. This one only shows what it does there.
var puppet := false
## Craben: only orders bring it and take it away, and who has had enough falls on every phone at once.
var scripted := false
## It is not there at all: nobody sees, hears or meets it. See scripts/visit_director.gd.
var away := false
## It only stands there, for a fright.
var still := false
## It has him, see scripts/catch_scene.gd. That places it.
var holds := false
## Decides when it comes and goes. The stalker has its own.
var visits: VisitDirector

var walk_speed := 1.0
var search_speed := 1.0
var hunt_speed := 2.0
## The speeds that the animations Walk and Hunt are made for.
var walk_pace := 1.0
var hunt_pace := 2.0
## Faster than this it moves as in a hunt.
var hunts_above := 1.5
## How fast it starts and stops, in m/s per second.
var grip := 12.0
## How fast it turns round, in rad per s.
var turns := TURN_SPEED
## The broad ones catch on corners that the ways pass closely. They step to the side then.
var broad := false
var _side := 1.0
var _side_for := 0.0
## How near it must be to strike.
var reach := 1.5
## How near it comes while it strikes, in m.
var comes_close := 1.1
## The animation of State.SWING.
var strike := ""
## What it gives of itself when it is hurt.
var cry: AudioStream
## So small that one swing of the pipe sweeps away all that stand together.
var is_swept := false
## How badly it is hurt, see hurt(), and how badly it can be.
var wounds := 0.0
var enough := ENOUGH
var heals := HEALS

var _staggers := 0.0
var _lean := 0.0
var _cornered := false
var _cry_player: AudioStreamPlayer3D
var _patrol_index := 0
var _last_known := Vector3.ZERO
var _unseen := INF
var _waited := 0.0
var _stuck := 0.0
var _asks_at := ASKS_AGAIN
var _ignoring := 0.0
var _lured := false
## He hides in there, and it stops in front of it, see listen_at().
var _listens_to: HidingPlace
## Where it still has to look, after the place it is going to.
var _leads: Array[Vector3] = []
var _door_wait := 0.0
var _door_blocked := false
var _step := 0
var _start: Transform3D
## Of a puppet, in m/s.
var _told_speed := 0.0

@onready var _agent: NavigationAgent3D = $Agent
@onready var _door_ray: RayCast3D = $DoorRay
@onready var _skeleton: Skeleton3D = $Model/Skeleton3D
@onready var _animations: AnimationPlayer = $Model/AnimationPlayer
@onready var _steps: AudioStreamPlayer3D = $Steps
@onready var _stands := ($Model as Node3D).basis


func _ready() -> void:
	_start = global_transform
	add_to_group("threats")
	add_to_group("hunters")
	var mesh: MeshInstance3D = _skeleton.find_children("*", "MeshInstance3D", false, false)[0]
	mesh.layers = 4
	for i in surface_materials.size():
		mesh.set_surface_override_material(i, surface_materials[i])
	for title in _animations.get_animation_list():
		if title != strike:
			_animations.get_animation(title).loop_mode = Animation.LOOP_LINEAR
	_animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_animations.play("Idle")
	_cry_player = AudioStreamPlayer3D.new()
	_cry_player.stream = cry
	_cry_player.bus = &"SFX"
	_cry_player.unit_size = 9.0
	_cry_player.max_distance = 45.0
	_cry_player.position.y = 1.4
	add_child(_cry_player)
	if visits:
		visits.restart()


# ---------------------------------------------------------------- there and away, see scripts/visit_director.gd

func go_away() -> void:
	if away:
		return
	still = false
	velocity = Vector3.ZERO
	_unseen = INF
	_ignoring = 0.0
	wounds = 0.0
	_straighten()
	_enter(State.PATROL)
	_show_away(true)


## There again, at this place.
func turn_up(at: Vector3, facing: float) -> void:
	global_position = at
	rotation.y = facing
	velocity = Vector3.ZERO
	_stuck = 0.0
	_waited = 0.0
	_door_wait = 0.0
	_unseen = INF
	_show_away(false)


func _show_away(on: bool) -> void:
	away = on
	_set_solid()
	show_body(not on)
	_animations.active = not on
	if on:
		# Doors, gates and hiding places ask what stands in the way.
		remove_from_group("threats")
		for sound in find_children("*", "AudioStreamPlayer3D", false, false):
			sound.stop()
	else:
		add_to_group("threats")


## Its looks only.
func show_body(on: bool) -> void:
	($Model as Node3D).visible = on


func _set_solid() -> void:
	var on := not (asleep or away or still or holds)
	set_collision_layer_value(3, on)
	set_collision_mask_value(2, on)


## It has caught him: it stands here before him now, and does no more by itself.
func hold(at: Vector3, facing: float) -> void:
	holds = true
	still = false
	velocity = Vector3.ZERO
	_straighten()
	if away:
		_show_away(false)
	_set_solid()
	global_position = at
	rotation.y = facing
	state = State.PATROL
	_animations.speed_scale = 1.0
	_play_catch()


## He has torn himself loose, see scripts/catch_scene.gd: it is on its own feet again, and badly hurt.
func lose_him() -> void:
	holds = false
	# A step back first. As near as that they would push each other through the beds.
	var off := (global_position - player.global_position) * Vector3(1, 0, 1)
	move_and_collide(off.normalized() * TORN_OFF)
	_set_solid()
	_animations.play("Idle", BLEND)
	_enter(State.PATROL)
	hurt(ENOUGH * Difficulty.of("tough"), player.global_position)


## May he try? Not where the story has it catch him for good.
func can_lose_him() -> bool:
	return true


## What it does meanwhile.
func _play_catch() -> void:
	_animations.play(strike, 0.05)


## Where its face is.
func face() -> Vector3:
	return _bone(_skeleton.find_bone("Head")).origin + Vector3.UP * 0.08


## May it come for a look round, and may it go again? What the story wants it for comes first.
func may_visit() -> bool:
	return true


func may_go() -> bool:
	return true


## The places it turns up at.
func comes_from() -> PackedVector3Array:
	return patrol


## It has just turned up near him, and these are places to look at.
func look_round(near: Array[Vector3]) -> void:
	lure(near)


## He hides in there. It walks up to it, stands still and listens, and goes on. It does not find him.
func listen_at(place: HidingPlace) -> void:
	if puppet and scripted:
		SharedHunters.it.pass_on(self, "listen_there", [str(get_path_to(place))])
		return
	if asleep or away or still or puppet or state != State.PATROL and state != State.SEARCH:
		return
	_enter(State.SEARCH)
	_listens_to = place
	_lured = true
	_last_known = place.outside.global_position


func listen_there(place: String) -> void:
	listen_at(get_node(place))


## The sound it makes there.
func _breathe_in() -> void:
	pass


## It goes on its way, as far from him as that leads.
func walk_off() -> void:
	var farthest := 0.0
	for i in patrol.size():
		var far := patrol[i].distance_to(player.global_position)
		if far > farthest:
			farthest = far
			_patrol_index = i


## In a fright: he has turned round. It reaches for him, but it does not get him.
func show_face() -> void:
	state = State.SWING
	_animations.speed_scale = 1.0
	_animations.play(strike, 0.06)


## In a fright: he has not.
func make_him_turn() -> void:
	pass


## Would it hear this? Away, it could be anywhere on its round.
func could_hear(at: Vector3, carries: float) -> bool:
	if away:
		return Array(comes_from()).any(func(place: Vector3) -> bool: return place.distance_to(at) <= carries)
	return global_position.distance_to(at) <= carries


## Back to where it started, with no memory of the player.
func reset() -> void:
	if puppet:
		return
	holds = false
	wounds = 0.0
	sleep(false)
	_set_solid()
	global_transform = _start
	velocity = Vector3.ZERO
	_patrol_index = 0
	_unseen = INF
	_ignoring = 0.0
	_enter(State.PATROL)
	if visits:
		visits.restart()


## It stops where it is and neither sees nor hears. He can squeeze past it: it may stand in the only way out.
func sleep(on: bool) -> void:
	if on == asleep:
		return
	if puppet:
		SharedHunters.it.pass_on(self, "sleep", [on])
		return
	asleep = on
	_set_solid()
	_unseen = INF
	_enter(State.PATROL)
	_ignoring = 0.0 if on else COMES_ROUND


## A crash the whole floor hears. It searches these places in turn, unless it is after the player already.
func lure(places: Array[Vector3]) -> void:
	if puppet:
		SharedHunters.it.pass_on(self, "lure", [places])
		return
	if asleep or state == State.HUNT or state == State.SWING or state == State.SMASH:
		return
	if away or still:
		visits.bring(places[0])
	_ignoring = 0.0
	_enter(State.LISTEN)
	_lured = true
	_leads = places.duplicate()
	_last_known = _leads.pop_front()


# ---------------------------------------------------------------- hurt

func can_be_hurt() -> bool:
	return not (asleep or away or still or holds)


## A blow that goes home counts twice: into the light in the chest of those in Craben. from: his eye, ahead: where he looks.
func hits_home(_from: Vector3, _ahead: Vector3) -> bool:
	return false


## What he reads when he has hit one of them for the first time.
func first_hit() -> String:
	return "It staggers! Hit it again, or run."


## The height of its chest, where he aims.
func middle() -> Vector3:
	return global_position + Vector3.UP * 1.25


## Where a shot meets it that goes from there in this direction. Of somebody very large it may be any part.
func met_at(_from: Vector3, _ahead: Vector3) -> Vector3:
	return middle()


## So wide it is there, to each side, in m.
func half_wide() -> float:
	return 0.32


## How near something passes it on its way, in m.
func passes_by(from: Vector3, to: Vector3) -> float:
	var ends := Geometry3D.get_closest_points_between_segments(from, to, global_position + Vector3.UP * 0.4, global_position + Vector3.UP * 1.85)
	return ends[0].distance_to(ends[1])


## He has hit it, from this place. False: it did not feel it.
func hurt(much: float, from: Vector3) -> bool:
	if not can_be_hurt():
		return false
	if puppet:
		SharedHunters.it.pass_on(self, "hurt", [much, from])
		return true
	if state == State.FLEE:
		_cry_player.play()
		return true
	wounds += much
	_staggers = STAGGERS + STAGGERS_MORE * much
	_last_known = player.global_position
	_unseen = 0.0
	var way := (global_position - from) * Vector3(1, 0, 1)
	velocity = way.normalized() * KNOCKED
	if wounds < enough * Difficulty.of("tough"):
		_enter(State.HURT)
	elif may_go():
		wounds = 0.0
		if scripted:
			_enter(State.HURT)
			SharedHunters.it.has_fallen(self)
		else:
			_run_off()
	else:
		wounds = 0.0
		_staggers = DAZED
		_enter(State.HURT)
	return true


## Co-op: on every phone, where its keeper has it.
func fall_at(at: Vector3, facing: float, _how := 0) -> void:
	if is_gone_for_good():
		return
	global_position = at
	rotation.y = facing
	_run_off()


## Told with it, for whoever can fall in more than one way.
func how_it_falls() -> int:
	return 0


## It is there, and does nothing until something wakes it: nothing to tell of it either.
func is_resting() -> bool:
	return false


## What its keeper may have the others show, see SharedHunters.act().
func shows() -> Array[String]:
	return []


## Dead: nothing more to tell of it.
func is_gone_for_good() -> bool:
	return get("dead") == true


## It has had enough.
func _run_off() -> void:
	player.hud.show_message("It has had enough. For now.")
	_cornered = not _find_way_off()
	_enter(State.FLEE)


## The place of its round that is farthest from him, but not past him.
func _find_way_off() -> bool:
	var map := get_world_3d().navigation_map
	var him := player.global_position
	var to_him := (him - global_position) * Vector3(1, 0, 1)
	var farthest := 0.0
	for i in patrol.size():
		var path := NavigationServer3D.map_get_path(map, global_position, patrol[i], true, _agent.navigation_layers)
		var past_him := path.size() < 2
		for k in range(1, path.size()):
			if Geometry3D.get_closest_point_to_segment(him, path[k - 1], path[k]).distance_to(him) < minf(1.4, to_him.length() * 0.8):
				past_him = true
				break
		var far := patrol[i].distance_to(him)
		if not past_him and far > farthest and far > to_him.length() + 2.0:
			farthest = far
			_patrol_index = i
	return farthest > 0.0


## Staggers, and then it is after him, wherever it was before.
func _reel(_delta: float) -> Vector3:
	if _waited > _staggers:
		_enter(State.HUNT)
	return Vector3.ZERO


## The lamps have come on, and it cannot stand them: off to the farthest of these places.
func shy_away(places: PackedVector3Array) -> void:
	if not can_be_hurt():
		return
	patrol = places
	_patrol_index = 0
	_cornered = not _find_way_off()
	_enter(State.FLEE)


## Until nobody sees it, see scripts/visit_director.gd. Without a director it is only gone for a while.
func _flee(_delta: float) -> Vector3:
	if _waited < STAGGERS:
		return Vector3.ZERO
	var done := _cornered and _waited > CORNERED or _waited > RUNS_OFF or _flat_distance(patrol[_patrol_index]) < 0.6
	if visits and not visits.stays:
		if visits.is_rid_of(done):
			return Vector3.ZERO
	elif done:
		_ignoring = IGNORE_TIME
		_enter(State.PATROL)
		return Vector3.ZERO
	return Vector3.ZERO if _cornered else _toward(patrol[_patrol_index], hunt_speed)


## Bent back by the blow.
func _show_lean(delta: float) -> void:
	var to := LEANS if state in [State.HURT, State.FLEE] and _waited < 0.45 else LEANS * 0.35 if state == State.HURT else 0.0
	_lean = lerpf(_lean, to, 1.0 - exp(-(16.0 if to > _lean else 5.0) * delta))
	_bend_back()


func _straighten() -> void:
	_lean = 0.0
	_bend_back()


func _bend_back() -> void:
	($Model as Node3D).basis = Basis(Vector3.RIGHT, _lean) * _stands


## Something made a sound that carries this many metres.
func hear(at: Vector3, carries: float) -> void:
	# In there nobody hears him, not even whoever calls them all to him.
	if player and player.hidden_in and at.distance_to(player.global_position) < IN_THERE:
		return
	if away or still:
		if asleep or _other_floor(at) or not could_hear(at, carries):
			return
		if puppet:
			SharedHunters.it.pass_on(self, "hear", [at, carries])
		elif visits:
			visits.noticed(at, carries)
		return
	if asleep or _ignoring > 0.0 or _door_wait > 0.0 or global_position.distance_to(at) > carries or _other_floor(at):
		return
	if puppet:
		SharedHunters.it.pass_on(self, "hear", [at, carries])
		return
	if state == State.PATROL:
		_last_known = at
		_enter(State.LISTEN)
	elif state == State.LISTEN or state == State.SEARCH:
		_last_known = at
		_waited = 0.0


## How much the player should fear it now, from 0 to 1. Up to a half on its round, 1 when it hunts.
func threat() -> float:
	if asleep or away or still or holds or player == null or _other_floor(player.global_position):
		return 0.0
	match state:
		State.HUNT, State.SWING, State.SMASH:
			# A puppet is after a teammate.
			return 0.65 if puppet else 1.0
		State.LISTEN, State.SEARCH, State.WATCH, State.AMBUSH, State.HURT:
			return 0.65
		State.FLEE:
			return 0.3
	return 0.5 * clampf(inverse_lerp(FELT_FROM, FELT_MOST, global_position.distance_to(player.global_position)), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if away:
		return
	if holds:
		_place_parts(delta)
		return
	if still:
		if not puppet:
			_move(Vector3.ZERO, delta)
		_animate()
		_place_parts(delta)
		return
	if puppet:
		_notice()
		_animate()
		if asleep:
			_animations.speed_scale *= 0.3
		_waited += delta
		_show_lean(delta)
		_place_parts(delta)
		return
	if asleep:
		_move(Vector3.ZERO, delta)
		_animate()
		_animations.speed_scale *= 0.3
		_place_parts(delta)
		return
	_ignoring = maxf(0.0, _ignoring - delta)
	wounds = maxf(0.0, wounds - heals * delta)
	_door_wait = maxf(0.0, _door_wait - delta)
	var sees := can_see_player()
	if sees:
		_last_known = player.global_position
		_unseen = 0.0
	else:
		_unseen += delta
		var noise := player.noise() if player else 0.0
		if noise > 0.0:
			hear(player.global_position, noise)
	_waited += delta

	var wanted := Vector3.ZERO
	match state:
		State.PATROL:
			if sees:
				_on_seen()
			else:
				wanted = _patrol()
		State.LISTEN:
			_turn_to(_last_known, delta)
			if _waited > LISTEN_TIME:
				_enter(State.HUNT if sees else State.SEARCH)
		State.SEARCH:
			if sees:
				_on_seen()
			else:
				wanted = _search(delta)
		State.HUNT:
			wanted = _hunt(delta)
		State.SWING:
			wanted = _strike(delta)
		State.WATCH:
			wanted = _watch(delta)
		State.AMBUSH:
			wanted = _ambush(delta)
		State.SMASH:
			wanted = _smash(delta)
		State.HURT:
			wanted = _reel(delta)
		State.FLEE:
			wanted = _flee(delta)
	if away:
		return

	_move(wanted, delta)
	_animate()
	_show_lean(delta)
	_place_parts(delta)


## What it does with the player in reach, until it hunts again. Returns where it still wants to go.
func _strike(_delta: float) -> Vector3:
	return Vector3.ZERO


## While it raises its arm it keeps up with somebody who walks away. Who runs still gets away.
func _follow_through() -> Vector3:
	var wanted := _toward(player.global_position, hunt_speed * Difficulty.of("speed"))
	if _agent.is_navigation_finished() or _flat_distance(player.global_position) < comes_close:
		return Vector3.ZERO
	return wanted


## Only for the night nurse, at the third floor gate.
func _watch(_delta: float) -> Vector3:
	return Vector3.ZERO


## Only for the stalker, on the ceiling.
func _ambush(_delta: float) -> Vector3:
	return Vector3.ZERO


## Only for the stalker, at the pews in the chapel.
func _smash(_delta: float) -> Vector3:
	return Vector3.ZERO


## On its round or its search it has just seen him.
func _on_seen() -> void:
	_enter(State.LISTEN if state == State.PATROL else State.HUNT)


func can_see_player() -> bool:
	return false


func _other_floor(at: Vector3) -> bool:
	return absf(at.y - _start.origin.y) > OTHER_FLOOR


## No wall or door between two points, and no table to crouch behind.
func _clear(from: Vector3, to: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, SIGHT_STOPS)).is_empty()


func _enter(next: State) -> void:
	state = next
	_waited = 0.0
	_stuck = 0.0
	_listens_to = null
	if next != State.LISTEN and next != State.SEARCH:
		_lured = false
		_leads.clear()
	if next == State.HURT or next == State.FLEE:
		_cry_player.pitch_scale = randf_range(0.92, 1.06) * (1.12 if next == State.FLEE else 1.0)
		_cry_player.play()
	if next == State.SWING:
		# Not at the pace of its last steps.
		_animations.speed_scale = 1.0
		_animations.play(strike, 0.1)


func _patrol() -> Vector3:
	if patrol.is_empty():
		return Vector3.ZERO
	var target := patrol[_patrol_index]
	if _flat_distance(target) < 0.5 or _stuck > 3.0:
		if _waited > PATROL_PAUSE:
			_patrol_index = (_patrol_index + 1) % patrol.size()
			_waited = 0.0
			_stuck = 0.0
		return Vector3.ZERO
	_waited = 0.0
	return _toward(target, walk_speed)


## Goes to where it last saw or heard the player, then looks about.
func _search(delta: float) -> Vector3:
	if _flat_distance(_last_known) > 0.6 and _stuck < 1.5 and _waited < (LURED_WALK if _lured else SEARCH_WALK):
		if not _agent.is_navigation_finished() or _agent.target_position.distance_to(_way_to(_last_known)) > 0.5:
			return _toward(_last_known, search_speed)
	if _listens_to:
		return _listen_there(delta)
	_stuck += delta
	rotation.y += sin(_stuck * 2.2) * 0.9 * delta
	if _stuck > SEARCH_TIME:
		if _leads:
			_last_known = _leads.pop_front()
			_stuck = 0.0
			_waited = 0.0
		else:
			_resume_patrol()
	return Vector3.ZERO


func _listen_there(delta: float) -> Vector3:
	var before := _stuck
	_stuck += delta
	if _flat_distance(_last_known) > LISTENS_FROM:
		# Something is in the way.
		_resume_patrol()
		return Vector3.ZERO
	_turn_to(_listens_to.inside.global_position, delta)
	for at in BREATHES_IN:
		if before < at and _stuck >= at:
			_breathe_in()
	if _stuck > LISTENS_THERE:
		_resume_patrol()
	return Vector3.ZERO


func _hunt(delta: float) -> Vector3:
	if _unseen > FOLLOW_TIME:
		if _flat_distance(_last_known) < 0.6 or _agent.is_navigation_finished() or _stuck > 1.5:
			_enter(State.SEARCH)
			return Vector3.ZERO
	else:
		_last_known = player.global_position
		if _unseen == 0.0 and global_position.distance_to(player.global_position) < reach:
			_turn_to(player.global_position, delta)
			if _angle_to(player.global_position) < 0.5:
				_enter(State.SWING)
			return Vector3.ZERO
	var wanted := _toward(_last_known, hunt_speed * Difficulty.of("speed"))
	if _agent.is_navigation_finished():
		# As close as it can get, for example at the turnstiles. It stands and stares.
		_turn_to(_last_known, delta)
		wanted = Vector3.ZERO
	if _stuck > GIVE_UP_TIME:
		_ignoring = IGNORE_TIME
		_resume_patrol()
	return wanted


func _resume_patrol() -> void:
	_enter(State.PATROL)
	var nearest := INF
	for i in patrol.size():
		var distance := _flat_distance(patrol[i])
		if distance > 1.0 and distance < nearest:
			nearest = distance
			_patrol_index = i


## Where it goes to get at a place it cannot walk to.
func _way_to(target: Vector3) -> Vector3:
	return target


## The velocity that follows the path to a point. Zero while it waits for a door.
func _toward(target: Vector3, speed: float) -> Vector3:
	target = _way_to(target)
	if _stuck < ASKS_AGAIN:
		_asks_at = ASKS_AGAIN
	if _agent.target_position.distance_to(target) > 0.25 or _stuck >= _asks_at:
		# A door that swings can push it off its way.
		_agent.target_position = target
		_asks_at = _stuck + ASKS_AGAIN
	_check_door()
	if _door_wait > 0.0 or _door_blocked:
		return Vector3.ZERO
	var to := _agent.get_next_path_position() - global_position
	to.y = 0.0
	if to.length() < 0.02:
		return Vector3.ZERO
	return (_past_corner(to.normalized()) if broad else to.normalized()) * speed


func _past_corner(ahead: Vector3) -> Vector3:
	_side_for -= get_physics_process_delta_time()
	if _side_for <= 0.0 and _stuck > 0.25:
		_side_for = 0.45
		_side = -_side
	return ahead.rotated(Vector3.UP, _side * 1.35) if _side_for > 0.0 else ahead


func _check_door() -> void:
	_door_blocked = false
	var leaf := _door_ray.get_collider() as Node
	if leaf is SwingDoor:
		if leaf.is_open:
			return
		if leaf.locked:
			_door_blocked = true
		elif _door_wait == 0.0:
			_door_wait = DOOR_WAIT
			leaf.open_for(self, player)
			if Network.in_match():
				SharedWorld.tell(leaf, "open_by_hunter", [str(SharedWorld.it.owner.get_path_to(self))])
		return
	if leaf is Gate:
		if leaf.opens_for_all():
			_door_wait = DOOR_WAIT
			leaf.open()
		return
	var door := leaf.get_parent() as DoubleDoor if leaf else null
	if door == null or door.is_open:
		return
	if door.is_locked() or door.bars(self):
		_door_blocked = true
	else:
		# Set first, so it ignores the sound of its own door.
		_door_wait = DOOR_WAIT
		door.open()


func _move(wanted: Vector3, delta: float) -> void:
	if wanted != Vector3.ZERO:
		var angle := atan2(-wanted.x, -wanted.z)
		rotation.y = rotate_toward(rotation.y, angle, turns * delta)
		# Slow down for corners instead of walking sideways.
		wanted *= clampf(cos(angle_difference(rotation.y, angle)), 0.0, 1.0)
	velocity.x = move_toward(velocity.x, wanted.x, grip * delta)
	velocity.z = move_toward(velocity.z, wanted.z, grip * delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	if state == State.PATROL or state == State.HUNT or state == State.FLEE or (state == State.SEARCH and wanted != Vector3.ZERO):
		if _speed() > 0.3 or _door_wait > 0.0:
			_stuck = 0.0
		else:
			_stuck += delta


func _animate() -> void:
	if state == State.SWING:
		return
	var speed := _speed()
	var title := _still()
	var pace := 1.0
	if speed > hunts_above:
		title = "Hunt"
		pace = speed / hunt_pace
	elif speed > 0.25:
		title = "Walk"
		pace = speed / walk_pace
	if state == State.HURT:
		title = _still()
		pace = 0.35
	if _animations.current_animation != title:
		_animations.play(title, BLEND)
	_animations.speed_scale = pace
	_sound_steps(speed)


func _sound_steps(speed: float) -> void:
	# The left foot lands at the start of each loop, the right one halfway.
	var step := int(_animations.current_animation_position / _animations.current_animation_length * 2.0) % 2
	if speed > 0.25 and step != _step:
		_steps.pitch_scale = randf_range(0.92, 1.05) if step else randf_range(0.82, 0.92)
		_steps.play()
	_step = step


## The animation for standing still.
func _still() -> String:
	return "Idle"


## Things that ride on its bones.
func _place_parts(_delta: float) -> void:
	pass


func _bone(index: int) -> Transform3D:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(index)


func _turn_to(at: Vector3, delta: float) -> void:
	var to := at - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = rotate_toward(rotation.y, atan2(-to.x, -to.z), turns * delta)


func _angle_to(at: Vector3) -> float:
	var to := at - global_position
	return absf(angle_difference(rotation.y, atan2(-to.x, -to.z)))


func _flat_distance(at: Vector3) -> float:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length()


func _speed() -> float:
	return _told_speed if puppet else Vector2(get_real_velocity().x, get_real_velocity().z).length()


# ---------------------------------------------------------------- co-op, see scripts/net/shared_hunters.gd

## Does this phone's player stand before the eyes of the puppet, or make a sound?
func _notice() -> void:
	if can_see_player():
		SharedHunters.it.ask_for(self, global_position.distance_to(player.global_position))
	elif player.noise() > 0.0:
		hear(player.global_position, player.noise())


## Somebody else's player is before its eyes, far m away. May it go after him?
func lets_go(far: float) -> bool:
	if is_inf(far):
		return visits != null and visits.is_free()
	if away or still:
		return false
	if asleep or state in [State.SWING, State.SMASH, State.AMBUSH, State.HURT, State.FLEE]:
		return false
	return _unseen > FOLLOW_TIME or far < NEARER * global_position.distance_to(player.global_position)


## What the other phones need to show it.
func tell() -> Array:
	return [global_position, rotation.y, state, _flags(), _patrol_index]


func _flags() -> int:
	return (Flag.ASLEEP if asleep else 0) | (Flag.IGNORES if _ignoring > 0.0 else 0) | (Flag.AWAY if away else 0) | (Flag.STILL if still else 0) \
			| (Flag.FREE if visits and visits.is_free() else 0)


## A puppet, between two of the things its keeper has told.
func follow(from: Array, to: Array, part: float, delta: float) -> void:
	var here: Vector3 = from[0].lerp(to[0], part) if from[0].distance_to(to[0]) < JUMP else to[0]
	var went := here - global_position
	went.y = 0.0
	global_position = here
	rotation.y = lerp_angle(from[1], to[1], part)
	_told_speed = lerpf(_told_speed, went.length() / delta if went.length() < JUMP else 0.0, 1.0 - exp(-14.0 * delta))
	# Now it does as told, and passes nothing on.
	puppet = false
	_take(to if part > 0.5 else from)
	puppet = true


func _take(says: Array) -> void:
	var flags: int = says[3]
	if visits:
		visits.free_there = flags & Flag.FREE != 0
		var stands := flags & Flag.STILL != 0
		if (flags & Flag.AWAY != 0) != away or stands != still:
			still = stands
			_show_away(flags & Flag.AWAY != 0)
	if (flags & Flag.ASLEEP != 0) != asleep:
		sleep(not asleep)
	_ignoring = 1.0 if flags & Flag.IGNORES else 0.0
	_patrol_index = says[4]
	if says[2] != state:
		_enter(says[2])


## Everything the next keeper has to know.
func hand_over() -> Dictionary:
	return {"state": state, "wounds": wounds, "last": _last_known, "index": _patrol_index, "ignoring": _ignoring, "waited": _waited, "lured": _lured, "leads": _leads,
		"visits": visits.hand_over() if visits else {}}


## From now on it hunts here. It starts from where it was shown.
func take_over(from: Dictionary) -> void:
	puppet = false
	velocity = Vector3.ZERO
	_stuck = 0.0
	_door_wait = 0.0
	_unseen = INF
	if visits:
		visits.take_over(from.get("visits", {}))
	if from.is_empty():
		_ignoring = 0.0
		_resume_patrol()
		return
	if state != from.state:
		_enter(from.state)
	wounds = from.get("wounds", 0.0)
	_last_known = from.last
	_patrol_index = from.index
	_ignoring = from.ignoring
	_waited = from.waited
	_lured = from.lured
	_leads.assign(from.leads)
