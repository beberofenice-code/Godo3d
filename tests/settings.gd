extends SceneTree
## Checks that each setting does something, is kept, and that the game pauses. Uses real touches:
##   godot --headless --path . --fixed-fps 60 -s tests/settings.gd [-- part]
##   (parts: screen, file, effects, pause, leave, map, sizes)

const MENU := "res://scenes/ui/main_menu.tscn"
const GAME := "res://scenes/greybox.tscn"
const TOUCH := 78.0 * 720.0 / 665.0 - 0.6

var failures := 0
## A script error stops a part without a word, so each one says when it is through.
var _finished := false
var player: Player
var pause: PauseMenu


func _initialize() -> void:
	_run()


func _run() -> void:
	# With the numbers of a test build in the corner, which take room too.
	ProjectSettings.set_setting("application/config/test_build", 1)
	# Never the player's own settings.
	Settings.path = "user://settings_test_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["screen", "file", "effects", "pause", "leave", "sizes"]):
		Settings.load_file()
		_finished = false
		await call("_test_" + part)
		check(_finished, "%s ran to the end" % part)
		DirAccess.remove_absolute(Settings.path)
	print("%d failed" % failures)
	quit(1 if failures else 0)


## Every row changes its value by touch. BACK undoes, APPLY & SAVE keeps, RESET clears one tab.
func _test_screen() -> void:
	await _open(MENU)
	await _tap(current_scene.get_node("%Settings"))
	var screen: SettingsScreen = current_scene.get_node("SettingsScreen")
	var pages: TabContainer = screen.get_node("%Pages")
	var tabs := screen.get_node("%TabList").get_children()
	var before := Settings.copy()
	var seen := 1
	for i in tabs.size():
		await _tap(tabs[i])
		check(pages.current_tab == i, "tab %d opens" % (i + 1))
		for row: SettingRow in pages.get_child(i).find_children("*", "HBoxContainer", true, false).filter(
				func(node: Node) -> bool: return node is SettingRow):
			if row.key != "preset":
				seen += 1
			var old: Variant = Settings.value(row.key)
			if row.kind == SettingRow.Kind.TOGGLE:
				await _tap(row.get_child(1))
			elif row.kind == SettingRow.Kind.CHOICE:
				var buttons := row.get_child(1).get_children()
				await _tap(buttons[0] if row.values[0] != old else buttons[1])
			else:
				await _tap_at(row.get_child(1).get_global_rect().position + row.get_child(1).size * Vector2(0.3, 0.5))
			check(Settings.value(row.key) != old, "%s: %s to %s" % [row.title, old, Settings.value(row.key)])
	await _tap(tabs[0])
	var slider: HSlider = screen.get_node("%Brightness")
	await _tap_at(slider.get_global_rect().position + slider.size * Vector2(0.95, 0.5))
	check(Settings.value("brightness") > 1.3, "BRIGHTNESS: 1 to %.2f" % Settings.value("brightness"))
	check(seen == before.size(), "every setting has a row: %d of %d" % [seen, before.size()])

	await _tap(screen.get_node("%Reset"))
	check(Settings.value("brightness") == 1.0 and Settings.value("preset") == "medium", "RESET DEFAULTS clears the open tab")
	check(Settings.value("crouch") == "hold", "and leaves the other tabs alone")
	await _tap(screen.get_node("%Back"))
	check(not screen.visible and Settings.copy() == before, "BACK undoes the changes")
	check(not FileAccess.file_exists(Settings.path), "and saves nothing")

	await _tap(current_scene.get_node("%Settings"))
	Settings.change("preset", "low")
	check(Settings.value("scale") == 0.6 and not Settings.value("shadows") and not Settings.value("grain"), "LOW sets scale, shadows and grain")
	for chip: String in ["Mali-G52", "Mali-G52 MC2", "Mali-G57 MC2", "Mali-T830", "PowerVR Rogue GE8320", "Adreno (TM) 506", "Adreno (TM) 610", "Adreno (TM) 619"]:
		check(Settings.advice_for(chip, 6_000_000_000).get("fps") == 30, "%s starts with LOW and an even 30" % chip)
	for chip: String in ["Mali-G77 MC9", "Mali-G68 MC4", "Mali-G610 MC6", "Mali-G715", "Adreno (TM) 642L", "Adreno (TM) 730", "Immortalis-G715", "Xclipse 920"]:
		check(Settings.advice_for(chip, 6_000_000_000).is_empty(), "%s starts with MEDIUM" % chip)
	check(not Settings.advice_for("Mali-G77 MC9", 2_900_000_000).is_empty() and Settings.advice_for("Mali-G77 MC9", 0).is_empty(), "with 3 GB of memory it is LOW, too")
	Settings.advice = Settings.advice_for("Mali-G52", 3_900_000_000)
	Settings.reset("graphics")
	check(Settings.value("preset") == "low" and Settings.value("fps") == 30, "there RESET DEFAULTS leads back to LOW")
	Settings.advice = {}
	Settings.reset("graphics")
	Settings.change("preset", "low")
	Settings.change("shadows", true)
	check(Settings.value("preset") == "custom", "changing one by hand makes it custom")
	await _frames(2)
	await _tap(screen.get_node("%Apply"))
	check(not screen.visible and FileAccess.file_exists(Settings.path), "APPLY & SAVE writes the file")
	Settings.reset("graphics")
	Settings.load_file()
	check(Settings.value("scale") == 0.6 and Settings.value("shadows"), "the saved values come back")
	_finished = true


