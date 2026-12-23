extends SceneTree
## Checks Lukas's size, animations and feet:
##   godot --headless --path . --fixed-fps 60 -s tests/lukas.gd

const LEFT_FOOT := "LeftFoot"

var player: Player
var skeleton: Skeleton3D
var failures := 0


func _initialize() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	root.add_child(floor_body)
	player = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	_run()


func _run() -> void:
	await _wait(30)
	skeleton = player.lukas.find_children("*", "Skeleton3D", true, false)[0]
	var mesh: MeshInstance3D = skeleton.get_child(0)
	check(absf(mesh.get_aabb().size.y - 1.78) < 0.02, "1.78 m tall: %.3f" % mesh.get_aabb().size.y)
	check(player.lukas.current_animation() == "Idle", "stands with Idle")
	var toe := _at("LeftToes") - _at(LEFT_FOOT)
	check(toe.z < -0.05, "faces the same way as the player")
	var hand := _at("LeftHand")
	check(hand.x < 0.0, "left hand is on the player's left")

	await _gait([], "Walk", 2.4)
	await _gait(["run"], "Run", 4.2)
	Input.action_press("crouch")
	await _wait(2)
	Input.action_release("crouch")
	await _wait(40)
	check(player.lukas.current_animation() == "CrouchIdle", "crouches with CrouchIdle")
	check(_at("Head").y < 1.0, "head is low when crouched: %.2f" % _at("Head").y)
	await _gait([], "CrouchWalk", 1.2)

	Input.action_press("flashlight")
	await _wait(2)
	Input.action_release("flashlight")
	check(not player.flashlight.visible, "flashlight switches off")
	for expected: Player.View in [Player.View.BEHIND, Player.View.FRONT, Player.View.EYES]:
		Input.action_press("change_view")
		await _wait(2)
		Input.action_release("change_view")
		await _wait(2)
		check(player.view == expected, "view %d" % expected)
	print("%d failed" % failures)
	quit(1 if failures else 0)


## Moves ahead, then measures how far a planted foot slides per step.
func _gait(held: Array, title: String, speed: float) -> void:
	for action: String in held + ["move_forward"]:
		Input.action_press(action)
	await _wait(60)
	check(player.lukas.current_animation() == title, "moves with %s" % title)
	check(absf(player.get_real_velocity().length() - speed) < 0.05, "%s goes %.1f m/s" % [title, speed])
	var worst := 0.0
	var planted := Vector3.INF
	var lowest := INF
	for i in 120:
		await _wait(1)
		var ball := _at("LeftToes")
		lowest = minf(lowest, ball.y)
		if ball.y < 0.042:
			if planted == Vector3.INF:
				planted = ball
			worst = maxf(worst, Vector2(ball.x - planted.x, ball.z - planted.z).length())
		else:
			planted = Vector3.INF
	check(worst > 0.0 and worst < 0.06, "%s: planted foot slides %.0f mm" % [title, worst * 1000.0])
	check(lowest > 0.02, "%s: foot stays above the floor" % title)
	for action: String in held + ["move_forward"]:
		Input.action_release(action)
	await _wait(30)


func _at(bone: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin - Vector3(0, player.global_position.y, 0)


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame
