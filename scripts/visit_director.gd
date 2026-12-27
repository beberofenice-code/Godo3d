class_name VisitDirector
extends Node
## Decides when Dr. Jose or the night nurse is there at all. Most of the time they are not:
##   AWAY: gone, and nothing is heard of them. Running and loud doors bring the next visit sooner, an alarm brings it at once.
##   FRIGHT: it stands behind him in the dark. When he turns round it lunges at him, and then it is gone. It does no harm.
##     Or his lamp flickers, and it stands far ahead of him. The lamp flickers again, and nobody is there.
##   SURVEY: it comes from where he does not look, looks about near him, and walks on for a little. This one can catch him.
##     While he hides it may stop in front of his hiding place, and listen.
##   LEAVE: it walks its round, and is gone as soon as nobody sees it.
## What the story needs still brings it, see Hunter.lure(): an alarm, the generator, the squeal of a gate.

enum Part { AWAY, FRIGHT, SURVEY, LEAVE }

## The next one comes no sooner than this after it has gone, however loud he is. An alarm does not wait.
const LEAST_AWAY := 20.0
const ALARM_BRINGS_IN := 3.0
## Sounds that carry this far count as an alarm, in m. Doors are not that loud.
const ALARM := 18.0
const DOOR := 14.0
const DOOR_SAVES := 10.0
## Running lets the time pass so many times as fast.
const RUNS := 10.0
const RUN_SPEEDS := 3.0

## Behind him, so far off in m and so far round from where he looks.
const BEHIND := Vector2(2.3, 3.6)
const BEHIND_ANGLE := Vector2(deg_to_rad(115.0), deg_to_rad(180.0))
## It waits for him to turn round. Then it makes a small sound, and waits once more.
const WAITS := 6.0
const WAITS_ON := 6.0
const LOSES_INTEREST := 9.0
const SHOWS_FOR := 0.6
## In m/s, and how near it comes. Only where nothing stands between them.
const LUNGES := 7.0
const LUNGES_TO := 0.95
const LAMP_OUT := 0.4
const TRIES := 6.0
## It is in his eyes: so near the middle of the picture, and no farther off, in m.
const SEEN_ANGLE := deg_to_rad(34.0)
const SEEN_FROM := 9.0
const IN_VIEW := deg_to_rad(62.0)
const FEAR := 0.85

## Ahead of him, in m, and how far to one side. Every second time, but not the first.
const FAR := Vector2(7.5, 13.0)
const FAR_ASIDE := deg_to_rad(9.0)
const FAR_OFTEN := 0.5
const FAR_STANDS := 1.5
const FLICKERS := 0.2
const FAR_FEAR := 0.6
const FAR_DB := -13.0

## How often it stops in front of his hiding place, if that is not too far to walk, in m.
const LISTENS_OFTEN := 0.65
const LISTENS_WITHIN := 26.0

## Where it turns up: a point of its round every so many m, that nobody looks at.
const POINTS_APART := 2.5
## In m to walk: to him, and to a place it is called to. He needs the time to hide.
const COMES_OVER := 12.0
const CALLED_OVER := 18.0
const TEAMMATES_SEE := 25.0
const LOOKS_AT := Vector2(6.5, 10.0)
## Too far off, it would come for nobody. In m to walk.
const TOO_FAR := 24.0
## Not always at the same corner: some m more or less do not matter.
const ANY_OF := 7.0
const TRIES_AGAIN := 6.0
## After a hunt it soon goes.
const AFTER_HUNT := 6.0

## The first missions are calm, the last are not: the times away and there are multiplied by these, from mission 1 to 10.
const AWAY_GROWS := Vector2(1.3, 0.65)
const STAYS_GROWS := Vector2(0.75, 1.3)
const MISSIONS := 10

## Of these, the time runs only while he is in there.
@export var home := AABB()
## In s: until the first visit, between two, and how long one lasts.
@export var first := Vector2(45.0, 65.0)
@export var aways := Vector2(55.0, 95.0)
@export var surveys := Vector2(22.0, 34.0)
## It turns up no nearer than this, and goes no nearer, in m.
@export var turns_up := 9.0
@export var goes := 6.0
## How many of the visits are only a fright. The first is, and never two in a row.
@export var frights := 0.4