func _test_file() -> void:
	Settings.change("brightness", 1.25)
	Settings.change("stick", "fixed")
	check(Settings.save_file() == OK, "the file saves")
	Settings.load_file()
	check(is_equal_approx(Settings.value("brightness"), 1.25) and Settings.value("stick") == "fixed", "and loads")
	var file := FileAccess.open(Settings.path, FileAccess.WRITE)
	file.store_string('[graphics]\nbrightness=99.0\nfps=7\nscale="big"\n[controls]\ncrouch="fly"\nhaptics=false\n')
	file.close()
	Settings.load_file()
	check(Settings.value("brightness") == 1.5, "a number out of range is pulled back in")
	check(Settings.value("fps") == 60 and Settings.value("scale") == 0.85 and Settings.value("crouch") == "toggle", "nonsense falls back to the defaults")
	check(not Settings.value("haptics"), "the good lines still count")
	file = FileAccess.open(Settings.path, FileAccess.WRITE)
	file.store_string("not a settings file [[[")
	file.close()
	Settings.load_file()
	check(Settings.value("haptics") and Settings.value("fps") == 60, "a broken file gives the defaults")
	_finished = true


func _test_effects() -> void:
	await _enter_game()
	Settings.change("fps", 30)
	check(Engine.max_fps == 30, "frame rate cap")
	Settings.change("scale", 0.5)
	check(root.scaling_3d_scale == 0.5, "3D resolution scale")
	Settings.change("shadows", false)
	check(not player.flashlight.shadow_enabled, "flashlight shadows")
	Settings.change("grain", false)
	check(not root.get_node("SettingsManager/Grain/Noise").visible and not current_scene.get_node("Mist").visible, "grain and haze")
	check(not root.get_node("SettingsManager/Brightness/Curve").visible, "brightness 1.00 costs nothing")
	Settings.change("brightness", 1.4)
	check(root.get_node("SettingsManager/Brightness/Curve").visible, "brightness")

	for bus: Array in [["master", "Master"], ["sfx", "SFX"], ["ambience", "Ambience"]]:
		Settings.change(bus[0], 0.5)
		var index := AudioServer.get_bus_index(bus[1])
		var half := absf(AudioServer.get_bus_volume_db(index) + 6.02) < 0.05
		Settings.change(bus[0], 0.0)
		check(index >= 0 and half and AudioServer.is_bus_mute(index), "%s volume, and silence at 0" % bus[1])
	check(AudioServer.get_bus_send(AudioServer.get_bus_index("Radio")) == &"Ambience", "the radio call follows ambience")
	var step: AudioStreamPlayer3D = current_scene.get_node("Jose/Steps")
	var wide := step.panning_strength
	Settings.change("headphones", false)
	check(step.panning_strength < wide and step.bus == &"SFX", "headphone mode widens Dr. Jose's steps")

	var pedro: Pedro = current_scene.get_node("Landing/Pedro")
	var message: Label = player.hud.get_node("Message")
	Settings.change("subtitle_size", "l")
	pedro.interact(player)
	check("PEDRO" in message.text and message.get_theme_font_size("font_size") > 26, "large subtitles")
	player.hud.show_message("The door is locked.")
	check(message.get_theme_font_size("font_size") == Hud.MESSAGE_SIZE, "other messages keep their size")
	Settings.change("subtitles", false)
	message.text = ""
	pedro.speaking = false
	pedro.interact(player)
	check(message.text == "" and pedro.speaking, "subtitles off: he still talks")

	var facing := player.rotation.y
	player.look(Vector2(0.1, 0.1))
	var normal := Vector2(player.rotation.y - facing, player.head.rotation.x)
	player.rotation.y = facing
	player.head.rotation.x = 0.0
	Settings.change("sensitivity", 1.8)
	Settings.change("invert_y", true)
	player.look(Vector2(0.1, 0.1))
	check(is_equal_approx(player.rotation.y - facing, normal.x * 1.8), "look sensitivity")
	check(is_equal_approx(player.head.rotation.x, -normal.y * 1.8), "invert Y")
	player.rotation.y = facing
	player.head.rotation.x = 0.0

	Settings.change("crouch", "hold")
	Input.action_press("crouch")
	await _steps(5)
	var held := player.crouched
	Input.action_release("crouch")
	await _steps(5)
	check(held and not player.crouched, "crouch while held")

	var high := await _bob()
	Settings.change("less_bob", 1.0)
	var none := await _bob()
	check(high > 0.015 and high < 0.04 and none < 0.0005, "head bob %.3f m, none at 100%%" % high)

	Settings.change("outlines", true)
	await _frames(20)
	var card: Pickup = current_scene.get_node("Pharmacy/Cage/Keycard")
	check(_edged(card), "an edge on the keycard")
	var size: Vector3 = card.get_node("OutlineFrame").get_aabb().size
	check(size.length() < 0.5, "that fits it: %.2f m" % size.length())
	pedro.speaking = false
	await _frames(20)
	var rims := pedro.find_children("*", "MeshInstance3D", true, false).filter(
			func(part: MeshInstance3D) -> bool: return part.material_overlay != null)
	check(not rims.is_empty(), "Pedro gets a rim when he can be talked to")
	card.interact(player)
	await _frames(20)
	check(player.items.has("keycard"), "taking it does not upset the outlines")
	var chained: DoubleDoor = current_scene.get_node("Emergency/Quarantine/Doors")
	check(_edged(chained), "an edge on the chained doors")
	player.items.append("bolt_cutters")
	chained.interact(player)
	await _frames(20)
	check(chained.is_open and not _edged(chained), "none once they are open")
	Settings.change("outlines", false)
	check(not _edged(current_scene.get_node("Lobby/Doors/ToHallway")), "outlines off")

	# The stick, by touch.
	var touch := player.hud.touch
	touch.switch_on(true)
	_touch_at(3, Vector2(300, 300), true)
	await _frames(2)
	_drag(3, Vector2(300, 220))
	await _frames(2)
	check(player.touch_move.y < -0.8, "floating stick starts where the thumb lands")
	_touch_at(3, Vector2(300, 220), false)
	await _frames(2)
	Settings.change("stick", "fixed")
	_touch_at(3, Vector2(500, 200), true)
	await _frames(2)
	_drag(3, Vector2(500, 100))
	await _frames(2)
	check(player.touch_move == Vector2.ZERO, "fixed stick ignores touches far away")
	_touch_at(3, Vector2(500, 100), false)
	await _frames(2)
	_touch_at(3, touch.stick_home() + Vector2(0, -60), true)
	await _frames(2)
	check(player.touch_move.y < -0.5, "and answers in its place")
	_touch_at(3, Vector2(190, 500), false)
	_finished = true


