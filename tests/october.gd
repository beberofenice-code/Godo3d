extends SceneTree
## The clip "October 1988" after the ride, and what the ending makes of it:
##   godot --headless --path . --fixed-fps 60 -s tests/october.gd [-- part]
##   (parts: cruz, santos, times, poses, light, sizes, whole, skip, seats, kept)

const CLIP := "res://scenes/clip/october_1988.tscn"
const GAME := "res://scenes/greybox.tscn"
const TOUCH := 85.0
## The project draws with OpenGL on phones, and that takes no more lamps on one mesh.
const MOST_LAMPS := 8
const MOST_TRIANGLES := 75000
const MOST_MESHES := 70
## Letters per second that anybody can read.
const READS := 16.0

var clip: OctoberClip
var failures := 0
## A script error stops a part without a word, so each one says when it is through.
var _finished := false


func _initialize() -> void:
	SaveGame.path = "user://october_test_%d.json" % OS.get_process_id()
	Progress.path = "user://october_test_%d.cfg" % OS.get_process_id()
	Settings.path = "user://october_test_settings_%d.cfg" % OS.get_process_id()
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["cruz", "santos", "times", "poses", "light", "sizes", "whole", "skip", "seats", "kept"]):
		_finished = false
		await call("_test_" + part)
		check(_finished, "%s ran to the end" % part)
	SaveGame.erase()
	Progress.erase()
	if FileAccess.file_exists(Settings.path):
		DirAccess.remove_absolute(Settings.path)
	print("%d failed" % failures)
	quit(1 if failures else 0)


# ---------------------------------------------------------------- the clip alone
func _alone(who: String) -> void:
	clip = (load(CLIP) as PackedScene).instantiate()
	root.add_child(clip)
	await clip.get_ready(who)


func _test_cruz() -> void:
	await _story("cruz", "CRUZ: Dr. Jose operated on my arm. He was kind.")


func _test_santos() -> void:
	await _story("santos", "SANTOS: Dr. Jose set my broken arm. He was kind.")


## All of it, frame by frame, up to the morning and on into the last picture.
func _story(who: String, first: String) -> void:
	await _alone(who)
	var mornings := [0]
	var hands := [0]
	clip.morning_came.connect(func() -> void: mornings[0] += 1)
	clip.hand_shown.connect(func() -> void: hands[0] += 1)
	check(root.get_camera_3d() == clip.get_node("Camera"), "its own camera")
	clip.play()
	var heard: Array[String] = []
	var empty := 0
	var frames := 0
	while clip.time < 76.0 and frames < 60 * 80:
		await process_frame
		frames += 1
		if clip.said and (heard.is_empty() or heard[-1] != clip.said):
			heard.append(clip.said)
		if clip.time < OctoberClip.MORNING and mornings[0]:
			check(false, "the morning came at %.1f s" % clip.time)
			break
		var things := clip._things().filter(func(one: Node3D) -> bool: return one.visible)
		if things.is_empty() and clip._shot.air != "black":
			empty += 1
	check(heard.size() == OctoberClip.LINES.size() and heard[0] == first, "%d lines, first \"%s\"" % [heard.size(), heard[0]])
	check(mornings[0] == 1 and absf(frames / 60.0 - 76.0) < 0.2, "the morning came once, after %.1f s" % OctoberClip.MORNING)
	check(empty == 0, "no empty picture")
	check(not clip.touched(_escape()), "nothing to skip any more")
	clip.show_hand()
	var veins := clip._part(clip._teller, "Veins")
	await _until(func() -> bool: return clip.time > OctoberClip.LAST_PICTURE + 1.0)
	check(_grown(veins) == 0.0 and veins.visible, "the hand is clean at first")
	await _until(func() -> bool: return clip.time > OctoberClip.LAST_PICTURE + 6.0)
	check(_grown(veins) > 1.0, "then the vein is there")
	await _until(func() -> bool: return hands[0] == 1)
	check(hands[0] == 1 and not clip.running, "and that is the end")
	await _frames(30)
	check(mornings[0] == 1 and hands[0] == 1, "each only once")
	clip.stop()
	check(not clip.get_node("Screen").visible and clip._things().all(func(one: Node3D) -> bool: return not one.visible), "nothing left of it")
	clip.queue_free()
	await _frames(3)
	_finished = true


