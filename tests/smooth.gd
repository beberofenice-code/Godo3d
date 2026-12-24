extends SceneTree
## What keeps the game smooth on a phone: merged rooms, rooms switched off, the resolution and the warm-up.
##   godot --headless --path . --fixed-fps 60 -s tests/smooth.gd -- [look|rooms|frames|warm]

var failed := 0
var level: Node


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += int(not ok)


func _initialize() -> void:
	await process_frame
	var parts := OS.get_cmdline_user_args()
	for part: String in ["look", "rooms", "frames", "warm"]:
		if parts.is_empty() or part in parts:
			level = (load("res://scenes/greybox.tscn") as PackedScene).instantiate()
			await call("_" + part)
			level.queue_free()
			await process_frame
			paused = false
	print("%d failed" % failed)
	quit(failed)


func _enter() -> void:
	root.add_child(level)
	current_scene = level
	for i in 5:
		await process_frame


func _look() -> void:
	var count := StaticLook.count(level)
	await _enter()
	var look: StaticLook = level.get_node("Look")
	check(look.replaced.size() > 1500, "most of the hospital is merged: %d pieces" % look.replaced.size())
	var again := "run: godot --headless --path . -s tools/bake_static.gd"
	check(count == look.pieces_then, "no piece was added or taken away since, or " + again)
	check(look.fingerprint_now() == look.fingerprint_then, "and none looks different or stands elsewhere, or " + again)
	check(Array(look.replaced).all(func(path: String) -> bool: return level.get_node(path).layers == 0), "the pieces themselves are not drawn a second time")
	var moving := FileAccess.get_file_as_string("res://tools/moving_parts.txt").split("\n", false)
	check(moving.size() > 500 and not Array(look.replaced).any(func(path: String) -> bool: return moving.has(path)), "nothing that moves is among them")
	var desk: Node3D = level.get_node("Lobby/Reception")
	var solids := desk.find_children("*", "CollisionShape3D", true, false).size()
	check(solids > 0, "and they are as solid as before")
	# The engine keeps room for so many at once, 4 MB each. 64 of them are more than some phones have left.
	check(ProjectSettings.get_setting("rendering/reflections/reflection_atlas/reflection_count") == 1, "room for one reflection, not for 64")


func _rooms() -> void:
	await _enter()
	var player: Player = level.get_node("Player")
	player.set_physics_process(false)
	var shown := func(path: String) -> bool: return (level.get_node(path) as Node3D).visible
	for place: Array in [
		["the lobby", Vector3(0, 0, -3), ["Lobby", "Landing", "Hallway", "Look/Lobby"], ["Ward", "Chapel", "Morgue", "SurgerySuite", "Look/BoilerRoom", "Look/Chapel"]],
		["halfway up the grand stair", Vector3(2, 2, -12.8), ["Lobby", "Landing", "ThirdFloor"], ["Morgue", "PaddedCell"]],
		["the ward", Vector3(16, 4, -9), ["Ward", "Landing", "Lobby", "Look/Ward"], ["Emergency", "Morgue", "Cafeteria", "Room204", "WestWing", "IsolationSuite"]],
		["the station of the ward", Vector3(30, 4, -14), ["Ward", "Landing", "Look/Ward"], ["Lobby", "ThirdFloor", "ChildrensRoom", "Look/WestWing", "BoilerRoom/Shell", "Jose"]],
		["the corridor behind the ward", Vector3(20, 4, -4.4), ["Ward", "Room204", "Look/Room204"], ["WestWing", "IsolationSuite"]],
		["the landing", Vector3(6, 4, -5), ["Ward", "Room204", "Lobby", "WestWing", "ThirdFloor", "IsolationSuite", "Jose"], ["Emergency"]],
		["the chapel", Vector3(-26, 8, -4), ["Chapel", "WestWing", "ThirdFloor"], ["WaitingRoom", "Ward", "Look/Pharmacy"]],
		["the boiler room", Vector3(-11, -4, -8), ["BoilerRoom/Valves", "Look/BoilerRoom", "Hallway"], ["Lobby", "Chapel"]],
		["the chute", Vector3(17, 5, -6.6), ["SurgerySuite", "Ward", "Hallway", "LaundryRoom"], ["Chapel"]],
	]:
		player.global_position = place[1]
		await process_frame
		await process_frame
		check(place[2].all(shown) and not place[3].any(shown), "%s: there is %s, not %s" % [place[0], ", ".join(place[2]), ", ".join(place[3])])
	check(shown.call("BoilerRoom/Elevator") and shown.call("BoilerRoom"), "the elevator is there on every floor")