func _test_pause() -> void:
	await _enter_game()
	var touch := player.hud.touch
	touch.switch_on(true)
	var jose: Jose = current_scene.get_node("Jose")
	# Walking and running when the pause button is hit.
	_touch_at(1, Vector2(300, 400), true)
	_drag(1, Vector2(300, 300))
	_touch_at(2, touch.button_position("run"), true)
	await _steps(20)
	check(player.velocity.length() > 1.0 and Input.is_action_pressed("run"), "Lukas runs")
	_touch_at(4, touch.pause_rect().get_center(), true)
	await _frames(2)
	_touch_at(4, touch.pause_rect().get_center(), false)
	await _frames(2)
	check(paused and pause.visible, "the pause button pauses")
	check(touch.pause_rect().size.y >= TOUCH and not touch.pause_rect().intersects(player.hud.get_node("Readout").get_global_rect()),
			"it is big enough and clear of the readout")
	check(not Input.is_action_pressed("run") and player.touch_move == Vector2.ZERO, "every finger is let go")
	var at := player.global_position
	var his := jose.global_position
	await _steps(60)
	check(player.global_position == at and jose.global_position == his, "Lukas and Dr. Jose stand still")
	# The fingers come up during the pause.
	_touch_at(1, Vector2(300, 300), false)
	_touch_at(2, touch.button_position("run"), false)
	await _frames(2)

	check(pause.get_node("%Room").text == "EMERGENCY" and pause.get_node("%Floor").text == "FIRST FLOOR", "it says where he is")
	check(pause.get_node("%ItemName").text == "NOTHING", "and that his pockets are empty")
	await _tap(pause.get_node("%OpenSettings"))
	var settings: SettingsScreen = pause.get_node("Settings")
	check(settings.visible and not pause.get_node("Screen").visible, "SETTINGS opens while paused")
	_press_back()
	await _frames(2)
	check(not settings.visible and pause.get_node("Screen").visible and paused, "back returns to the pause menu")
	await _tap(pause.get_node("%Resume"))
	check(not paused and not pause.visible and not Input.emulate_mouse_from_touch, "RESUME goes on")
	await _steps(30)
	check(Vector2(player.velocity.x, player.velocity.z).length() < 0.05, "Lukas does not walk off by himself")

	player.items.assign(["keycard", "key_3f"])
	player.global_position = Vector3(4, 4.05, -7)
	_press_back()
	await _frames(2)
	check(paused and pause.get_node("%Floor").text == "SECOND FLOOR" and pause.get_node("%Room").text == "LANDING", "back pauses, upstairs")
	var slots := pause.get_node("%Slots").get_children()
	check(slots.size() == 4 and slots[0].button_pressed and slots[2].disabled, "two things and two empty slots")
	check(pause.get_node("%ItemName").text == "UPPER FLOORS KEYCARD", "the first one is described")
	await _tap(slots[1])
	check(pause.get_node("%ItemName").text == "THIRD FLOOR KEY", "tapping another describes that")
	_press_back()
	await _frames(2)
	check(not paused, "back again resumes")
	for item: String in ["bolt_cutters", "keycard", "key_3f"]:
		check(Items.INFO.has(item) and Items.info(item).icon, "%s has a name and a picture" % item)

	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _frames(2)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _frames(10)
	check(paused, "leaving the app pauses, and coming back does not resume")
	await _tap(pause.get_node("%Resume"))

	player.global_position = Vector3(39, 0.02, -7.2)
	jose.caught_player.emit()
	await _frames(2)
	_press_back()
	_touch_at(4, touch.pause_rect().get_center(), true)
	_touch_at(4, touch.pause_rect().get_center(), false)
	await _frames(2)
	check(player.frozen and not paused, "no pause on the black screen")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _steps(200)
	# The level has started again from the lantern upstairs.
	player = current_scene.get_node("Player")
	pause = player.get_node("PauseMenu")
	check(not player.frozen and paused, "leaving the app then pauses once he wakes up")
	pause.resume()
	_finished = true


