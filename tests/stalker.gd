extends SceneTree
## The stalker of the third floor: model, its way over floor, walls and ceiling, its warnings and its hunt.
##   godot --headless --path . --fixed-fps 60 -s tests/stalker.gd -- round
##   (parts: body, feet, climb, round, tendrils, holes, senses, fall, strike, escape, refuge, gate, ends, windows, drops,
##   alarm, away, caught, over_him, look_up, walls, passes, wakes, lies,
##   snares, snares_miss, snares_run, smash, breaks_in)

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
	menace.lies = 0.0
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
	for part: String in args if args else PackedStringArray(["body", "feet", "climb", "round", "tendrils", "holes", "senses", "fall", "strike", "escape", "refuge", "gate", "ends", "windows", "drops", "alarm", "away", "caught", "over_him", "look_up", "walls", "passes", "wakes", "lies", "snares", "snares_miss", "snares_run", "smash", "breaks_in"]):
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
	player.rotation.y = PI / 2.0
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
	# The distance in the frame before, because then it takes hold of him.
	var off := [0.0]
	await _until(func() -> bool:
		if caught == 0:
			off[0] = stalker._flat_distance(player.global_position)
		return caught > 0, 300)
	check(caught == 1 and off[0] > 1.4 and off[0] < Stalker.GRASP, "who stands still is caught, from %.1f m" % off[0])
	# Who walks away is caught too. Who runs is not.
	for one: Array in [[player.walk_speed, true, "who walks away is caught"], [player.run_speed, false, "who runs gets out of its reach"]]:
		# Until the level has put him back.
		await _wait(200)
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
	await _wait(200)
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
			inside = inside or stalker.is_in_refuge(stalker.global_position)
		check(not inside and caught == 0 and stalker.state != Hunter.State.HUNT, "it does not get into " + one[1])
		_put(Vector3(-18.4, 8.02, -11), 2)
		var places: Array[Vector3] = [one[0]]
		stalker.lure(places)
		await _until(func() -> bool: return stalker._flat_distance(stalker.door_of(one[0])) < 1.0, 60 * 8)
		check(stalker._flat_distance(stalker.door_of(one[0])) < 1.0, "but as far as its door")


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
		check(menace.stalker.way_length(stalker.door_of(one[0]), menace._hole) >= MenaceDirector.COMES_OUT and not menace._sees(menace._hole), "it will come out %.0f m away, where he does not look" % stalker.way_length(stalker.door_of(one[0]), menace._hole))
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
	await _wait(200)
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


# ---------------------------------------------------------------- the ambush from the ceiling

## He stands with his back to it, and does not look up.
func _test_over_him() -> void:
	_direct(true)
	for one: Array in [[Vector3(-20, 8.02, -13.5), -PI / 2.0, Vector3(-28, 8.02, -13.5), "in the corridor"], [Vector3(-17.4, 8.02, -9.0), -PI / 2.0, Vector3(-18.4, 8.02, -14.0), "round the corner"]]:
		player.flashlight.visible = true
		player.global_position = one[0]
		player.rotation.y = one[1]
		player.head.rotation.x = 0.0
		stalker.put(one[2], 1 if one[2].x < -20.0 else 3, true)
		stalker.stays_up = true
		if one[2].x > -20.0:
			# It has heard him, and comes to look.
			stalker._last_known = player.global_position
			stalker._enter(Hunter.State.SEARCH)
		menace._begin(MenaceDirector.Part.STALK)
		menace._left = 0.0
		var hiss: AudioStreamPlayer3D = stalker.get_node("Hiss")
		hiss.stop()
		await _until(func() -> bool: return stalker.state == Hunter.State.AMBUSH, 400)
		check(stalker.state == Hunter.State.AMBUSH and not hiss.playing, "%s it has seen him, and he does not know it" % one[3])
		await _until(stalker.hangs_over_him, 500)
		var head := _bone("Head")
		var eyes := player.head.global_position
		check(stalker.hangs_over_him() and stalker.on == Stalker.On.CEILING, "it hangs over him, though its time is up")
		await _wait(50)
		head = _bone("Head")
		check(Vector2(head.x - eyes.x, head.z - eyes.z).length() < 0.35 and head.y - eyes.y > 0.3, "its head %.1f m over his, %.1f m beside it" % [head.y - eyes.y, Vector2(head.x - eyes.x, head.z - eyes.z).length()])
		var before := 0
		var landed: Array[Vector3] = []
		var ticks := 50
		while stalker.hangs_over_him() and ticks < 400:
			await physics_frame
			ticks += 1
			for i in menace._stains.size():
				var stain: Vector3 = menace._stains[i].global_position
				if menace._stain_age[i] < 0.02 and not landed.has(stain):
					landed.append(stain)
					before += int((stain - player.global_position).dot(-player.global_basis.z) > 0.4)
		check(before >= 3, "%d drops land before his feet" % before)
		check(absf(ticks / 60.0 - Stalker.HANGS_FOR) < 0.2 and stalker.on == Stalker.On.FALLING, "after %.1f s it drops" % (ticks / 60.0))
		await _until(func() -> bool: return stalker.on == Stalker.On.FLOOR, 60)
		var to := stalker.global_position - player.global_position
		check(to.normalized().dot(-player.global_basis.z) > 0.5 and to.length() > 1.9 and to.length() < 2.7, "in front of him, %.1f m away" % to.length())
		caught = 0
		await _until(func() -> bool: return caught > 0, 120)
		check(caught == 1, "and who still stands there is caught")
		await _wait(200)


