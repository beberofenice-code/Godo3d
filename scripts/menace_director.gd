class_name MenaceDirector
extends Node
## Decides when the stalker is out, sheet docs/sketches/characters/04_monster_symbiote_stalker.svg, part C:
##   RETREAT, 35 to 45 s: it is gone. Only something in the pipes.
##   WARNING, 8 s: black drops fall near him, then along the way to the hole it will use. After 4 s the radio hisses.
##   STALK, 15 to 25 s: it is out, and goes its round. The nearer it is, the louder the radio.
##     From the ceiling it may creep over his head first, and drips before his feet: look up (stalker.gd, State.AMBUSH).
##     Or it lies flat on a dark wall for 40 to 60 s, and the radio is silent until he is near.
##   HUNT: it has seen him. Over after 8 s without seeing him, but not while it hacks at the pews, or 25 s at the most.
## Then it leaves, and the time starts again once it is gone.
##
## A wrong answer in the chapel calls it. In the first 30 s of its retreat it only marks the spot. After that, it comes.

enum Part { RETREAT, WARNING, STALK, HUNT }

const RETREATS := Vector2(35.0, 45.0)
const STALKS := Vector2(15.0, 25.0)
const HUNTS_MOST := 25.0
## How many of its visits it spends on a wall: never the first, never two in a row, never where the lights are on.
const LIES := 0.45
const LIES_FOR := Vector2(40.0, 60.0)
## How far from him it lies, in m along the floor.
const LIES_AWAY := Vector2(4.0, 18.0)
const LOSES_HIM := 8.0
const DRIPS_FOR := 4.0
const WARNS_FOR := 8.0
## It does not come out where he looks, but waits no longer than this for him to look away.
const WAITS_UNSEEN := 4.0
## On the way into the west wing he always has this long.
const LETS_HIM_IN := 12.0
const ONLY_MARKS := 30.0
## He has been on another floor for this long: it is gone, and starts over.
const FORGETS := 2.0

## Not nearer to him than this, in m along the floor, does it come out.
const COMES_OUT := 7.0
const IN_VIEW := deg_to_rad(62.0)

## The west wing with chapel and cell, up to the bars.
const HAUNTS := AABB(Vector3(-32.2, 7.0, -15.4), Vector3(26.1, 5.0, 15.4))

## In s and m.
const DROP_EVERY := 0.8
const HANGS_DROP_EVERY := 1.1
const OVER_HIM_DROP_EVERY := 0.55
const DROPS_AHEAD := 2.2
const DROPS_APART := 1.8
const GRAVITY := 9.8
const STAIN_LASTS := 14.0

const HISS_DB := -34.0
const NEAR_DB := -7.0
const HEARD_FROM := 22.0
const LOUDEST_AT := 4.0
## The same while it lies on a wall: a faint crackle.
const LIES_HEARD_FROM := 6.0
const LIES_HISS := 0.25
const PIPES_EVERY := Vector2(9.0, 16.0)

const RADIO := "[146.52 MHz · STATIC]"
const FIRST_TIME := "Black drops, and your radio hisses. Something is in the ceiling. Get behind a door."

const ORDERS := ["alarm", "show_drop"]

@export var player: Player
@export var gate: SlidingGate
## Joins the walk maps on both sides of the gate.
@export var gate_link: NavigationLink3D
## The first of the stalker's holes are over the west wing. It comes out of these only.
@export var west_holes := 6
## What feeds the lamps up there.
@export var grid: PowerGrid
## Points on the floor before dark walls that are flat, solid and empty.
@export var walls := PackedVector3Array()

var part := Part.RETREAT
## How loud the radio hisses, from 0 to 1.
var hiss := 0.0
## He has been told what it means.
var told := false
## See LIES. The tests change it.
var lies := LIES

var _since := 0.0
var _left := 0.0
var _away := 0.0
var _was_in := false
## Where a wrong answer was, or INF.
var _spot := Vector3.INF
var _hole := Vector3.ZERO
## This time it comes onto a wall. The last time it did.
var _on_wall := false
var _was_on_wall := false
var _wall := Vector3.ZERO
var _way := PackedVector3Array()
var _next_drop := 0.0
var _dropped := 0
var _next_pipes := 0.0
var _falling: Array[Dictionary] = []
var _stains_at := 0
var _stain_age: Array[float] = []

@onready var stalker: Stalker = get_parent()
@onready var _drops: Array[Node] = $Drops.get_children()
@onready var _stains: Array[Node] = $Stains.get_children()
@onready var _radio: AudioStreamPlayer = $Radio
@onready var _plop: AudioStreamPlayer3D = $Plop
@onready var _pipes: AudioStreamPlayer3D = $Pipes


func _ready() -> void:
	var noise: AudioStreamWAV = _radio.stream
	noise.loop_mode = AudioStreamWAV.LOOP_FORWARD
	noise.loop_end = int(noise.get_length() * noise.mix_rate)
	_stain_age.resize(_stains.size())
	_stain_age.fill(INF)
	_begin(Part.RETREAT)


func save_state() -> Dictionary:
	return {"told": told}


func load_state(state: Dictionary) -> void:
	told = state.get("told") == true


## It is gone, and has just gone.
func restart() -> void:
	if stalker.puppet:
		return
	stalker.vanish()
	_spot = Vector3.INF
	_was_in = false
	_begin(Part.RETREAT)


## Somebody was loud where it matters: a wrong answer in the chapel.
func alarm(at: Vector3) -> void:
	if stalker.puppet:
		if not SharedWorld.applying:
			SharedWorld.tell(self, "alarm", [at])
		return
	if not SharedWorld.applying and at.distance_to(stalker.global_position if stalker.is_out() else player.global_position) > Puzzle.ALARM_CARRIES:
		return
	match part:
		Part.RETREAT:
			_spot = at
			if not stalker.is_out() and _since > ONLY_MARKS:
				_begin(Part.WARNING)
		Part.WARNING:
			_spot = at
		Part.STALK:
			stalker.peel_off()
			var places: Array[Vector3] = [stalker.door_of(at)]
			stalker.lure(places)


## Its keeper's player is on another floor.
func nobody_is_here() -> bool:
	return _away > 0.0


## On the phones that only show it.
func show_part(next: Part) -> void:
	if next != part:
		part = next
		_since = 0.0


func hand_over() -> Dictionary:
	return {"part": part, "since": _since, "left": _left, "spot": _spot, "hole": _hole, "wall": _wall, "on_wall": _on_wall, "was_on_wall": _was_on_wall}


func take_over(from: Dictionary) -> void:
	part = from.part
	_since = from.since
	_left = from.left
	_spot = from.spot
	_hole = from.hole
	_wall = from.wall
	_on_wall = from.on_wall
	_was_on_wall = from.was_on_wall
	_was_in = false
	_next_drop = 0.0
	_way = PackedVector3Array()


func _physics_process(delta: float) -> void:
	if gate_link.enabled != gate.is_open:
		gate_link.enabled = gate.is_open
	_let_fall(delta)
	_away = _away + delta if absf(player.global_position.y - stalker.global_position.y) > Hunter.OTHER_FLOOR else 0.0
	if _away > 0.0:
		_set_hiss(0.0, delta)
		if not stalker.puppet and _away > FORGETS and (part != Part.RETREAT or stalker.is_out()):
			restart()
		return
	_since += delta
	if stalker.puppet:
		stalker.is_wanted()
		_set_hiss(_wanted_hiss(), delta)
		return
	match part:
		Part.RETREAT:
			_retreat(delta)
		Part.WARNING:
			_warn(delta)
		Part.STALK:
			_left -= delta
			if stalker.state == Hunter.State.HUNT:
				_begin(Part.HUNT)
			elif _left <= 0.0 and stalker.state != Hunter.State.LISTEN and stalker.state != Hunter.State.AMBUSH \
					and not (stalker.on == Stalker.On.FLAT and _sees_wall(_wall)):
				_send_away()
		Part.HUNT:
			if stalker.leaving or stalker.state != Hunter.State.SWING and (_since > HUNTS_MOST or stalker.unseen_for() > LOSES_HIM and stalker.state != Hunter.State.SMASH):
				_send_away()
	if stalker.on == Stalker.On.CEILING:
		_next_drop -= delta
		if stalker.hangs_over_him():
			_next_drop = minf(_next_drop, OVER_HIM_DROP_EVERY)
		if _next_drop <= 0.0:
			_next_drop = HANGS_DROP_EVERY * randf_range(0.7, 1.3)
			_drop_from(_before_his_eyes() if stalker.hangs_over_him() else stalker.place() + Vector3.DOWN * 0.7)
	_set_hiss(_wanted_hiss(), delta)


func _begin(next: Part) -> void:
	part = next
	_since = 0.0
	match part:
		Part.RETREAT:
			_left = randf_range(RETREATS.x, RETREATS.y) * Difficulty.of("away")
			_next_pipes = randf_range(PIPES_EVERY.x, PIPES_EVERY.y)
		Part.WARNING:
			_on_wall = told and not _was_on_wall and _spot == Vector3.INF and not grid.is_on("3F") and randf() < lies and _choose_wall()
			if not _on_wall:
				_choose_hole()
			_next_drop = 0.0
			_dropped = 0
		Part.STALK:
			_was_on_wall = _on_wall
			_left = randf_range(LIES_FOR.x, LIES_FOR.y) if _on_wall else randf_range(STALKS.x, STALKS.y) * Difficulty.of("stays")
			_spot = Vector3.INF