## What can be read off the lists: shots in order, time to read, sounds that exist, and enough players for them.
func _test_times() -> void:
	var before := -1.0
	for shot in OctoberClip.SHOTS:
		check(shot.at > before and OctoberClip.AIRS.has(shot.air), "%s from %.1f s" % [shot.play, shot.at])
		before = shot.at
	var last := 0.0
	for line in OctoberClip.LINES:
		for who: String in OctoberClip.TELLERS:
			var text: String = line[2] % OctoberClip.TELLERS[who] if "%s" in line[2] else line[2]
			var letters := text.length() / (line[1] - line[0] as float)
			if letters > READS or line[0] < last or line[1] - line[0] < 1.8:
				check(false, "\"%s\": %.1f letters a second" % [text, letters])
		last = line[1]
	check(true, "every line can be read")
	for who: String in OctoberClip.TELLERS:
		var one := OctoberClip.new()
		one.teller = who
		var until := 0.0
		for line in OctoberClip.LINES:
			var path := one.voice_of(line)
			var long := (load(path) as AudioStream).get_length() if ResourceLoader.exists(path) else 99.0
			if line[0] < until or line[0] + long > line[1] + 0.8 or line[0] < OctoberClip.MORNING and line[0] + long > OctoberClip.MORNING:
				check(false, "%s at %.1f s, for %.1f s" % [path.get_file(), line[0], long])
			until = line[0] + long
		check(ResourceLoader.exists(OctoberClip.FIRST_VOICE % who), "%s says all of it, one line after the other" % who)
		one.free()
	for one: Array in OctoberClip.STAMPS:
		check(one[1] - one[0] > one[2].length() / 26.0 + 1.5, "%s is typed and stays" % one[2])
	var plays: Array[Vector2] = []
	for cue in OctoberClip.CUES:
		var path: String = cue[1] if cue[1].begins_with("res://") else "res://assets/sounds/%s.wav" % cue[1]
		if not ResourceLoader.exists(path):
			check(false, path)
			continue
		plays.append(Vector2(cue[0], cue[0] + (load(path) as AudioStream).get_length()))
		if cue[2] > 2.0:
			check(false, "%s is too loud" % cue[1])
	var beat: float = (load("res://assets/sounds/heart_beep.wav") as AudioStream).get_length()
	clip = (load(CLIP) as PackedScene).instantiate()
	root.add_child(clip)
	var beats := 0
	for i in int((OctoberClip.HEART_STOPS - OctoberClip.BEATS_FROM) * 60.0):
		var now := OctoberClip.BEATS_FROM + i / 60.0
		if clip._beat_count(now) > beats:
			beats = clip._beat_count(now)
			plays.append(Vector2(now, now + beat))
	check(beats >= 8 and beats <= 16, "%d beats of the heart" % beats)
	var most := 0
	for one in plays:
		most = maxi(most, plays.filter(func(other: Vector2) -> bool: return other.x <= one.x and other.y > one.x).size())
	check(most <= clip.get_node("Once").get_child_count(), "at most %d sounds at once" % most)
	for bed in OctoberClip.BEDS:
		var player: AudioStreamPlayer = clip.get_node("Beds/" + bed[0])
		var loop := player.stream as AudioStreamWAV
		check(bed[2] > bed[1] and loop.loop_mode == AudioStreamWAV.LOOP_FORWARD and absf(loop.loop_end / float(loop.mix_rate) - loop.get_length()) < 0.01, "%s goes round" % bed[0])
	for i in OctoberClip.DRONE.size() - 1:
		if OctoberClip.DRONE[i + 1].x <= OctoberClip.DRONE[i].x:
			check(false, "the low notes at %.1f s" % OctoberClip.DRONE[i].x)
	clip.free()
	_finished = true