## Whoever looks up, runs, or walks on gets away.
func _test_look_up() -> void:
	var start := func() -> void:
		player.flashlight.visible = true
		player.global_position = Vector3(-20, 8.02, -13.5)
		player.rotation.y = -PI / 2.0
		player.head.rotation.x = 0.0
		stalker.put(Vector3(-26, 8.02, -13.5), 1, true)
		stalker.stays_up = true
	start.call()
	await _until(stalker.hangs_over_him, 500)
	await _wait(40)
	check(stalker.hangs_over_him() and not stalker.is_seen(), "over him, unseen")
	player.head.rotation.x = 0.35
	await _wait(3)
	check(stalker.hangs_over_him(), "a little higher is not enough")
	player.head.rotation.x = 0.9
	await _wait(3)
	check(stalker.is_seen() and stalker.state == Hunter.State.LISTEN and (stalker.get_node("Hiss") as AudioStreamPlayer3D).playing, "he looks up: it hisses")
	var ticks := 0
	while stalker.on != Stalker.On.FLOOR and ticks < 200:
		await physics_frame
		ticks += 1
	check(ticks > 60 and stalker.state == Hunter.State.HUNT, "and he has %.1f s before it is down" % (ticks / 60.0))
	# He walks faster than it creeps.
	start.call()
	await _until(func() -> bool: return stalker.state == Hunter.State.AMBUSH, 60)
	for i in 60:
		player.global_position.x += player.walk_speed / 60.0
		await physics_frame
		if player.global_position.x > -17.4:
			break
	check(stalker.state == Hunter.State.AMBUSH and not stalker.hangs_over_him(), "walking on, he keeps ahead of it")
	# Round the corner and away: it gives up.
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(60 * 5)
	check(stalker.state == Hunter.State.PATROL and stalker.on == Stalker.On.CEILING, "out of sight, it goes back to its round")
	# In the lamp it does not even try.
	start.call()
	player.rotation.y = PI / 2.0
	await _until(func() -> bool: return stalker.state != Hunter.State.PATROL, 60)
	check(stalker.state == Hunter.State.LISTEN, "seen from afar it hisses at once")
	# Nor does it come over him in the chapel.
	stalker.put(Vector3(-24, 8.02, -13.5), 1, true)
	player.global_position = Vector3(-26, 8.02, -9)
	await _wait(120)
	check(stalker.state == Hunter.State.PATROL, "nor in the chapel")


# ---------------------------------------------------------------- flat on a wall

## All its walls are good ones, and it hangs flat on them.
func _test_walls() -> void:
	var patch: MeshInstance3D = stalker.get_node("Patch")
	var space := stalker.get_world_3d().direct_space_state
	for wall in menace.walls:
		var there := stalker.lie_in_wait(wall)
		var at := stalker.patch_place()
		var flat := there
		# The whole patch, swollen too, has solid wall behind it, and nothing before it.
		for x: float in [-0.7, 0.0, 0.7]:
			for y: float in [-0.7, 0.0, 0.7]:
				var side := stalker._normal.cross(Vector3.UP) * x + Vector3.UP * y
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + side + stalker._normal * 0.8, at + side - stalker._normal * 0.2, 1))
				flat = flat and not hit.is_empty() and absf((hit.position - at).dot(stalker._normal)) < 0.03
		check(flat and patch.global_position.distance_to(at) < 0.01 and patch.global_basis.z.dot(stalker._normal) > 0.99, "flat on the wall at (%.1f, %.1f)" % [at.x, at.z])
		check(Vector2(at.x - wall.x, at.z - wall.z).length() < 1.1 and stalker.way_length(wall, stalker.patrol[4]) < INF, "and it can get down from there")
	await _wait(2)
	check(patch.visible and not stalker._model.visible and not stalker.get_collision_layer_value(3) and stalker.threat() < 1.0, "only the patch is to be seen")
	check(not (stalker.get_node("Breath") as AudioStreamPlayer3D).playing, "and it holds its breath")
	check(patch.get_aabb().size.z < 0.01 and (patch.material_override as ShaderMaterial).get_shader_parameter("swell") == 0.0, "it is as flat as can be")
	var hears := player.global_position
	stalker.vanish()
	check(not patch.visible and not stalker.is_out() and hears == player.global_position, "and gone")


