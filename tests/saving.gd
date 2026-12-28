extends SceneTree
## Walks to Pedro's lantern, saves, leaves and continues, with real touches in the menus:
##   godot --headless --path . --fixed-fps 60 -s tests/saving.gd [-- part]
##   (parts: lantern, caught, continue, new_game, broken, try_out, try_out_hunt, sizes)

const MENU := "res://scenes/ui/main_menu.tscn"
const GAME := "res://scenes/greybox.tscn"
const START := "res://maps/third_floor_start.json"
const TOUCH := 78.0 * 720.0 / 665.0 - 0.6

var failures := 0
var player: Player
var lantern: Lantern
var _finished := false


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	check("test" in SaveGame.path, "tests keep off the player's own save")
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["lantern", "caught", "continue", "new_game", "broken", "try_out", "try_out_hunt", "sizes"]):
		SaveGame.erase()
		_finished = false
		await call("_test_" + part)
		check(_finished, "%s ran to the end" % part)
	SaveGame.erase()
	print("%d failed" % failures)
	# Closing in the middle of loading prints errors that mean nothing.
	while ResourceLoader.load_threaded_get_status("res://scenes/greybox.tscn") == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await process_frame
		OS.delay_msec(2)
	quit(1 if failures else 0)


func _test_lantern() -> void:
	await _enter_game()
	await _steps(30)
	check(not SaveGame.exists(), "nothing is saved at the start")
	var at := lantern.global_position
	# Below it, one floor down.
	player.global_position = Vector3(at.x, 0.05, at.z + 1.0)
	await _steps(5)
	check(not SaveGame.exists(), "nor on the floor below it")
	player.global_position = Vector3(4.9, 4.02, -5.0)
	await _steps(5)
	check(not SaveGame.exists(), "nor %.1f m away" % _distance())
	# Walk up to the desk from there.
	_face(at)
	Input.action_press("move_forward")
	var steps := 0
	while not SaveGame.exists() and steps < 240:
		await physics_frame
		steps += 1
	Input.action_release("move_forward")
	check(SaveGame.exists() and _distance() > 1.8, "walking up to it saves, %.2f m away" % _distance())
	var saved: Label = player.hud.get_node("Saved")
	check(saved.text == "GAME SAVED" and saved.modulate.a > 0.9, "the screen says so")
	await _steps(220)
	check(saved.modulate.a < 0.01, "for a moment")
	check(not FileAccess.file_exists(SaveGame.path + ".tmp"), "the draft file is gone")

	SaveGame.erase()
	await _steps(30)
	check(not SaveGame.exists(), "standing there does not save again")
	player.global_position = Vector3(-4, 4.02, -6)
	await _steps(5)
	(current_scene.get_node("Landing") as Landing).dark = true
	player.global_position = Vector3(at.x - 1.2, 4.02, at.z + 1.2)
	await _steps(30)
	check(_distance() < 2.0 and not SaveGame.exists(), "a dark lantern saves nothing")
	(current_scene.get_node("Landing") as Landing).dark = false
	await _steps(5)
	check(SaveGame.exists(), "lit again, it does")

	SaveGame.erase()
	player.global_position = Vector3(-4, 4.02, -6)
	await _steps(5)
	SaveGame.path = "user://no_such_folder/save.json"
	player.global_position = Vector3(at.x - 1.2, 4.02, at.z + 1.2)
	await _steps(5)
	check(saved.text == "COULD NOT SAVE", "a failed save is not hidden")
	SaveGame.path = "user://save_test_%d.json" % OS.get_process_id()
	_finished = true