func _send_away() -> void:
	stalker.leave()
	_begin(Part.RETREAT)


## He has hurt it badly. It stays away longer than otherwise.
func drive_off() -> void:
	_send_away()
	_left *= Hunter.AWAY_LONGER


func _retreat(delta: float) -> void:
	if stalker.is_out():
		# Not gone yet.
		_since = 0.0
		return
	var is_in := HAUNTS.has_point(player.global_position)
	if is_in and not _was_in:
		_left = maxf(_left, LETS_HIM_IN)
	_was_in = is_in
	_left -= delta
	_next_pipes -= delta
	if _next_pipes <= 0.0:
		_next_pipes = randf_range(PIPES_EVERY.x, PIPES_EVERY.y)
		_pipes.global_position = player.global_position + Vector3(randf_range(-7, 7), 4.0, randf_range(-7, 7))
		_pipes.pitch_scale = randf_range(0.7, 0.95)
		_pipes.play()
	if _left <= 0.0 and is_in or _spot != Vector3.INF and _since > ONLY_MARKS:
		_begin(Part.WARNING)


func _warn(delta: float) -> void:
	_next_drop -= delta
	if _next_drop <= 0.0:
		_next_drop = DROP_EVERY * randf_range(0.8, 1.2)
		_drip()
	if _since - delta < DRIPS_FOR and _since >= DRIPS_FOR:
		Settings.buzz(40)
		if told:
			player.hud.show_subtitle(RADIO)
		else:
			told = true
			player.hud.show_message(FIRST_TIME)
	if _since < WARNS_FOR:
		return
	if _on_wall:
		_on_wall = _spot == Vector3.INF and (not _sees_wall(_wall) or _choose_wall()) and stalker.lie_in_wait(_wall)
		if _on_wall:
			_begin(Part.STALK)
			return
		_choose_hole()
	if _sees(_hole):
		if _since < WARNS_FOR + WAITS_UNSEEN:
			_choose_hole()
			if _sees(_hole):
				return
	stalker.come_out(_hole, _prey())
	_begin(Part.STALK)


## What it is after: the spot of the wrong answer, or him. As far as it can get.
func _prey() -> Vector3:
	return stalker.door_of(_spot if _spot != Vector3.INF else player.global_position)


## The nearest hole that is far enough from him and that he does not look at.
func _choose_hole() -> void:
	var from := stalker.door_of(player.global_position)
	var best := INF
	for i in west_holes:
		var hole := stalker.holes[i]
		var far := stalker.way_length(from, hole)
		if far == INF:
			far = from.distance_to(hole)
		# Too near is worse than in view, and both are worse than far.
		var cost := far + (100.0 + (COMES_OUT - far) * 10.0 if far < COMES_OUT else 0.0) + (60.0 if _sees(hole) else 0.0)
		if cost < best:
			best = cost
			_hole = hole
	_way = NavigationServer3D.map_get_path(stalker.get_world_3d().navigation_map, from, _hole, true, 4)


## A wall near him that he does not look at now. False when there is none.
func _choose_wall() -> bool:
	var from := stalker.door_of(player.global_position)
	var good: Array[Vector3] = []
	for wall in walls:
		var far := stalker.way_length(from, wall)
		if far > LIES_AWAY.x and far < LIES_AWAY.y and not _sees_wall(wall):
			good.append(wall)
	if good.is_empty():
		return false
	_wall = good.pick_random()
	_way = NavigationServer3D.map_get_path(stalker.get_world_3d().navigation_map, from, _wall, true, 4)
	return true


func _sees_wall(wall: Vector3) -> bool:
	var eye := player.head.global_position
	var at := wall + Vector3.UP * Stalker.PATCH_HEIGHT
	return (-player.head.global_basis.z).angle_to(at - eye) < IN_VIEW and stalker._clear(eye, at)


## Could he see it come out here?
func _sees(hole: Vector3) -> bool:
	var eye := player.head.global_position
	var at := hole + Vector3.UP * 2.6
	return (-player.head.global_basis.z).angle_to(at - eye) < IN_VIEW and stalker._clear(eye, at)


# ---------------------------------------------------------------- drops