## Walking past, or crouching, with the lamp on it for a moment, is safe.
func _test_passes() -> void:
	for wall in menace.walls:
		stalker.lie_in_wait(wall)
		var out := stalker._normal
		var along := out.cross(Vector3.UP)
		# On the far side of the middle of the corridor, 1.9 m from the wall.
		var middle := stalker._foot + out * 1.9 + Vector3.UP * 0.02
		var nearest := INF
		player.flashlight.visible = true
		player.head.rotation.x = 0.0
		player.rotation.y = atan2(-along.x, -along.z)
		for i in 130:
			player.velocity = along * player.walk_speed
			player.global_position = middle + along * (-3.6 + i * player.walk_speed / 60.0)
			nearest = minf(nearest, player.global_position.distance_to(stalker._foot))
			await physics_frame
		player.velocity = Vector3.ZERO
		check(stalker.on == Stalker.On.FLAT and stalker.swollen == 0.0, "he walks past the one at (%.1f, %.1f), %.1f m away" % [stalker._foot.x, stalker._foot.z, nearest])
	stalker.vanish()


## What wakes it, and what then happens.
func _test_wakes() -> void:
	var wall := menace.walls[3]
	for one: Array in [["who stands beside it", 1.5, false, 0.0, 1.2], ["who keeps his lamp on it", 3.0, true, 0.0, 1.5], ["who runs past it", 2.6, false, 5.4, 0.0], ["who touches it", 0.6, false, 1.0, 0.0]]:
		stalker.lie_in_wait(wall)
		var out := stalker._normal
		player.head.rotation.x = 0.0
		player.flashlight.visible = one[2]
		player.rotation.y = atan2(out.x, out.z) if one[2] else atan2(-out.x, -out.z)
		player.global_position = stalker._foot + out.rotated(Vector3.UP, 0.7 if one[1] == 3.0 else 0.0) * one[1] + Vector3.UP * 0.02
		if one[2]:
			var to := stalker.patch_place() - player.head.global_position
			player.rotation.y = atan2(-to.x, -to.z)
		var along := out.cross(Vector3.UP)
		var ticks := 0
		while stalker.swollen == 0.0 and ticks < 200:
			if one[3] > 0.0:
				# Moves on the spot. get_real_velocity() is what makes the noise.
				player.velocity = along * one[3]
				player.move_and_slide()
				player.global_position = stalker._foot + out * one[1] + Vector3.UP * 0.02
			await physics_frame
			ticks += 1
		player.velocity = Vector3.ZERO
		player.move_and_slide()
		check(stalker.swollen > 0.0 and absf(ticks / 60.0 - one[4]) < 0.15, "%s wakes it, after %.1f s" % [one[0], ticks / 60.0])
	# It swells for 0.8 s. He is 1.5 m away and stands there: held, and then hunted.
	player.snagged = 0.0
	stalker.lie_in_wait(wall)
	player.global_position = stalker._foot + stalker._normal * 1.5 + Vector3.UP * 0.02
	stalker.wake_up()
	check((stalker.get_node("Hiss") as AudioStreamPlayer3D).playing, "it hisses")
	var ticks := 0
	while stalker.on == Stalker.On.FLAT and ticks < 200:
		await physics_frame
		ticks += 1
	check(absf(ticks / 60.0 - Stalker.SWELLS) < 0.05, "it swells for %.2f s" % (ticks / 60.0))
	check(player.snagged > 0.6 and stalker.state == Hunter.State.HUNT, "whoever is within 2 m then is held, and hunted")
	await _wait(12)
	var grab: MeshInstance3D = stalker.get_node("Grab")
	var tip := grab.global_transform * Vector3(0, 0, 1)
	check(grab.visible and tip.distance_to(player.head.global_position) < 0.7, "its tendrils reach him: %.1f m from his eyes" % tip.distance_to(player.head.global_position))
	await _until(func() -> bool: return stalker.on == Stalker.On.FLOOR, 200)
	check(stalker.on == Stalker.On.FLOOR and stalker._model.global_basis.x.length() > 0.99 and stalker._model.global_basis.y.y > 0.99, "it comes down the wall, in its full size")
	check(not grab.visible and not (stalker.get_node("Patch") as MeshInstance3D).visible, "and leaves nothing on it")
	# Held, he is half as fast, and only for a moment.
	stalker.vanish()
	player.global_position = Vector3(-22, 8.02, -13.5)
	player.rotation.y = PI / 2.0
	player.set_physics_process(true)
	player.touch_move = Vector2(0, -1)
	await _wait(40)
	player.snagged = 0.7
	await _wait(20)
	var slow := player.velocity.length()
	await _wait(40)
	var quick := player.velocity.length()
	player.touch_move = Vector2.ZERO
	player.set_physics_process(false)
	check(absf(slow - 1.7) < 0.2 and absf(quick - 3.4) < 0.2, "held, he makes %.1f m/s instead of %.1f" % [slow, quick])
	# Whoever gets out of its reach in time is not held, and whoever runs then gets away.
	player.snagged = 0.0
	caught = 0
	stalker.lie_in_wait(wall)
	player.global_position = stalker._foot + stalker._normal * 1.5 + Vector3.UP * 0.02
	stalker.wake_up()
	var held := false
	var gap := INF
	await _wait(18)
	for i in 200:
		player.global_position = player.global_position.move_toward(Vector3(-26.0, 8.02, -13.2), player.run_speed / 60.0)
		held = held or player.snagged > 0.0
		if player.global_position.x < -25.9:
			break
		if stalker.on != Stalker.On.FLAT:
			gap = minf(gap, stalker._flat_distance(player.global_position))
		await physics_frame
	check(not held and caught == 0 and gap > 1.5, "whoever runs off as it swells is not held, and keeps %.1f m ahead to the chapel" % gap)