func _frames() -> void:
	await _enter()
	var smooth: SmoothFrames = level.get_node("SmoothFrames")
	var most: float = Settings.value("scale")
	check(is_equal_approx(root.scaling_3d_scale, most), "it starts at the setting")
	smooth.judge(60.0, 1.5)
	check(is_equal_approx(smooth.scale, most), "fast enough: nothing changes")
	smooth.judge(30.0, 1.5)
	check(is_equal_approx(root.scaling_3d_scale, most - 0.1), "too slow: fewer dots")
	smooth.judge(38.0, 1.5)
	smooth.judge(38.0, 1.5)
	check(is_equal_approx(smooth.scale, most - 0.2), "it helped, and once more")
	smooth.judge(38.2, 1.5)
	check(is_equal_approx(smooth.scale, most - 0.1), "no help: back to the better picture")
	smooth.judge(38.0, 1.5)
	check(is_equal_approx(smooth.scale, most - 0.1), "and it leaves it alone")
	for i in 9:
		smooth.judge(60.0, 1.5)
	check(is_equal_approx(smooth.scale, most), "fast for a while: the full picture again")
	Settings.change("scale", 0.6)
	check(is_equal_approx(smooth.scale, 0.6) and is_equal_approx(root.scaling_3d_scale, 0.6), "a new setting counts at once")
	for i in 40:
		smooth._useless_for = 0.0
		smooth.judge(10.0 + i, 1.5)
	check(smooth.scale >= 0.399, "never below 40 %%: %.2f" % smooth.scale)
	var player: Player = level.get_node("Player")
	Settings.change("preset", "medium")
	Settings.change("fps", 60)
	var lantern: Light3D = level.get_node("Landing/GuardDesk/Lantern/Light")
	check(player.flashlight.shadow_enabled and lantern.shadow_enabled and not Settings.sparing, "the settings bring the shadows back")
	var spared := 0.0
	# A phone that gets no faster, whatever is left out.
	for i in 90:
		smooth.judge(36.0, 1.5)
		if Settings.sparing and spared == 0.0:
			spared = i * 1.5
	check(spared > 0.0 and spared < 15.0, "if fewer dots do not help, it does without shadows after %.0f s" % spared)
	check(not player.flashlight.shadow_enabled and not lantern.shadow_enabled, "no lamp throws any")
	check((level.get_node("ChildrensRoom/NightLamp/Light") as Light3D).shadow_enabled, "but for the toy on the ceiling")
	check(Engine.max_fps == 30, "and at last there are an even 30 pictures a second")
	check(Settings.value("shadows") and Settings.value("fps") == 60, "the settings stay as they are")
	for i in 40:
		smooth.judge(30.0, 1.5)
	check(is_equal_approx(smooth.scale, most), "with time left for the full picture")
	Settings.change("preset", "medium")
	check(Engine.max_fps == 60 and player.flashlight.shadow_enabled, "a new setting starts over")
	# A jam of a few seconds, then all is well.
	for i in 2:
		smooth.judge(36.0, 1.5)
	check(not Settings.sparing, "a short jam changes no shadows")
	for i in 20:
		smooth.judge(36.0, 1.5)
		if Settings.sparing:
			break
	for i in 60:
		smooth.judge(60.0, 1.5)
	check(not Settings.sparing and player.flashlight.shadow_enabled, "without trouble for a while, the shadows come back")
	Settings.change("preset", "medium")
	# One that gets faster with fewer dots, but not enough.
	for i in 90:
		smooth.judge(18.0 / smooth.scale * (1.3 if Settings.sparing else 1.0), 1.5)
	check(Settings.sparing and is_equal_approx(smooth.scale, 0.4) or Engine.max_fps == 30, "a weak one ends with little: %.2f, %d pictures" % [smooth.scale, Engine.max_fps])
	Settings.change("preset", "medium")
	Settings.reset("graphics")


func _warm() -> void:
	var warm: WarmUp = level.get_node("WarmUp")
	warm.on_phones_only = false
	root.add_child(level)
	current_scene = level
	await process_frame
	var player: Player = level.get_node("Player")
	var stood := player.global_position
	check(paused and warm.visible, "the game waits behind the cover")
	await warm.finished
	await process_frame
	await process_frame
	check(not paused and not level.has_node("WarmUp"), "then it starts and the cover is gone")
	check(root.get_camera_3d() == player.get_node("Head/Camera"), "he looks through his own eyes")
	check(player.global_position.distance_to(stood) < 0.05, "and stands where he did")
	check(level.get_node("Emergency").visible and not level.get_node("Chapel").visible, "with the rooms of his own floor")
