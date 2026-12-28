extends SceneTree
## Checks the in-game HUD with real touches, several fingers at once:
##   godot --headless --path . --fixed-fps 60 -s tests/hud.gd [-- part]
##   (parts: fingers, buttons, sprint, aim, satchel, sizes)

const GAME := "res://scenes/greybox.tscn"

var failures := 0
## A script error stops a part without a word, so each one says when it is through.
var _finished := false
var player: Player
var touch: TouchControls


func _initialize() -> void:
	_run()


func _run() -> void:
	# With the numbers of a test build in the corner, which take room too.
	ProjectSettings.set_setting("application/config/test_build", 1)
	# Never the player's own settings.
	Settings.path = "user://settings_test_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["fingers", "buttons", "sprint", "aim", "satchel", "sizes"]):
		Settings.load_file()
		_finished = false
		await call("_test_" + part)
		check(_finished, "%s ran to the end" % part)
	print("%d failed" % failures)
	quit(1 if failures else 0)


## Moving, looking and a button at the same time. No finger does the work of another.
func _test_fingers() -> void:
	await _enter_game()
	_touch_at(0, Vector2(250, 450), true)
	_slide(0, Vector2(250, 450), Vector2(250, 390))
	await _steps(20)
	check(player.touch_move.y < -0.7 and player.velocity.length() > 1.0, "the left thumb walks")
	var facing := player.rotation.y
	_touch_at(1, Vector2(900, 300), true)
	_slide(1, Vector2(900, 300), Vector2(1000, 300))
	_slide(1, Vector2(1000, 300), Vector2(1040, 340))
	await _frames(3)
	check(is_equal_approx(angle_difference(player.rotation.y, facing), 140 * touch.LOOK_SENSITIVITY), "the right thumb turns him, every bit of it")
	check(is_equal_approx(player.head.rotation.x, -40 * touch.LOOK_SENSITIVITY), "and tilts his head")
	facing = player.rotation.y
	_touch_at(2, touch.button_position("run"), true)
	_slide(2, touch.button_position("run"), touch.button_position("run") + Vector2(-60, -60))
	await _steps(20)
	check(player.rotation.y == facing and player.velocity.length() > 3.2, "a third finger sprints, and sliding off the button does not turn him")
	_touch_at(1, Vector2(1040, 340), false)
	_touch_at(3, Vector2(460, 300), true)
	_slide(3, Vector2(460, 300), Vector2(500, 300))
	await _frames(3)
	check(player.rotation.y == facing, "a spare finger on the left half does not look around")
	_touch_at(3, Vector2(500, 300), false)
	_touch_at(2, Vector2.ZERO, false)
	await _steps(20)
	check(player.velocity.length() < 3.5 and player.velocity.length() > 1.4, "letting SPRINT go: he walks on")
	_touch_at(0, Vector2(250, 390), false)
	await _steps(20)
	check(player.velocity.length() < 0.05, "letting the stick go: he stops")
	_finished = true


func _test_buttons() -> void:
	await _enter_game()
	var lit := player.flashlight.visible
	await _tap_at(touch.button_position("light"))
	await _steps(3)
	check(player.flashlight.visible != lit and not current_scene.work_light, "LIGHT tapped: the flashlight")
	_touch_at(5, touch.button_position("light"), true)
	await _steps(40)
	check(current_scene.work_light, "LIGHT held: the work light")
	_touch_at(5, touch.button_position("light"), false)
	await _steps(5)
	check(player.flashlight.visible != lit and current_scene.work_light, "and nothing more when it is let go")
	await _tap_at(touch.button_position("crouch"))
	await _steps(3)
	check(player.crouched, "CROUCH")
	await _tap_at(touch.button_position("crouch"))
	await _steps(3)
	check(not player.crouched, "and up again")
	# Two fingers on one button.
	_touch_at(1, touch.button_position("run"), true)
	_touch_at(2, touch.button_position("run") + Vector2(10, 0), true)
	await _frames(2)
	_touch_at(1, touch.button_position("run"), false)
	await _frames(2)
	check(Input.is_action_pressed("run"), "two fingers on SPRINT: the second still holds it")
	_touch_at(2, touch.button_position("run"), false)
	await _frames(2)
	check(not Input.is_action_pressed("run"), "until it goes too")
	_touch_at(1, touch.button_position("run"), true)
	await _frames(2)
	current_scene.free()
	check(not Input.is_action_pressed("run"), "a level that ends lets go of every button")
	_finished = true


