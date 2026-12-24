extends SceneTree
## The stalker of the third floor: model, its way over floor, walls and ceiling, its warnings and its hunt.
##   godot --headless --path . --fixed-fps 60 -s tests/stalker.gd -- round
##   (parts: body, feet, climb, round, tendrils, holes, senses, fall, strike, escape, refuge, gate, ends, windows, drops,
##   alarm, away, caught)

const FLOOR := 8.0
const CEILING := 11.2

var level: Node
var player: Player
var stalker: Stalker
var menace: MenaceDirector
var floor_3: ThirdFloor
var skeleton: Skeleton3D
var caught := 0
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://stalker_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	stalker = level.get_node("Stalker")
	menace = stalker.get_node("Director")
	floor_3 = level.get_node("ThirdFloor")
	skeleton = stalker.get_node("Model/Skeleton3D")
	stalker.caught_player.connect(func() -> void: caught += 1)
	for name: String in ["Jose", "Nurse"]:
		level.get_node(name).process_mode = Node.PROCESS_MODE_DISABLED
	_run()


func _run() -> void:
	await _wait(2)
	player.set_physics_process(false)
	# On the third floor, but well away from it.
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(10)
	await _until(func() -> bool: return stalker.way_length(stalker.patrol[0], stalker.patrol[4]) < INF, 600)
	_direct(false)
	SaveGame.erase()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["body", "feet", "climb", "round", "tendrils", "holes", "senses", "fall", "strike", "escape", "refuge", "gate", "ends", "windows", "drops", "alarm", "away", "caught"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_body() -> void:
	_put(Vector3(-28.5, 8.02, -13.5), 0)
	await _wait(150)
	check(stalker.stands and stalker._animations.current_animation == "Idle", "it rises at the end of the corridor")
	var top := 0.0
	for i in skeleton.get_bone_count():
		if not skeleton.get_bone_name(i).begins_with("Wisp"):
			top = maxf(top, _bone(skeleton.get_bone_name(i)).y - FLOOR)
	check(top > 1.6 and top < 2.15, "standing, its neck is %.2f m up" % top)
	var rest: AABB = (skeleton.find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D).get_aabb()
	check(rest.size.y > 2.15 and rest.size.y < 2.4, "%.2f m with the wisps on its hump" % rest.size.y)
	check((_bone("Head") - _bone("Hips")).slide(Vector3.UP).dot(-stalker.global_basis.z) > 0.1, "faces the way it goes")
	check((stalker.get_node("Collision") as CollisionShape3D).shape.height > 2.0, "and is as tall for others")
	_put(Vector3(-22, 8.02, -13.5), 0)
	await _wait(60)
	_put(Vector3(-28, 8.02, -13.5), 1)
	await _wait(20)
	check((stalker.get_node("Collision") as CollisionShape3D).shape.height < 1.0, "on all fours it is low")


## Hands and feet that touch the ground do not slide, at the three speeds of the sheet.
func _test_feet() -> void:
	for take: Array in [["Walk", Stalker.WALK_SPEED, ["LeftFoot", "RightFoot"], 0.115], ["Crawl", Stalker.CRAWL_SPEED, ["LeftHand", "RightHand", "LeftFoot", "RightFoot"], 0.115], ["Chase", Stalker.CHASE_SPEED, ["LeftHand", "RightHand", "LeftFoot", "RightFoot"], 0.115]]:
		stalker.set_physics_process(false)
		var animations: AnimationPlayer = stalker.get_node("Model/AnimationPlayer")
		animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		animations.speed_scale = 1.0
		animations.play(take[0], 0.0)
		var worst := 0.0
		var lowest := INF
		var planted := {}
		var steps := 0
		for i in 120:
			animations.advance(1.0 / 60.0)
			for bone: String in take[2]:
				var at := skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin + Vector3(0, 0, take[1] * i / 60.0)
				lowest = minf(lowest, at.y)
				var ground: float = 0.075 if bone.ends_with("Hand") else 0.10
				if at.y < ground + 0.004:
					if not planted.has(bone):
						planted[bone] = at
						steps += 1
					worst = maxf(worst, absf(at.z - (planted[bone] as Vector3).z))
				else:
					planted.erase(bone)
		check(steps > 3 and worst < 0.05 and lowest > 0.05, "%s: %d steps slide %.0f mm at most, the lowest joint is %.2f m up" % [take[0], steps, worst * 1000.0, lowest])
		animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	stalker.set_physics_process(true)


func _test_climb() -> void:
	_put(Vector3(-18.9, 8.02, -13.0), 3)
	var seen := {}
	var ticks := 0
	var jump := 0.0
	var turn := 0.0
	var off := 0.0
	var last: Transform3D = stalker._model.global_transform
	while stalker.on != Stalker.On.CEILING and ticks < 400:
		await physics_frame
		var now: Transform3D = stalker._model.global_transform
		jump = maxf(jump, now.origin.distance_to(last.origin))
		turn = maxf(turn, now.basis.y.angle_to(last.basis.y))
		last = now
		if stalker.on == Stalker.On.CLIMBING:
			ticks += 1
			seen["floor" if now.basis.y.y > 0.9 else "wall" if absf(now.basis.y.y) < 0.1 else "ceiling" if now.basis.y.y < -0.9 else "corner"] = true
			# It never leaves the corridor.
			off = maxf(off, maxf(FLOOR - now.origin.y, now.origin.y - CEILING))
	check(stalker.on == Stalker.On.CEILING and seen.size() == 4, "up the wall and onto the ceiling in %.1f s" % (ticks / 60.0))
	check(jump < 0.1 and turn < 0.08 and off < 0.03, "without a jump: %.0f mm and %.1f degrees a tick at most" % [jump * 1000.0, rad_to_deg(turn)])
	check(absf(stalker.place().y - CEILING) < 0.03 and stalker._model.global_basis.y.y < -0.99, "it hangs from the ceiling, belly up")
	check(not stalker.get_collision_layer_value(3), "nobody can bump into it")
	stalker.put(Vector3(-18.6, 8.02, -9.4), 6, true)
	await _until(func() -> bool: return stalker.on == Stalker.On.CLIMBING, 200)
	await _until(func() -> bool: return stalker.on == Stalker.On.FLOOR, 400)
	check(stalker.on == Stalker.On.FLOOR and absf(stalker.place().y - FLOOR) < 0.03 and stalker._model.global_basis.y.y > 0.99, "and comes down again")
	check(stalker.get_collision_layer_value(3), "solid, as before")


func _test_round() -> void:
	_put(Vector3(-28.5, 8.02, -13.5), 0)
	var been := {}
	var how := {}
	var stuck := 0.0
	var outside := 0
	for i in 60 * 50:
		await physics_frame
		been[stalker._patrol_index] = true
		how[[stalker.on, stalker.stands]] = how.get([stalker.on, stalker.stands], 0) + 1
		if stalker._flat_distance(stalker.patrol[stalker._patrol_index]) > 0.6:
			stuck = maxf(stuck, stalker._stuck)
		var at := stalker.place()
		if at.x < -32.1 or at.x > -10.6 or at.z < -15.3 or at.z > -7.3 or at.y < 7.9 or at.y > 11.3:
			outside += 1
	check(been.size() == stalker.patrol.size(), "it gets round, all %d places" % been.size())
	check(how.get([Stalker.On.CEILING, false], 0) > 300 and how.get([Stalker.On.FLOOR, true], 0) > 300 and how.get([Stalker.On.FLOOR, false], 0) > 300, "on the ceiling, upright and on all fours")
	check(stuck < 1.0 and outside == 0, "never stuck, never out of the corridors")


## Through the ceiling and back: only above the hole does it vanish or appear.
func _test_holes() -> void:
	for hole in stalker.holes:
		var ceiling := stalker._ray(hole + Vector3.UP, hole + Vector3.UP * 5.0)
		check(not ceiling.is_empty() and absf(ceiling.position.y - CEILING) < 0.03 and stalker.way_length(hole, hole + Vector3(0.3, 0, 0)) < 2.0, "a hole over the floor at %s" % hole)
	for hole: Vector3 in [stalker.holes[0], stalker.holes[2], stalker.holes[4]]:
		stalker.come_out(hole, Vector3(-18.4, 8, -9))
		check(stalker.on == Stalker.On.HOLE and stalker.place().y > CEILING + 2.0, "it starts all above the ceiling")
		var ticks := 0
		var jump := 0.0
		var last := stalker.place()
		while stalker.on == Stalker.On.HOLE and ticks < 200:
			await physics_frame
			ticks += 1
			jump = maxf(jump, stalker.place().distance_to(last))
			last = stalker.place()
		check(stalker.on == Stalker.On.CEILING and absf(stalker.place().y - CEILING) < 0.03 and stalker._model.global_basis.y.y < -0.99, "out in %.1f s, and hangs under it" % (ticks / 60.0))
		check(jump < 0.12 and absf(stalker._model.global_basis.x.length() - 1.0) < 0.02, "without a jump: %.0f mm, and in its full width" % (jump * 1000.0))
		await _wait(60)
		stalker.leave()
		ticks = 0
		while stalker.is_out() and ticks < 900:
			await physics_frame
			ticks += 1
			last = stalker.place() if stalker.is_out() else last
		check(not stalker.is_out() and last.y > CEILING + 2.0 and not stalker._model.visible, "gone again after %.1f s, up through a hole" % (ticks / 60.0))
	# From the floor, anywhere on its round.
	var longest := 0
	for from in stalker.patrol:
		_put(from + Vector3.UP * 0.02, 0)
		await _wait(5)
		stalker.leave()
		var ticks := 0
		while stalker.is_out() and ticks < 1200:
			await physics_frame
			ticks += 1
		longest = maxi(longest, ticks)
	check(longest < 600, "from the floor it is gone after %.1f s at most" % (longest / 60.0))


func _test_senses() -> void:
	stalker.set_physics_process(false)
	_put(Vector3(-30, 8.02, -13.5), 2)
	for one: Array in [
			[Vector3(-16.9, 8.02, -13.5), true, false, true, "a lamp at 13 m"],
			[Vector3(-20, 8.02, -13.5), false, false, false, "nobody in the dark at 10 m"],
			[Vector3(-23, 8.02, -13.5), false, false, true, "somebody in the dark at 7 m"],
			[Vector3(-23, 8.02, -13.5), false, true, false, "nobody who crouches there"],
			[Vector3(-26, 8.02, -13.5), false, true, true, "but does at 4 m"],
			[Vector3(-31.5, 8.02, -13.5), true, false, false, "nobody behind it"],
			[Vector3(-18.4, 8.02, -9), true, false, false, "nobody round the corner"],
			[Vector3(-26, 8.02, -10), true, false, false, "nobody in the chapel"],
			[Vector3(-26, 4.02, -13.5), true, false, false, "nobody on the floor below"]]:
		player.global_position = one[0]
		player.flashlight.visible = one[1]
		if player.crouched != one[2]:
			player._set_crouched(one[2], true)
		await _wait(2)
		check(stalker.can_see_player() == one[3], "from the floor it sees " + one[4])
	player._set_crouched(false, true)
	stalker.put(Vector3(-30, 8.02, -13.5), 2, true)
	player.global_position = Vector3(-23, 8.02, -13.5)
	await _wait(2)
	check(stalker.can_see_player(), "it sees him from the ceiling too")
	stalker.set_physics_process(true)
	player.flashlight.visible = false
	player.global_position = Vector3(-18.4, 8.02, -9)
	stalker.hear(player.global_position, 12.0)
	check(stalker.state == Hunter.State.PATROL, "it does not hear steps at 16 m")
	stalker.hear(Vector3(-20, 8.02, -13.5), 12.0)
	check(stalker.state == Hunter.State.LISTEN, "but does at 10 m")
	await _wait(120)
	check(stalker.state == Hunter.State.SEARCH and stalker.on == Stalker.On.CEILING, "and comes along the ceiling to look")


func _test_fall() -> void:
	stalker.put(Vector3(-28, 8.02, -13.5), 1, true)
	player.flashlight.visible = true
	player.global_position = Vector3(-20, 8.02, -13.5)
	await _until(func() -> bool: return stalker.state == Hunter.State.LISTEN, 60)
	check(stalker.state == Hunter.State.LISTEN and (stalker.get_node("Hiss") as AudioStreamPlayer3D).playing, "it sees him and hisses")
	var ticks := 0
	while stalker.on == Stalker.On.CEILING and ticks < 200:
		await physics_frame
		ticks += 1
	check(ticks > 40 and stalker.on == Stalker.On.FALLING, "that gives him %.1f s" % (ticks / 60.0))
	var last := stalker.place()
	var jump := 0.0
	var fell := 0
	while stalker.on == Stalker.On.FALLING and fell < 200:
		await physics_frame
		fell += 1
		jump = maxf(jump, stalker.place().distance_to(last))
		last = stalker.place()
	await _wait(1)
	check(stalker.on == Stalker.On.FLOOR and fell > 20 and jump < 0.35 and stalker._model.global_basis.y.y > 0.99 and absf(stalker.place().y - FLOOR) < 0.05, "down in %.1f s, on its feet" % (fell / 60.0))
	check(stalker.get_collision_layer_value(3) and stalker.threat() == 1.0, "solid again, and hunting")
	var from := stalker.global_position.x
	await _wait(60)
	check(absf(stalker.global_position.x - from) > 3.8 and stalker._animations.current_animation == "Chase", "and it runs: %.1f m in the first second" % absf(stalker.global_position.x - from))


func _test_strike() -> void:
	player.flashlight.visible = true
	player.global_position = Vector3(-22, 8.02, -13.5)
	_put(Vector3(-27, 8.02, -13.5), 1)
	await _until(func() -> bool: return caught > 0, 300)
	var off := stalker._flat_distance(player.global_position)
	check(caught == 1 and off > 1.4 and off < Stalker.GRASP, "who stands still is caught, from %.1f m" % off)
	# Who walks away is caught too. Who runs is not.
	for one: Array in [[player.walk_speed, true, "who walks away is caught"], [player.run_speed, false, "who runs gets out of its reach"]]:
		# Until the level has put him back.
		await _wait(170)
		player.flashlight.visible = true
		caught = 0
		player.global_position = Vector3(-28.0, 8.02, -13.5)
		_put(Vector3(-31, 8.02, -13.5), 1)
		stalker._last_known = player.global_position
		stalker._unseen = 0.0
		stalker._enter(Hunter.State.HUNT)
		for i in (150 if one[1] else 100):
			player.global_position.x += one[0] / 60.0
			await physics_frame
		check((caught > 0) == one[1], one[2])
	await _wait(170)
	caught = 0
	_put(Vector3(-28, 8.02, -13.5), 1)
	player.global_position = Vector3(-26, 8.02, -11.6)
	stalker._unseen = 0.0
	stalker._enter(Hunter.State.SWING)
	await _wait(60)
	check(caught == 0, "not through the doors of the chapel")


## With his own speeds and breath: from the far corner of the corridors to the nearest safe place, with it close behind.
func _test_escape() -> void:
	player.flashlight.visible = true
	# Where he starts, where it is, the way he takes.
	for one: Array in [
			[Vector3(-12, 8, -9), Vector3(-19.5, 8, -8.6), [Vector3(-11, 8, -9), Vector3(-8, 8, -7), Vector3(-6.1, 8, -6.95), Vector3(-3, 8, -7)], "from the padded cell out of the open gate, 7 m ahead"],
			[Vector3(-19.5, 8, -13.5), Vector3(-18.2, 8, -8.0), [Vector3(-26, 8, -13.0)], "round the corner to the chapel, 6 m ahead"],
			[Vector3(-13, 8, -9), Vector3(-10.9, 8, -8.8), [Vector3(-17.6, 8, -8.6), Vector3(-18.0, 8, -7.2)], "to the stairs, 2 m ahead"]]:
		caught = 0
		var gate_open: bool = one[3].contains("gate")
		if gate_open:
			floor_3.gate.open(true)
			menace.gate_link.enabled = true
		player.global_position = one[0] + Vector3.UP * 0.02
		_put(one[1] + Vector3.UP * 0.02, 0)
		stalker._last_known = player.global_position
		stalker._unseen = 0.0
		stalker._enter(Hunter.State.HUNT)
		var ran := 0.0
		var nearest := INF
		for point: Vector3 in one[2]:
			while Vector2(point.x - player.global_position.x, point.z - player.global_position.z).length() > 0.1:
				var at := player.global_position.move_toward(Vector3(point.x, player.global_position.y, point.z), player.run_speed / 60.0)
				ran += 1.0 / 60.0
				player.global_position = at
				await physics_frame
				nearest = minf(nearest, stalker._flat_distance(player.global_position))
		check(caught == 0 and ran < Player.RUN_FOR, "%s: %.1f s of running, never nearer than %.1f m" % [one[3], ran, nearest])
	# Walking does not save him.
	caught = 0
	player.global_position = Vector3(-14, 8.02, -9)
	_put(Vector3(-11, 8.02, -9), 0)
	stalker._unseen = 0.0
	stalker._last_known = player.global_position
	stalker._enter(Hunter.State.HUNT)
	for point: Vector3 in [Vector3(-18.4, 8.02, -9), Vector3(-18.4, 8.02, -13.4), Vector3(-26, 8.02, -13)]:
		while caught == 0 and player.global_position.distance_to(point) > 0.1:
			player.global_position = player.global_position.move_toward(point, player.walk_speed / 60.0)
			await physics_frame
	check(caught == 1, "who only walks does not get to the chapel")


func _test_refuge() -> void:
	player.flashlight.visible = true
	for one: Array in [[Vector3(-26, 8.02, -9), "the chapel"], [Vector3(-14.25, 8.02, -5), "the padded cell"]]:
		caught = 0
		player.global_position = one[0]
		_put(Vector3(-18.4, 8.02, -11), 2)
		stalker._last_known = player.global_position
		stalker._unseen = 0.0
		stalker._enter(Hunter.State.HUNT)
		var inside := false
		for i in 60 * 12:
			await physics_frame
			inside = inside or Stalker.is_in_refuge(stalker.global_position)
		check(not inside and caught == 0 and stalker.state != Hunter.State.HUNT, "it does not get into " + one[1])
		_put(Vector3(-18.4, 8.02, -11), 2)
		var places: Array[Vector3] = [one[0]]
		stalker.lure(places)
		await _until(func() -> bool: return stalker._flat_distance(Stalker.door_of(one[0])) < 1.0, 60 * 8)
		check(stalker._flat_distance(Stalker.door_of(one[0])) < 1.0, "but as far as its door")


func _test_gate() -> void:
	player.flashlight.visible = true
	for open: bool in [false, true]:
		caught = 0
		if open:
			floor_3.gate.open(true)
		else:
			floor_3.gate.close()
			await _wait(90)
		menace.gate_link.enabled = open
		await _wait(30)
		player.global_position = Vector3(-1, 8.02, -8)
		_put(Vector3(-12, 8.02, -9), 0)
		stalker._last_known = player.global_position
		stalker._unseen = 0.0
		stalker._enter(Hunter.State.HUNT)
		var farthest := -INF
		for i in 60 * 6:
			await physics_frame
			farthest = maxf(farthest, stalker.global_position.x)
			if caught:
				break
		if open:
			check(caught == 1, "through the open gate it comes after him")
		else:
			check(caught == 0 and farthest < -6.0, "the shut gate stops it at %.1f" % farthest)
	_direct(true)
	floor_3.gate.close()
	await _wait(5)
	check(not menace.gate_link.enabled, "the walk map knows that the gate is shut")
	floor_3.gate.open(true)
	await _wait(5)
	check(menace.gate_link.enabled, "or open")


## After 8 s out of sight, or 25 s at the most.
func _test_ends() -> void:
	_direct(true)
	player.flashlight.visible = true
	player.global_position = Vector3(-22, 8.02, -13.5)
	_put(Vector3(-28.5, 8.02, -13.5), 1)
	menace._begin(MenaceDirector.Part.STALK)
	await _until(func() -> bool: return menace.part == MenaceDirector.Part.HUNT, 200)
	check(menace.part == MenaceDirector.Part.HUNT, "it sees him: the hunt begins")
	player.global_position = Vector3(-26, 8.02, -8)
	var ticks := 0
	while menace.part == MenaceDirector.Part.HUNT and ticks < 1600:
		await physics_frame
		ticks += 1
	check(absf(ticks / 60.0 - MenaceDirector.LOSES_HIM) < 0.5, "in the chapel he is rid of it after %.1f s" % (ticks / 60.0))
	await _until(func() -> bool: return not stalker.is_out(), 900)
	check(not stalker.is_out() and menace._left >= MenaceDirector.RETREATS.x - 0.1, "it leaves, for %.0f s at least" % menace._left)
	# He keeps in sight, but out of reach.
	player.global_position = Vector3(-20, 8.02, -13.5)
	_put(Vector3(-28.5, 8.02, -13.5), 1)
	stalker._enter(Hunter.State.HUNT)
	stalker.hunt_speed = 0.1
	stalker.search_speed = 0.1
	menace._begin(MenaceDirector.Part.HUNT)
	ticks = 0
	while menace.part == MenaceDirector.Part.HUNT and ticks < 2000:
		stalker._stuck = 0.0
		await physics_frame
		ticks += 1
	stalker.hunt_speed = Stalker.CHASE_SPEED
	stalker.search_speed = Stalker.CRAWL_SPEED
	check(absf(ticks / 60.0 - MenaceDirector.HUNTS_MOST) < 0.5 and stalker.leaving, "even in plain sight it is over after %.0f s" % (ticks / 60.0))
	check(stalker.threat() == 0.0, "and leaving, it takes no notice of him")
	await _until(func() -> bool: return not stalker.is_out(), 900)
	check(not stalker.is_out() and caught == 0, "gone")


## One whole turn, with nobody in sight.
func _test_windows() -> void:
	player.global_position = Vector3(-26, 8.02, -8)
	player.flashlight.visible = false
	_direct(true)
	menace.restart()
	check(menace._left >= 35.0 and menace._left <= 45.0 and not stalker.is_out(), "it starts away, for %.0f s" % menace._left)
	menace._left = 0.5
	var radio: AudioStreamPlayer = menace.get_node("Radio")
	var began := {}
	var hissed := INF
	for i in 60 * 58:
		await physics_frame
		if not began.has(menace.part) and (menace.part != MenaceDirector.Part.RETREAT or began):
			began[menace.part] = i / 60.0
		if radio.playing and hissed == INF:
			hissed = i / 60.0
		if began.has(MenaceDirector.Part.RETREAT) and not stalker.is_out():
			break
	var warned: float = began.get(MenaceDirector.Part.WARNING, INF)
	var out: float = began.get(MenaceDirector.Part.STALK, INF)
	var over: float = began.get(MenaceDirector.Part.RETREAT, INF)
	check(absf(hissed - warned - 4.0) < 0.3, "drops first, and %.1f s later the radio" % (hissed - warned))
	check(out - warned > 7.9 and out - warned < 12.5, "%.1f s of warning" % (out - warned))
	check(over - out > 14.9 and over - out < 25.2, "out for %.0f s, and quietly away" % (over - out))
	check(not began.has(MenaceDirector.Part.HUNT) and caught == 0, "nobody was seen in the chapel")
	await _wait(150)
	check(not radio.playing and menace.hiss == 0.0, "the radio falls silent")
	# With nobody in the west wing it stays away.
	player.global_position = Vector3(2, 8.02, -8)
	menace._left = 0.5
	await _wait(120)
	check(menace.part == MenaceDirector.Part.RETREAT, "it waits until he is in the west wing")
	player.global_position = Vector3(-9, 8.02, -8)
	await _wait(60)
	check(menace.part == MenaceDirector.Part.RETREAT and menace._left > 10.0, "and leaves him %.0f s there" % menace._left)
	check(menace.told, "he has been told what the drops mean")


func _test_drops() -> void:
	_direct(true)
	var hud_text: Label = player.hud.get_node("Message")
	for one: Array in [[Vector3(-22, 8.02, -13.5), -PI / 2.0], [Vector3(-17.5, 8.02, -9), PI / 2.0], [Vector3(-26, 8.02, -7), 0.0]]:
		player.global_position = one[0]
		player.rotation.y = one[1]
		menace.restart()
		await _wait(70)
		menace._begin(MenaceDirector.Part.WARNING)
		var falling := 0
		var seen: Array[Vector3] = []
		for i in 470:
			await physics_frame
			falling = maxi(falling, menace._falling.size())
			for stain: Node3D in menace._stains:
				if menace._stain_age[menace._stains.find(stain)] < 0.05 and not seen.has(stain.global_position):
					seen.append(stain.global_position)
		var first := seen[0].distance_to(one[0]) if seen else INF
		check(falling > 0 and seen.size() >= 5, "%d black drops" % seen.size())
		check(first < 3.0 and seen.all(func(at: Vector3) -> bool: return absf(at.y - FLOOR) < 0.03), "the first falls %.1f m from him, and all lie on the floor" % first)
		check(menace.stalker.way_length(Stalker.door_of(one[0]), menace._hole) >= MenaceDirector.COMES_OUT and not menace._sees(menace._hole), "it will come out %.0f m away, where he does not look" % stalker.way_length(Stalker.door_of(one[0]), menace._hole))
		if one[1] < 0.0:
			check(hud_text.text == MenaceDirector.FIRST_TIME, "the first time he is told what that means")
		else:
			check(hud_text.text == MenaceDirector.RADIO, "after that only: " + hud_text.text)
	check(menace.save_state().told == true, "that is saved")


## A wrong answer in the chapel.
func _test_alarm() -> void:
	_direct(true)
	player.global_position = Vector3(-26, 8.02, -4.5)
	menace.restart()
	menace._left = 40.0
	var rose: RoseWindow = level.get_node("Chapel/Window/Rose")
	await _wait(60)
	rose.alarmed.emit()
	await _wait(60)
	check(menace.part == MenaceDirector.Part.RETREAT and menace._spot != Vector3.INF, "soon after it has gone, it only marks the spot")
	menace._since = 30.1
	await _wait(3)
	check(menace.part == MenaceDirector.Part.WARNING, "after 30 s it comes")
	menace._since = MenaceDirector.WARNS_FOR + 5.0
	await _wait(2)
	check(menace.part == MenaceDirector.Part.STALK and stalker.on == Stalker.On.HOLE, "out")
	await _wait(120)
	rose.alarmed.emit()
	check(stalker.state == Hunter.State.LISTEN, "another one draws it")
	await _until(func() -> bool: return stalker._flat_distance(Vector3(-26, 8, -13.2)) < 1.2, 60 * 12)
	check(stalker._flat_distance(Vector3(-26, 8, -13.2)) < 1.2, "to the doors of the chapel")
	menace.restart()
	menace._since = 31.0
	rose.alarmed.emit()
	check(menace.part == MenaceDirector.Part.WARNING, "late in its retreat it comes at once")


func _test_away() -> void:
	_direct(true)
	_put(Vector3(-28, 8.02, -13.5), 1)
	menace._begin(MenaceDirector.Part.STALK)
	menace.hiss = 0.8
	player.global_position = Vector3(0, 0.02, -3)
	await _wait(10)
	check(not stalker.visible and stalker.threat() == 0.0, "with nobody on the third floor it is out of sight")
	check(not (stalker.get_node("Breath") as AudioStreamPlayer3D).playing, "and nobody hears it breathe")
	await _wait(130)
	check(not stalker.is_out() and menace.part == MenaceDirector.Part.RETREAT and menace._left >= 35.0, "soon it is gone, and starts over")
	check(menace.hiss == 0.0 and not (menace.get_node("Radio") as AudioStreamPlayer).playing, "the radio is silent")
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(30)
	check(stalker.visible and not stalker._model.visible, "back upstairs it is still gone")


## In the level: black screen, and everything back.
func _test_caught() -> void:
	_direct(true)
	player.flashlight.visible = true
	player.global_position = Vector3(-22, 8.02, -13.5)
	_put(Vector3(-27, 8.02, -13.5), 1)
	menace._begin(MenaceDirector.Part.STALK)
	await _until(func() -> bool: return caught > 0, 400)
	check(caught == 1 and player.frozen, "caught")
	await _wait(170)
	check(player.global_position.y < 1.0 and not player.frozen, "he wakes at the ambulance doors: %s" % player.global_position)
	check((player.hud.get_node("Message") as Label).text.contains("Something wet"), "and is told what had him")
	check(not stalker.is_out() and menace.part == MenaceDirector.Part.RETREAT and menace._left > 30.0, "it is gone again")
	# With a save he wakes at the lantern, and what he was told is kept.
	menace.told = true
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(10)
	check(SaveGame.exists(), "the lantern in the west wing saves")
	stalker.caught_player.emit()
	await _until(func() -> bool: return current_scene != null and current_scene != level, 400)
	await _wait(10)
	menace = current_scene.get_node("Stalker/Director")
	player = current_scene.get_node("Player")
	check(player.global_position.distance_to(Vector3(-8.6, 8, -6.4)) < 0.3 and menace.told and menace.part == MenaceDirector.Part.RETREAT and not menace.stalker.is_out(), "he wakes there, it is away, and he still knows the drops: %s %s" % [player.global_position, menace.told])


func _direct(on: bool) -> void:
	menace.set_physics_process(on)


func _test_tendrils() -> void:
	var springs: SpringBoneSimulator3D = skeleton.get_node("Tendrils")
	check(springs.setting_count == 12, "8 wisps, 3 snares and a tongue")
	_put(Vector3(-28, 8.02, -13.5), 1)
	await _wait(3)
	check(not springs.active, "at rest while he is far away")
	_put(Vector3(-22, 8.02, -13.5), 1)
	player.flashlight.visible = false
	player.global_position = Vector3(-15, 8.02, -9)
	await _wait(20)
	check(springs.active, "alive when he is near")
	var missing := 0
	for i in springs.setting_count:
		missing += int(springs.get_root_bone(i) < 0 or springs.get_end_bone(i) < 0)
	check(missing == 0, "each on its bones")
	# Crawling, nothing that swings goes through the floor. The skeleton has the swung pose only just after the springs.
	var lowest := {}
	var measure := func() -> void:
		for tip: String in ["Tongue4", "Snare15", "Snare25", "Snare35"]:
			lowest[tip] = minf(lowest.get(tip, INF), _bone(tip).y - FLOOR)
	springs.modification_processed.connect(measure)
	await _wait(90)
	springs.modification_processed.disconnect(measure)
	check(lowest.size() == 4 and lowest.values().min() > -0.03, "tongue and snares stay on the floor: %s" % lowest)


func _put(at: Vector3, next: int) -> void:
	stalker.put(at, next)


func _bone(name: String) -> Vector3:
	return (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(name))).origin


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _until(done: Callable, ticks: int) -> void:
	for i in ticks:
		if done.call():
			return
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failures += int(not ok)