func _test_leave() -> void:
	await _enter_game()
	pause.pause()
	await _frames(2)
	await _tap(pause.get_node("%MainMenu"))
	var ask: Control = pause.get_node("%Ask")
	check(ask.visible, "MAIN MENU asks first")
	await _tap(pause.get_node("%Stay"))
	check(not ask.visible and paused, "STAY stays")
	await _tap(pause.get_node("%MainMenu"))
	_press_back()
	await _frames(2)
	check(not ask.visible and paused, "so does back")
	await _tap(pause.get_node("%MainMenu"))
	await _tap(pause.get_node("%Leave"))
	await _frames(30)
	check(current_scene.name == "MainMenu" and not paused and quit_on_go_back, "LEAVE goes to the main menu, unpaused")
	await _enter_game()
	check(not paused and player.items.is_empty() and player.is_on_floor(), "a new game starts clean")
	_finished = true


func _test_map() -> void:
	await _enter_game()
	var goals: Goals = current_scene.get_node("Goals")
	pause.pause()
	await _frames(2)
	await _tap(pause.get_node("%OpenMap"))
	var map: MapScreen = pause.get_node("Map")
	check(map.visible and not (pause.get_node("Screen") as Control).visible, "MAP opens the map")
	check(map.view.floor == 1 and map.get_node("%Floor").text == "FIRST FLOOR", "on the floor where he is")
	check(map.get_node("%Next").text == goals.step.goal and map.get_node("%Where").text == "ON THIS FLOOR", "with what to do: " + map.get_node("%Next").text)
	check(map.view.goals == GoalPlaces.of("log") and map.floors[2].get_node("You").visible and map.floors[2].get_node("Goal").visible, "and both marks")
	var from := map.view.spot(Vector2(24, -22))
	var to := map.view.spot(Vector2(46, -6))
	check(Rect2(from, to - from).has_point(map.view.spot(Vector2(player.global_position.x, player.global_position.z))), "he is in Emergency")
	await _tap(map.floors[0])
	check(map.view.floor == 3 and map.get_node("%Floor").text == "THIRD FLOOR", "a tap shows another floor")
	_press_back()
	await _frames(2)
	check(not map.visible and paused and (pause.get_node("Screen") as Control).visible, "back leads to the pause menu")
	pause.resume()
	Settings.change("difficulty", "hard")
	pause.pause()
	await _tap(pause.get_node("%OpenMap"))
	check(map.view.goals.is_empty() and "HARD" in map.get_node("%Where").text, "on HARD the goal is not marked")
	Settings.change("difficulty", "normal")
	await _tap(map.get_node("%Back"))
	pause.resume()
	player.global_position = Vector3(20, 4.02, -11.5)
	await _steps(5)
	pause.pause()
	await _tap(pause.get_node("%OpenMap"))
	check(map.view.floor == 2 and map.get_node("%Where").text.begins_with("ON THE ") or map.get_node("%Where").text == "ON THIS FLOOR", "upstairs: " + map.get_node("%Where").text)
	await _tap(map.get_node("%Back"))
	pause.resume()
	_finished = true