## The director: when it lies on a wall, and for how long.
func _test_lies() -> void:
	_direct(true)
	var visit := func() -> void:
		menace._begin(MenaceDirector.Part.WARNING)
		menace._since = MenaceDirector.WARNS_FOR
		await _wait(2)
	player.flashlight.visible = true
	player.global_position = Vector3(-22, 8.02, -13.5)
	player.rotation.y = -PI / 2.0
	menace.restart()
	menace.lies = 1.0
	menace.told = false
	await visit.call()
	check(stalker.on == Stalker.On.HOLE, "the first time it comes out of a hole")
	menace.restart()
	menace.told = true
	await visit.call()
	check(stalker.on == Stalker.On.FLAT and menace.part == MenaceDirector.Part.STALK, "later it may lie on a wall")
	var far := stalker.way_length(player.global_position, menace._wall)
	check(far > 4.0 and far < 18.0 and not menace._sees_wall(menace._wall), "%.0f m away, where he does not look" % far)
	check(menace._left >= 40.0 and menace._left <= 60.0, "for %.0f s" % menace._left)
	# Not on a wall so near that the radio crackles a little.
	for wall in menace.walls:
		if wall.distance_to(player.global_position) > menace._wall.distance_to(player.global_position):
			menace._wall = wall
	stalker.lie_in_wait(menace._wall)
	menace.hiss = 0.0
	await _wait(60)
	check(menace.hiss < 0.05 and menace._falling.is_empty(), "%.0f m away his radio is silent, and nothing drips" % menace._wall.distance_to(player.global_position))
	# It does not go while he looks at it.
	menace._wall = menace.walls[3]
	stalker.lie_in_wait(menace._wall)
	player.global_position = Vector3(-26, 8.02, -13.6)
	menace._left = 0.0
	await _wait(60)
	check(stalker.on == Stalker.On.FLAT, "its time is up, but he looks that way")
	player.rotation.y = PI / 2.0
	await _wait(3)
	check(not stalker.is_out() and menace.part == MenaceDirector.Part.RETREAT, "he turns away, and it is gone")
	await visit.call()
	check(stalker.on == Stalker.On.HOLE, "never twice in a row")
	menace.restart()
	menace.grid.turn_on("3F")
	await visit.call()
	check(stalker.on == Stalker.On.HOLE, "and not when the third floor has power")
	menace.grid.turn_off("3F")
	# Near it the radio crackles a little. Woken, it is a hunt.
	menace.restart()
	await visit.call()
	player.global_position = stalker._foot + stalker._normal * 1.9 + Vector3.UP * 0.02
	player.flashlight.visible = false
	player.velocity = Vector3(1, 0, 0)
	await _wait(40)
	check(stalker.on == Stalker.On.FLAT and menace.hiss > 0.15 and menace.hiss < 0.4, "near it his radio crackles")
	player.velocity = Vector3.ZERO
	stalker.wake_up()
	await _until(func() -> bool: return menace.part == MenaceDirector.Part.HUNT, 120)
	check(menace.part == MenaceDirector.Part.HUNT, "woken, it hunts")
	# A wrong answer in the chapel calls it off the wall.
	menace.restart()
	menace._was_on_wall = false
	player.global_position = Vector3(-26, 8.02, -4.5)
	await visit.call()
	check(stalker.on == Stalker.On.FLAT, "he is in the chapel, and it lies outside")
	(level.get_node("Chapel/Window/Rose") as RoseWindow).alarmed.emit()
	await _until(func() -> bool: return stalker._flat_distance(Vector3(-26, 8, -13.2)) < 1.2 and stalker.on != Stalker.On.CLIMBING, 60 * 14)
	check(stalker._flat_distance(Vector3(-26, 8, -13.2)) < 1.2, "a wrong answer there draws it to the doors")
	menace.lies = 0.0


