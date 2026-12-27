extends SceneTree
## Checks that Dr. Jose and the night nurse are away most of the time, how they frighten, look round and go again.
## One part per run, so they can run side by side:
##   godot --headless --path . --fixed-fps 60 -s tests/visits.gd -- away
##   (parts: away, fright, walks_off, survey, ward, noise, alarm, called, caught, often)

var level: Node
var player: Player
var jose: Jose
var nurse: NightNurse
var failures := 0
var _caught := 0


func _initialize() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	nurse = level.get_node("Nurse")
	for one: Hunter in [jose, nurse]:
		one.caught_player.connect(func() -> void: _caught += 1)
	_run()


func _run() -> void:
	await _wait(10)
	# The walk map is made on another thread.
	for i in 300:
		if jose.visits._points().size() > 5:
			break
		OS.delay_msec(10)
		await physics_frame
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["away", "fright", "walks_off", "survey", "ward", "noise", "alarm", "called", "caught", "often"]):
		await call("_test_" + part)
	print("%d failed" % failures)
	quit(1 if failures else 0)


## Away means that nothing is there, for eyes, ears, doors and the heart.
func _test_away() -> void:
	_stand(Vector3(12, 0.02, -8.5), PI / 2)
	for one: Hunter in [jose, nurse]:
		check(one.away, one.name + " is away at the start")
		check(not (one.get_node("Model") as Node3D).is_visible_in_tree(), "nobody sees the body")
		check(not one.is_in_group("threats") and one.threat() == 0.0, "nothing to fear")
		check(not one.get_collision_layer_value(3), "nothing to bump into")
		check(one.find_children("*", "AudioStreamPlayer3D", false, false).all(func(sound: AudioStreamPlayer3D) -> bool: return not sound.playing), "no sound of it")
	check(not (jose.get_node("Lamp") as Node3D).is_visible_in_tree() and not (jose.get_node("Chain") as Node3D).is_visible_in_tree(), "neither lamp nor chain")
	jose.global_position = player.global_position + Vector3(1.5, 0, 0)
	await _wait(120)
	check(player.heart.fear == 0.0 and _caught == 0, "right beside him it does nothing")
	await _wait(60 * 35)
	check(jose.away, "still away after 38 s")


func _test_fright() -> void:
	_stand(Vector3(12, 0.02, -8.5), PI / 2)
	player.flashlight.visible = true
	jose.visits._left = 0.05
	await _until(func() -> bool: return not jose.away, 8.0)
	check(jose.visits.part == VisitDirector.Part.FRIGHT and jose.still, "the first visit is a fright")
	var far := jose.global_position.distance_to(player.global_position)
	check(far > 1.7 and far < 4.0, "right behind him, %.1f m" % far)
	var to := jose.global_position - player.global_position
	check((-player.global_basis.z).angle_to(Vector3(to.x, 0, to.z)) > deg_to_rad(100.0), "where he does not look")
	check(not (jose.get_node("Lamp") as Node3D).visible, "its lamp is dark")
	check(jose.threat() == 0.0, "the heart does not know yet")
	await _wait(60)
	check(jose.still and player.heart.fear < 0.05, "it waits")
	await _turn_to(jose.global_position)
	await _wait(3)
	check((jose.visits.get_node("Sting") as AudioStreamPlayer).playing, "he turns round, and there it is")
	check((jose.get_node("Lamp") as Node3D).visible, "its lamp shines in his eyes")
	check(player.heart.fear > 0.8, "his heart jumps: %.2f" % player.heart.fear)
	var nearest := [INF]
	await _until(func() -> bool:
		nearest[0] = minf(nearest[0], jose._flat_distance(player.global_position))
		return jose.away, 2.0)
	check(nearest[0] < minf(1.1, far) and nearest[0] > 0.8, "it lunges at him, up to %.2f m" % nearest[0])
	check(jose.away, "gone")
	await process_frame
	await process_frame
	check(player.flashlight.light_energy == 0.0, "in the moment his lamp fails")
	await _wait(40)
	check(player.flashlight.light_energy > 0.0, "and comes back")
	check(_caught == 0, "no harm done")
	check(jose.visits._left > 40.0, "the next visit takes a while: %.0f s" % jose.visits._left)


