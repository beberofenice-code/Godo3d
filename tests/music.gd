extends SceneTree
## Checks that the right song plays at the right time:
##   godot --headless --path . --fixed-fps 60 -s tests/music.gd [-- part]
##   (parts: menus, game, tapes, ending)

const MENU := "res://scenes/ui/main_menu.tscn"
const GAME := "res://scenes/greybox.tscn"

var failures := 0
## A script error stops a part without a word, so each one says when it is through.
var _finished := false
var music: Music
var player: Player
var jose: Jose


func _initialize() -> void:
	_run()


func _run() -> void:
	# Never the player's own settings.
	Settings.path = "user://settings_test_%d.cfg" % OS.get_process_id()
	await process_frame
	music = Music.it
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["menus", "game", "tapes", "ending"]):
		Settings.load_file()
		_finished = false
		await call("_test_" + part)
		check(_finished, "%s ran to the end" % part)
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_menus() -> void:
	await _open(MENU)
	await _frames(120)
	check(_only(Music.Mood.MENU), "the main menu has its song")
	check(is_equal_approx(_player_of(Music.Mood.MENU).volume_db, Music.LOUD_DB[Music.Mood.MENU]), "at its full volume after 2 s")
	var at := _player_of(Music.Mood.MENU).get_playback_position()
	await _open("res://scenes/ui/map_select.tscn")
	check(_only(Music.Mood.MENU) and _player_of(Music.Mood.MENU).get_playback_position() >= at, "it goes on in the next menu")
	for one: Music.Mood in music._song:
		var stream: AudioStreamOggVorbis = _player_of(one).stream
		check(stream.loop == (one != Music.Mood.ENDING), "%s: %s, %.0f s" % [Music.Mood.keys()[one], "goes round" if stream.loop else "once", stream.get_length()])
		check(_player_of(one).bus == &"Music" and Music.LOUD_DB.has(one) and Music.COMES.has(one) and Music.GOES.has(one), "and has a volume")
	check(is_equal_approx(_player_of(Music.Mood.CALM).stream.loop_offset, 45.8) and is_equal_approx(_player_of(Music.Mood.CHASE).stream.loop_offset, 8.0), "calm and chase go round without their beginning")
	check(AudioServer.get_bus_send(AudioServer.get_bus_index("Music")) == &"Ambience", "the ambience slider sets the music")
	await _open("res://scenes/ui/loading_screen.tscn")
	await _frames(90)
	check(music.mood == Music.Mood.NONE and _nothing(), "silent while Pedro calls")
	_finished = true


func _test_game() -> void:
	await _enter_game()
	await _frames(60 * 7)
	check(_only(Music.Mood.CALM), "alone: the calm song")
	jose.visits.stay()
	jose.global_position = Vector3(14.5, 0.02, -8)
	await _steps(120)
	check(music.mood == Music.Mood.NEAR and _player_of(Music.Mood.NEAR).playing, "Dr. Jose is 4 m away: uneasy")
	await _steps(300)
	check(_only(Music.Mood.NEAR), "and the calm song is gone")
	jose.state = Jose.State.HUNT
	await _steps(30)
	check(music.mood == Music.Mood.CHASE and _loud(Music.Mood.CHASE), "he hunts: the chase, loud after half a second")
	jose.state = Jose.State.PATROL
	jose.global_position = Vector3(-6, 0.02, -8)
	await _steps(60)
	check(music.mood == Music.Mood.CHASE, "it does not stop the moment he loses him")
	await _steps(120)
	check(music.mood == Music.Mood.NEAR, "then uneasy again")
	await _steps(60 * 12)
	check(_only(Music.Mood.CALM), "and at last calm")

	jose.state = Jose.State.HUNT
	await _steps(60)
	player.frozen = true
	await _steps(5)
	check(music.mood != Music.Mood.CHASE, "caught: the chase is over at once")
	jose.state = Jose.State.PATROL
	player.rest()
	await _steps(5)
	check(music.mood == Music.Mood.CALM, "he wakes up to the calm song")
	player.frozen = false

	Music.hush()
	await _steps(60 * 5)
	check(music.mood == Music.Mood.NONE and _nothing(), "outside there is only the wind")
	await _open(MENU)
	check(music.mood == Music.Mood.MENU, "but not for ever")
	_finished = true


## The two tapes are spoken, and the music makes room for them.
func _test_tapes() -> void:
	await _enter_game()
	await _frames(60 * 7)
	var before := _player_of(Music.Mood.CALM).volume_db
	var television: Television = current_scene.get_node("WaitingRoom/Television/Set")
	var recorder: ReelRecorder = current_scene.find_children("*", "ReelRecorder", true, false)[0]
	for tape: Array in [[television._voice, Television.MESSAGE.size() * Television.EACH, "the pharmacist"], [recorder._voice, ReelRecorder.LINES.size() * ReelRecorder.EACH, "the surgeon"]]:
		var voice: AudioStreamPlayer3D = tape[0]
		check(voice.is_in_group("voices") and absf(voice.stream.get_length() - tape[1]) < 0.1, "%s speaks for %.1f s, as long as the subtitles" % [tape[2], tape[1]])
	recorder._voice.play()
	await _frames(40)
	check(_player_of(Music.Mood.CALM).volume_db < before - 8.0, "a voice: the music goes down from %.0f to %.0f dB" % [before, _player_of(Music.Mood.CALM).volume_db])
	recorder._voice.stop()
	await _frames(40)
	check(absf(_player_of(Music.Mood.CALM).volume_db - before) < 0.1, "and comes back")
	television.interact(player)
	await _frames(60)
	check(player.puzzle != null and _player_of(Music.Mood.CALM).volume_db < before - 15.0, "at a puzzle it is hardly there")
	_finished = true


func _test_ending() -> void:
	await _enter_game()
	Music.hush()
	await _frames(300)
	Music.end()
	await _frames(60)
	check(_only(Music.Mood.ENDING), "the ending has its song")
	await _open(MENU)
	await _frames(60)
	check(_only(Music.Mood.ENDING), "it goes on in the main menu")
	_player_of(Music.Mood.ENDING).stop()
	await _frames(60)
	check(_only(Music.Mood.MENU), "and after it comes the song of the menu")
	_finished = true


func _player_of(one: Music.Mood) -> AudioStreamPlayer:
	return music._song[one]


func _only(one: Music.Mood) -> bool:
	return music.mood == one and music._song.keys().all(func(other: Music.Mood) -> bool: return _player_of(other).playing == (other == one))


func _nothing() -> bool:
	return music._song.keys().all(func(one: Music.Mood) -> bool: return not _player_of(one).playing)


func _loud(one: Music.Mood) -> bool:
	return absf(_player_of(one).volume_db - Music.LOUD_DB[one]) < 1.0


func _enter_game() -> void:
	await _open(GAME)
	player = current_scene.get_node("Player")
	player.hud.touch.switch_on(true)
	player.global_position = Vector3(18.5, 0.02, -8)
	jose = current_scene.get_node("Jose")
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	jose.global_position = Vector3(-6, 0.02, -8)


func _open(path: String) -> void:
	change_scene_to_file(path)
	await _frames(20)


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
