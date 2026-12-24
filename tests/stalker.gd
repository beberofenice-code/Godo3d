extends SceneTree
## The stalker of the third floor: model, its way over floor, walls and ceiling, and how it gets out of the way.
##   godot --headless --path . --fixed-fps 60 -s tests/stalker.gd -- round
##   (parts: body, feet, climb, round, shy, harmless, away, tendrils)

const FLOOR := 8.0
const CEILING := 11.2

var level: Node
var player: Player
var stalker: Stalker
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
	skeleton = stalker.get_node("Model/Skeleton3D")
	stalker.caught_player.connect(func() -> void: caught += 1)
	for name: String in ["Jose", "Nurse"]:
		level.get_node(name).process_mode = Node.PROCESS_MODE_DISABLED
	_run()


func _run() -> void:
	player.set_physics_process(false)
	# On the third floor, but well away from it.
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["body", "feet", "climb", "round", "shy", "harmless", "away", "tendrils"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_body() -> void:
	stalker.stands = false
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
	stalker.on = Stalker.On.FLOOR
	stalker._patrol_index = 1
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
	_put(Vector3(-18.6, 8.02, -9.4), 6)
	stalker.on = Stalker.On.CEILING
	await _until(func() -> bool: return stalker.on == Stalker.On.CLIMBING, 200)
	await _until(func() -> bool: return stalker.on == Stalker.On.FLOOR, 400)
	check(stalker.on == Stalker.On.FLOOR and absf(stalker.place().y - FLOOR) < 0.03 and stalker._model.global_basis.y.y > 0.99, "and comes down again")
	check(stalker.get_collision_layer_value(3), "solid, as before")


func _test_round() -> void:
	stalker.reset()
	var been := {}
	var how := {}
	var stuck := 0.0
	var outside := 0
	for i in 60 * 48:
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


## Somebody comes toward it in the corridor: it goes up the wall and passes over his head.
func _test_shy() -> void:
	_put(Vector3(-30.5, 8.02, -13.5), 1)
	player.global_position = Vector3(-22.0, 8.02, -13.4)
	player.flashlight.visible = true
	var nearest := INF
	var low := INF
	var passed := false
	for i in 900:
		await physics_frame
		var flat := Vector2(stalker.place().x - player.global_position.x, stalker.place().z - player.global_position.z).length()
		if stalker.on == Stalker.On.FLOOR:
			nearest = minf(nearest, flat)
		elif flat < 1.5:
			low = minf(low, stalker.place().y)
			passed = true
	check(nearest > 3.0, "it is never nearer than %.1f m on the floor" % nearest)
	check(passed and low > CEILING - 0.05, "it goes over his head, along the ceiling")
	check(caught == 0, "and does him no harm")
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(60 * 14)
	check(stalker.on != Stalker.On.CLIMBING or stalker._along > 0.0, "afterwards it goes on with its round")


## Lamp on, running, in front of it for a while: nothing happens yet but a faster heart.
func _test_harmless() -> void:
	_put(Vector3(-24, 8.02, -13.5), 0)
	player.global_position = Vector3(-25.5, 8.02, -13.5)
	await _wait(30)
	check(stalker.threat() > 0.3, "his heart beats faster: %.2f" % stalker.threat())
	for i in 300:
		await physics_frame
		if stalker.state != Hunter.State.PATROL:
			break
	check(stalker.state == Hunter.State.PATROL and caught == 0, "it does not hunt yet")
	check(player.global_position.distance_to(Vector3(-25.5, 8.02, -13.5)) < 0.05, "and does not push him")


func _test_away() -> void:
	player.global_position = Vector3(0, 0.02, -3)
	await _wait(10)
	var at := stalker.global_position
	await _wait(90)
	check(stalker.global_position == at and not stalker.visible, "with nobody on the third floor it waits, unseen")
	check(not (stalker.get_node("Breath") as AudioStreamPlayer3D).playing and stalker.threat() == 0.0, "and nobody hears it breathe")
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(300)
	check(stalker.visible and stalker.global_position != at and (stalker.get_node("Breath") as AudioStreamPlayer3D).playing, "then it moves again")
	stalker.on = Stalker.On.CEILING
	stalker._solid(false)
	stalker.reset()
	await _wait(3)
	check(stalker.on == Stalker.On.FLOOR and stalker.get_collision_layer_value(3) and stalker.global_position.distance_to(Vector3(-30.4, 8, -13.5)) < 0.3, "after a catch it starts over at the far end")


func _test_tendrils() -> void:
	var springs: SpringBoneSimulator3D = skeleton.get_node("Tendrils")
	check(springs.setting_count == 12, "8 wisps, 3 snares and a tongue")
	check(not springs.active, "at rest while he is far away")
	_put(Vector3(-22, 8.02, -13.5), 1)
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
	stalker.reset()
	stalker.global_position = at
	stalker._patrol_index = next
	stalker.look_at(Vector3(stalker.patrol[next].x, at.y, stalker.patrol[next].z))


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