## He never turns round, or walks away from it.
func _test_walks_off() -> void:
	_stand(Vector3(12, 0.02, -8.5), PI / 2)
	jose.visits._left = 0.05
	await _until(func() -> bool: return not jose.away, 8.0)
	await _wait(60 * 7)
	check(jose.still and (jose.get_node("Snap") as AudioStreamPlayer3D).playing or jose.visits._since > 6.0, "after 6 s it makes a sound")
	await _until(func() -> bool: return jose.away, 8.0)
	check(jose.away and player.heart.fear < 0.3, "then it is gone, and he never knew")
	jose.visits._count = 0
	jose.visits._was_fright = false
	jose.visits._left = 0.05
	await _until(func() -> bool: return not jose.away, 8.0)
	check(jose.still, "another one")
	player.global_position = Vector3(-4, 0.02, -8.5)
	await _wait(3)
	check(jose.away, "he walks off, and it is gone")


func _test_survey() -> void:
	_stand(Vector3(12, 0.02, -8.5), -PI / 2)
	player.flashlight.visible = false
	player.crouched = true
	jose.visits._count = 1
	jose.visits._was_fright = true
	jose.visits._left = 0.05
	await _until(func() -> bool: return not jose.away, 3.0)
	check(jose.visits.part == VisitDirector.Part.SURVEY and not jose.still, "a real visit")
	var came := jose.global_position
	check(came.distance_to(player.global_position) > 6.0, "it comes from %.1f m off" % came.distance_to(player.global_position))
	check(not jose.visits.is_seen(came), "where nobody sees it")
	check(jose.is_in_group("threats") and jose.get_collision_layer_value(3), "now it is there")
	var nearest := [INF]
	var looked := [false]
	await _until(func() -> bool:
		nearest[0] = minf(nearest[0], jose.global_position.distance_to(player.global_position))
		looked[0] = looked[0] or jose.state == Hunter.State.SEARCH and jose._stuck > 1.0
		return jose.away or _caught > 0, 70.0)
	check(nearest[0] < 8.0, "it comes near: %.1f m" % nearest[0])
	check(looked[0], "stops, and looks about")
	if _caught == 0:
		check(jose.away, "and goes again")
		check(jose.visits._since < 1.0 and jose.visits._left > 40.0, "for a good while")


## The nurse, on the second floor.
func _test_ward() -> void:
	_stand(Vector3(12, 4.02, -11.5), -PI / 2)
	await _wait(60 * 30)
	check(nurse.away and not nurse.awake, "nothing in the ward before he comes")
	_stand(Vector3(15.6, 4.02, -8.5), PI)
	player.flashlight.visible = false
	await _wait(5)
	check(nurse.awake and nurse.away, "he is in, and the ward is empty")
	check(not (nurse.get_node("Hum") as AudioStreamPlayer3D).playing, "nobody hums")
	# A short visit may end before bed 7, if it comes from far away.
	nurse.visits.surveys = Vector2(56, 56)
	nurse.visits._count = 1
	nurse.visits._was_fright = true
	nurse.visits._left = 0.05
	await _until(func() -> bool: return not nurse.away, 10.0)
	check(not nurse.still, "the nurse comes")
	check(nurse.global_position.distance_to(player.global_position) > 3.6, "not beside him: %.1f m" % nurse.global_position.distance_to(player.global_position))
	check((nurse.get_node("Hum") as AudioStreamPlayer3D).playing, "it hums")
	var tended := [false]
	await _until(func() -> bool:
		tended[0] = tended[0] or nurse._animations.current_animation == "Tend"
		return nurse.away, 90.0)
	check(tended[0], "it stops at bed 7 with its back turned")
	check(nurse.away and _caught == 0, "and is gone again")
	nurse.visits._count = 0
	nurse.visits._was_fright = false
	nurse.visits._left = 0.05
	_stand(Vector3(21, 4.02, -10.8), PI / 2)
	await _until(func() -> bool: return not nurse.away, 10.0)
	check(nurse.still, "or it stands behind him")
	await _turn_to(nurse.global_position)
	await _wait(3)
	check(player.heart.fear > 0.7, "and frightens him")
	await _wait(60)
	check(nurse.away and _caught == 0, "then it is gone")