var part := Part.AWAY
## The tests set it: it comes, and never goes.
var stays := false
## What its keeper says in co-op: it is away and has no business with his player.
var free_there := false

var _left := 0.0
var _since := 0.0
var _count := 0
var _was_fright := false
var _spot := Vector3.INF
var _trying := 0.0
var _plans_fright := false
var _shows := 0.0
var _lunges := false
var _stung := false
var _had_turn := false
var _far := false
var _listened := false

@onready var hunter: Hunter = get_parent()
@onready var _sting: AudioStreamPlayer = $Sting
@onready var _sting_db := _sting.volume_db


func _enter_tree() -> void:
	(get_parent() as Hunter).visits = self


## It is gone, and the time starts again.
func restart() -> void:
	if stays:
		return
	_spot = Vector3.INF
	_count = 0
	_was_fright = false
	hunter.go_away()
	_begin_away(first)


## For the tests that need it there.
func stay() -> void:
	stays = true
	part = Part.SURVEY
	hunter.still = false
	if hunter.away:
		hunter.turn_up(hunter.global_position, hunter.rotation.y)


## Something loud, while it is away.
func noticed(at: Vector3, carries: float) -> void:
	if carries >= ALARM:
		_spot = at
		_left = minf(_left, ALARM_BRINGS_IN)
		if part == Part.FRIGHT:
			_send_off(Vector2(ALARM_BRINGS_IN, ALARM_BRINGS_IN))
	elif carries >= DOOR:
		_hurry(DOOR_SAVES)


## It is called to this place, and has to be there now.
func bring(toward: Vector3) -> void:
	hunter.go_away()
	var at := _way_in(toward, _ways(toward), CALLED_OVER)
	hunter.turn_up(at, _facing(at, toward))
	_arrive()


## In co-op: another phone may have it.
func is_free() -> bool:
	return hunter.away and (_had_turn or not _is_home())


func hand_over() -> Dictionary:
	return {"part": part, "left": _left, "since": _since, "count": _count, "was": _was_fright, "spot": _spot}


func take_over(from: Dictionary) -> void:
	_had_turn = false
	_shows = 0.0
	if from.is_empty():
		part = Part.AWAY if hunter.away else Part.LEAVE
		_left = aways.x
		return
	part = from.part
	_left = from.left
	_since = from.since
	_count = from.count
	_was_fright = from.was
	_spot = from.spot


func _physics_process(delta: float) -> void:
	if stays or hunter.asleep:
		return
	if hunter.puppet:
		if hunter.away and free_there and _is_home():
			SharedHunters.it.ask_for(hunter, INF)
		return
	_since += delta
	if part != Part.AWAY and hunter.away:
		# A scene has put it away.
		_begin_away(aways)
	elif part == Part.AWAY and not hunter.away:
		_arrive()
	match part:
		Part.AWAY:
			_wait(delta)
		Part.FRIGHT:
			_frighten(delta)
		Part.SURVEY, Part.LEAVE:
			_survey(delta)


# ---------------------------------------------------------------- away

## It runs from him, see Hunter.hurt(). at_once: also before his eyes, in the dark of a flicker. True when it is gone.
func is_rid_of(at_once: bool) -> bool:
	if is_seen(hunter.global_position):
		if not at_once:
			return false
		hunter.player.lamp.go_out(LAMP_OUT)
	_send_off(aways * Hunter.AWAY_LONGER)
	return true


func _begin_away(seconds: Vector2) -> void:
	part = Part.AWAY
	_left = randf_range(seconds.x, seconds.y) * Difficulty.of("away") * lerpf(AWAY_GROWS.x, AWAY_GROWS.y, growth())
	_since = 0.0
	_trying = 0.0


## How far the story is, from 0 to 1. A quarantine shift has no missions.
func growth() -> float:
	var mission := hunter.player.hud.goal.mission if hunter.player and hunter.player.is_node_ready() else 1
	return clampf(float(mission - 1) / (MISSIONS - 1), 0.0, 1.0) if mission else 0.5