## Whoever is in the picture plays a take and moves, and nobody lies about in it by mistake.
func _test_poses() -> void:
	await _alone("cruz")
	for shot: Dictionary in OctoberClip.SHOTS + [OctoberClip.HAND]:
		if shot.air == "black":
			continue
		var at: float = shot.at + 0.35 * (clip._end_of(shot) - shot.at)
		clip._show(at)
		var here: Array[Node] = clip.get_node("Places/Cast").get_children().filter(func(one: Node3D) -> bool: return one.visible)
		var then := {}
		for one in here:
			then[one] = _pose(one)
		clip._show(at + 0.4)
		if shot.at == 31.2:
			# He holds his breath while it runs into the drain.
			here.erase(clip.get_node("Places/Cast/Operating"))
		var still: Array[Node] = here.filter(func(one: Node3D) -> bool: return clip._players[one].assigned_animation == "" or _pose(one).distance_to(then[one]) < 0.0005)
		var names := ", ".join(here.map(func(one: Node3D) -> String: return "%s (%s)" % [one.name, clip._players[one].assigned_animation]))
		check(still.is_empty(), "%.1f s: %s" % [shot.at, names if here else "nobody"])
	# The same second looks the same, whenever it is shown.
	var again := []
	for i in 2:
		clip._show(5.0 if i == 0 else 60.9)
		clip._show(41.0)
		again.append(_pose(clip.get_node("Places/Cast/Operating")))
	check(again[0].distance_to(again[1]) < 0.0001, "41 s looks the same after 5 s and after 61 s")
	clip.queue_free()
	await _frames(3)
	_finished = true


func _pose(one: Node3D) -> Vector3:
	var skeleton: Skeleton3D = clip._skeletons[one]
	var sum := one.global_position
	for i in skeleton.get_bone_count():
		sum += skeleton.get_bone_global_pose(i).origin
	return sum


## Weak phones: few lamps, few triangles, one lamp with shadows, and none of them without the setting.
func _test_light() -> void:
	await _alone("santos")
	var car := (load("res://scenes/props/rescue_ambulance.tscn") as PackedScene).instantiate() as RescueAmbulance
	root.add_child(car)
	car.stand_ready()
	for quality in [true, false]:
		Settings.change("shadows", quality)
		for shot: Dictionary in OctoberClip.SHOTS + [OctoberClip.HAND]:
			if shot.air == "black":
				continue
			for part: float in [0.05, 0.5, 0.95]:
				clip._show(shot.at + part * (clip._end_of(shot) - shot.at))
			var lamps := _seen(clip, "Light3D")
			var dark := lamps.filter(func(one: Light3D) -> bool: return one.shadow_enabled)
			var triangles := 0
			var meshes := 0
			for mesh: MeshInstance3D in _seen(clip, "MeshInstance3D"):
				meshes += mesh.mesh.get_surface_count()
				for i in mesh.mesh.get_surface_count():
					var count: int = mesh.mesh.surface_get_array_index_len(i) if mesh.mesh is ArrayMesh else 0
					triangles += (count if count else mesh.mesh.surface_get_array_len(i) if mesh.mesh is ArrayMesh else 0) / 3
			check(lamps.size() <= MOST_LAMPS and dark.size() <= (1 if quality else 0) and triangles <= MOST_TRIANGLES and meshes <= MOST_MESHES,
					"%.1f s: %d lamps, %d with shadows, %d triangles, %d surfaces" % [shot.at, lamps.size(), dark.size(), triangles, meshes])
	car.queue_free()
	clip.queue_free()
	await _frames(3)
	_finished = true


func _seen(under: Node, type: String) -> Array[Node]:
	return under.find_children("*", type, true, false).filter(func(one: Node3D) -> bool: return one.is_visible_in_tree())


