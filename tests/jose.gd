extends SceneTree
## Checks Dr. Jose's size, round, senses, hunt and what stops him. One part per run, so they can run side by side:
##   godot --headless --path . --fixed-fps 60 -s tests/jose.gd -- body
##   (parts: body, round, hunt, hide, sneak, escape)

var level: Node
var player: Player
var jose: Jose
var failures := 0


func _initialize() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	_run()


func _run() -> void:
	await _wait(10)
	# It is there all the time. When it comes and goes: tests/visits.gd.
	jose.visits.stay()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["body", "round", "hunt", "hide", "sneak", "escape"]):
		await call("_test_" + part)
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_body() -> void:
	var skeleton: Skeleton3D = jose.find_children("*", "Skeleton3D", true, false)[0]
	check(skeleton.get_bone_count() == 23, "23 bones")
	var tall := (skeleton.get_node("Jose") as MeshInstance3D).get_aabb().size.y
	check(absf(tall - 2.05) < 0.03, "2.05 m tall: %.3f" % tall)
	var toes := skeleton.find_bone("LeftToes")
	var foot := skeleton.find_bone("LeftFoot")
	var ahead := skeleton.global_basis * (skeleton.get_bone_global_pose(toes).origin - skeleton.get_bone_global_pose(foot).origin)
	check(ahead.dot(-jose.global_basis.z) > 0.05, "faces the way he walks")
	check((jose.global_basis.inverse() * -(jose.get_node("Lamp") as Node3D).global_basis.z).z < -0.9, "lamp points ahead")
	var lowest := INF
	var planted := Vector3.INF
	var slide := 0.0
	for i in 600:
		await _wait(1)
		lowest = minf(lowest, (jose.get_node("Chain") as JoseChain).lowest() - jose.global_position.y)
		var ball := skeleton.global_transform * skeleton.get_bone_global_pose(toes).origin
		if i > 60 and ball.y - jose.global_position.y < 0.042 and jose.get_real_velocity().length() > Jose.WALK_SPEED - 0.05:
			if planted == Vector3.INF:
				planted = ball
			slide = maxf(slide, Vector2(ball.x - planted.x, ball.z - planted.z).length())
		else:
			planted = Vector3.INF
	check(lowest > 0.0 and lowest < 0.02, "chain drags on the floor, not under it: %.3f" % lowest)
	check(slide > 0.0 and slide < 0.06, "planted foot slides %.0f mm" % (slide * 1000.0))
	# Paths: the turnstiles and the triage booth keep him out.
	var map: RID = jose.get_world_3d().navigation_map
	check(_ends(map, Vector3(9.4, 0, -9), Vector3(28, 0, -11.5)) < 0.5, "a path leads from the lobby doors into Emergency")
	check(_ends(map, Vector3(5.6, 0, -8.2), Vector3(0, 0, -0.5)) > 1.4, "no path through the turnstiles")
	check(_ends(map, Vector3(28, 0, -11.5), Vector3(34, 0, -8.5)) > 1.0, "no path into the triage booth")


func _test_round() -> void:
	_put(Vector3(44.8, 0.02, -20.8), 0.0)
	var security: DoubleDoor = level.get_node("Lobby/Doors/ToHallway")
	var chained: DoubleDoor = level.get_node("Emergency/Quarantine/Doors")
	var far_east := -INF
	var back := false
	var still := 0
	var worst_still := 0
	for i in 60 * 60:
		await _wait(1)
		far_east = maxf(far_east, jose.global_position.x)
		still = still + 1 if jose.get_real_velocity().length() < 0.1 else 0
		worst_still = maxi(worst_still, still)
		if far_east > 17.0 and jose.global_position.x < -3.0:
			back = true
			break
	check(security.is_open, "pushes the security doors open")
	check(far_east > 17.0, "gets past the gurneys to the fire doors: x %.1f" % far_east)
	check(back, "comes back round the lobby")
	check(worst_still < 60 * 4, "never stands stuck: %.1f s at most" % (worst_still / 60.0))
	check(not chained.is_open, "leaves the chained doors shut")