func _test_sprint() -> void:
	await _enter_game()
	var from := Vector2(250, 450)
	_touch_at(0, from, true)
	_slide(0, from, from + Vector2(0, -115))
	await _steps(30)
	check(not Input.is_action_pressed("run") and absf(player.velocity.length() - player.walk_speed) < 0.1, "far past the ring he still only walks")
	_touch_at(0, from, false)
	await _steps(30)
	check(player.touch_move == Vector2.ZERO and player.velocity.length() < 0.05, "with no thumb on the stick he stands")
	_touch_at(0, from, true)
	_slide(0, from, from + Vector2(0, -90))
	_touch_at(1, touch.button_position("run"), true)
	await _steps(30)
	check(absf(player.velocity.length() - player.run_speed) < 0.1, "SPRINT held: he runs")
	_touch_at(1, touch.button_position("run"), false)
	await _steps(30)
	check(absf(player.velocity.length() - player.walk_speed) < 0.1, "SPRINT let go: he walks")
	_touch_at(0, from, false)
	_finished = true


## Reticle, prompt, INTERACT and the marked tile follow what he looks at.
func _test_aim() -> void:
	await _enter_game()
	var gate: Gate = current_scene.get_node("Lobby/GrandStair/FlightWest/CardGate")
	gate.powered = true
	var at: Vector3 = (gate.find_children("*", "CollisionShape3D", true, false)[0] as Node3D).global_position
	player.global_position = Vector3(at.x, gate.global_position.y + 0.02, at.z + 1.3)
	player.rotation.y = 0.0
	await _steps(5)
	var text: Label = player.hud.get_node("Prompt/Row/Text")
	var need: Label = player.hud.get_node("Prompt/Row/Need")
	check(player.interaction_target() == gate and player.hud.can_use, "he looks at the card gate")
	check(text.text == gate.prompt.to_upper() and need.text == "[UPPER FLOORS KEYCARD REQUIRED]" and need.visible, "prompt: %s %s" % [text.text, need.text])
	player.items.assign(["bolt_cutters", "keycard"])
	await _steps(3)
	check(text.text == "USE THE KEYCARD" and not need.visible, "with the card: %s" % text.text)
	check(player.hud.satchel.wanted == "keycard", "its tile is marked")
	await _frames(20)
	var box: Rect2 = player.hud.get_node("Prompt").get_global_rect()
	check(absf(box.get_center().x - touch.size.x / 2.0) < 1.0 and box.position.y > touch.size.y / 2.0 + 28.0, "the prompt is in the middle, under the reticle")
	await _tap_at(touch.button_position("interact"))
	await _steps(5)
	check(gate.is_open, "INTERACT opens it")
	check(not player.hud.can_use and player.hud.satchel.wanted == "" and not player.hud.get_node("Prompt").visible, "then everything goes quiet")
	_finished = true