func _send_off(seconds: Vector2) -> void:
	hunter.go_away()
	_had_turn = true
	_begin_away(seconds)


func _hurry(seconds: float) -> void:
	if _since + _left > LEAST_AWAY:
		_left = maxf(_left - seconds, maxf(0.0, LEAST_AWAY - _since))


func _is_home() -> bool:
	var at := hunter.player.global_position
	return home.has_point(at) and Yard.how_far_out(at) == 0.0 and not hunter.player.is_down()


func _wait(delta: float) -> void:
	var player := hunter.player
	if FirstSteps.is_on or not _is_home() or not hunter.may_visit() or player.is_away() and player.hidden_in == null:
		return
	_left -= delta
	if player.noise() >= RUNS:
		_hurry(delta * (RUN_SPEEDS - 1.0))
	if _left > 0.0:
		return
	if _spot != Vector3.INF:
		var there: Array[Vector3] = [_spot]
		_spot = Vector3.INF
		hunter.lure(there)
		return
	if _trying == 0.0:
		_plans_fright = not _was_fright and (_count == 0 or randf() < frights)
		_far = _count > 0 and randf() < FAR_OFTEN
	_trying += delta
	if _plans_fright and _trying < TRIES and player.puzzle == null and player.hidden_in == null:
		# No room for the one: then the other.
		if _try_far() if _far and _trying < TRIES * 0.5 else _try_fright():
			_count += 1
			_was_fright = true
		return
	_come_to_see()


# ---------------------------------------------------------------- behind him

func _try_fright() -> bool:
	var player := hunter.player
	var eye := player.head.global_position
	var angle := randf_range(BEHIND_ANGLE.x, BEHIND_ANGLE.y) * (1.0 if randf() < 0.5 else -1.0)
	var at := _on_floor(player.global_position - player.global_basis.z.rotated(Vector3.UP, angle) * randf_range(BEHIND.x, BEHIND.y))
	if at == Vector3.INF or at.distance_to(player.global_position) < BEHIND.x - 0.4 or is_seen(at) or not hunter._clear(eye, at + Vector3.UP * 1.6) or not _fits(at):
		return false
	# Rather where nothing stands between them.
	if _trying < TRIES * 0.6 and not _straight(at, player.global_position):
		return false
	_far = false
	hunter.still = true
	hunter.turn_up(at, _facing(at, player.global_position))
	part = Part.FRIGHT
	_since = 0.0
	_left = WAITS
	_shows = 0.0
	return true


## As far down the hall as he can see it.
func _try_far() -> bool:
	var player := hunter.player
	var eye := player.head.global_position
	if absf(player.head.rotation.x) > 0.35:
		return false
	var way := -player.global_basis.z.rotated(Vector3.UP, randf_range(-FAR_ASIDE, FAR_ASIDE))
	var far := FAR.y
	while far >= FAR.x:
		var at := _on_floor(player.global_position + way * far)
		if at != Vector3.INF and hunter._clear(eye, at + Vector3.UP * 1.7) and hunter._clear(eye, at + Vector3.UP * 0.6) and _fits(at):
			player.lamp.go_out(FLICKERS)
			hunter.still = true
			hunter.turn_up(at, _facing(at, player.global_position))
			part = Part.FRIGHT
			_since = 0.0
			_left = FAR_STANDS
			_shows = 0.0
			_sting.volume_db = FAR_DB
			_sting.play()
			player.heart.fear = maxf(player.heart.fear, FAR_FEAR)
			return true
		far -= 0.5
	return false


## It only stands there. In the dark of the second flicker it goes.
func _stand_far(delta: float) -> void:
	var player := hunter.player
	hunter.rotation.y = _facing(hunter.global_position, player.global_position)
	var before := _left
	_left -= delta
	if before > FLICKERS * 0.6 and _left <= FLICKERS * 0.6 or player.is_away():
		player.lamp.go_out(FLICKERS)
	if _left <= 0.0 or player.is_away() or hunter._flat_distance(player.global_position) < FAR.x * 0.5:
		_send_off(aways)