## Every line and the button, on every screen, also with large subtitles.
func _test_sizes() -> void:
	await _alone("santos")
	for large: bool in [false, true]:
		Settings.change("subtitle_size", "l" if large else "m")
		for shape: Vector2i in [Vector2i(960, 720), Vector2i(1280, 720), Vector2i(1559, 720), Vector2i(1680, 720)]:
			root.size = shape
			await _frames(3)
			clip.play()
			await _frames(3)
			var all := root.get_visible_rect()
			var skip: Rect2 = clip._skip.get_global_rect()
			var good := clip._skip.visible and all.encloses(skip) and skip.size.x >= TOUCH and skip.size.y >= TOUCH
			if not good:
				check(false, "the button at %s" % skip)
			clip.running = false
			for line in OctoberClip.LINES:
				clip._show(line[0] + 0.1)
				await _frames(2)
				var text: Label = clip._line
				# The label grows upward with its text.
				var area := text.get_global_rect()
				if not all.encloses(area) or text.get_visible_line_count() < text.get_line_count() or area.intersects(skip) or text.get_line_count() > 3:
					check(false, "\"%s\" at %s, %d lines" % [line[2], area, text.get_line_count()])
					good = false
			for one in OctoberClip.STAMPS:
				clip._show(one[1] - 0.05)
				await _frames(2)
				var stamp := Rect2(clip._stamp.position, clip._stamp.get_minimum_size())
				if clip._stamp.text != one[2] or not all.encloses(stamp) or stamp.intersects(skip):
					check(false, "\"%s\" at %s" % [one[2], stamp])
					good = false
			check(good, "everything fits %d x %d%s" % [shape.x, shape.y, ", large subtitles" if large else ""])
	clip.queue_free()
	await _frames(3)
	_finished = true


# ---------------------------------------------------------------- in the game
var level: Node
var player: Player
var exterior: Exterior
var ending: EndingScreen
var patients: Patients


## In the ambulance with these patients, in this order, and off they go.
func _drive(who: Array) -> void:
	if level:
		level.queue_free()
		await _frames(3)
	level = (load(GAME) as PackedScene).instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	exterior = level.get_node("Exterior")
	ending = level.get_node("Ending")
	patients = level.get_node("Patients")
	await _ticks(10)
	for hunter: String in ["Nurse", "Stalker"]:
		level.get_node(hunter).process_mode = Node.PROCESS_MODE_DISABLED
	(level.get_node("Jose") as Jose).sleep(true)
	for id: String in who:
		patients.of(id).wait_in_lobby()
	player.global_position = Vector3(0, 0.02, -0.75)
	level.get_node("Lobby/Doors/MainDoors")._open()
	await _ticks(150)
	for id: String in who:
		patients.follow(id, 1)
		patients.of(id).global_position = Vector3(0, 0.02, 5)
		await _ticks(2)
		patients.board(id, patients.get_path_to(exterior.ambulance))
		await _until(func() -> bool: return patients.of(id).state == Patient.State.ABOARD)
	exterior.drive()


func _clip_runs() -> void:
	await _until(func() -> bool: return ending.clip != null and ending.clip.running, 60 * 25)
	clip = ending.clip


