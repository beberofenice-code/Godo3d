extends SceneTree
## The two clips of Craben, before the hospital and three years after it:
##   godot --headless --path . --fixed-fps 60 -s tests/craben_clips.gd [-- part]
##   (parts: times, poses, sizes, whole, before, skip, again)

const OPENING := "res://scenes/clip/craben_opening.tscn"
const ENDING := "res://scenes/clip/craben_ending.tscn"
const BAGAKAY := "res://scenes/clip/bagakay_story.tscn"
const LEVEL := "res://scenes/craben/craben.tscn"
const MOST_LAMPS := 8
const MOST_TRIANGLES := 75000
const MOST_MESHES := 70
const READS := 16.0

var failures := 0
var _finished := false


func _initialize() -> void:
	SaveGame.path = "user://craben_clips_%d.json" % OS.get_process_id()
	# What a run that was stopped has left under the same number.
	for map_id: String in ["craben_hospital", "bagakay"]:
		if FileAccess.file_exists(SaveGame.path_of(map_id)):
			DirAccess.remove_absolute(SaveGame.path_of(map_id))
	Progress.path = "user://craben_clips_%d.cfg" % OS.get_process_id()
	Settings.path = "user://craben_clips_settings_%d.cfg" % OS.get_process_id()
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["times", "poses", "sizes", "whole", "before", "skip", "again"]):
		_finished = false
		await call("_test_" + part)
		check(_finished, "%s ran to the end" % part)
	SaveGame.erase()
	Progress.erase()
	for file in [SaveGame.path_of("craben_hospital"), Settings.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _alone(scene: String) -> CrabenClip:
	var clip: CrabenClip = (load(scene) as PackedScene).instantiate()
	root.add_child(clip)
	await clip.get_ready()
	return clip


func _test_times() -> void:
	for scene: String in [OPENING, ENDING, BAGAKAY]:
		var clip: CrabenClip = (load(scene) as PackedScene).instantiate()
		var before := -1.0
		var fits := true
		for shot in clip.shots:
			fits = fits and shot.at > before and clip.airs.has(shot.air) and clip.has_method(shot.play)
			before = shot.at
		check(fits and before < clip.lasts, "%s: %d shots in %.0f s" % [clip.name, clip.shots.size(), clip.lasts])
		var last := 0.0
		for line in clip.lines:
			var letters := (line[2] as String).length() / (line[1] - line[0] as float)
			if letters > READS or line[0] < last or line[1] - line[0] < 1.8 or line[1] > clip.lasts or "—" in line[2]:
				check(false, "\"%s\": %.1f letters a second" % [line[2], letters])
			last = line[1]
		for one in clip.stamps:
			if one[1] - one[0] <= one[2].length() / 26.0 + 1.5:
				check(false, "%s is gone too soon" % one[2])
		var plays: Array[Vector2] = []
		for cue in clip.cues:
			var path: String = cue[1] if cue[1].begins_with("res://") else "res://assets/sounds/%s.wav" % cue[1]
			if not ResourceLoader.exists(path):
				check(false, path)
				continue
			plays.append(Vector2(cue[0], cue[0] + (load(path) as AudioStream).get_length()))
			if cue[2] > 2.0 or cue[0] > clip.lasts:
				check(false, "%s at %.1f s" % [cue[1], cue[0]])
		var most := 0
		for one in plays:
			most = maxi(most, plays.filter(func(other: Vector2) -> bool: return other.x <= one.x and other.y > one.x).size())
		check(most <= clip.get_node("Once").get_child_count(), "at most %d sounds at once" % most)
		var until := 0.0
		for one in clip.voices:
			var path: String = CrabenClip.VOICES % one[1]
			var long := (load(path) as AudioStream).get_length() if ResourceLoader.exists(path) else 99.0
			if one[0] < until or one[0] + long > clip.lasts:
				check(false, "%s at %.1f s, for %.1f s" % [one[1], one[0], long])
			until = one[0] + long
		for line in clip.lines:
			var heard := clip.voices.filter(func(one: Array) -> bool: return one[0] >= line[0] - 0.4 and one[0] < line[1])
			# Bagakay has only its subtitles so far.
			if not clip.voices.is_empty() and (heard.is_empty() or heard[-1][0] + (load(CrabenClip.VOICES % heard[-1][1]) as AudioStream).get_length() > line[1] + 0.8):
				check(false, "nobody says in time: %s" % line[2])
		check(until > 0.0 or scene == BAGAKAY, "%d voices, one after the other" % clip.voices.size())
		for bed in clip.beds:
			var path: String = bed[0] if bed[0].begins_with("res://") else "res://assets/sounds/%s.wav" % bed[0]
			if not ResourceLoader.exists(path) or bed[2] <= bed[1]:
				check(false, "%s goes on" % bed[0])
		clip.free()
	_finished = true


func _pose(clip: CrabenClip, one: Node3D) -> Array:
	var skeleton: Skeleton3D = clip._skeletons[one]
	var all := [one.position]
	for i in skeleton.get_bone_count():
		all.append(skeleton.get_bone_global_pose(i))
	return all


## Whoever is in the picture plays a take and moves, and the same second always looks the same.
func _test_poses() -> void:
	for scene: String in [OPENING, ENDING, BAGAKAY]:
		var clip := await _alone(scene)
		for shot in clip.shots:
			if shot.air == "black":
				continue
			var at: float = shot.at + 0.35 * (clip._end_of(shot) - shot.at)
			clip._show(at)
			var here: Array[Node] = clip._cast.get_children().filter(func(one: Node3D) -> bool: return one.visible)
			var then := here.map(func(one: Node3D) -> Array: return _pose(clip, one))
			clip._show(at + 0.4)
			var still := []
			for i in here.size():
				if clip._players[here[i]].assigned_animation == "" or _pose(clip, here[i]) == then[i]:
					still.append(here[i].name)
			# In that one she kneels behind the bowl, and only what is in it moves.
			if shot.play == "_virus":
				still.clear()
			var names := ", ".join(here.map(func(one: Node3D) -> String: return "%s (%s)" % [one.name, clip._players[one].assigned_animation]))
			check(still.is_empty(), "%.1f s %s: %s" % [shot.at, shot.play, names if here else "nobody"])
			check((clip._camera.global_position.y > 299.0) != (shot.air == "town") and not clip._black.visible, "the camera is up here")
			clip._show(1.0)
			clip._show(at)
			for i in here.size():
				if _pose(clip, here[i]).map(func(one: Variant) -> Vector3: return one if one is Vector3 else one.origin).hash() != then[i].map(func(one: Variant) -> Vector3: return one if one is Vector3 else one.origin).hash():
					var off := (_pose(clip, here[i])[0] as Vector3).distance_to(then[i][0])
					check(off < 0.001, "%s stands %.3f m elsewhere the second time" % [here[i].name, off])
		clip.queue_free()
		await _frames(3)
	_finished = true


## A cheap phone draws it.
func _test_sizes() -> void:
	for scene: String in [OPENING, ENDING, BAGAKAY]:
		var clip := await _alone(scene)
		for shot in clip.shots:
			if shot.air == "black":
				continue
			clip._show(shot.at + 0.5 * (clip._end_of(shot) - shot.at))
			var triangles := 0
			var parts := 0
			for one: MeshInstance3D in clip._places.find_children("*", "MeshInstance3D", true, false):
				if one.is_visible_in_tree():
					for i in one.mesh.get_surface_count():
						parts += 1
						var long: int = (one.mesh as ArrayMesh).surface_get_array_index_len(i) if one.mesh is ArrayMesh else 0
						triangles += (long if long else (one.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			for one: MultiMeshInstance3D in clip._places.find_children("*", "MultiMeshInstance3D", true, false):
				if one.is_visible_in_tree():
					parts += one.multimesh.mesh.get_surface_count()
			var lamps := clip._places.find_children("*", "Light3D", true, false).filter(func(one: Light3D) -> bool: return one.is_visible_in_tree()).size()
			check(triangles < MOST_TRIANGLES and parts <= MOST_MESHES and lamps <= MOST_LAMPS and lamps > 0, "%s: %d triangles in %d parts, %d lamps" % [shot.play, triangles, parts, lamps])
		clip.queue_free()
		await _frames(3)
	_finished = true


## Both, frame by frame. Everything said is seen, and then there is silence and black.
func _test_whole() -> void:
	for scene: String in [OPENING, ENDING, BAGAKAY]:
		var clip := await _alone(scene)
		check(clip._black.visible and not clip.running, "%s waits behind the black" % clip.name)
		var seen := {}
		var spoken := {}
		var ended := [false]
		clip.finished.connect(func() -> void: ended[0] = true)
		clip.play()
		for i in int(clip.lasts * 60.0) + 120:
			await process_frame
			if clip._voice.playing:
				spoken[clip._voice.stream] = true
			if clip.said:
				seen[clip.said] = true
				if clip._line.text != clip.said:
					check(false, "it is not on the screen: " + clip.said)
			if ended[0]:
				break
		check(ended[0] and seen.size() == clip.lines.size() and not clip.skipped, "%d lines, and it ends by itself" % seen.size())
		check(spoken.size() == clip.voices.size() and not clip._voice.playing, "%d voices were heard" % spoken.size())
		check(clip._black.visible and is_equal_approx(clip._black.modulate.a, 1.0) and clip.said == "" and clip.get_node("Beds").get_children().all(func(one: AudioStreamPlayer) -> bool: return not one.playing), "black and silent")
		clip.queue_free()
		await _frames(3)
	_finished = true


func _enter(due: bool) -> Craben:
	if current_scene:
		current_scene.queue_free()
		await process_frame
	SaveGame.resuming = false
	CrabenOpening.is_due = due
	var level: Craben = (load(LEVEL) as PackedScene).instantiate()
	root.add_child(level)
	current_scene = level
	await _frames(4)
	return level


func _clip_of(level: Node) -> CrabenClip:
	for one in level.get_children():
		if one is CrabenClip:
			return one
	return null


## A new game: first the clip, all of it, and nobody touches him meanwhile. Then he has the hospital.
func _test_before() -> void:
	var level := await _enter(true)
	var player: Player = level.get_node("Player")
	var clip := _clip_of(level)
	check(clip is CrabenOpening and player.frozen and not player.hud.visible and not CrabenOpening.is_due, "the clip comes first, once")
	await _until(func() -> bool: return clip.running)
	var from := player.global_position
	await _until(func() -> bool: return not is_instance_valid(clip) or not clip.running, 60 * 110)
	await _frames(5)
	check(not is_instance_valid(clip) and not player.frozen and player.hud.visible and player.is_ancestor_of(root.get_camera_3d()), "then he stands in Emergency")
	check(player.global_position.distance_to(from) < 0.05 and player.wounds.count == 0, "where he was, unhurt")
	await _until(func() -> bool: return "The doors fall shut" in _message(player), 60 * 4)
	check("The doors fall shut" in _message(player), _message(player))
	_finished = true


## The button, a key, Escape and the back button of the phone.
func _test_skip() -> void:
	for way: String in ["button", "escape", "back"]:
		var level := await _enter(true)
		var player: Player = level.get_node("Player")
		var clip := _clip_of(level)
		await _until(func() -> bool: return clip.running)
		await _frames(30)
		if way == "button":
			check(clip._skip.visible and clip._skip.size.x >= 85.0 and clip._skip.size.y >= 85.0, "the button shows")
			_touch(Vector2(300, 400))
			await _frames(3)
			check(clip.running, "a touch elsewhere skips nothing")
			_touch(clip._skip.get_global_rect().get_center())
		elif way == "escape":
			var key := InputEventKey.new()
			key.keycode = KEY_ESCAPE
			key.physical_keycode = KEY_ESCAPE
			key.pressed = true
			Input.parse_input_event(key)
		else:
			root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await _frames(6)
		check(_clip_of(level) == null and not player.frozen and player.hud.visible and not paused, "%s skips it, and pauses nothing" % way)
	_finished = true


## Not without the loading screen, and not in a game that goes on.
func _test_again() -> void:
	var level := await _enter(false)
	check(_clip_of(level) == null and not (level.get_node("Player") as Player).frozen, "nobody asked for it")
	level.saving.save_at("test", level.floor_name())
	for resuming: bool in [false, true]:
		current_scene.queue_free()
		await process_frame
		GameSession.selected_map = load("res://maps/craben_hospital.tres")
		SaveGame.resuming = resuming
		change_scene_to_file("res://scenes/ui/loading_screen.tscn")
		await _until(func() -> bool: return current_scene is LoadingScreen and (current_scene as LoadingScreen).state == LoadingScreen.State.READY, 60 * 100, 5)
		var screen := current_scene as LoadingScreen
		check(screen != null and screen.state == LoadingScreen.State.READY, "it is loaded")
		screen._enter()
		await _until(func() -> bool: return current_scene is Craben, 60 * 10)
		await _frames(4)
		if resuming:
			check(current_scene is Craben and _clip_of(current_scene) == null, "a game that goes on does not tell it again")
		else:
			check(current_scene is Craben and _clip_of(current_scene) is CrabenOpening, "a new game begins with it")
	_finished = true


func _message(player: Player) -> String:
	return (player.get_node("Hud/Message") as Label).text


func _touch(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = root.get_final_transform() * at
		event.pressed = pressed
		Input.parse_input_event(event)


## Something that loads needs real time: rest is how long each frame waits, in ms.
func _until(done: Callable, most := 60 * 100, rest := 0) -> void:
	for i in most:
		if done.call():
			return
		OS.delay_msec(rest)
		await process_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func check(ok: bool, what: String) -> void:
	print("  ok  " if ok else "FAIL  ", what)
	if not ok:
		failures += 1
