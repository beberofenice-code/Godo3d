extends SceneTree
## Goes through the menus with real touches, from PLAY into the hospital:
##   godot --headless --path . --fixed-fps 60 -s tests/menus.gd [-- part]
##   (parts: enter, back, failed, sizes)

const MENU := "res://scenes/ui/main_menu.tscn"
const SELECT := "res://scenes/ui/map_select.tscn"
const LOADING := "res://scenes/ui/loading_screen.tscn"
## 78 px on the sheets, which are 665 high. 48 dp on a 6.1 inch phone.
const TOUCH := 78.0 * 720.0 / 665.0 - 0.6

var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["enter", "back", "failed", "sizes"]):
		await call("_test_" + part)
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_enter() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == MENU, "the game starts at the main menu")
	await _open(MENU)
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the mouse is free in the menu")
	await _tap(_button("Play"))
	await _until(func() -> bool: return _at("MapSelect"))
	check(_at("MapSelect"), "PLAY opens the map select")

	var cards := current_scene.get_node("%CardRow").get_children()
	check(cards.size() == 2 and cards[0].button_pressed, "two cards, and Waipu Hospital is picked")
	check(current_scene.get_node("%Count").text == "MAPS AVAILABLE: 01", "only the unlocked map is counted")
	check("WAIPU HOSPITAL" in current_scene.get_node("%Selected").text, "the footer names the map")
	await _tap(cards[1])
	check(cards[0].button_pressed and not cards[1].button_pressed and current_scene.selected.map_id == "waipu_hospital",
			"the locked card cannot be picked")
	await _tap(cards[0])
	check(cards[0].button_pressed, "tapping the picked card keeps it picked")

	await _tap(_button("Enter"))
	await _until(func() -> bool: return _at("LoadingScreen"))
	check(_at("LoadingScreen"), "ENTER HOSPITAL opens the loading screen")
	var loading: LoadingScreen = current_scene
	check(loading.get_node("PedroCall").playing, "Pedro's call plays")
	await _until(func() -> bool: return loading.state == LoadingScreen.State.READY, 900)
	check(loading.state == LoadingScreen.State.READY and loading.get_node("%Ready").visible, "the bar gives way to TAP TO ENTER")
	check(is_equal_approx(loading.get_node("%Bar").value, 1.0), "the bar got to the end")
	await _until(func() -> bool: return loading.get_node("%Said3").text == loading.lines[1], 300)
	check(loading.get_node("%Said2").text == loading.lines[0] and loading.get_node("LobbyRadio/On").visible,
			"his second line shows below the first, with the radio light on")
	await _until(func() -> bool: return not loading.get_node("LobbyRadio/On").visible, 300)
	check(not loading.get_node("LobbyRadio/On").visible, "the radio light goes out between lines")
	await _tap_at(Vector2(640, 200))
	await _until(func() -> bool: return _at("Greybox"))
	check(_at("Greybox"), "a tap anywhere enters while he is still calling")
	check(not Input.emulate_mouse_from_touch, "the game reads fingers itself again")
	check(not quit_on_go_back, "the back button cannot close the game from here")
	await _frames(30)
	check(_at("Greybox") and (current_scene.get_node("Player") as Player).is_on_floor(), "Lukas stands at the ambulance doors")


func _test_back() -> void:
	await _open(MENU)
	check(quit_on_go_back, "back closes the game from the main menu")
	await _tap(_button("Credits"))
	var panel: Control = current_scene.get_node("%CreditsPanel")
	check(panel.visible and not quit_on_go_back, "CREDITS opens, and back will not close the game")
	check("Permission is hereby granted" in current_scene.get_node("%Licenses").text, "the Godot license is in the credits")
	await _tap(_button("Play"))
	check(_at("MainMenu") and panel.visible, "nothing behind the credits can be tapped")
	_press_back()
	await _frames(2)
	check(not panel.visible and quit_on_go_back, "back closes the credits")
	await _tap(_button("Credits"))
	await _tap(_button("CloseCredits"))
	check(not panel.visible, "CLOSE closes the credits")

	await _tap(_button("Settings"))
	var settings: SettingsScreen = current_scene.get_node("SettingsScreen")
	check(settings.visible and not quit_on_go_back, "SETTINGS opens over the menu")
	_press_back()
	await _frames(2)
	check(not settings.visible and _at("MainMenu") and quit_on_go_back, "back closes the settings")

	await _open(SELECT)
	check(not quit_on_go_back, "back does not close the game from the map select")
	_press_back()
	await _until(func() -> bool: return _at("MainMenu"))
	check(_at("MainMenu"), "back leads from the map select to the main menu")
	await _open(SELECT)
	await _tap(_button("Back"))
	await _until(func() -> bool: return _at("MainMenu"))
	check(_at("MainMenu"), "so does BACK")

	LoadingScreen.map = load("res://maps/waipu_hospital.tres")
	for time in 2:
		await _open(LOADING)
		_press_back()
		await _until(func() -> bool: return _at("MapSelect"))
		check(_at("MapSelect"), "back leaves the loading screen, time %d" % (time + 1))
	await _open(LOADING)
	await _until(func() -> bool: return current_scene.state == LoadingScreen.State.READY, 900)
	check(current_scene.state == LoadingScreen.State.READY, "loading still works after leaving it twice")