func _frighten(delta: float) -> void:
	if _far:
		_stand_far(delta)
		return
	var player := hunter.player
	hunter.rotation.y = _facing(hunter.global_position, player.global_position)
	if _shows > 0.0:
		_shows -= delta
		var gap := hunter._flat_distance(player.global_position)
		if _lunges and gap > LUNGES_TO:
			var at := hunter.global_position
			hunter.global_position = at.move_toward(Vector3(player.global_position.x, at.y, player.global_position.z), minf(LUNGES * delta, gap - LUNGES_TO))
		if _shows <= 0.0:
			player.lamp.go_out(LAMP_OUT)
			_send_off(aways)
		return
	if _in_his_eyes():
		_shows = SHOWS_FOR
		_lunges = _straight(hunter.global_position, player.global_position, 0.5)
		hunter.show_face()
		_scare()
		return
	var far := hunter._flat_distance(player.global_position)
	if player.is_away() or far > LOSES_INTEREST or far < 1.0:
		_send_off(aways * 0.5)
		return
	_left -= delta
	if _left <= 0.0:
		if _since < WAITS + 0.1:
			_left = WAITS_ON
			hunter.make_him_turn()
		elif not is_seen(hunter.global_position):
			_send_off(aways * 0.5)


func _in_his_eyes() -> bool:
	var eye := hunter.player.head.global_position
	var face := hunter.global_position + Vector3.UP * 1.6
	return not hunter.player.is_away() and eye.distance_to(face) < SEEN_FROM and (-hunter.player.head.global_basis.z).angle_to(face - eye) < SEEN_ANGLE \
			and hunter._clear(eye, face)


func _scare() -> void:
	var player := hunter.player
	_stung = true
	_sting.volume_db = _sting_db
	_sting.play()
	player.startle(FEAR)


# ---------------------------------------------------------------- a look round

func _come_to_see() -> void:
	var player := hunter.player
	var far := _ways(player.global_position)
	var here := far.keys().filter(func(at: Vector3) -> bool: return far[at] < TOO_FAR)
	var at := _way_in(player.global_position, far, COMES_OVER)
	if here.is_empty() or is_seen(at) or at.distance_to(player.global_position) < turns_up * 0.6:
		_left = TRIES_AGAIN
		_trying = 0.0
		return
	hunter.turn_up(at, _facing(at, player.global_position))
	_arrive()
	_count += 1
	_was_fright = false
	var near: Array[Vector3] = []
	for wanted: float in [LOOKS_AT.x, LOOKS_AT.y]:
		here.sort_custom(func(a: Vector3, b: Vector3) -> bool:
			return absf(far[a] - wanted) < absf(far[b] - wanted))
		if not near.has(here[0]):
			near.append(here[0])
	hunter.look_round(near)


func _arrive() -> void:
	part = Part.SURVEY
	_since = 0.0
	_left = randf_range(surveys.x, surveys.y) * Difficulty.of("stays") * lerpf(STAYS_GROWS.x, STAYS_GROWS.y, growth())
	_stung = false
	_listened = false


func _survey(delta: float) -> void:
	_left -= delta
	if not _stung and hunter.state != Hunter.State.HUNT and _in_his_eyes():
		_scare()
	var place := hunter.player.hidden_in
	if place and not _listened and (hunter.state == Hunter.State.PATROL or hunter.state == Hunter.State.SEARCH and hunter._leads.is_empty()):
		_listened = true
		if randf() < LISTENS_OFTEN and _way(hunter.global_position, place.outside.global_position) < LISTENS_WITHIN:
			part = Part.SURVEY
			_left = maxf(_left, LISTENS_WITHIN)
			hunter.listen_at(place)
	if hunter.state in [Hunter.State.HUNT, Hunter.State.SWING, Hunter.State.HURT, Hunter.State.FLEE]:
		part = Part.SURVEY
		_left = AFTER_HUNT
	elif _left <= 0.0 and hunter.state == Hunter.State.PATROL and hunter.may_go():
		if part != Part.LEAVE:
			part = Part.LEAVE
			hunter.walk_off()
		if hunter.global_position.distance_to(hunter.player.global_position) > goes and not is_seen(hunter.global_position):
			_send_off(aways)