## Nothing is skipped: from the ride to the menu.
func _test_whole() -> void:
	await _drive(["vidal", "ocampo", "santos", "cruz"])
	await _until(func() -> bool: return "CRUZ: He was not" in _message(), 60 * 8)
	check(exterior._voice.playing and "cruz_first" in exterior._voice.stream.resource_path, "said aloud")
	check("CRUZ: He was not always like that." in _message() and player.frozen and not ending.visible, "on the way: " + _message())
	await _clip_runs()
	check(clip.teller == "cruz" and Progress.has_finished("lukas"), "%s tells it, and the game is kept as finished before that" % clip.teller)
	check(not player.hud.visible and not exterior.get_node("Moonlight").visible and not ending._black.visible, "no HUD, no moon, and the picture is there")
	check(exterior.ambulance.global_position.y < 1.0 and patients.of("cruz").global_position.y < 3.0, "the ambulance is not in the picture yet")
	var up := 0
	var spoken := {}
	while clip.time < OctoberClip.MORNING - 0.1:
		await process_frame
		if clip._voice.playing:
			spoken[clip._voice.stream] = true
		if exterior.ambulance.global_position.y > 1.0 or patients.of("vidal").global_position.y > 5.0:
			up += 1
	check(spoken.size() == OctoberClip.LINES.size() - 1 and spoken.keys().all(func(one: AudioStreamWAV) -> bool: return "_cruz_" in one.resource_path), "%d voices, all of Cruz" % spoken.size())
	check(up == 0 and not Music.it._song[Music.Mood.ENDING].playing, "and not for the whole of October, and there is no song")
	await _until(func() -> bool: return clip.time > OctoberClip.MORNING + 0.3)
	check(exterior.ambulance.global_position.y > 200.0 and patients.of("vidal").global_position.distance_to(exterior.ambulance.global_position) < 3.0, "in the morning it is on the road, with everybody in it")
	check(Music.it.mood == Music.Mood.ENDING and exterior.ambulance._engine.playing and not exterior.ambulance._siren.playing, "with the song, without the siren")
	check(not ending._page.visible, "the log waits")
	await _until(func() -> bool: return ending._page.visible, 60 * 8)
	check(clip.time - OctoberClip.MORNING > 4.5, "it comes %.1f s later" % (clip.time - OctoberClip.MORNING))
	await _until(func() -> bool: return clip.time > OctoberClip.LAST_PICTURE, 60 * 20)
	check(ending.rows == PackedStringArray(["R. SANTOS", "L. CRUZ", "E. VIDAL", "T. OCAMPO"]) and ending.name_shown == "LUKAS", "the log says %s, brought out by %s" % [", ".join(ending.rows), ending.name_shown])
	check(not ending._page.visible and is_zero_approx(ending._dim.modulate.a) and not ending.over, "and is gone for the last picture")
	await _frames(20)
	check(not patients.of("cruz").visible and clip._teller.visible and patients.of("cruz").sits_on() == 0, "Cruz has the seat on the bench")
	check(clip._teller.global_position.distance_to(exterior.ambulance.seat(0).origin) < 0.01, "and sleeps on it")
	await _until(func() -> bool: return ending.over, 60 * 9)
	check(ending.over and ending._black.visible and not clip.running, "cut to black")
	check(not Music.it._song[Music.Mood.ENDING].playing, "without a sound of music")
	await _until(func() -> bool: return ending._end.visible, 60 * 4)
	check(ending._end.visible and Music.it.mood == Music.Mood.ENDING, "THE END, and the song again")
	await _press(_escape())
	await _frames(20)
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/ui/main_menu.tscn", "back at the main menu")
	level = null
	_finished = true


## By touch: the button comes at any touch, and only the button skips.
func _test_skip() -> void:
	await _drive(["santos", "vidal", "ocampo"])
	await _clip_runs()
	await _frames(2)
	check(clip.teller == "santos" and clip._skip.visible, "%s tells it, and the button shows at first" % clip.teller)
	# The rooms let these two go round and round, and it is the same file.
	for shared: String in ["veins_slither", "tube_hum"]:
		var file: AudioStreamWAV = load("res://assets/sounds/%s.wav" % shared)
		check(file.loop_mode != AudioStreamWAV.LOOP_DISABLED and clip._sounds[shared].loop_mode == AudioStreamWAV.LOOP_DISABLED, "%s goes on in the hospital, but ends in the clip" % shared)
	check(clip._sounds.size() > 15 and clip._sounds.values().all(func(one: AudioStreamWAV) -> bool: return one.loop_mode == AudioStreamWAV.LOOP_DISABLED), "as each of its %d sounds does" % clip._sounds.size())
	await _until(func() -> bool: return clip.time > 4.0)
	check(not clip._skip.visible, "it goes away")
	var button := clip._skip.get_global_rect().get_center()
	await _touch(button)
	check(clip.running and clip.time < 10.0 and not clip.skipped and clip._skip.visible, "a touch only brings it back")
	await _touch(Vector2(300, 400))
	check(not clip.skipped, "a touch elsewhere skips nothing")
	await _press(_key(KEY_SPACE))
	check(not clip.skipped and not paused, "nor does a key")
	await _touch(button)
	check(clip.skipped and clip.time >= OctoberClip.MORNING and clip.time < OctoberClip.MORNING + 1.0, "the button leads to the morning")
	await _frames(5)
	check(clip.get_node("Beds").get_children().all(func(one: AudioStreamPlayer) -> bool: return not one.playing), "and October is silent")
	check(not clip._voice.playing, "nobody goes on talking")
	check(not clip._skip.visible, "nothing more to skip")
	await _touch(button)
	await _until(func() -> bool: return ending._page.visible, 60 * 8)
	check(ending._page.visible, "the log comes all the same")
	# And the other ways: the back button of the phone, and Escape.
	for way: String in ["back", "escape"]:
		await _drive(["santos", "cruz", "vidal"])
		await _clip_runs()
		await _until(func() -> bool: return clip.time > 1.0)
		if way == "back":
			root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		else:
			await _press(_escape())
		await _frames(3)
		check(clip.skipped and clip.time >= OctoberClip.MORNING and not paused, "%s skips it too, and pauses nothing" % way)
	level.queue_free()
	level = null
	await _frames(3)
	_finished = true