func _test_caught() -> void:
	# A save this game knows nothing about, as when the level is run on its own.
	_make_save()
	await _enter_game()
	await _get_caught()
	check(player.global_position.distance_to(Vector3(39, 0, -7.2)) < 0.2, "no lantern yet: back to the ambulance doors")
	check("ambulance doors" in _message(), "and it says so")
	SaveGame.erase()

	var east: Gate = current_scene.get_node("Lobby/GrandStair/FlightEast/CardGate")
	east.open(true)
	player.items.append("keycard")
	player.global_position = Vector3(5.6, 4.02, -5.6)
	player.rotation.y = 1.0
	await _steps(10)
	check(SaveGame.exists(), "saved at the lantern")
	var saved := FileAccess.get_file_as_string(SaveGame.path)

	# All of this is lost.
	(current_scene.get_node("Landing") as Landing).dark = true
	current_scene.get_node("Hallway/Doors/FireDoors").open(true)
	for thing: Pickup in current_scene.find_children("*", "Pickup", true, false):
		thing.interact(player)
	player.items.append("key_3f")
	player.global_position = Vector3(10, 0.02, -9)
	await _steps(10)
	for time in 2:
		await _get_caught()
		check(player.global_position.distance_to(Vector3(5.6, 4.0, -5.6)) < 0.1 and absf(player.rotation.y - 1.0) < 0.01,
				"caught: back at the lantern, time %d" % (time + 1))
	check("Pedro's lantern" in _message(), "and it says so: %s" % _message())
	check(not player.frozen and not (player.hud.get_node("Black") as ColorRect).visible, "awake, and the screen is clear")
	check(player.items == (["keycard"] as Array[String]), "with what he carried then")
	check(current_scene.get_node("Lobby/GrandStair/FlightEast/CardGate").is_open
			and not current_scene.get_node("Hallway/Doors/FireDoors").is_open, "doors opened later are shut again")
	check(not current_scene.find_children("*", "Pickup", true, false).is_empty(), "things taken later are back")
	check(not (current_scene.get_node("Landing") as Landing).dark, "Pedro and his light too")
	check((current_scene.get_node("Jose") as Jose).state == Jose.State.PATROL, "Dr. Jose is on his round")
	check(FileAccess.get_file_as_string(SaveGame.path) == saved, "the save is untouched")

	current_scene.get_node("Jose").caught_player.emit()
	await _steps(5)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _frames(260)
	_find_player()
	check(paused and (player.get_node("PauseMenu") as PauseMenu).visible, "leaving the app on the black screen pauses once he wakes up")
	(player.get_node("PauseMenu") as PauseMenu).resume()
	await _steps(5)
	check(not paused, "only once")
	_finished = true


func _get_caught() -> void:
	current_scene.get_node("Jose").caught_player.emit()
	await _steps(200)
	_find_player()


func _message() -> String:
	return (player.hud.get_node("Message") as Label).text


func _test_continue() -> void:
	await _enter_game()
	# The key on the magnet calls him. From where he starts he does not get there in time to open doors.
	(current_scene.get_node("Jose") as Jose).visits.stay()
	# Cut the chain, take the card, open one gate, and leave the other shut.
	var chained: DoubleDoor = current_scene.get_node("Emergency/Quarantine/Doors")
	for thing: Pickup in current_scene.find_children("*", "Pickup", true, false):
		# That one puts out Pedro's lantern, and he saves there.
		if thing.item != "key_3f":
			thing.interact(player)
	chained.interact(player)
	var east: Gate = current_scene.get_node("Lobby/GrandStair/FlightEast/CardGate")
	# The card readers need it.
	(current_scene.get_node("BoilerRoom") as BoilerRoom).generator.run()
	east.interact(player)
	await _steps(100)
	var swung := [chained.get_node("LeafLeft").rotation.y, east.rotation.y]
	var things := player.items.duplicate()
	player.global_position = Vector3(5.6, 4.02, -5.6)
	player.rotation.y = 1.0
	await _steps(10)
	check(SaveGame.exists(), "saved at %.2f m" % _distance())
	var at := player.global_position
	var pause: PauseMenu = player.get_node("PauseMenu")
	pause.pause()
	check(pause.get_node("%Where").text == "PEDRO'S LANTERN, SECOND FLOOR", "the pause menu names the save")
	check("Pedro's lantern" in pause.get_node("%AskText").text, "and leaving says where CONTINUE leads")
	await _frames(2)
	await _tap(pause.get_node("%MainMenu"))
	await _tap(pause.get_node("%Leave"))
	await _until(func() -> bool: return _at("MainMenu"))
	await _frames(20)

	check(not _button("Play").visible and _button("Continue").visible and _button("NewGame").visible, "CONTINUE takes the place of PLAY")
	check(current_scene.get_node("%SaveNote").text == "Pedro's lantern, second floor", "with the lantern's name")
	await _tap(_button("Continue"))
	await _until(func() -> bool: return _at("LoadingScreen"))
	check(_at("LoadingScreen") and GameSession.selected_character.character_id == "lukas", "CONTINUE skips both select screens, as Lukas")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _until(func() -> bool: return _at("MainMenu"))
	await _frames(20)
	check(_at("MainMenu") and _button("Continue").visible, "back from there leads to the main menu, save intact")
	await _tap(_button("Continue"))
	await _until(func() -> bool: return _at("LoadingScreen"))
	await _until(func() -> bool: return current_scene.state == LoadingScreen.State.READY, 4000)
	await _tap_at(Vector2(640, 200))
	await _until(func() -> bool: return _at("Greybox"))
	_find_player()
	await _steps(30)

	check(player.global_position.distance_to(at) < 0.05 and absf(player.rotation.y - 1.0) < 0.01, "Lukas is back where he stood")
	check(player.is_on_floor() and player.items == things, "carrying the same things: %s" % ", ".join(player.items))
	chained = current_scene.get_node("Emergency/Quarantine/Doors")
	east = current_scene.get_node("Lobby/GrandStair/FlightEast/CardGate")
	check(chained.is_open and is_equal_approx(chained.get_node("LeafLeft").rotation.y, swung[0]), "the chained doors are open")
	check(not current_scene.has_node("Emergency/Quarantine/Chain"), "without the chain")
	check(east.is_open and is_equal_approx(east.rotation.y, swung[1]), "so is the east gate")
	check(not current_scene.get_node("Lobby/GrandStair/FlightWest/CardGate").is_open
			and not current_scene.get_node("Hallway/Doors/FireDoors").is_open, "the others are shut")
	var left := current_scene.find_children("*", "Pickup", true, false)
	check(left.size() == 1 and left[0].item == "key_3f", "taken things are gone")
	check((player.hud.get_node("Saved") as Label).modulate.a == 0.0, "continuing does not save by itself")
	var jose: Jose = current_scene.get_node("Jose")
	check(jose.state == Jose.State.PATROL, "Dr. Jose heard nothing")
	jose.caught_player.emit()
	await _steps(200)
	_find_player()
	check(player.global_position.distance_to(at) < 0.05 and player.items == things, "being caught after CONTINUE leads back to the lantern")
	check(SaveGame.exists(), "and keeps the save")
	await _enter_game()
	check(player.items.is_empty() and player.global_position.x > 38.0, "the next level starts fresh, not from the save")
	_finished = true