## Whoever is loud sees it sooner.
func _test_noise() -> void:
	_stand(Vector3(12, 0.02, -8.5), PI / 2)
	await _wait(60 * 21)
	jose.visits._left = 60.0
	await _wait(60)
	check(absf(jose.visits._left - 59.0) < 0.2, "quiet, a second is a second")
	jose.hear(Vector3(9, 0, -9), 16.0)
	check(absf(jose.visits._left - 49.0) < 0.4, "a loud door saves it 10 s")
	jose.visits._since = 0.0
	jose.visits._left = 25.0
	jose.hear(Vector3(9, 0, -9), 16.0)
	check(jose.visits._left > 19.0, "but it stays away for 20 s at least: %.1f" % jose.visits._left)
	jose.hear(Vector3(-60, 0, -9), 16.0)
	jose.hear(Vector3(9, 4, -9), 16.0)
	check(jose.visits._left > 19.0, "nothing from too far off or upstairs")


func _test_alarm() -> void:
	_stand(Vector3(12, 0.02, -8.5), PI / 2)
	jose.hear(player.global_position, Puzzle.ALARM_CARRIES)
	check(jose.away, "a wrong answer")
	await _until(func() -> bool: return not jose.away, 4.0)
	check(not jose.away and not jose.still, "it comes within 3 s")
	check(jose._last_known.distance_to(player.global_position) < 1.0 or jose.state == Hunter.State.HUNT, "to that place")


## The generator, a bell, an alarm in room 204, the third floor gate: the story does not wait for a visit.
func _test_called() -> void:
	_stand(Vector3(90, 0.02, -30), 0.0)
	(level.get_node("Emergency/Quarantine/Doors") as DoubleDoor).open(true)
	jose.guard(level._emergency_round, 20.0)
	check(not jose.away and jose.is_guarding(), "called to Emergency, Dr. Jose is there at once")
	await _until(func() -> bool: return jose.global_position.x > 27.0, 30.0)
	check(jose.global_position.x > 27.0, "and comes")
	check(not jose.away, "and stays")
	await _until(func() -> bool: return jose.away, 60.0)
	check(jose.away and not jose.is_guarding(), "until it is over")
	_stand(Vector3(28, 4.02, -4.5), 0.0)
	nurse.call_to(level.BESIDE_BED_B)
	check(not nurse.away and nurse.called, "an alarm in room 204 brings the nurse")
	nurse.reset()
	check(nurse.away, "reset, it is gone")
	nurse.come_to_gate(level.get_node("Landing").third_floor_gate)
	check(not nurse.away and nurse.global_position.distance_to(NightNurse.BESIDE_DOORS) < 0.1, "the gate brings it to the doors")


func _test_caught() -> void:
	_stand(Vector3(12, 0.02, -8.5), PI / 2)
	jose.visits.bring(Vector3(9, 0, -9))
	jose.turn_up(Vector3(9.8, 0.02, -8.7), -PI / 2)
	player.flashlight.visible = true
	await _until(func() -> bool: return _caught > 0, 15.0)
	check(_caught == 1, "a real visit can catch him")
	await _until(func() -> bool: return jose.away, 5.0)
	await _until(func() -> bool: return not player.frozen, 5.0)
	check(jose.away, "he wakes, and nobody is there")
	check(jose.visits._left > 40.0, "for a while: %.0f s" % jose.visits._left)


## Ten minutes in the hallway, looking about.
func _test_often() -> void:
	seed(7)
	player.flashlight.visible = false
	var out := 0
	var visits := 0
	var was := true
	const FRAMES := 60 * 600
	_stand(Vector3(0, 0.02, 0), 0.0)
	for i in FRAMES:
		await physics_frame
		player.rotation.y += 0.02 * sin(i / 400.0)
		if not jose.away:
			out += 1
		if was and not jose.away:
			visits += 1
		was = jose.away
		if i % 600 == 0 and not player.frozen:
			player.global_position = Vector3(0, 0.02, 0)
	check(visits >= 4 and visits <= 11, "%d visits in 10 minutes" % visits)
	check(out < FRAMES * 0.4 and out > FRAMES * 0.03, "there for %d %% of the time" % (100 * out / FRAMES))


func _stand(at: Vector3, facing: float) -> void:
	player.global_position = at
	player.rotation.y = facing
	player.velocity = Vector3.ZERO
	player.head.rotation = Vector3.ZERO


func _turn_to(at: Vector3) -> void:
	var to := at - player.global_position
	var facing := atan2(-to.x, -to.z)
	for i in 30:
		player.rotation.y = rotate_toward(player.rotation.y, facing, 0.15)
		await physics_frame


func _until(done: Callable, seconds: float) -> void:
	for i in int(seconds * 60):
		if done.call():
			return
		await physics_frame


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		failures += 1
