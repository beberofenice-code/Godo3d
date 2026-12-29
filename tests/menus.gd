extends SceneTree
## Goes through the menus with real touches, from PLAY into the hospital:
##   godot --headless --path . --fixed-fps 60 -s tests/menus.gd [-- part]
##   (parts: enter, back, survivors, failed, sizes)

const MENU := "res://scenes/ui/main_menu.tscn"
const SELECT := "res://scenes/ui/map_select.tscn"
const SURVIVOR := "res://scenes/ui/character_select.tscn"
const LOADING := "res://scenes/ui/loading_screen.tscn"
## 78 px on the sheets, which are 665 high. 48 dp on a 6.1 inch phone.
const TOUCH := 78.0 * 720.0 / 665.0 - 0.6

var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["enter", "back", "survivors", "failed", "sizes"]):
		await call("_test_" + part)
	print("%d failed" % failures)
	# Closing in the middle of loading prints errors that mean nothing.
	while ResourceLoader.load_threaded_get_status("res://scenes/greybox.tscn") == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await process_frame
		OS.delay_msec(2)
	quit(1 if failures else 0)


func _test_enter() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == MENU, "the game starts at the main menu")
	await _open(MENU)
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the mouse is free in the menu")
	await _tap(_button("Play"))
	await _until(func() -> bool: return _at("MapSelect"))
	check(_at("MapSelect"), "PLAY opens the map select")

	var cards := current_scene.get_node("%CardRow").get_children()
	check(cards.size() == 3 and cards[0].button_pressed, "three cards, and Waipu Hospital is picked")
	check(current_scene.get_node("%Count").text == "MAPS AVAILABLE: 02", "only the unlocked maps are counted")
	check("WAIPU HOSPITAL" in current_scene.get_node("%Selected").text, "the footer names the map")
	check(cards[2].disabled and cards[2].focus_mode == Control.FOCUS_NONE, "the locked card cannot be picked")
	check(cards[1].get_global_rect().end.x <= 1280.0, "both hospitals are in sight at once: up to %.0f" % cards[1].get_global_rect().end.x)
	await _tap(cards[1])
	check(cards[1].button_pressed and not cards[0].button_pressed and current_scene.selected.map_id == "craben_hospital"
			and "CRABEN" in current_scene.get_node("%Selected").text and not "PLAYTIME" in current_scene.get_node("%Selected").text, "Craben Hospital can be picked")
	await _tap(cards[0])
	check(cards[0].button_pressed, "tapping the picked card keeps it picked")

	await _tap(_button("Enter"))
	await _until(func() -> bool: return _at("CharacterSelect"))
	check(_at("CharacterSelect"), "ENTER HOSPITAL opens the character select")
	await _frames(20)
	await _tap(_button("Start"))
	await _until(func() -> bool: return _at("LoadingScreen"))
	check(_at("LoadingScreen") and GameSession.character_id() == "lukas", "START GAME opens the loading screen, as Lukas")
	var loading: LoadingScreen = current_scene
	check(loading.get_node("PedroCall").playing, "Pedro's call plays")
	# He may be past his second line before the level is loaded, so watch from the start.
	var heard := [false]
	var second := func() -> bool:
		heard[0] = heard[0] or loading.get_node("%Said3").text == loading.lines[1] and loading.get_node("%Said2").text == loading.lines[0] and loading.get_node("LobbyRadio/On").visible
		return heard[0]
	await _until(func() -> bool:
		second.call()
		return loading.state == LoadingScreen.State.READY, 4000)
	check(loading.state == LoadingScreen.State.READY and loading.get_node("%Ready").visible, "the bar gives way to TAP TO ENTER")
	check(is_equal_approx(loading.get_node("%Bar").value, 1.0), "the bar got to the end")
	await _until(second, 300)
	check(heard[0], "his second line shows below the first, with the radio light on")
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
	check("elevenlabs.io" in (panel.find_child("Made") as Label).text, "and where Pedro's voice comes from")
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

	GameSession.selected_map = load("res://maps/waipu_hospital.tres")
	for time in 2:
		await _open(LOADING)
		_press_back()
		await _until(func() -> bool: return _at("CharacterSelect"))
		check(_at("CharacterSelect"), "back leaves the loading screen, time %d" % (time + 1))
	await _open(LOADING)
	await _until(func() -> bool: return current_scene.state == LoadingScreen.State.READY, 4000)
	check(current_scene.state == LoadingScreen.State.READY, "loading still works after leaving it twice")