func _test_new_game() -> void:
	await _open(MENU)
	check(_button("Play").visible and not _button("Continue").visible and not _button("NewGame").visible, "no save: PLAY")
	_make_save()
	await _open(MENU)
	await _tap(_button("NewGame"))
	var ask: Control = current_scene.get_node("%AskNewGame")
	check(ask.visible and SaveGame.exists(), "NEW GAME asks first")
	await _tap(_button("KeepSave"))
	check(not ask.visible and SaveGame.exists(), "KEEP MY SAVE keeps it")
	await _tap(_button("NewGame"))
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	check(not ask.visible and SaveGame.exists() and quit_on_go_back, "so does back")
	await _tap(_button("NewGame"))
	await _tap(_button("EraseSave"))
	await _until(func() -> bool: return _at("MapSelect"))
	check(_at("MapSelect") and not SaveGame.exists(), "ERASE IT erases, then opens the map select")
	_finished = true


## Anything odd in the file counts as no save, and never stops the game.
func _test_broken() -> void:
	_make_save()
	var good := FileAccess.get_file_as_string(SaveGame.path)
	for change: Array in [
		["cut off", good.left(good.length() / 2)], ["empty", ""], ["a list", "[]"], ["no position", good.replace("position", "x")],
		["a word for a place", good.replace("5.6", '"here"')], ["another version", good.replace('"version": 1', '"version": 9')],
		["an unknown map", good.replace("waipu_hospital", "nowhere")], ["a path for a map", good.replace("waipu_hospital", "../scenes/x")],
		["an unknown survivor", good.replace('"lukas"', '"nobody"')],
		["a number for an item", good.replace('"keycard"', "7")],
	]:
		var file := FileAccess.open(SaveGame.path, FileAccess.WRITE)
		file.store_string(change[1])
		file.close()
		check(change[1] != good and not SaveGame.exists(), "%s is no save" % change[0])
	await _open(MENU)
	check(_button("Play").visible, "the menu offers PLAY then")
	var old: Dictionary = JSON.parse_string(good)
	old.erase("character")
	SaveGame.write(old)
	check(SaveGame.read().get("character") == "lukas", "a save from before the character select still works, as Lukas")
	# A save from before a door was renamed.
	SaveGame.erase()
	_make_save(["Lobby/NoSuchDoor"])
	SaveGame.resuming = true
	await _enter_game()
	check(player.items.has("keycard") and player.global_position.y > 3.9, "a door that no longer exists is skipped")
	_finished = true