## He runs with real input, because only his real speed tells the snares where to fly.
func _run_from(at: Vector3, yaw: float, run := true) -> void:
	stalker.vanish()
	caught = 0
	player.rest()
	player.velocity = Vector3.ZERO
	player.global_position = at + Vector3.UP * 0.02
	player.rotation.y = yaw
	player.flashlight.visible = true
	player.set_physics_process(true)
	player.touch_move = Vector2(0, -1)
	if run:
		Input.action_press("run")
	await _wait(20)


func _stop() -> void:
	Input.action_release("run")
	player.touch_move = Vector2.ZERO
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO


## It hunts him from here, and has done so for longer than before its first throw.
func _hunts(at: Vector3, next: int, waits := 0.0) -> void:
	_put(at + Vector3.UP * 0.02, next)
	stalker._last_known = player.global_position
	stalker._unseen = 0.0
	stalker._enter(Hunter.State.HUNT)
	stalker._snares_wait = waits


## In the long corridor, east along z -13.5.
func _test_snares() -> void:
	await _run_from(Vector3(-26, 8, -13.5), -PI / 2.0)
	_hunts(Vector3(player.global_position.x - 5.5, 8, -13.5), 1)
	await _wait(1)
	check(stalker.snares == Stalker.Snares.WIND_UP and (stalker.get_node("Lash") as AudioStreamPlayer3D).playing, "at somebody who runs 5.5 m ahead it raises its right arm, and that can be heard")
	var ticks := 0
	var look: MeshInstance3D = stalker.get_node("Snares")
	var lashes := false
	var longest := 0.0
	while player.snagged <= 0.0 and ticks < 120:
		await physics_frame
		ticks += 1
		lashes = lashes or stalker._animations.current_animation == "Lash"
		if stalker.snares == Stalker.Snares.FLY:
			longest = maxf(longest, stalker._hand().distance_to(stalker._snares_end))
	check(player.snagged > 0.6 and ticks / 60.0 > 0.5 and ticks / 60.0 < 0.9, "whoever runs straight on is hit %.2f s later" % (ticks / 60.0))
	check(lashes and look.visible and longest > 3.0 and longest <= Stalker.SNARES_REACH + 0.01, "its arm throws them, %.1f m far" % longest)
	await _wait(2)
	var tip := look.global_transform * Vector3(0, 0, stalker._hand().distance_to(stalker._snares_end))
	check(tip.distance_to(player.head.global_position) < 0.9, "they hold him: %.1f m from his eyes" % tip.distance_to(player.head.global_position))
	await _wait(18)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	check(absf(speed - 2.7) < 0.2, "he runs at %.1f m/s instead of 5.4" % speed)
	await _until(func() -> bool: return player.snagged <= 0.0, 60)
	await _wait(20)
	check(stalker.snares == Stalker.Snares.REST and not look.visible, "after 0.7 s they let go and are gone")
	_stop()
	# The next comes no sooner than 6 s later. The first comes no sooner than 1.5 s after the hunt began.
	check(stalker._snares_wait > 5.0, "it takes %.1f s until the next" % stalker._snares_wait)
	stalker.vanish()
	_put(Vector3(-28, 8.02, -13.5), 1)
	stalker._enter(Hunter.State.HUNT)
	check(stalker._snares_wait >= Stalker.FIRST_SNARES, "and %.1f s at the start of a hunt" % stalker._snares_wait)
	# Not at somebody who walks, not at arm's length, not from too far.
	for one: Array in [["who walks", false, 5.5], ["who runs right before it", true, 2.6], ["who runs 9 m away", true, 9.0]]:
		await _run_from(Vector3(-20.6 if one[2] > 9.0 else -26.0, 8, -13.5), -PI / 2.0, one[1])
		_hunts(Vector3(player.global_position.x - one[2], 8, -13.5), 1)
		var thrown := false
		for i in 20:
			await physics_frame
			thrown = thrown or stalker.snares != Stalker.Snares.REST
		_stop()
		check(not thrown, "not at somebody " + one[0])
	# From the least and from the most they reach: both hit, and even the nearest one alone does not get him caught.
	for far: float in [3.6, 6.4]:
		await _run_from(Vector3(-29.2 if far < 5.0 else -26.4, 8, -13.5), -PI / 2.0)
		_hunts(Vector3(player.global_position.x - far, 8, -13.5), 1)
		var hit := false
		var most := 0.0
		var nearest := INF
		var x := player.global_position.x
		while player.global_position.x < -18.2:
			await physics_frame
			hit = hit or player.snagged > 0.0
			if stalker.snares == Stalker.Snares.FLY:
				most = maxf(most, stalker._hand().distance_to(stalker._snares_end))
			nearest = minf(nearest, stalker._flat_distance(player.global_position))
		_stop()
		check(hit and caught == 0 and nearest > stalker.reach, "thrown at %.1f m they fly %.1f m and hit, he runs %.1f m and is never nearer than %.1f m" % [far, most, player.global_position.x - x, nearest])
		stalker.vanish()
	# The jolt is over, and his view is straight again.
	await _wait(40)
	check((player._eyes.rotation as Vector3).length() < 0.01, "his view is straight again")
	stalker.vanish()


