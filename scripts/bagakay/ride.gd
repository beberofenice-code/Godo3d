class_name Ride
extends TownPart
## Mission 30: the driver gets his jeepney, now that nobody sits in its hood. He backs up to the church, they all get in, and
## out it goes through Main Street. It rings at every door they pass. Then they are at the gate, and it is quiet, and it rings
## once more: in the jeepney.

signal over

const ORDERS := ["come", "halt", "set_off"]

enum Stage { BEFORE, WAITS, BACKS, BOARD, RIDES, DONE }

const COMES_FROM := Vector3(-21.6, 0, 3.0)
const STOPS_AT := Vector3(-21.6, 0, -20.0)
const COMES_AFTER := 12.0
const BACKS_AT := 4.6
const KEEPS_OFF := 3.6
## Behind it, where they get in.
const BACK := Vector3(0, 0, 3.3)
const GETS_IN := 1.5
## Whoever has not found the way by then is in it anyway, in s.
const LATEST := 16.0
## Nobody is left behind.
const ALL_NEAR := 9.0
const BENCH := 0.62
const SITS := 0.50
const FIRST := -0.05
const NEXT := 0.62
const WHEEL := Transform3D(Basis(), Vector3(-0.42, 0.36, -0.42))
const WAY: Array[Vector3] = [STOPS_AT, Vector3(-21.6, 0, -6.5), Vector3(-15.5, 0, -2.4), Vector3(-6, 0, -1.6), Vector3(4, 0, 0.6), Vector3(12.8, 0, 2.5), Vector3(23, 0, 1.0), Vector3(36, 0, -0.4), Vector3(48.5, 0, -1.6), Vector3(58.0, 0, 0)]
const SPEED := 6.2
const GATHERS := 2.2
## He hangs on behind, and looks back until here, 0 to 1. Then he looks in.
const EYE := Vector3(0.12, 1.78, 2.95)
const LOOKS_BACK := 0.50
const RINGS := 0.93
const RINGS_EVERY := 1.7
## Those who stand at the street and only look.
const WATCH: Array[Vector3] = [Vector3(-25.5, 0, -3.0), Vector3(-9.5, 0, 3.6), Vector3(0.5, 0, 3.4), Vector3(17.0, 0, -3.2)]

var stage := Stage.BEFORE
var jeepney: Node3D
var driven := 0.0
var aboard: Array[Survivor] = []

var _since := 0.0
var _curve := Curve3D.new()
var _speed := 0.0
var _eye: Camera3D
var _engine := AudioStreamPlayer3D.new()
var _until_ring := 1.0
var _turns := 0.0
var _has_rung := false
var _body: AnimatableBody3D


func _riders() -> Array[Survivor]:
	var all: Array[Survivor] = []
	for one: Array in Church.COMING:
		if one[0] != "Driver":
			all.append(_level.someone(one[0]))
	all.append(_level.someone(Church.HER))
	return all


func lay_out() -> void:
	_engine.stream = preload("res://assets/sounds/engine_loop.wav")
	_engine.bus = &"SFX"
	_engine.unit_size = 7.0
	_engine.max_distance = 70.0
	add_child(_engine)
	for i in WAY.size():
		var along := ((WAY[mini(i + 1, WAY.size() - 1)] - WAY[maxi(i - 1, 0)]) * 0.17)
		_curve.add_point(WAY[i], -along, along)


func begin() -> void:
	stage = Stage.WAITS
	_since = 0.0
	player.wounds.deadly = false
	# Whatever is still out there has lost her, and stands, and does not know what for.
	for title: String in Bagakay.PARTS:
		for one in (_level.part(title) as TownPart).guests:
			if not one.dead:
				one.go_away()
	var door := _level.door("Church")
	door.holds_them = false
	door.opens_by_hand = false
	door.locked_message = ""
	if not door.is_open:
		door.open()
	_level.doorbell.is_silent = true
	var driver := _level.someone("Driver")
	driver.stand_up(player)
	driver.run_along(NavigationServer3D.map_get_path(get_world_3d().navigation_map, driver.global_position, Vector3(-23, 0, -16), true))
	_level.talk(["The driver: \"Nobody sits in my jeepney now. If it starts for anybody, it starts for me!\"",
		"The teacher: \"Is it over?\"", "The storekeeper: \"Listen. No bell. For the first time in days, no bell.\""])
	_level.checkpoint("the church")