## The test button of the main menu: to the third floor and back, and his own save does not notice.
func _test_try_out() -> void:
	_make_save()
	var own := FileAccess.get_file_as_string(SaveGame.path)
	var own_path := SaveGame.path
	await _start_try_out()
	check(SaveGame.is_try_out() and SaveGame.path != own_path, "it saves in a file of its own")
	check(player.is_on_floor() and current_scene.get_node("ThirdFloor/Lantern").global_position.distance_to(player.global_position) < 2.0, "he stands at the lantern on the third floor")
	check(player.items == (["keycard", "key_3f"] as Array[String]), "with the keycard and the key: %s" % ", ".join(player.items))
	var floor_3: ThirdFloor = current_scene.get_node("ThirdFloor")
	check(floor_3.gate.is_open and floor_3.doors.is_open and not floor_3.is_holding(), "the gate and the surgery doors are open")
	check((current_scene.get_node("Landing") as Landing).dark and (current_scene.get_node("Ward") as Ward).powered, "the landing below is dark, and the ward has power")
	# What the level saves there now is what it started from, so nothing in the file is out of date.
	var start: Dictionary = (load(START) as JSON).data
	SaveGame.erase()
	(current_scene.get_node("Saving") as LevelSave).save_here()
	var now := SaveGame.read()
	for key: String in ["open", "taken", "items", "lantern", "floor", "map", "character"]:
		check(now[key] == start[key], "%s is as in the file" % key)
	check(now.states.keys() == start.states.keys(), "the file knows all %d parts that save" % now.states.size())
	for path: String in now.states:
		if path != "Player/Lamp" and now.states[path] != start.states.get(path):
			check(false, "%s: %s, in the file %s" % [path, now.states[path], start.states.get(path)])
	# Caught.
	current_scene.get_node("Stalker").caught_player.emit()
	await _steps(200)
	_find_player()
	check(player.global_position.distance_to(Vector3(-7.9, 8, -7.0)) < 0.1 and SaveGame.is_try_out(), "caught, he wakes at the same lantern")
	var pause: PauseMenu = player.get_node("PauseMenu")
	pause.pause()
	await _frames(2)
	await _tap(pause.get_node("%MainMenu"))
	await _tap(pause.get_node("%Leave"))
	await _until(func() -> bool: return _at("MainMenu"))
	await _frames(20)
	check(not SaveGame.is_try_out() and SaveGame.path == own_path and FileAccess.get_file_as_string(own_path) == own, "back in the main menu his own save is untouched")
	check(_button("Continue").visible and current_scene.get_node("%SaveNote").text == "Pedro's lantern, second floor", "and CONTINUE leads to it")
	check(not FileAccess.file_exists(own_path.get_basename() + "_try_out.json"), "the other file is gone")
	# Without a save, and from the loading screen back.
	SaveGame.erase()
	await _open(MENU)
	await _tap(_button("ThirdFloorTest"))
	await _until(func() -> bool: return _at("LoadingScreen"))
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _until(func() -> bool: return _at("MainMenu"))
	await _frames(20)
	check(_button("Play").visible and not _button("Continue").visible and not SaveGame.exists(), "without a save there is none afterward either")
	var build: int = ProjectSettings.get_setting("application/config/test_build")
	check(build > 0 and _button("ThirdFloorTest").visible, "test build %d has the button" % build)
	ProjectSettings.set_setting("application/config/test_build", 0)
	await _open(MENU)
	check(not _button("ThirdFloorTest").visible, "the release does not")
	ProjectSettings.set_setting("application/config/test_build", build)
	_finished = true