func _test_sizes() -> void:
	for shape: Vector2i in [Vector2i(960, 720), Vector2i(1280, 720), Vector2i(1559, 720), Vector2i(1680, 720)]:
		root.size = shape
		await _open(MENU)
		var screen: SettingsScreen = current_scene.get_node("SettingsScreen")
		screen.open()
		for i in 4:
			screen._show_page(i)
			await _frames(3)
			_check_fit(screen, "settings tab %d" % (i + 1), shape)
		await _enter_game()
		player.items.append("keycard")
		pause.pause()
		await _frames(3)
		_check_fit(pause, "pause", shape)
		await _tap(pause.get_node("%OpenMap"))
		_check_fit(pause.get_node("Map"), "map", shape)
		pause.go_back()
		await _frames(2)
		pause._show_ask(true)
		await _frames(3)
		_check_fit(pause.get_node("%Ask"), "leaving", shape)
		pause.resume()
	_finished = true


func _check_fit(under: Node, title: String, shape: Vector2i) -> void:
	var frame := root.get_visible_rect()
	var parts: Array[Control] = []
	for part: Control in under.find_children("*", "Control", true, false):
		if part.is_visible_in_tree() and (part is BaseButton or part is Slider or part is Label):
			parts.append(part)
	var good := parts.size() > 1
	for part in parts:
		var area := part.get_global_rect()
		if part is TallTouchButton:
			area = part.get_global_transform() * (part as TallTouchButton).touch_rect()
		if not frame.encloses(area) or (part is not Label and area.size.y < (77.0 if part is Slider else TOUCH)):
			good = false
			print("  %s %s" % [part.name, area])
		for other in parts:
			if other != part and part is not Label and other is not Label:
				var its := other.get_global_rect()
				if other is TallTouchButton:
					its = other.get_global_transform() * (other as TallTouchButton).touch_rect()
				if its.grow(-0.5).intersects(area):
					good = false
					print("  %s overlaps %s" % [part.name, other.name])
	check(good, "%s fits %d x %d" % [title, shape.x, shape.y])


func _bob() -> float:
	var eyes: Camera3D = player.get_node("Head/Camera")
	var most := 0.0
	Input.action_press("move_forward")
	for i in 60:
		await physics_frame
		most = maxf(most, absf(eyes.position.y))
	Input.action_release("move_forward")
	await _steps(60)
	return most


func _edged(node: Node) -> bool:
	var frame: MeshInstance3D = node.get_node_or_null(^"OutlineFrame")
	return frame != null and frame.visible


func _enter_game() -> void:
	await _open(GAME)
	player = current_scene.get_node("Player")
	pause = player.get_node("PauseMenu")


func _open(path: String) -> void:
	change_scene_to_file(path)
	await _frames(20)


func _tap(control: Control) -> void:
	await _tap_at(control.get_global_rect().get_center())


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


func _drag(finger: int, to: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = finger
	drag.position = root.get_final_transform() * to
	Input.parse_input_event(drag)


func _press_back() -> void:
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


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