func _test_satchel() -> void:
	await _enter_game()
	var satchel := player.hud.satchel
	var message: Label = player.hud.get_node("Message")
	check(not message.visible, "no empty bar")
	player.items.assign(["keycard", "key_3f"])
	await _frames(2)
	await _tap_at(satchel.tile_rect(1).get_center())
	check(message.visible and message.text.begins_with("Third floor key."), "tapping a tile: %s" % message.text)
	var facing := player.rotation.y
	message.text = ""
	_touch_at(0, satchel.tile_rect(3).get_center(), true)
	_slide(0, satchel.tile_rect(3).get_center(), satchel.tile_rect(3).get_center() + Vector2(50, 0))
	await _frames(2)
	_touch_at(0, Vector2.ZERO, false)
	check(message.text == "" and player.rotation.y == facing, "an empty one does nothing")
	player.items.assign(["keycard", "key_3f", "bone_saw", "battery", "key_stair"])
	await _frames(2)
	await _tap_at(satchel.tile_rect(4).get_center())
	check(satchel.tiles == 5 and "stair key" in message.text, "a fifth thing has its own tile: " + message.text)
	player.items.assign(["keycard"])
	await _frames(2)
	check(satchel.tiles == 4, "and with less there are four again")
	player.hud.show_message("Short.")
	await _frames(2)
	var small := message.get_global_rect()
	player.hud.show_message("A long line that says the same thing again, and again, and then once more, until it no longer fits on one line of the bar at all.")
	await _frames(2)
	var tall := message.get_global_rect()
	check(small.size.x < 150.0 and tall.size.y > small.size.y * 1.5 and absf(tall.end.y - small.end.y) < 1.0, "the bar fits its text and grows upward")
	await _steps(320)
	check(not message.visible, "and goes away")
	_finished = true


## On every screen shape: big enough, inside the screen, and clear of each other.
func _test_sizes() -> void:
	for shape: Vector2i in [Vector2i(960, 720), Vector2i(1280, 720), Vector2i(1559, 720), Vector2i(1680, 720)]:
		root.size = shape
		await _enter_game()
		Settings.change("subtitle_size", "l")
		player.items.assign(["keycard", "key_3f", "bone_saw", "battery", "key_stair", "film_4", "generator_fuse", "key_cage"])
		await _frames(2)
		player.hud.show_subtitle("PEDRO: " + "Something long that he says over the radio, slowly. ".repeat(3))
		await _frames(3)
		var areas := {"pause": touch.pause_rect(), "stick": _around(touch.stick_home(), touch.RING)}
		areas["lock"] = Rect2(touch.stick_home() + Vector2(-45, -155), Vector2(90, 80))
		for button: String in touch.BUTTONS:
			areas[button] = _around(touch.button_position(button), maxf(touch.BUTTONS[button][2], touch.TOUCH / 2.0))
		for i in player.hud.satchel.tiles:
			areas["tile %d" % (i + 1)] = player.hud.satchel.tile_rect(i).grow_individual(4.4, Satchel.REACH, 4.4, Satchel.REACH)
		areas["vitals"] = player.hud.get_node("Vitals").panel_rect()
		areas["bar"] = player.hud.get_node("Message").get_global_rect()
		areas["readout"] = player.hud.get_node("Readout").get_global_rect()
		var frame := root.get_visible_rect()
		var good := true
		for a: String in areas:
			if not frame.encloses(areas[a]):
				good = false
				print("  %s sticks out: %s" % [a, areas[a]])
			for b: String in areas:
				if a >= b or not areas[a].intersects(areas[b]):
					continue
				# Round buttons may share the corners of their squares.
				if touch.BUTTONS.has(a) and touch.BUTTONS.has(b) and areas[a].get_center().distance_to(areas[b].get_center()) >= (areas[a].size.x + areas[b].size.x) / 2.0:
					continue
				# The bar is only read. It may touch the tiles' reach, not the tiles.
				if "bar" in [a, b] and (a.begins_with("tile") or b.begins_with("tile")) and areas["bar"].end.y < player.hud.satchel.tile_rect(0).position.y:
					continue
				good = false
				print("  %s overlaps %s" % [a, b])
		check(good, "fits %d x %d" % [shape.x, shape.y])
	_finished = true


func _around(middle: Vector2, radius: float) -> Rect2:
	return Rect2(middle, Vector2.ZERO).grow(radius)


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
	current_scene.get_node("Jose").process_mode = Node.PROCESS_MODE_DISABLED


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