func _physics_process(delta: float) -> void:
	_since += delta
	match stage:
		Stage.WAITS:
			var driver := _level.someone("Driver")
			if driver.state != Survivor.State.GONE and (driver.global_position.x > -27.5 or _since > COMES_AFTER - 1.0):
				driver.be_gone()
			if _since > COMES_AFTER:
				SharedWorld.agree(self, "come")
		Stage.BACKS:
			_back_up(delta)
		Stage.BOARD:
			_board()
		Stage.RIDES, Stage.DONE:
			_drive(delta)


# ---------------------------------------------------------------- it comes

func come() -> void:
	if stage != Stage.WAITS:
		return
	stage = Stage.BACKS
	jeepney = (_level.part("Taken") as Taken).give_jeepney()
	jeepney.global_transform = Transform3D(Basis(Vector3.UP, PI), COMES_FROM)
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 2.1, 4.9)
	shape.shape = box
	shape.position = Vector3(0, 1.0, 0.1)
	_body.add_child(shape)
	jeepney.add_child(_body)
	_put_in(_level.someone("Driver"), WHEEL)
	_engine.play()
	Sounds.at(self, "engine_start", COMES_FROM, 0.0, 70.0)


func _back_up(delta: float) -> void:
	_engine.global_position = jeepney.global_position
	var left := jeepney.global_position.z - STOPS_AT.z
	if _level.any_in(_is_behind):
		return
	jeepney.global_position.z -= minf(left, clampf(left * 0.9 + 0.3, 0.0, BACKS_AT) * delta)
	if left <= 0.02:
		SharedWorld.agree(self, "halt")


func _is_behind(at: Vector3) -> bool:
	var behind := jeepney.to_local(at)
	return absf(behind.x) < 1.6 and behind.z > 0.0 and behind.z < 2.6 + KEEPS_OFF


func halt() -> void:
	jeepney.global_position = STOPS_AT
	stage = Stage.BOARD
	_since = 0.0
	Sounds.at(self, "jeep_calls", jeepney.global_position, 4.0, 80.0)
	_level.talk(["The driver: \"Get in! All of you! GET IN!\""])
	var map := get_world_3d().navigation_map
	var all := _riders()
	for i in all.size():
		var who := all[i]
		who.stand_up(player)
		who.go_along(NavigationServer3D.map_get_path(map, who.global_position, jeepney.global_transform * BACK, true), player)
		_put_in_later(who, i)
	spot(jeepney.global_transform * Vector3(0, 1.2, 2.7), Vector3(2.0, 1.8, 1.6), "GetIn", func() -> String: return "Get in" if stage == Stage.BOARD else "", _get_in)


## In when it has reached the back, one after the other.
func _put_in_later(who: Survivor, i: int) -> void:
	var at := jeepney.global_transform * BACK
	var waits := 0.0
	while stage == Stage.BOARD and waits < LATEST and who.global_position.distance_to(at) > GETS_IN:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		waits += get_physics_process_delta_time()
	var side := -1.0 if i % 2 == 0 else 1.0
	_put_in(who, Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * BENCH, SITS, FIRST + NEXT * (i / 2))))
	aboard.append(who)
	Sounds.at(self, "cloth", at, -6.0, 15.0)


func _put_in(who: Survivor, place: Transform3D) -> void:
	who.reparent(jeepney)
	who.ask = Callable()
	who.ride(place)


func _board() -> void:
	_engine.global_position = jeepney.global_position


func _get_in() -> void:
	if aboard.size() < _riders().size():
		say_to_him("First the others.")
	elif not _level.all_in(func(at: Vector3) -> bool: return at.distance_to(jeepney.global_position) < ALL_NEAR):
		say_to_him(NOT_ALL)
	else:
		SharedWorld.agree(self, "set_off")


# ---------------------------------------------------------------- out of Bagakay

func set_off() -> void:
	stage = Stage.RIDES
	_level.all_get_up()
	_take_friends_along()
	player.frozen = true
	player.hud.show_working(true)
	player.hud.show_black(true)
	_body.queue_free()
	_eye = Camera3D.new()
	_eye.fov = 72.0
	_eye.near = 0.05
	_eye.far = 120.0
	jeepney.add_child(_eye)
	_eye.position = EYE
	_eye.make_current()
	driven = 0.0
	_speed = 0.0
	_put_on_way()
	var some: Array[Infected] = (_level.part("Church") as Church).guests
	for i in WATCH.size():
		var one := some[i]
		if one.dead:
			one.stand_again()
		one.set_physics_process(true)
		one.turn_up(WATCH[i], atan2(WATCH[i].x - 10.0, WATCH[i].z))
		one.still = true
	create_tween().tween_method(func(much: float) -> void: RenderingServer.global_shader_parameter_set("bagakay_day", much), 1.0, 1.35, 16.0)
	await pause(0.7)
	player.hud.show_black(false)
	Sounds.at(self, "jeep_calls", jeepney.global_position, 0.0, 80.0)
	_level.talk(["The driver: \"Hold on! I do not stop for anybody!\"", "Harry: \"They only stand there. As if they had forgotten something.\""])