## The first two in front of him, the others on the way to the hole.
func _drip() -> void:
	_dropped += 1
	if _dropped > 2:
		var at := _along_way(DROPS_AHEAD + DROPS_APART * (_dropped - 2))
		if at != Vector3.INF:
			_drop_from(at + Vector3.UP * 1.5)
			return
	var eye := player.head.global_position
	var ahead := -player.global_basis.z.rotated(Vector3.UP, randf_range(-0.45, 0.45))
	for far: float in [DROPS_AHEAD, 1.4, 0.9]:
		if stalker._clear(eye, eye + ahead * (far + 0.2)):
			_drop_from(eye + ahead * far)
			return


func _before_his_eyes() -> Vector3:
	return player.head.global_position + Vector3.UP * 0.6 - player.global_basis.z.rotated(Vector3.UP, randf_range(-0.5, 0.5)) * randf_range(0.6, 0.9)


func _along_way(far: float) -> Vector3:
	for i in range(1, _way.size()):
		var step := _way[i].distance_to(_way[i - 1])
		if far <= step:
			return _way[i - 1].lerp(_way[i], far / step)
		far -= step
	return Vector3.INF


## From the ceiling over this point to the floor under it.
func _drop_from(at: Vector3) -> void:
	var top := stalker._ray(at, at + Vector3.UP * 4.0)
	var ground := stalker._ray(at, at + Vector3.DOWN * 5.0)
	if top.is_empty() or ground.is_empty() or _falling.size() >= _drops.size():
		return
	# What hangs there drips from where it is.
	var from: float = at.y if stalker.on == Stalker.On.CEILING else top.position.y
	var used := _falling.map(func(drop: Dictionary) -> Node3D: return drop.node)
	for drop: Node3D in _drops:
		if not drop in used:
			_falling.append({"node": drop, "y": from, "speed": 0.0, "to": ground.position})
			drop.global_position = Vector3(at.x, from, at.z)
			drop.visible = true
			SharedWorld.tell(self, "show_drop", [at])
			return


## In co-op, for a teammate.
func show_drop(at: Vector3) -> void:
	_drop_from(at)


func _let_fall(delta: float) -> void:
	for drop: Node3D in _drops:
		# In sight until now, for scripts/warm_up.gd.
		if drop.visible and not _falling.any(func(one: Dictionary) -> bool: return one.node == drop):
			drop.visible = false
	for drop: Dictionary in _falling.duplicate():
		drop.speed += GRAVITY * delta
		drop.y -= drop.speed * delta
		(drop.node as Node3D).global_position.y = drop.y
		if drop.y <= drop.to.y:
			_falling.erase(drop)
			(drop.node as Node3D).visible = false
			_stain(drop.to)
	for i in _stains.size():
		var stain: Node3D = _stains[i]
		_stain_age[i] += delta
		var there := _stain_age[i] < STAIN_LASTS
		if stain.visible != there:
			stain.visible = there
		if there:
			# It spreads at once, and dries up at the end.
			var size := smoothstep(0.0, 0.12, _stain_age[i]) * smoothstep(STAIN_LASTS, STAIN_LASTS - 3.0, _stain_age[i])
			stain.scale = Vector3(maxf(size, 0.01), 1.0, maxf(size, 0.01))


func _stain(at: Vector3) -> void:
	var stain: Node3D = _stains[_stains_at]
	_stain_age[_stains_at] = 0.0
	stain.global_position = at + Vector3.UP * (0.006 + 0.0006 * _stains_at)
	stain.rotation.y = randf() * TAU
	_stains_at = (_stains_at + 1) % _stains.size()
	_plop.global_position = at
	_plop.pitch_scale = randf_range(0.8, 1.1)
	_plop.play()


# ---------------------------------------------------------------- the radio

func _wanted_hiss() -> float:
	if part == Part.WARNING:
		return 0.35 * clampf((_since - DRIPS_FOR) / 1.5, 0.0, 1.0)
	if part == Part.HUNT:
		return 1.0
	if stalker.on == Stalker.On.FLAT:
		var near := inverse_lerp(LIES_HEARD_FROM, Stalker.STANDS_NEAR, stalker.global_position.distance_to(player.global_position))
		return 1.0 if stalker.swollen > 0.0 else LIES_HISS * clampf(near, 0.0, 1.0)
	if part == Part.STALK or stalker.is_out():
		return lerpf(0.35, 0.9, clampf(inverse_lerp(HEARD_FROM, LOUDEST_AT, stalker.global_position.distance_to(player.global_position)), 0.0, 1.0))
	return 0.0


func _set_hiss(to: float, delta: float) -> void:
	hiss = move_toward(hiss, to, delta * 0.8)
	if hiss > 0.0:
		_radio.volume_db = lerpf(HISS_DB, NEAR_DB, sqrt(hiss))
		if not _radio.playing:
			_radio.play()
	elif _radio.playing:
		_radio.stop()