## Whoever gets in when: the one who tells it sits on the bench in the last picture, and everybody has a seat of their own.
func _test_seats() -> void:
	for who: Array in [["vidal", "ocampo", "cruz", "santos"], ["cruz", "santos", "vidal"], ["ocampo", "vidal", "santos"], ["vidal", "cruz", "ocampo"]]:
		await _drive(who)
		var one := "cruz" if "cruz" in who else "santos"
		check(ending.teller() == one, "%s: %s tells it" % [", ".join(who), one])
		await _until(func() -> bool: return patients.aboard() == who.size())
		var seat := patients.double(one)
		await _ticks(3)
		var seats := who.map(func(id: String) -> int: return patients.of(id).sits_on())
		var sorted := seats.duplicate()
		sorted.sort()
		check(seat == patients.of(one).sits_on() and seat < RescueAmbulance.ON_BENCH and sorted == range(who.size()), "seats %s" % [seats])
		check(not patients.of(one).visible and who.all(func(id: String) -> bool: return id == one or patients.of(id).visible), "only %s is played by somebody else" % one)
		for id: String in who:
			var there := patients.of(id)
			if there._animations.current_animation != ("Sit" if exterior.ambulance.has_bench(there.sits_on()) else "Cower") or there.global_position.distance_to(exterior.ambulance.seat(there.sits_on()).origin) > 0.3:
				check(false, "%s on seat %d: %s" % [id, there.sits_on(), there._animations.current_animation])
	level.queue_free()
	level = null
	await _frames(3)
	_finished = true


## Whoever closes the app in the middle of the clip has finished the game all the same. And a phone call does not eat the clip.
func _test_kept() -> void:
	Progress.erase()
	await _drive(["santos", "cruz", "vidal"])
	check(not Progress.has_finished("lukas"), "not finished before")
	await _until(func() -> bool: return ending.visible, 60 * 12)
	await _frames(2)
	check(Progress.has_finished("lukas") and not ending.over, "finished as soon as they are out")
	await _clip_runs()
	await _until(func() -> bool: return clip.time > 2.0)
	var at := clip.time
	clip._process(45.0)
	check(clip.time - at < 0.5, "after 45 s away it goes on where it was")
	level.queue_free()
	level = null
	await _frames(3)
	_finished = true


# ---------------------------------------------------------------- helpers
func _message() -> String:
	return (player.get_node("Hud/Message") as Label).text


func _grown(veins: MeshInstance3D) -> float:
	return (veins.material_override as ShaderMaterial).get_shader_parameter("grown")


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _escape() -> InputEventKey:
	return _key(KEY_ESCAPE)


func _press(event: InputEventKey) -> void:
	Input.parse_input_event(event)
	await _frames(2)
	var up := event.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


func _touch(at: Vector2) -> void:
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = down
		touch.position = root.get_final_transform() * at
		Input.parse_input_event(touch)
		await _frames(2)


func _until(done: Callable, most := 60 * 100) -> void:
	for i in most:
		if done.call():
			return
		await process_frame
	check(false, "waited too long")


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1