## They hang on behind beside him, on the jeepney of this phone. From here on each phone drives by itself, and nobody is
## sent back to the lobby when the host is at the end first.
func _take_friends_along() -> void:
	if not Network.in_match():
		return
	Team.it.is_over = true
	var side := -1.0
	for mate in Team.others():
		var place := Node3D.new()
		jeepney.add_child(place)
		place.position = Vector3(side * 0.62, 0.25, 2.85)
		mate.seat = place
		side = -side


func part_done() -> float:
	return driven / _curve.get_baked_length()


func _put_on_way() -> void:
	var here := _curve.sample_baked(driven, true)
	var way := (_curve.sample_baked(minf(driven + 1.2, _curve.get_baked_length()), true) - _curve.sample_baked(maxf(0.0, driven - 1.2), true)).normalized()
	jeepney.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP), here + Vector3.UP * 0.018 * sin(driven * 2.6) * minf(1.0, _speed))
	player.global_position = here
	if Network.in_match():
		# So the others see him look ahead.
		player.rotation.y = jeepney.rotation.y
	_engine.global_position = here


func _drive(delta: float) -> void:
	var left := _curve.get_baked_length() - driven
	_speed = move_toward(_speed, minf(SPEED, left * 0.55 + 0.25), GATHERS * delta)
	_engine.pitch_scale = 0.75 + 0.5 * _speed / SPEED
	driven = minf(driven + _speed * delta, _curve.get_baked_length() - 0.01)
	_put_on_way()
	var part := part_done()
	_turns = move_toward(_turns, 1.0 if part > LOOKS_BACK else 0.0, delta / 1.8)
	var eased := smoothstep(0.0, 1.0, _turns)
	_eye.rotation = Vector3(lerpf(-0.10, -0.20, eased), lerpf(PI, 0.0, eased), 0.012 * sin(driven * 1.9))
	if part < LOOKS_BACK:
		_until_ring -= delta
		if _until_ring <= 0.0:
			_until_ring = RINGS_EVERY
			_level.doorbell.ring(_door_behind(), true)
	elif not _has_rung and part > RINGS:
		_has_rung = true
		_ring_once_more()
	elif part > 0.6 and _until_ring != INF:
		_until_ring = INF
		_level.talk(["The storekeeper: \"The gate. I can see the gate.\"", "The teacher: \"And no bell. Do you hear? No bell.\""])


## The last door they have passed.
func _door_behind() -> Vector3:
	var back := jeepney.global_basis.z
	var best := Doorbell.DOORS[0]
	var least := INF
	for at in Doorbell.DOORS:
		var to := at - jeepney.global_position
		if to.dot(back) > 1.0 and to.length() < least and at != _level.doorbell._last:
			least = to.length()
			best = at
	return best


func _ring_once_more() -> void:
	_engine.volume_db = -14.0
	_level.doorbell.ring(jeepney.global_transform * Vector3(0, 1.6, 0.6), true, preload("res://assets/bagakay/sounds/doorbell_last.wav"))
	await pause(2.2)
	if not is_inside_tree():
		return
	await _level.talk(["The driver: \"What was that? My jeepney has no bell.\""])
	if not is_inside_tree():
		return
	stage = Stage.DONE
	_engine.stop()
	over.emit()


func next_step() -> GoalKeeper.Step:
	match stage:
		Stage.WAITS, Stage.BACKS:
			return GoalKeeper.Step.new("horn", 30, "Wait for the driver's horn", "He brings his jeepney to the front of the church.")
		Stage.BOARD:
			if aboard.size() < _riders().size():
				return GoalKeeper.Step.new("ride", 30, "Let everybody get in (%d of %d)" % [aboard.size(), _riders().size()], "The jeepney stands in front of the church.")
			return GoalKeeper.Step.new("ride", 30, "Get into the jeepney", "At its back.")
	return null


func save_state() -> Dictionary:
	return {"stage": Stage.BEFORE if stage == Stage.BEFORE else Stage.WAITS}


func load_state(state: Dictionary) -> void:
	stage = int(state.stage) as Stage


func after_resume() -> void:
	if stage != Stage.BEFORE:
		stage = Stage.BEFORE
		# The church puts everybody back into the pews first.
		begin.call_deferred()