func _test_failed() -> void:
	var map := MapData.new()
	map.display_name = "Nowhere"
	map.is_unlocked = true
	map.entry_scene_path = "res://scenes/no_such_map.tscn"
	check(not map.can_enter(), "a map whose scene is missing cannot be entered")
	LoadingScreen.map = map
	await _open(LOADING)
	check(current_scene.state == LoadingScreen.State.FAILED and current_scene.get_node("%Failed").visible, "a missing map shows the message")
	await _tap_at(Vector2(640, 200))
	check(_at("LoadingScreen"), "a tap does not enter then")
	map.entry_scene_path = "res://scenes/greybox.tscn"
	await _tap(_button("Retry"))
	await _until(func() -> bool: return current_scene.state == LoadingScreen.State.READY, 900)
	check(current_scene.state == LoadingScreen.State.READY, "RETRY loads it once it is there")
	map.entry_scene_path = "res://scenes/no_such_map.tscn"
	await _open(LOADING)
	await _tap(_button("Back"))
	await _until(func() -> bool: return _at("MapSelect"))
	check(_at("MapSelect"), "BACK leads to the map select")
	LoadingScreen.map = null


## Every button is big enough and on the screen, from an old 4:3 tablet to a long phone.
func _test_sizes() -> void:
	var broken := MapData.new()
	broken.display_name = "Waipu Hospital"
	LoadingScreen.map = broken
	for shape: Vector2i in [Vector2i(960, 720), Vector2i(1280, 720), Vector2i(1559, 720), Vector2i(1680, 720)]:
		root.size = shape
		for path: String in [MENU, SELECT, LOADING]:
			await _open(path)
			var screen := root.get_visible_rect()
			var buttons: Array[Button] = []
			for button: Button in current_scene.find_children("*", "Button", true, false):
				if button.is_visible_in_tree() and button is not MapCard:
					buttons.append(button)
			var good := not buttons.is_empty()
			for button in buttons:
				var area := _touch_area(button)
				if area.size.y < TOUCH or not screen.encloses(area):
					good = false
					print("  %s %s is %s" % [shape, button.name, area])
				for other in buttons:
					if other != button and _touch_area(other).intersects(area):
						good = false
						print("  %s %s overlaps %s" % [shape, button.name, other.name])
			check(good, "%s: %d buttons fit %d x %d" % [current_scene.name, buttons.size(), shape.x, shape.y])
	LoadingScreen.map = null


func _touch_area(button: Button) -> Rect2:
	var area := (button as TallTouchButton).touch_rect() if button is TallTouchButton else Rect2(Vector2.ZERO, button.size)
	return button.get_global_transform() * area


func _open(path: String) -> void:
	change_scene_to_file(path)
	await _frames(20)


func _at(screen: String) -> bool:
	return current_scene != null and current_scene.name == screen


func _button(title: String) -> Button:
	return current_scene.get_node("%" + title)


func _tap(control: Control) -> void:
	await _tap_at(control.get_global_rect().get_center().min(root.get_visible_rect().end - Vector2(20, 20)))


func _tap_at(at: Vector2) -> void:
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = root.get_final_transform() * at
		touch.pressed = down
		Input.parse_input_event(touch)
		await _frames(3)


func _press_back() -> void:
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


func _until(done: Callable, most := 120) -> void:
	for i in most:
		if done.call():
			return
		await process_frame
		# The loader works in real time, whatever the frame rate.
		OS.delay_msec(2)
	print("  waited too long")


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func check(passed: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", text])
	if not passed:
		failures += 1