## Left alone beside the lantern, he sees the drops, and then what they are for.
func _test_try_out_hunt() -> void:
	await _start_try_out()
	var menace: MenaceDirector = current_scene.get_node("Stalker/Director")
	var came := {}
	for i in 60 * 80:
		await physics_frame
		if not came.has(menace.part):
			came[menace.part] = i / 60.0
		if came.has(MenaceDirector.Part.STALK):
			break
	var warned: float = came.get(MenaceDirector.Part.WARNING, INF)
	check(warned > 30.0 and warned < 46.0, "the first drops fall after %.0f s" % warned)
	check(came.get(MenaceDirector.Part.STALK, INF) < 58.0, "it is out after %.0f s" % came.get(MenaceDirector.Part.STALK, INF))
	# Finishing the game from here does not count.
	var ending: EndingScreen = (current_scene.find_children("*", "Exterior", true, false)[0] as Exterior).ending
	ending.play(player, AudioStreamPlayer.new())
	for i in 60 * 40:
		await physics_frame
		if ending.clip and ending.clip.running:
			ending.clip.skip()
		if ending.over:
			break
	check(ending.over and SaveGame.is_try_out() and not Progress.has_finished("lukas"), "the ending plays, and unlocks nobody")
	_finished = true


func _start_try_out() -> void:
	# The button is only in the test builds.
	ProjectSettings.set_setting("application/config/test_build", 1)
	await _open(MENU)
	await _tap(_button("ThirdFloorTest"))
	await _until(func() -> bool: return _at("LoadingScreen"))
	await _until(func() -> bool: return current_scene.state == LoadingScreen.State.READY, 4000)
	await _tap_at(Vector2(640, 200))
	await _until(func() -> bool: return _at("Greybox"))
	_find_player()
	await _steps(30)


func _test_sizes() -> void:
	_make_save()
	for shape: Vector2i in [Vector2i(960, 720), Vector2i(1280, 720), Vector2i(1559, 720), Vector2i(1680, 720)]:
		root.size = shape
		# As the players have it, and with the button of the test builds.
		for test_build: int in [0, 1]:
			ProjectSettings.set_setting("application/config/test_build", test_build)
			await _open(MENU)
			for asking: bool in [false, true]:
				current_scene.get_node("%AskNewGame").visible = asking
				await _frames(3)
				var under: Node = current_scene.get_node("%AskNewGame") if asking else current_scene.get_node("SafeArea")
				var areas: Array[Rect2] = []
				for button: Button in under.find_children("*", "Button", true, false):
					if button.is_visible_in_tree():
						var area := button.get_global_rect()
						areas.append(area.grow_individual(0, 8, 0, 8) if button is TallTouchButton else area)
				var good := areas.size() == (2 if asking else 5 + 2 * test_build)
				for i in areas.size():
					good = good and areas[i].size.y >= TOUCH and root.get_visible_rect().encloses(areas[i])
					for j in i:
						good = good and not areas[i].grow(-0.5).intersects(areas[j])
				for label: Label in under.find_children("*", "Label", true, false):
					good = good and (not label.is_visible_in_tree() or root.get_visible_rect().encloses(label.get_global_rect()))
				check(good, "%s fits %d x %d%s" % ["the question" if asking else "the menu with a save", shape.x, shape.y, ", test build" if test_build else ""])
	_finished = true


func _make_save(open: Array[String] = []) -> void:
	SaveGame.write({"map": "waipu_hospital", "character": "lukas", "lantern": "Pedro's lantern", "floor": "second floor", "position": [5.6, 4.02, -5.6],
			"facing": 0.0, "crouched": false, "items": ["keycard"], "open": open, "taken": []})


func _distance() -> float:
	var to := lantern.global_position - player.global_position
	return Vector2(to.x, to.z).length()


func _face(at: Vector3) -> void:
	var to := at - player.global_position
	player.rotation.y = atan2(-to.x, -to.z)


func _enter_game() -> void:
	await _open(GAME)
	_find_player()


func _find_player() -> void:
	player = current_scene.get_node("Player")
	lantern = current_scene.get_node("Landing/GuardDesk/Lantern")


func _open(path: String) -> void:
	change_scene_to_file(path)
	await _frames(20)


func _at(screen: String) -> bool:
	return current_scene != null and current_scene.name == screen


func _button(title: String) -> Button:
	return current_scene.get_node("%" + title)


func _tap(control: Control) -> void:
	await _tap_at(control.get_global_rect().get_center())


func _tap_at(at: Vector2) -> void:
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = root.get_final_transform() * at
		touch.pressed = down
		Input.parse_input_event(touch)
		await _frames(3)


func _until(done: Callable, most := 120) -> void:
	for i in most:
		if done.call():
			return
		await process_frame
		OS.delay_msec(2)
	print("  waited too long")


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
