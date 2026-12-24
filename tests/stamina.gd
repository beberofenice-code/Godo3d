extends SceneTree
## Checks how long Lukas can run, and what happens when he is out of breath:
##   godot --headless --path . --fixed-fps 60 -s tests/stamina.gd [-- part]
##   (parts: run, heard, screen)

const GAME := "res://scenes/greybox.tscn"

var failures := 0
## A script error stops a part without a word, so each one says when it is through.
var _finished := false
var player: Player
var touch: TouchControls
var jose: Jose


func _initialize() -> void:
	_run()


func _run() -> void:
	# Never the player's own settings.
	Settings.path = "user://settings_test_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["run", "heard", "screen"]):
		Settings.load_file()
		_finished = false
		await call("_test_" + part)
		check(_finished, "%s ran to the end" % part)
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_run() -> void:
	await _enter_game()
	_place()
	Input.action_press("move_forward")
	await _steps(120)
	check(player.stamina == 1.0, "walking costs nothing")
	Input.action_press("run")
	var ran := await _until(func() -> bool: return player.winded)
	check(ran > 7.8 and ran < 8.4, "he runs for %.1f s" % ran)
	await _steps(20)
	check(player.velocity.length() < 3.5, "then he walks, with SPRINT still held")
	var walked := await _until(func() -> bool: return not player.winded)
	check(walked > 3.4 and walked < 4.1, "for about 4 s: %.1f" % (walked + 0.33))
	await _steps(20)
	check(player.velocity.length() > 5.0, "then he can run again")
	Input.action_release("run")
	Input.action_release("move_forward")
	player.stamina = 0.0
	var rested := await _until(func() -> bool: return player.stamina == 1.0)
	check(rested > 9.8 and rested < 10.3, "fresh after %.1f s" % rested)

	# Against a wall nothing is used up.
	player.global_position = Vector3(16, 0.02, -7.45)
	player.rotation.y = PI
	Input.action_press("run")
	Input.action_press("move_forward")
	await _steps(60)
	player.stamina = 1.0
	await _steps(120)
	check(player.stamina == 1.0, "pushing a wall costs nothing")
	Input.action_release("run")
	Input.action_release("move_forward")
	_finished = true


## Dr. Jose hears him breathing, but only when he is close enough.
func _test_heard() -> void:
	for far: float in [6.0, 8.0]:
		for tired: bool in [true, false]:
			await _enter_game()
			jose.visits.stay()
			jose.process_mode = Node.PROCESS_MODE_INHERIT
			# His back to Lukas, who crouches in the dark and does not move.
			jose.global_position = Vector3(12, 0.02, -9)
			jose.rotation.y = PI / 2.0
			jose.patrol = PackedVector3Array()
			player.global_position = Vector3(12 + far, 0.02, -9)
			player.flashlight.visible = false
			player._set_crouched(true, true)
			await _steps(20)
			var before := jose.state
			if tired:
				player.stamina = 0.0
				player.winded = true
			await _steps(30)
			var heard := jose.state != Jose.State.PATROL
			check(before == Jose.State.PATROL and heard == (tired and far < 7.0), "%s at %d m: %s" % ["out of breath" if tired else "quiet", far, "heard" if heard else "not heard"])
	player.frozen = true
	player.winded = true
	check(player.noise() == 0.0, "nothing on the black screen")
	player.rest()
	check(player.stamina == 1.0 and not player.winded and not player.get_node("Breath").playing, "he wakes up rested")
	_finished = true


func _test_screen() -> void:
	await _enter_game()
	_place()
	var bar: Vitals = player.hud.get_node("Vitals")
	await _frames(30)
	check(bar.line == 0.0, "fresh: no line on the screen")
	var from := Vector2(250, 450)
	_touch_at(0, from, true)
	_slide(0, from, from + Vector2(0, -115))
	_touch_at(0, from, false)
	await _until(func() -> bool: return player.stamina < 0.8)
	check(touch.sprint_locked and bar.line == 1.0, "it shows when he runs")
	await _until(func() -> bool: return player.winded)
	await _steps(30)
	check(not touch.sprint_locked and player.touch_move == Vector2.ZERO and player.velocity.length() < 0.05, "out of breath ends the sprint lock: he stops")
	check(player.get_node("Breath").playing, "and pants")
	_touch_at(0, from, true)
	_slide(0, from, from + Vector2(0, -115))
	await _steps(20)
	check(not touch.sprint_locked and player.velocity.length() < 3.5 and player.velocity.length() > 3.0, "it does not lock again yet")
	_touch_at(0, from, false)
	await _until(func() -> bool: return player.stamina == 1.0)
	await _steps(40)
	check(bar.line == 0.0, "fresh again: the line goes away")
	_finished = true


## The hallway, facing east. Put back whenever he gets near its end.
func _place() -> void:
	player.global_position = Vector3(13, 0.02, -8)
	player.rotation.y = -PI / 2.0


## Seconds until it is so, at most 15. Keeps him running on the spot, more or less.
func _until(done: Callable) -> float:
	var ticks := 0
	while not done.call() and ticks < 900:
		if player.global_position.x > 18.0:
			player.global_position.x = 13.0
		await physics_frame
		ticks += 1
	return ticks / 60.0


## A drag as a phone sends it, with how far the finger moved.
func _slide(finger: int, from: Vector2, to: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = finger
	drag.position = root.get_final_transform() * to
	drag.relative = root.get_final_transform().basis_xform(to - from)
	Input.parse_input_event(drag)


func _enter_game() -> void:
	await _open(GAME)
	player = current_scene.get_node("Player")
	touch = player.hud.touch
	touch.switch_on(true)
	jose = current_scene.get_node("Jose")
	jose.process_mode = Node.PROCESS_MODE_DISABLED


func _open(path: String) -> void:
	change_scene_to_file(path)
	await _frames(20)


func _tap_at(at: Vector2) -> void:
	for down: bool in [true, false]:
		_touch_at(0, at, down)
		await _frames(3)


func _touch_at(finger: int, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = root.get_final_transform() * at
	touch.pressed = down
	Input.parse_input_event(touch)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func check(passed: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", text])
	if not passed:
		failures += 1