## What saves him from them: another way than the one he was running.
func _test_snares_miss() -> void:
	for one: Array in [["who stops", 0.0, false], ["who turns round", PI, true], ["who dodges to the side", PI / 2.0, true]]:
		await _run_from(Vector3(-25.5, 8, -13.4), -PI / 2.0)
		_hunts(Vector3(player.global_position.x - 6.0, 8, -13.5), 1)
		await _until(func() -> bool: return stalker.snares == Stalker.Snares.WIND_UP, 30)
		player.rotation.y -= one[1]
		if not one[2]:
			player.touch_move = Vector2.ZERO
		var thrown := false
		var hit := false
		var nearest := INF
		for i in 60:
			await physics_frame
			thrown = thrown or stalker.snares == Stalker.Snares.FLY
			hit = hit or player.snagged > 0.0
			if stalker.snares == Stalker.Snares.FLY:
				nearest = minf(nearest, stalker._snares_aim.distance_to(player.global_position + Vector3.UP))
		_stop()
		check(thrown and not hit, "%s while its arm goes up is missed by %.1f m" % [one[0], nearest])
		stalker.vanish()
	# Round the corner: from the long corridor north through the opening at x -18.4.
	await _run_from(Vector3(-18.4, 8, -13.4), PI)
	_hunts(Vector3(-23.5, 8, -13.5), 1)
	await _until(func() -> bool: return stalker.snares == Stalker.Snares.WIND_UP, 30)
	var threw := stalker.snares == Stalker.Snares.WIND_UP
	var hit := false
	for i in 70:
		await physics_frame
		hit = hit or player.snagged > 0.0
	_stop()
	check(threw and not hit and stalker.snares != Stalker.Snares.HOLD, "round the corner they do not reach him")
	stalker.vanish()


