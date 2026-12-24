extends SceneTree
## The night nurse of the ward: model, round, senses, hunt, and the alarm in room 204.
##   godot --headless --path . --fixed-fps 60 -s tests/nurse.gd -- round
##   (parts: body, round, senses, hunt, out, hide, alarm, puzzle, reset, gate, unlocked, again, landing)

## In the bathroom of room 204.
const DARK_CORNER := Vector3(27.1, 4.02, -2.6)

var level: Node
var player: Player
var nurse: NightNurse
var ward: Ward
var monitor: HeartMonitor
var caught := 0
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://nurse_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	nurse = level.get_node("Nurse")
	ward = level.get_node("Ward")
	monitor = level.get_node("Room204/Bedside/MonitorB")
	level.get_node("Jose").process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("Jose").position.y = -20.0
	nurse.caught_player.connect(func() -> void: caught += 1)
	# The way to the power is in tests/fuse.gd and tests/yard.gd.
	var generator: YardGenerator = level.get_node("Yard/Generator")
	if level.is_node_ready():
		generator.run()
	else:
		level.ready.connect(generator.run)


func _run() -> void:
	await _wait(10)
	# It is there all the time. When it comes and goes: tests/visits.gd.
	nurse.visits.stay()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["body", "round", "senses", "hunt", "out", "hide", "alarm", "puzzle", "reset", "gate", "unlocked", "again", "landing"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_body() -> void:
	var skeleton: Skeleton3D = nurse.find_children("*", "Skeleton3D", true, false)[0]
	var tall := (skeleton.get_node("Nurse") as MeshInstance3D).get_aabb().size.y
	check(absf(tall - 1.9) < 0.03, "1.9 m tall with the cap: %.2f" % tall)
	var toes := skeleton.find_bone("LeftToes")
	var ahead := skeleton.global_basis * (skeleton.get_bone_global_pose(toes).origin - skeleton.get_bone_global_pose(skeleton.find_bone("LeftFoot")).origin)
	check(ahead.dot(-nurse.global_basis.z) > 0.05, "faces the way it walks")
	player.global_position = Vector3(6, 4.02, -5)
	nurse.wake()
	for pace: Array in [[NightNurse.WALK_SPEED, "walking", false], [NightNurse.HURRY_SPEED, "hurrying", true]]:
		_put_nurse(Vector3(26, 4.02, -10), Vector3(14, 4, -10))
		if pace[2]:
			nurse.call_to(Vector3(15, 4, -10))
		else:
			nurse._patrol_index = 2
		var planted := Vector3.INF
		var slide := 0.0
		var steps := 0
		for i in 420:
			await _wait(1)
			var ball := skeleton.global_transform * skeleton.get_bone_global_pose(toes).origin
			if i > 90 and ball.y - 4.0 < 0.045 and nurse._speed() > pace[0] - 0.05:
				if planted == Vector3.INF:
					planted = ball
					steps += 1
				slide = maxf(slide, Vector2(ball.x - planted.x, ball.z - planted.z).length())
			else:
				planted = Vector3.INF
		check(steps > 2 and slide < 0.09, "%s, a planted foot slides %.0f mm over %d steps" % [pace[1], slide * 1000.0, steps])


## Sheet 08b: leaves the station when he comes in, 24 m at 0.8 m/s, 6 s at bed 7 with its back turned.
func _test_round() -> void:
	player.flashlight.visible = false
	player.global_position = Vector3(12.4, 4.02, -9)
	await _wait(200)
	check(not nurse.awake and nurse.global_position.distance_to(Vector3(30, 4, -13.7)) < 0.1, "it waits in the station")
	check(is_zero_approx(nurse.threat()), "and no heart beats faster for it")
	ward.doors.open(true)
	player.global_position = Vector3(14.9, 4.02, -8.2)
	await _wait(5)
	check(nurse.awake and nurse._hum.playing, "he comes in, and it starts to hum")
	check(await _until(func() -> bool: return nurse._patrol_index == 1, 30), "it leaves the station")
	# Out of its way and in the dark.
	player.global_position = Vector3(12.4, 4.02, -9)
	var stops: Array[float] = []
	var last := nurse.global_position
	var walked := 0.0
	var ticks := 0
	var still := 0
	var back := false
	var fastest := 0.0
	var tending := false
	while stops.size() < 3 and ticks < 60 * 120:
		await _wait(1)
		ticks += 1
		walked += nurse.global_position.distance_to(last)
		last = nurse.global_position
		fastest = maxf(fastest, nurse._speed())
		if nurse._flat_distance(NightNurse.BED_7_IS_AT) < 1.9 and nurse._speed() < 0.05:
			still += 1
			if still == 120:
				back = (-nurse.global_basis.z).dot(Vector3.BACK) > 0.95
				tending = nurse._animations.current_animation == "Tend"
		elif still > 60:
			stops.append(ticks / 60.0)
			if stops.size() == 1:
				walked = 0.0
			print("      stood %.1f s at bed 7, walked %.1f m" % [still / 60.0, walked])
			check(absf(still / 60.0 - 6.0) < 0.8, "it stops at bed 7 for 6 s")
			still = 0
	var laps := stops.size() - 1
	check(laps == 2, "it goes round and round")
	check(back and tending, "at bed 7 it bends over the sheets, its back to the ward")
	check(absf(walked / laps - 24.0) < 1.5, "one lap is %.1f m" % (walked / laps))
	check(absf((stops[-1] - stops[0]) / laps - 36.0) < 3.5, "and takes %.1f s" % ((stops[-1] - stops[0]) / laps))
	check(fastest < 0.9, "never faster than %.2f m/s" % fastest)
	check(nurse.state == Hunter.State.PATROL and caught == 0, "it has not noticed him outside the doors")


## Who is seen, and what is heard.
func _test_senses() -> void:
	ward.doors.open(true)
	nurse.wake()
	nurse.process_mode = Node.PROCESS_MODE_DISABLED
	var lit := Vector3(23.1, 4.02, -14.1)
	check(ward.in_moonlight(lit) and not ward.in_moonlight(Vector3(23, 4.02, -11)), "moonlight under the windows, none in the middle")
	# What, where he stands, his lamp, crouched, where it stands, where it looks, does it see him?
	for row: Array in [
		["in the moonlight, 5 m off", lit, false, false, Vector3(17.7, 4.02, -13), lit, true],
		["in the dark, 7 m off", Vector3(17, 4.02, -10), false, false, Vector3(24, 4.02, -10), Vector3(17, 4, -10), false],
		["in the dark, 2.5 m off", Vector3(21.5, 4.02, -10), false, false, Vector3(24, 4.02, -10), Vector3(17, 4, -10), false],
		["in the dark, 1.7 m off", Vector3(22.3, 4.02, -10), false, false, Vector3(24, 4.02, -10), Vector3(17, 4, -10), true],
		["by his own lamp, 7 m off", Vector3(17, 4.02, -10), true, false, Vector3(24, 4.02, -10), Vector3(17, 4, -10), true],
		["behind its back, lamp on", Vector3(27, 4.02, -10), true, false, Vector3(24, 4.02, -10), Vector3(17, 4, -10), false],
		["behind its back, 1.2 m off", Vector3(25.2, 4.02, -10), false, false, Vector3(24, 4.02, -10), Vector3(17, 4, -10), false],
		["behind its back, touching", Vector3(24.7, 4.02, -10), false, false, Vector3(24, 4.02, -10), Vector3(17, 4, -10), true],
		["standing behind the lockers, lamp on", Vector3(22, 4.02, -10.8), true, false, Vector3(22, 4.02, -13), Vector3(22, 4, -10), true],
		["crouched behind the lockers, lamp on", Vector3(22, 4.02, -10.85), true, true, Vector3(22, 4.02, -13), Vector3(22, 4, -10), false],
		["in the station, lamp on, through the glass", Vector3(30.6, 4.02, -14.4), true, false, Vector3(25.5, 4.02, -13), Vector3(31, 4, -14.4), true],
		["in the station in the dark", Vector3(30.6, 4.02, -14.4), false, false, Vector3(25.5, 4.02, -13), Vector3(31, 4, -14.4), false],
		["outside the doors, lamp on", Vector3(12.4, 4.02, -9), true, false, Vector3(20, 4.02, -9.6), Vector3(12.4, 4, -9), false],
	]:
		player._set_crouched(row[3], true)
		player.global_position = row[1]
		player.flashlight.visible = row[2]
		_put_nurse(row[4], row[5])
		await _wait(4)
		check(nurse.can_see_player() == row[6], "%s: %s" % [row[0], "seen" if row[6] else "not seen"])
	player._set_crouched(false, true)
	nurse.process_mode = Node.PROCESS_MODE_INHERIT
	player.flashlight.visible = false
	for row: Array in [["crouching", 1.5, false], ["walking", 5.0, false], ["running", 12.0, true]]:
		_put_nurse(Vector3(24, 4.02, -10), Vector3(30, 4, -10))
		nurse._enter(Hunter.State.PATROL)
		nurse.hear(Vector3(21, 4, -10), row[1])
		check((nurse.state == Hunter.State.LISTEN) == row[2], "%s 3 m behind it: %s" % [row[0], "heard" if row[2] else "not heard"])
	nurse._enter(Hunter.State.PATROL)
	nurse.hear(Vector3(22, 4, -4.5), 15.0)
	check(nurse.state == Hunter.State.PATROL, "nothing from the corridor")


func _test_hunt() -> void:
	ward.doors.open(true)
	nurse.wake()
	player.flashlight.visible = true
	player.global_position = Vector3(18, 4.02, -10)
	_put_nurse(Vector3(26, 4.02, -10), Vector3(18, 4, -10))
	await _wait(3)
	check(nurse.state == Hunter.State.LISTEN and not nurse._hum.playing, "it sees his lamp, and the humming stops")
	var ticks := 0
	var fastest := 0.0
	while caught == 0 and ticks < 60 * 12:
		await _wait(1)
		ticks += 1
		fastest = maxf(fastest, nurse._speed())
		if ticks == 90:
			check(nurse.state == Hunter.State.HUNT and nurse.threat() == 1.0, "it comes for him")
	check(caught == 1, "it has him after %.1f s" % (ticks / 60.0))
	check(fastest > player.walk_speed and fastest < player.run_speed, "faster than he walks, slower than he runs: %.2f m/s" % fastest)
	await _wait(10)
	check(player.frozen, "the screen goes black")
	await create_timer(3.0).timeout
	await _wait(10)
	check(not player.frozen and player.global_position.distance_to(Vector3(39, 0, -7.2)) < 0.5, "he wakes up at the ambulance doors")
	check("nurse" in _message(), "and reads who it was")
	check(not nurse.awake and nurse.global_position.distance_to(Vector3(30, 4, -13.7)) < 0.2, "it is back in the station")


## A hunt ends at the ward doors.
func _test_out() -> void:
	ward.doors.open(true)
	nurse.wake()
	player.flashlight.visible = true
	player.global_position = Vector3(17.5, 4.02, -9.6)
	_put_nurse(Vector3(23.5, 4.02, -10), Vector3(17, 4, -9.6))
	check(await _until(func() -> bool: return nurse.state == Hunter.State.HUNT, 3), "it is after him")
	await _go([Vector2(15, -9), Vector2(11.6, -9)])
	# At his heels, his lamp in its face.
	_put_nurse(Vector3(16.5, 4.02, -9), Vector3(12, 4, -9))
	nurse._last_known = Vector3(14.4, 4, -9)
	nurse._unseen = 0.0
	nurse._enter(Hunter.State.HUNT)
	var farthest := INF
	for i in 60 * 12:
		await _wait(1)
		farthest = minf(farthest, nurse.global_position.x)
	check(farthest > 13.9 and caught == 0, "it goes no farther than the doors: x %.1f" % farthest)
	check(nurse.state == Hunter.State.PATROL, "and walks its round again")


## Out of sight, he can crawl under bed 9.
func _test_hide() -> void:
	ward.doors.open(true)
	nurse.wake()
	var place: HidingPlace = ward.get_node("Beds/Under9/Hiding")
	player.flashlight.visible = true
	player.global_position = Vector3(24, 4.02, -10.1)
	_put_nurse(Vector3(17.7, 4.02, -10), Vector3(24, 4, -10))
	await _until(func() -> bool: return nurse.state == Hunter.State.HUNT, 3)
	place.interact(player)
	check("chased" in _message() and not player.frozen, "not while it can see him")
	# Round the lockers' corner in the dark.
	player.flashlight.visible = false
	player.global_position = Vector3(24, 4.02, -9.9)
	_put_nurse(Vector3(19, 4.02, -13), Vector3(24, 4, -10))
	check(await _until(func() -> bool: return nurse.state != Hunter.State.HUNT, 6), "it loses him in the dark")
	player.global_position = Vector3(24, 4.02, -9.9)
	_put_nurse(Vector3(18, 4.02, -13), Vector3(24, 4, -10))
	nurse._last_known = Vector3(24, 4, -10)
	nurse._enter(Hunter.State.SEARCH)
	place.interact(player)
	await _wait(60)
	check(player.hidden_in == place, "now he can hide")
	var nearest := INF
	var ticks := 0
	while nurse.state != Hunter.State.PATROL and ticks < 60 * 25:
		await _wait(1)
		ticks += 1
		nearest = minf(nearest, nurse._flat_distance(player.global_position))
	check(nearest < 2.4 and caught == 0, "it searches %.1f m from him and does not find him" % nearest)
	check(nurse.state == Hunter.State.PATROL, "then gives up")


## A wrong answer at the monitor: it comes through the closed doors, and he waits in the dark bathroom.
func _test_alarm() -> void:
	player.flashlight.visible = false
	player.global_position = Vector3(27.6, 4.02, -4.4)
	await _wait(5)
	check(not nurse.awake, "it is still in the station, and the ward is shut")
	monitor.alarmed.emit()
	await _wait(5)
	check(nurse.awake and nurse.called and nurse.state == Hunter.State.LISTEN, "the alarm wakes it")
	await _go([Vector2(27.45, -4.2), Vector2(27.38, -3.2), Vector2(27.28, -2.85), Vector2(DARK_CORNER.x, DARK_CORNER.z)])
	var door: SwingDoor = level.get_node("Room204/Door")
	var ticks := 0
	var opened := 0.0
	var arrived := 0.0
	var seen := false
	while ticks < 60 * 60 and not (arrived and nurse.state == Hunter.State.PATROL):
		await _wait(1)
		ticks += 1
		seen = seen or nurse.can_see_player()
		if door.is_open and not opened:
			opened = ticks / 60.0
		if nurse._flat_distance(Vector3(29.65, 4, -5.5)) < 0.8 and not arrived:
			arrived = ticks / 60.0
	check(ward.doors.is_open, "it opens the ward doors")
	check(opened > 8.0 and arrived > opened, "and the door of 204 after %.1f s, and stands at bed B after %.1f s" % [opened, arrived])
	check(not seen and caught == 0, "it does not see him in the dark bathroom")
	check(nurse.state == Hunter.State.PATROL, "it looks about and leaves")
	check(await _until(func() -> bool: return nurse.global_position.x < 25.2, 25), "through the door")
	check(await _until(func() -> bool: return not door.is_open, 8), "which shuts behind it")
	check(await _until(func() -> bool: return not nurse.called, 40), "and is back in the ward")
	check(nurse.state == Hunter.State.PATROL and nurse.walk_speed == NightNurse.HURRY_SPEED or nurse.walk_speed == NightNurse.WALK_SPEED, "on its round")
	await _wait(60 * 5)
	check(nurse._speed() < 0.9 and nurse._is_in(NightNurse.WARD, nurse.global_position), "slow again")
	# He can get out after that.
	await _go([Vector2(27.28, -2.85), Vector2(27.38, -3.2), Vector2(27.45, -4.4), Vector2(27.2, -4.7)])
	await _look(Vector3(26, 5.2, -5))
	await _use()
	await _wait(120)
	await _go([Vector2(27.0, -4.7), Vector2(24.6, -4.9)])
	check(player.global_position.x < 25, "he walks out of 204")


## He stays at the monitor, and it takes him from there. With his own hands on the keys.
func _test_puzzle() -> void:
	player.flashlight.visible = true
	player.global_position = Vector3(29.65, 4.02, -5.9)
	await _look(monitor.global_position)
	await _use()
	await _wait(30)
	check(player.puzzle != null, "he is at the monitor")
	check("HUMMING" in (level.get_node("PuzzleFrame/%Live") as Label).text, "the frame says what to listen for")
	monitor.turn_pulse(1)
	monitor.turn_drip(1)
	while monitor.pulse == monitor.right_pulse():
		monitor.turn_pulse(1)
	monitor.end_alarm()
	await _wait(5)
	check(nurse.called, "a wrong answer calls it")
	var ticks := 0
	while caught == 0 and ticks < 60 * 40:
		await _wait(1)
		ticks += 1
	check(caught == 1, "it takes him from the monitor after %.1f s" % (ticks / 60.0))
	await _wait(5)
	check(player.puzzle == null and player.frozen, "the puzzle closes, and it goes black")


## Up to the landing it follows nobody, and a save finds it in the station.
func _test_reset() -> void:
	ward.doors.open(true)
	player.flashlight.visible = true
	player.global_position = Vector3(12.2, 4.02, -7)
	nurse.wake()
	nurse.called = true
	_put_nurse(Vector3(12.2, 4.02, -3.6), Vector3(12.2, 4, -9))
	check(await _until(func() -> bool: return nurse.state == Hunter.State.HUNT, 3), "called out, it hunts in the corridor too")
	await _go([Vector2(12, -9), Vector2(8.6, -9)])
	await _wait(60 * 8)
	check(caught == 0 and nurse.global_position.x > 10.5, "but not on the landing: x %.1f" % nurse.global_position.x)
	check(is_zero_approx(nurse.threat()), "his heart calms down there")
	await _go([Vector2(7.7, -6.6)])
	await _wait(5)
	check(SaveGame.exists(), "he saves at Pedro's lantern")
	level.free()
	SaveGame.resuming = true
	_load()
	await _wait(10)
	check(ward.doors.is_open and not nurse.awake, "after CONTINUE the ward is open, and it waits in the station")


## With the key, back from the ward.
func _to_the_gate() -> StairGate:
	ward.doors.open(true)
	nurse.wake()
	player.items.append("key_3f")
	(level.get_node("Landing") as Landing).dark = true
	player.flashlight.visible = false
	player.global_position = Vector3(4.15, 4.02, -7.5)
	await _look(Vector3(4.15, 5.2, -8.7))
	var gate := (level.get_node("Landing") as Landing).third_floor_gate
	check(player.interaction_target() == gate and gate.get_prompt(player) == "Unlock the gate", "the gate to the third floor")
	return gate


## Sheet 01b, step 4: the squeal, the lock, the climb, and the nurse at the bars. With real input.
func _test_gate() -> void:
	var gate := await _to_the_gate()
	_put_nurse(Vector3(26, 4.02, -13), Vector3(20, 4, -13))
	await _use()
	check(gate.is_open and gate._squeal.playing, "the key turns, the hinges squeal")
	check(nurse.called and nurse.global_position.distance_to(NightNurse.BESIDE_DOORS) < 0.5, "the nurse comes, from beside the ward doors")
	var eyes: Camera3D = player.get_node("Head/Camera")
	var blocked := PhysicsRayQueryParameters3D.create(eyes.global_position, nurse.global_position + Vector3.UP * 1.6, 1)
	check(not player.get_world_3d().direct_space_state.intersect_ray(blocked).is_empty(), "where he cannot see it appear")
	var start := Engine.get_physics_frames()
	var arrives := [0.0]
	var watch := func() -> void:
		if not arrives[0] and nurse._flat_distance(Vector3(4.15, 4, -7.9)) < 0.7:
			arrives[0] = (Engine.get_physics_frames() - start) / 60.0
	physics_frame.connect(watch)
	await _wait(70)
	await _go([Vector2(4.05, -9.5)])
	check(gate.get_prompt(player) == "Hold to lock the gate", "he is through")
	await _look(Vector3(4.15, 5.2, -8.66))
	check(player.interaction_target() == gate, "he finds the gate behind him")
	# Too short.
	Input.action_press("interact")
	await _wait(25)
	check(gate._held > 0.2 and absf(gate.rotation.y - gate._shut) > 0.1, "it swings while he holds")
	Input.action_release("interact")
	await _wait(45)
	check(gate.is_open and absf(rad_to_deg(gate.rotation.y - gate._shut) - 95.0) < 1.0, "let go too early, it swings back")
	Input.action_press("interact")
	await _wait(66)
	Input.action_release("interact")
	check(not gate.is_open and is_equal_approx(gate.rotation.y, gate._shut), "held for 1 s, it is locked, after %.1f s" % ((Engine.get_physics_frames() - start) / 60.0))
	check(await _until(func() -> bool: return arrives[0] > 0.0, 8), "the nurse is there after %.1f s" % arrives[0])
	check(arrives[0] > 5.0 and arrives[0] < 9.0, "in time to be feared, not to catch him")
	await _wait(60)
	check(nurse.state == Hunter.State.WATCH and nurse._animations.current_animation == "Bars" and caught == 0, "it stands at the bars, a hand round one")
	check((-nurse.global_basis.z).dot(Vector3.FORWARD) > 0.97 and nurse.global_position.z < -7.9 and nurse.global_position.z > -8.35, "facing them, at Z %.2f" % nurse.global_position.z)
	check(nurse.threat() > 0.6 and nurse.threat() < 1.0, "his heart beats fast")
	await _go([Vector2(4.1, -12.4)])
	var up := nurse._look.y
	check(up > 0.1, "its head follows him up: %.0f degrees" % rad_to_deg(up))
	await _go([Vector2(2.85, -13)])
	await _wait(30)
	check(nurse._look.x > 0.1, "and to the side: %.0f degrees" % rad_to_deg(nurse._look.x))
	await _go([Vector2(2.85, -8.4)])
	check(player.global_position.y > 7.9, "he is on the third floor")
	check(await _until(func() -> bool: return nurse.state == Hunter.State.PATROL, 8), "it turns away")
	check(await _until(func() -> bool: return not nurse.called, 25), "and goes back to the ward")
	check(not gate.is_open and caught == 0, "the gate stays locked")
	physics_frame.disconnect(watch)


## He leaves the gate open: it comes up after him.
func _test_unlocked() -> void:
	var gate := await _to_the_gate()
	await _use()
	await _wait(80)
	await _go([Vector2(4.05, -10.6)])
	player.flashlight.visible = true
	var highest := 0.0
	var ticks := 0
	while caught == 0 and ticks < 60 * 15:
		await _wait(1)
		ticks += 1
		highest = maxf(highest, nurse.global_position.y)
	check(caught == 1 and gate.is_open, "he waits on the stairs with the gate open, and it takes him after %.1f s" % (ticks / 60.0))
	check(highest > 4.3, "on the stairs, at %.1f m" % highest)
	await create_timer(3.0).timeout
	await _wait(10)
	# On the third floor he is rid of it.
	caught = 0
	gate.open(true)
	nurse.wake()
	nurse.come_to_gate(gate)
	player.global_position = Vector3(4.05, 6.02, -12.9)
	_put_nurse(Vector3(4.15, 4.02, -7.9), Vector3(4.15, 4, -12))
	nurse._last_known = player.global_position
	nurse._unseen = 0.0
	nurse._enter(Hunter.State.HUNT)
	await _go([Vector2(2.85, -13), Vector2(2.85, -8.4)])
	highest = 0.0
	for i in 60 * 10:
		await _wait(1)
		highest = maxf(highest, nurse.global_position.y)
	check(caught == 0 and highest < 6.7, "it follows no higher than the half landing: %.1f m" % highest)
	check(await _until(func() -> bool: return not nurse.called, 40), "and goes back to the ward")


## He opens it again with the nurse behind it. And it cannot be shut on the nurse.
func _test_again() -> void:
	var gate := await _to_the_gate()
	gate.open(true)
	nurse.come_to_gate(gate)
	player.global_position = Vector3(4.05, 4.4, -9.5)
	_put_nurse(Vector3(4.15, 4.02, -8.3), Vector3(4.15, 4, -7))
	nurse.process_mode = Node.PROCESS_MODE_DISABLED
	await _look(Vector3(4.15, 5.2, -8.66))
	await _use()
	check(gate.is_open and gate._by == null and "Too late" in _message(), "it is in the doorway: too late to lock it")
	_put_nurse(Vector3(4.15, 4.02, -5.5), Vector3(4.15, 4, -9))
	Input.action_press("interact")
	await _wait(70)
	Input.action_release("interact")
	check(not gate.is_open, "locked")
	nurse.process_mode = Node.PROCESS_MODE_INHERIT
	check(await _until(func() -> bool: return nurse.state == Hunter.State.WATCH and nurse._flat_distance(NightNurse.AT_BARS) < 0.1, 6), "it comes to the bars")
	await _look(Vector3(4.15, 5.2, -8.66))
	check(gate.get_prompt(player) == "Unlock the gate", "he can unlock it from the inside")
	await _use()
	check(gate.is_open, "he does")
	check(await _until(func() -> bool: return caught == 1, 6), "and it has him")
	await create_timer(3.0).timeout
	await _wait(10)
	check(not nurse.awake and nurse._gate == null and nurse.state == Hunter.State.PATROL, "then it is back in the station")
	# Not for ever.
	gate._by = player
	gate._lock()
	nurse.come_to_gate(gate)
	player.global_position = Vector3(4.05, 4.9, -10.2)
	_put_nurse(NightNurse.AT_BARS, Vector3(4.15, 4, -12))
	await _wait(60 * 20)
	check(nurse.state == Hunter.State.WATCH, "it is patient")
	check(await _until(func() -> bool: return nurse.state == Hunter.State.PATROL, 8), "but leaves in the end")
	check(await _until(func() -> bool: return not nurse.called, 30), "for the ward")


## Out on the landing it finds him by his lamp. With the lantern burning again it does not come at all.
func _test_landing() -> void:
	var gate := await _to_the_gate()
	await _use()
	player.global_position = Vector3(-7, 4.02, -4)
	check(await _until(func() -> bool: return nurse.state == Hunter.State.PATROL, 20), "he hides in the dark on the landing, and it gives up")
	check(caught == 0, "without him")
	check(await _until(func() -> bool: return not nurse.called, 20), "and is back in the ward")
	gate.rotation.y = gate._shut
	gate.is_open = false
	player.global_position = Vector3(4.15, 4.02, -5.4)
	player.flashlight.visible = true
	gate.interact(player)
	check(nurse.called, "it squeals again")
	check(await _until(func() -> bool: return nurse.state == Hunter.State.HUNT, 12), "his lamp gives him away on the landing")
	check(await _until(func() -> bool: return caught == 1, 12), "and it has him")
	await create_timer(3.0).timeout
	await _wait(10)
	gate.rotation.y = gate._shut
	gate.is_open = false
	(level.get_node("Landing") as Landing).open_west(true)
	nurse.wake()
	player.global_position = Vector3(4.15, 4.02, -7.5)
	gate.interact(player)
	await _wait(10)
	check(gate.is_open and not nurse.called, "with the west doors open the nurse stays in the ward")
	# Saved shut and locked.
	SaveGame.erase()
	gate.rotation.y = gate._shut
	gate.is_open = false
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(5)
	check(SaveGame.exists(), "he saves on the third floor")
	level.free()
	SaveGame.resuming = true
	_load()
	await _wait(10)
	gate = (level.get_node("Landing") as Landing).third_floor_gate
	check(not gate.is_open and is_equal_approx(gate.rotation.y, gate._shut) and not nurse.awake, "after CONTINUE the gate is still locked")


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _message() -> String:
	return (player.get_node("Hud/Message") as Label).text


func _put_nurse(at: Vector3, facing: Vector3) -> void:
	nurse.global_position = at
	nurse.velocity = Vector3.ZERO
	nurse.rotation.y = atan2(at.x - facing.x, at.z - facing.z)


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _until(done: Callable, seconds: float) -> bool:
	for i in roundi(seconds * 60.0):
		if done.call():
			return true
		await physics_frame
	return false


func _look(at: Vector3) -> void:
	var to := at - player.head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	await _wait(4)


func _use() -> void:
	Input.action_press("interact")
	await _wait(2)
	Input.action_release("interact")
	await _wait(4)


func _go(points: Array[Vector2]) -> void:
	for point in points:
		var left := 720
		Input.action_press("move_forward")
		while left > 0 and Vector2(player.global_position.x, player.global_position.z).distance_to(point) > 0.12:
			var to := Vector3(point.x, 0, point.y) - player.global_position
			player.rotation.y = atan2(-to.x, -to.z)
			player.head.rotation.x = 0.0
			await physics_frame
			left -= 1
		Input.action_release("move_forward")
		if left == 0:
			check(false, "reach %s, at %s" % [point, player.global_position])
	await _wait(10)
