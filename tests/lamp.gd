extends SceneTree
## Checks the battery of the lamp and the spares:
##   godot --headless --path . --fixed-fps 60 -s tests/lamp.gd [-- part]
##   (parts: drain, change, places, saved)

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
	# Never the player's own settings or save.
	SaveGame.path = "user://save_test_%d.json" % OS.get_process_id()
	Settings.path = "user://settings_test_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["drain", "change", "places", "saved"]):
		Settings.load_file()
		_finished = false
		await call("_test_" + part)
		SaveGame.erase()
		check(_finished, "%s ran to the end" % part)
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_drain() -> void:
	await _enter_game()
	var lamp := player.lamp
	var vitals: Vitals = player.hud.get_node("Vitals")
	var full := player.flashlight.light_energy
	check(vitals.pips() == 5, "starts full: 5 pips")
	var before := lamp.charge
	await _steps(600)
	check(absf((before - lamp.charge) * Lamp.LASTS - 10.0) < 0.1, "10 s of light cost 10 s of 600")
	player.flashlight.visible = false
	before = lamp.charge
	await _steps(120)
	check(lamp.charge == before, "off, nothing")
	player.flashlight.visible = true
	lamp.charge = 0.5
	await _frames(5)
	check(player.flashlight.light_energy == full and vitals.pips() == 3, "half empty: still as bright, 3 pips")
	lamp.charge = Lamp.WEAK + 0.0005
	await _steps(60)
	check(lamp.is_weak() and "getting weak" in _message() and not "spare" in _message(), "the last minute: %s" % _message())
	lamp.charge = 0.0
	await _frames(2)
	var least := INF
	var most := 0.0
	var dips := 0
	var worst := 0
	var starts: Array[int] = []
	var dipped := false
	for i in 60 * 40:
		await process_frame
		var energy := player.flashlight.light_energy
		least = minf(least, energy)
		most = maxf(most, energy)
		if energy < full * 0.2 and not dipped:
			dips += 1
			starts.append(i)
			worst = maxi(worst, starts.filter(func(at: int) -> bool: return i - at < 60).size())
		dipped = energy < full * 0.2
	check(most < full * 0.35 and least > full * 0.12, "empty: faint, %.2f to %.2f of %.2f, never dark" % [least, most, full])
	check(dips > 8 and worst <= 2, "it flickers, %d times in 40 s, never more than %d in one second" % [dips, worst])
	check(vitals.pips() == 0 and player.flashlight.visible, "no pips, and the lamp stays on")
	_finished = true


func _test_change() -> void:
	await _enter_game()
	var lamp := player.lamp
	var satchel := player.hud.satchel
	player.items.assign(["battery", "keycard", "battery"])
	await _frames(3)
	check(Items.kinds(player.items) == (["battery", "keycard"] as Array[String]), "two spares share one tile")
	await _tap_at(satchel.tile_rect(0).get_center())
	check(player.items.count("battery") == 2 and "still good" in _message(), "a good battery is not thrown away")
	lamp.charge = 0.05
	await _steps(3)
	check("Put in a spare" in _message() and satchel._marked == "battery", "weak: it tells him, and marks the spare")
	await _tap_at(satchel.tile_rect(0).get_center())
	check(lamp.charge > 0.99 and player.items.count("battery") == 1 and "1 left" in _message(), "tapping the tile changes it: %s" % _message())
	await _frames(3)
	check(is_equal_approx(player.flashlight.light_energy, lamp._full_energy), "bright again at once")
	check(satchel._marked == "", "and the mark is gone")
	lamp.charge = 0.3
	Input.action_press("change_battery")
	await _steps(2)
	Input.action_release("change_battery")
	check(lamp.charge > 0.99 and "last one" in _message() and player.items == (["keycard"] as Array[String]), "R does the same")
	lamp.charge = 0.3
	lamp.change()
	check(lamp.charge < 0.31 and "No spare" in _message(), "none left")
	player.items.assign(["battery", "keycard", "battery"])
	var pause: PauseMenu = player.get_node("%PauseMenu")
	pause.pause()
	await _frames(2)
	var slots := pause.get_node("%Slots").get_children()
	check(slots.size() == 4 and slots[0].count == 2 and slots[1].item == "keycard" and slots[2].disabled, "the pause menu counts them too")
	pause.resume()
	_finished = true


## Every spare can be reached and taken from the floor beside it.
func _test_places() -> void:
	await _enter_game()
	var spares := current_scene.get_node("Batteries").get_children()
	check(spares.size() == 6, "6 spares")
	(current_scene.get_node("ChildrensRoom/Tray") as RollingTray).put_aside()
	for spare: Pickup in spares:
		var taken := false
		var title := spare.name
		var at := spare.global_position
		for way in 8:
			for far: float in [0.75, 1.1]:
				if taken:
					break
				var to := at + Vector3(far, 0, 0).rotated(Vector3.UP, way * PI / 4.0)
				var floor_y := 8.02 if at.y > 7.0 else 4.02 if at.y > 3.0 else 0.02
				player.global_position = Vector3(to.x, floor_y, to.z)
				player.velocity = Vector3.ZERO
				await _steps(3)
				if absf(player.global_position.y - floor_y) > 0.05 or Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length() > 0.05:
					continue
				var look := at + Vector3.UP * 0.08 - player.head.global_position
				player.rotation.y = atan2(-look.x, -look.z)
				player.head.rotation.x = atan2(look.y, Vector2(look.x, look.z).length())
				await _steps(3)
				if player.interaction_target() == spare:
					var had := player.items.count("battery")
					Input.action_press("interact")
					await _steps(2)
					Input.action_release("interact")
					taken = player.items.count("battery") == had + 1
		check(taken, "%s: he can take it" % title)
	_finished = true


func _test_saved() -> void:
	await _enter_game()
	player.lamp.charge = 0.42
	(current_scene.get_node("Batteries/Cell") as Pickup).interact(player)
	await _frames(2)
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _steps(5)
	check(SaveGame.exists(), "saved")
	SaveGame.resuming = true
	await _enter_game()
	check(absf(player.lamp.charge - 0.42) < 0.01, "the charge comes back: %.2f" % player.lamp.charge)
	check(player.items.has("battery") and not current_scene.has_node("Batteries/Cell") and current_scene.has_node("Batteries/Chapel"), "so does the spare, and it is gone from the cell")
	var data := SaveGame.read()
	data.states.erase("Player/Lamp")
	SaveGame.write(data)
	SaveGame.resuming = true
	await _enter_game()
	check(player.lamp.charge > 0.98, "a save from before this has a full battery")
	_finished = true


func _message() -> String:
	return (player.hud.get_node("Message") as Label).text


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