## With real input, his breath and the snares as they come: he still gets away over the ways of the escape test.
func _test_snares_run() -> void:
	for one: Array in [
			[Vector3(-12, 8, -9), Vector3(-19.5, 8, -8.6), [Vector3(-11, 8, -9), Vector3(-8, 8, -7), Vector3(-6.1, 8, -6.95), Vector3(-3, 8, -7)], "out of the open gate, 7 m ahead"],
			[Vector3(-19.5, 8, -13.5), Vector3(-18.2, 8, -8.0), [Vector3(-26, 8, -13.0)], "to the chapel, 6 m ahead"],
			[Vector3(-12, 8, -9), Vector3(-9.9, 8, -8.8), [Vector3(-17.6, 8, -8.6), Vector3(-18.0, 8, -7.2)], "to the stairs, 2 m ahead"]]:
		if one[3].contains("gate"):
			floor_3.gate.open(true)
			menace.gate_link.enabled = true
			await _wait(5)
		var first: Vector3 = one[2][0]
		await _run_from(one[0], atan2(one[0].x - first.x, one[0].z - first.z))
		_hunts(one[1], 0, Stalker.FIRST_SNARES)
		var thrown := 0
		var hits := 0
		var was := Stalker.Snares.REST
		var nearest := INF
		var ticks := 0
		for point: Vector3 in one[2]:
			while Vector2(point.x - player.global_position.x, point.z - player.global_position.z).length() > 0.25 and ticks < 600:
				var to := point - player.global_position
				player.rotation.y = atan2(-to.x, -to.z)
				await physics_frame
				ticks += 1
				if stalker.snares != was:
					thrown += int(stalker.snares == Stalker.Snares.WIND_UP)
					hits += int(stalker.snares == Stalker.Snares.HOLD)
					was = stalker.snares
				nearest = minf(nearest, stalker._flat_distance(player.global_position))
		_stop()
		check(caught == 0 and ticks < 600, "%s: %.1f s, thrown %d, hit %d, never nearer than %.1f m" % [one[3], ticks / 60.0, thrown, hits, nearest])
		stalker.vanish()


## It hunts him into the chapel. The pews hold twice.
func _test_smash() -> void:
	var pews := stalker.pews
	var doors: DoubleDoor = level.get_node("Chapel/Doors")
	doors.open(true)
	_direct(true)
	menace.told = true
	for time in 2:
		caught = 0
		player.global_position = Vector3(-26, 8.02, -6.0)
		player.flashlight.visible = true
		player.hud.show_message("")
		_put(Vector3(-20, 8.02, -13.5), 2)
		menace._begin(MenaceDirector.Part.HUNT)
		stalker._last_known = Vector3(-26, 8, -12.7)
		# It has not seen him for a while when the last blow falls. That alone does not send it away.
		stalker._unseen = 4.0
		stalker._enter(Hunter.State.HUNT)
		await _until(func() -> bool: return stalker.state == Hunter.State.SMASH, 300)
		check(stalker.state == Hunter.State.SMASH and stalker._flat_distance(Stalker.HACKS_FROM) < 0.6, "time %d: it stops at the pews" % (time + 1))
		var ticks := 0
		var blows: Array[int] = []
		var before := pews.blows
		while stalker.state == Hunter.State.SMASH and ticks < 600:
			await physics_frame
			ticks += 1
			if pews.blows != before:
				before = pews.blows
				blows.append(ticks)
		check(pews.blows == 3 * (time + 1) and blows.size() == 3, "three blows, %d in all" % pews.blows)
		check(absf(blows[1] - blows[0] - 90) < 8 and absf(blows[2] - blows[1] - 90) < 8, "one every %.1f s" % ((blows[2] - blows[0]) / 120.0))
		var said := _message()
		check(("hold, for now" if time == 0 else "not hold another") in said, "he is told: " + said)
		await _until(func() -> bool: return menace.part == MenaceDirector.Part.RETREAT, 300)
		check(menace.part == MenaceDirector.Part.RETREAT and caught == 0, "then it goes")
		check(stalker.is_in_refuge(player.global_position) and not pews.is_broken and not pews._collision.disabled, "and the chapel is still safe")
		check(pews.get_prompt(player) != "" and not stalker.chapel_link.enabled, "the gap is still the only way in")
		menace.restart()
	# A wrong answer only calls it to the doors.
	menace.restart()
	_direct(false)
	_put(Vector3(-20, 8.02, -13.5), 2)
	var places: Array[Vector3] = [stalker.door_of(Vector3(-26, 8, -4))]
	stalker.lure(places)
	for i in 60 * 8:
		await physics_frame
	check(pews.blows == 6 and stalker.state != Hunter.State.SMASH, "a noise in there does not make it hack at the pews")
	# Nor does it if it lost him elsewhere.
	_put(Vector3(-20, 8.02, -13.5), 2)
	stalker._last_known = Vector3(-18.4, 8, -9)
	stalker._unseen = 1.0
	stalker._enter(Hunter.State.HUNT)
	for i in 60 * 6:
		await physics_frame
	check(pews.blows == 6, "nor if it saw him last somewhere else")
	# What is saved comes back, as it was.
	var state := pews.save_state()
	var beam := pews._tilt(0)
	pews.load_state(state)
	check(pews.blows == 6 and pews._tilt(0).is_equal_approx(beam) and pews._chips.size() == 6 * PewBarricade.CHIPS_EACH, "saved and loaded they look the same")
	stalker.vanish()


## The third time they burst. It goes once more, and from then on it comes in.
func _test_breaks_in() -> void:
	var pews := stalker.pews
	(level.get_node("Chapel/Doors") as DoubleDoor).open(true)
	pews.load_state({"blows": 6})
	check(stalker.way_length(Vector3(-26, 8, -13), Vector3(-26, 8, -7)) == INF, "no way in for it yet")
	caught = 0
	_direct(true)
	menace.told = true
	player.global_position = Vector3(-26, 8.02, -8.0)
	player.flashlight.visible = true
	_put(Vector3(-20, 8.02, -13.5), 2)
	menace._begin(MenaceDirector.Part.HUNT)
	stalker._last_known = Vector3(-26, 8, -12.7)
	stalker._unseen = 1.0
	stalker._enter(Hunter.State.HUNT)
	await _until(func() -> bool: return pews.is_broken, 60 * 15)
	check(pews.is_broken and pews.blows == 9, "the ninth blow breaks them")
	check("Nothing keeps it out" in _message(), "he is told: " + _message())
	await _wait(3)
	check(pews._collision.disabled and pews.get_prompt(player) == "", "the way is open, and there is no gap to crawl through")
	var inside := false
	for i in 60 * 6:
		await physics_frame
		inside = inside or Stalker.CHAPEL.has_point(stalker.global_position)
	check(not inside and caught == 0 and menace.part == MenaceDirector.Part.RETREAT, "this time it only screams at him, and goes")
	# Everything lies on the floor, and nothing high in the way. Without a screen the places of the pieces cannot be read.
	if DisplayServer.get_name() != "headless":
		var lowest := INF
		var high := 0.0
		for name: String in ["Oak", "OakEdges", "Chips"]:
			var part: MultiMeshInstance3D = pews.get_node(name)
			for i in part.multimesh.visible_instance_count if part.multimesh.visible_instance_count >= 0 else part.multimesh.instance_count:
				var piece := part.multimesh.get_instance_transform(i)
				for corner in 8:
					var at := piece * (Vector3(corner & 1, (corner >> 1) & 1, corner >> 2) - Vector3.ONE * 0.5)
					lowest = minf(lowest, at.y)
					if absf(at.x) < 0.95:
						high = maxf(high, at.y)
		check(lowest > -0.06 and high < 0.3, "the pieces lie on the floor, in the way in no higher than %.0f cm" % (high * 100.0))
	# He walks out on his feet.
	menace.restart()
	_direct(false)
	await _run_from(Vector3(-26, 8, -9.0), 0.0, false)
	await _wait(100)
	_stop()
	check(player.global_position.z < -12.8 and absf(player.global_position.y - 8.0) < 0.1, "he can walk out through the doors")
	# From now on it follows him in, to the altar too.
	check(not stalker.is_in_refuge(Vector3(-26, 8, -8)) and stalker.is_in_refuge(Vector3(-14.25, 8, -5)), "the chapel is no refuge any more, the cell still is")
	await _until(func() -> bool: return stalker.way_length(Vector3(-26, 8, -13), Vector3(-26, 8, -7)) < INF, 60)
	for one: Array in [["in the aisle", Vector3(-26, 8.02, -7)], ["at the altar", Vector3(-26.2, 8.32, -4.1)], ["beside the altar", Vector3(-28.4, 8.32, -2.7)]]:
		caught = 0
		player.global_position = one[1]
		player.flashlight.visible = true
		_put(Vector3(-22, 8.02, -13.5), 2)
		stalker._last_known = Vector3(-26, 8, -12.7)
		stalker._unseen = 0.5
		stalker._enter(Hunter.State.HUNT)
		stalker._last_known = player.global_position
		await _until(func() -> bool:
			# The lantern on the altar saves, and then the level would start again.
			SaveGame.erase()
			return caught > 0, 60 * 10)
		check(caught == 1, "it catches him " + one[0])
		await _wait(200)
	# It finds out again, too.
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	_put(Vector3(-26, 8.02, -7), 2)
	stalker.leave()
	await _until(func() -> bool: return not stalker.is_out(), 60 * 25)
	check(not stalker.is_out(), "and it finds its way out again")
	# Saved and loaded.
	pews.load_state(pews.save_state())
	await _wait(3)
	check(pews.is_broken and pews._collision.disabled, "broken they stay, saved and loaded")
	stalker.vanish()


func _message() -> String:
	return (player.hud.get_node("Message") as Label).text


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