func _test_hunt() -> void:
	# In the open lobby, light on, in front of him.
	_place_jose(Vector3(5.4, 0.02, -8.0), PI)
	_put(Vector3(5.4, 0.02, -1.2), 0.0)
	await _wait(3)
	check(jose.can_see_player(), "sees the player's light at 6.8 m")
	check(jose.state == Jose.State.LISTEN, "stops first")
	var caught := [false]
	jose.caught_player.connect(func() -> void: caught[0] = true)
	var ticks := 0
	var top_speed := 0.0
	while not caught[0] and ticks < 60 * 8:
		await _wait(1)
		ticks += 1
		top_speed = maxf(top_speed, jose.get_real_velocity().length())
	check(absf(top_speed - Jose.HUNT_SPEED) < 0.1, "hunts at 4.4 m/s: %.2f" % top_speed)
	check(caught[0], "the saw catches a player who stands still, after %.1f s" % (ticks / 60.0))
	check(player.frozen, "the player is held while the screen is black")
	await _wait(60 * 4)
	check(not player.frozen and player.global_position.distance_to(Vector3(39, 0, -7.2)) < 0.3, "the player wakes at the ambulance doors")
	check(jose.state == Jose.State.PATROL, "he is back on his round")

	# Behind the turnstiles: he comes close, cannot reach, and gives up.
	caught[0] = false
	_place_jose(Vector3(0, 0.02, -8.6), PI)
	_put(Vector3(0, 0.02, -0.5), 0.0)
	Input.action_press("move_back")
	_place_jose(Vector3(-4, 0.02, -2.9), -PI / 2)
	await _wait(60 * 6)
	Input.action_release("move_back")
	check(jose.state == Jose.State.HUNT and jose.global_position.distance_to(player.global_position) < 4.0, "he waits at the turnstiles: %.1f m away" % jose.global_position.distance_to(player.global_position))
	await _wait(60 * 5)
	check(not caught[0], "the turnstiles keep the player safe")
	check(jose.state == Jose.State.PATROL, "he gives up and walks on")


func _test_hide() -> void:
	# Behind him, crouched: not noticed. Standing up and running: noticed.
	level.get_node("Lobby/Doors/ToHallway").open()
	jose.reset()
	_place_jose(Vector3(9.6, 0.02, -8.0), -PI / 2)
	jose._patrol_index = 3
	_put(Vector3(5.8, 0.02, -8.7), -PI / 2)
	Input.action_press("crouch")
	await _wait(2)
	Input.action_release("crouch")
	Input.action_press("move_forward")
	var calm := true
	for i in 60 * 3:
		await _wait(1)
		calm = calm and jose.state == Jose.State.PATROL
	check(calm and jose._ignoring == 0.0, "does not notice a crouched player behind him at %.1f m" % jose.global_position.distance_to(player.global_position))
	Input.action_press("crouch")
	await _wait(2)
	Input.action_release("crouch")
	Input.action_press("run")
	await _wait(30)
	check(jose.state != Jose.State.PATROL, "hears the player run")
	Input.action_release("run")
	Input.action_release("move_forward")
	# Out of sight behind the fire doors, he looks around and then goes back to his round.
	_put(Vector3(44.8, 0.02, -20.8), 0.0)
	var ticks := 0
	while jose.state != Jose.State.PATROL and ticks < 60 * 25:
		await _wait(1)
		ticks += 1
	check(jose.state == Jose.State.PATROL, "loses a player who is gone after %.1f s" % (ticks / 60.0))
	# A dark player is seen from closer.
	_place_jose(Vector3(5.4, 0.02, -13.0), PI)
	_put(Vector3(5.4, 0.02, -1.5), 0.0)
	await _wait(1)
	check(jose.can_see_player(), "sees a light at 11.5 m")
	player.flashlight.visible = false
	check(not jose.can_see_player(), "does not see him there with the light off")