func _test_survivors() -> void:
	await _open(SURVIVOR)
	var cards: Array[Node] = current_scene.get_node("%Cards").get_children()
	check(cards.size() == 6 and cards[0].button_pressed and cards[0].get_node("%SelectedBadge").visible, "six cards, and Lukas is picked")
	for card: CharacterCard in [cards[1], cards[2]]:
		await _tap(card)
		check(not card.button_pressed and cards[0].button_pressed and current_scene.selected.character_id == "lukas"
				and card.get_node("%LockedBadge").visible and card.get_node("%Note").text == "Finish the game as Lukas to unlock",
				"%s is locked and says why" % card.character.display_name)
	check(current_scene.get_node("%File").text == "LUKAS // PERSONNEL FILE #88-01", "his file is open")
	check("WAIPU HOSPITAL" in current_scene.get_node("%Eyebrow").text, "the header names the map")
	var stealth: Control = current_scene.get_node("%Stealth")
	check(stealth.get_node("Pips").value == 3 and stealth.get_node("Top/Value").text == "3/5", "stealth is 3 of 5")

	var stage: CharacterStage = current_scene.stage
	check(stage.model is SurvivorBody and stage.model.current_animation() == "Idle", "the real Lukas breathes on the pedestal")
	check(stage.get_world_3d() != root.world_3d, "in a world of his own")
	var facing := stage.turntable.rotation.y
	var middle: Vector2 = current_scene.get_node("%Turn").get_global_rect().get_center()
	await _drag(middle, Vector2(100, 0))
	var turned := absf(angle_difference(facing, stage.turntable.rotation.y))
	check(absf(rad_to_deg(turned) - 45.0) < 3.0, "a 100 px drag turns him %.0f degrees" % rad_to_deg(turned))
	facing = stage.turntable.rotation.y
	await _drag(current_scene.get_node("%File").get_global_rect().get_center(), Vector2(60, 0))
	check(is_equal_approx(facing, stage.turntable.rotation.y), "a drag on his file does not")
	check(_at("CharacterSelect"), "and nothing else was pressed")

	_press_back()
	await _until(func() -> bool: return _at("MapSelect"))
	check(_at("MapSelect"), "back leads to the map select")

	# Finished as Lukas. Pedro has no story yet, so he stays locked, with another reason.
	Progress.finish("lukas")
	SaveGame.erase()
	check(Progress.has_finished("lukas") and not Progress.has_finished("pedro"), "the ending is remembered, and not with the save")
	await _open(SURVIVOR)
	cards = current_scene.get_node("%Cards").get_children()
	check(cards[1].disabled and cards[1].get_node("%Note").text == "Coming in a future update", "no story yet: still locked")
	var pedro: CharacterData = cards[1].character
	pedro.model_scene = load("res://scenes/characters/pedro_body.tscn")
	await _open(SURVIVOR)
	cards = current_scene.get_node("%Cards").get_children()
	await _tap(cards[1])
	stage = current_scene.stage
	check(cards[1].button_pressed and not cards[0].button_pressed and stage.model.name == "PedroBody", "with a story he can be picked, and stands on the pedestal")
	check(not stage.get_node("Turntable/ShoulderBeam").visible, "without the shoulder lamp")
	await _tap(cards[0])
	check(stage.model.has_shoulder_lamp() and stage.get_node("Turntable/ShoulderBeam").visible, "and Lukas takes over again")
	await _tap(cards[1])
	await _tap(_button("Start"))
	await _until(func() -> bool: return _at("LoadingScreen"))
	check(GameSession.character_id() == "pedro", "START GAME hands on who was picked")
	_press_back()
	await _until(func() -> bool: return _at("CharacterSelect"))
	await _frames(20)
	check(current_scene.selected == pedro, "coming back, he is still picked")
	pedro.model_scene = null
	GameSession.selected_character = null
	Progress.erase()


func _drag(from: Vector2, by: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = root.get_final_transform() * from
	touch.pressed = true
	Input.parse_input_event(touch)
	await _frames(2)
	for i in 10:
		var drag := InputEventScreenDrag.new()
		drag.position = root.get_final_transform() * (from + by * (i + 1) / 10.0)
		drag.relative = root.get_final_transform().basis_xform(by / 10.0)
		Input.parse_input_event(drag)
		await _frames(1)
	touch = touch.duplicate()
	touch.position = root.get_final_transform() * (from + by)
	touch.pressed = false
	Input.parse_input_event(touch)
	await _frames(2)


func _test_failed() -> void:
	var map := MapData.new()
	map.display_name = "Nowhere"
	map.is_unlocked = true
	map.entry_scene_path = "res://scenes/no_such_map.tscn"
	check(not map.can_enter(), "a map whose scene is missing cannot be entered")
	GameSession.selected_map = map
	await _open(LOADING)
	check(current_scene.state == LoadingScreen.State.FAILED and current_scene.get_node("%Failed").visible, "a missing map shows the message")
	await _tap_at(Vector2(640, 200))
	check(_at("LoadingScreen"), "a tap does not enter then")
	map.entry_scene_path = "res://scenes/greybox.tscn"
	await _tap(_button("Retry"))
	await _until(func() -> bool: return current_scene.state == LoadingScreen.State.READY, 4000)
	check(current_scene.state == LoadingScreen.State.READY, "RETRY loads it once it is there")
	map.entry_scene_path = "res://scenes/no_such_map.tscn"
	await _open(LOADING)
	await _tap(_button("Back"))
	await _until(func() -> bool: return _at("CharacterSelect"))
	check(_at("CharacterSelect"), "BACK leads to the character select")
	GameSession.selected_map = null


## Every button is big enough and on the screen, from an old 4:3 tablet to a long phone.
func _test_sizes() -> void:
	var broken := MapData.new()
	broken.display_name = "Waipu Hospital"
	GameSession.selected_map = broken
	for shape: Vector2i in [Vector2i(960, 720), Vector2i(1280, 720), Vector2i(1559, 720), Vector2i(1680, 720)]:
		root.size = shape
		for path: String in [MENU, SELECT, SURVIVOR, LOADING]:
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
			for label: Label in current_scene.find_children("*", "Label", true, false):
				if _at("CharacterSelect") and label.is_visible_in_tree() and not screen.encloses(label.get_global_rect()):
					good = false
					print("  %s %s is cut off" % [shape, label.name])
			check(good, "%s: %d buttons fit %d x %d" % [current_scene.name, buttons.size(), shape.x, shape.y])
	GameSession.selected_map = null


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