# ---------------------------------------------------------------- where

## Could anybody see it there?
func is_seen(at: Vector3) -> bool:
	var player := hunter.player
	var eye := player.head.global_position
	var parts: Array[Vector3] = [at + Vector3.UP * 0.9, at + Vector3.UP * 1.8]
	for spot in parts:
		if (-player.head.global_basis.z).angle_to(spot - eye) < IN_VIEW and hunter._clear(eye, spot):
			return true
	for mate in Team.others():
		if mate.global_position.distance_to(at) < TEAMMATES_SEE and hunter._clear(mate.global_position + Vector3.UP * 1.5, parts[1]):
			return true
	return false


## The point of its round that is about so far from a place, far enough from everybody and not in view. far: see _ways().
func _way_in(toward: Vector3, far: Dictionary[Vector3, float], wanted: float) -> Vector3:
	var best := hunter.global_position
	var least := INF
	for at in far:
		var near := at.distance_to(hunter.player.global_position)
		for mate in Team.others():
			near = minf(near, mate.global_position.distance_to(at))
		# Too near is worse than in view, and both are worse than far.
		var cost := randf() * ANY_OF + minf(absf(far[at] - wanted), 100.0 + toward.distance_to(at)) + (200.0 + (turns_up - near) * 20.0 if near < turns_up else 0.0) + (150.0 if is_seen(at) else 0.0)
		if cost < least:
			least = cost
			best = at
	return best


## The points of its round, and how far each is from a place, in m to walk.
func _ways(from: Vector3) -> Dictionary[Vector3, float]:
	var far: Dictionary[Vector3, float] = {}
	for at in _points():
		far[at] = _way(from, at)
	return far


func _points() -> Array[Vector3]:
	var round := hunter.comes_from()
	var all: Array[Vector3] = []
	for i in round.size():
		var from := round[i]
		var to := round[(i + 1) % round.size()]
		var steps := maxi(1, ceili(from.distance_to(to) / POINTS_APART))
		for step in steps:
			var at := _on_floor(from.lerp(to, float(step) / steps))
			if at != Vector3.INF and not all.has(at):
				all.append(at)
	return all


## The place on its floor that it can stand on, or INF.
func _on_floor(at: Vector3) -> Vector3:
	var map := hunter.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return Vector3.INF
	var spot := NavigationServer3D.map_get_closest_point(map, at)
	return spot if Vector2(spot.x - at.x, spot.z - at.z).length() < 0.4 and absf(spot.y - at.y) < 0.6 else Vector3.INF


## Is there room for its body? If not, a wall pushes it aside, and he turns round and sees only the screen beside it.
func _fits(at: Vector3) -> bool:
	var body: CollisionShape3D = hunter.get_node("Collision")
	var asks := PhysicsShapeQueryParameters3D.new()
	asks.shape = body.shape
	# The floor is no wall, and the places it can walk on lie a little lower than it.
	asks.transform = Transform3D(hunter.global_basis, at + Vector3.UP * 0.25) * body.transform
	asks.collision_mask = 1
	return hunter.get_world_3d().direct_space_state.intersect_shape(asks, 1).is_empty()


## In m to walk, INF if it cannot get there.
func _way(from: Vector3, to: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(hunter.get_world_3d().navigation_map, from, to, true, hunter._agent.navigation_layers)
	if path.is_empty() or path[-1].distance_to(to) > 1.0:
		return INF
	var far := from.distance_to(path[0])
	for i in range(1, path.size()):
		far += path[i].distance_to(path[i - 1])
	return far


## detour: so many m longer is still straight.
func _straight(from: Vector3, to: Vector3, detour := 0.25) -> bool:
	return _way(from, to) < from.distance_to(to) + detour


func _facing(from: Vector3, to: Vector3) -> float:
	return atan2(from.x - to.x, from.z - to.z)