## Right behind him in the hallway: a walk is not enough, a run is.
func _test_escape() -> void:
	level.get_node("Hallway/Doors/FireDoors").open(true)
	level.get_node("Emergency/Quarantine/Doors").open(true)
	var caught := [false]
	jose.caught_player.connect(func() -> void: caught[0] = true)
	for run: bool in [true, false]:
		_put(Vector3(22.0, 0.02, -9), -PI / 2)
		_place_jose(Vector3(20.1, 0.02, -9), -PI / 2)
		await _wait(2)
		jose._enter(Hunter.State.HUNT)
		Input.action_press("move_forward")
		if run:
			Input.action_press("run")
		var ticks := 0
		while not caught[0] and player.global_position.x < 33.0 and ticks < 300:
			await _wait(1)
			ticks += 1
		Input.action_release("move_forward")
		Input.action_release("run")
		if run:
			check(not caught[0] and player.global_position.x > 32.9, "a runner gets away, with %.1f m" % player.global_position.distance_to(jose.global_position))
		else:
			check(caught[0] and ticks > 27, "a walker does not: %.1f s, with time to see the saw come" % (ticks / 60.0))


## A careful player gets by: light off, wait out of the way until he turns back, follow him, then the stairs.
func _test_sneak() -> void:
	var caught := [false]
	jose.caught_player.connect(func() -> void: caught[0] = true)
	level.get_node("Emergency/Quarantine/Doors").open()
	Input.action_press("flashlight")
	await _wait(2)
	Input.action_release("flashlight")
	_put(Vector3(21.2, 0.02, -9), PI / 2)
	# Open the fire doors while he is far off in the lobby, then step back into Emergency.
	await _until(func() -> bool: return jose.global_position.x < 3.0, 40)
	level.get_node("Hallway/Doors/FireDoors").open()
	# Round the left leaf, which stands in Emergency.
	await _follow([Vector2(24.8, -9), Vector2(25.8, -8.5), Vector2(25.5, -7)], 0.0)
	await _until(func() -> bool: return jose.global_position.x > 17.0, 60)
	check(jose.state == Jose.State.PATROL, "he comes to the fire doors without noticing")
	await _until(func() -> bool: return jose.global_position.x < 14.0, 30)
	await _follow([Vector2(25.8, -8.5), Vector2(24.8, -9), Vector2(18.2, -8.6), Vector2(16.2, -7.95), Vector2(12.4, -7.95), Vector2(9.4, -9), Vector2(6.6, -9)], 6.0)
	await _follow([Vector2(5.8, -7.6), Vector2(4.15, -8.0), Vector2(4.15, -10.5)], 5.3)
	check(not caught[0] and jose.state == Jose.State.PATROL, "a careful player reaches the stairs unseen")
	check(player.global_position.y > 0.8, "and is on the stairs: %.1f m up" % player.global_position.y)


## Walks from point to point, standing still while he is nearer than gap.
func _follow(points: Array, gap: float) -> void:
	for point: Vector2 in points:
		for i in 60 * 30:
			var at := Vector2(player.global_position.x, player.global_position.z)
			if at.distance_to(point) < 0.15 or player.frozen:
				break
			player.rotation.y = atan2(at.x - point.x, at.y - point.y)
			if player.global_position.distance_to(jose.global_position) > gap:
				Input.action_press("move_forward")
			else:
				Input.action_release("move_forward")
			await physics_frame
		Input.action_release("move_forward")


func _until(done: Callable, seconds: int) -> void:
	for i in seconds * 60:
		if done.call():
			return
		await physics_frame
	check(false, "waited %d s for nothing, he is at %.1v" % [seconds, jose.global_position])


## How far short of the goal the path stops.
func _ends(map: RID, from: Vector3, to: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(map, from, to, true)
	return INF if path.is_empty() else Vector2(path[-1].x - to.x, path[-1].z - to.z).length()


func _put(at: Vector3, angle: float) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.rotation.y = angle


func _place_jose(at: Vector3, angle: float) -> void:
	jose.reset()
	jose.global_position = at
	jose.velocity = Vector3.ZERO
	jose.rotation.y = angle


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame
