extends SceneTree
## Checks that the heart follows the danger:
##   godot --headless --path . --fixed-fps 60 -s tests/heart.gd [-- part]
##   (parts: near, hunt, screen)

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
	# Never the player's own settings.
	Settings.path = "user://settings_test_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["near", "hunt", "screen"]):
		Settings.load_file()
		_finished = false
		await call("_test_" + part)
		check(_finished, "%s ran to the end" % part)
	print("%d failed" % failures)
	quit(1 if failures else 0)


## Dr. Jose on his round, who has not noticed him.
func _test_near() -> void:
	await _enter_game()
	jose.visits.stay()
	var heart := player.heart
	player.global_position = Vector3(18.5, 0.02, -8)
	jose.global_position = Vector3(0, 0.02, -8)
	check(await _settled() == 0.0, "far away: calm")
	var alone := await _rate()
	check(absf(alone - Heart.CALM_RATE) < 5.0 and not heart._sound.playing, "%.0f beats a minute, not heard" % alone)
	jose.global_position = Vector3(8.5, 0.02, -8)
	var ten := await _settled()
	jose.global_position = Vector3(14.5, 0.02, -8)
	var four := await _settled()
	check(ten > 0.2 and ten < 0.3 and absf(four - 0.5) < 0.01, "10 m: %.2f, 4 m: %.2f" % [ten, four])
	var near := await _rate()
	check(near > alone + 30.0 and not heart.hunted, "%.0f beats a minute, not red" % near)
	jose.state = Jose.State.SEARCH
	check(is_equal_approx(await _settled(), 0.65), "searching: more")
	jose.state = Jose.State.PATROL
	jose.global_position = Vector3(3, 0.02, -8)
	player.global_position = Vector3(3.6, 4.02, -6)
	check(await _settled() == 0.0, "right under the landing: calm, he cannot come up")
	_finished = true


## A real hunt, from being seen to getting away.
func _test_hunt() -> void:
	await _enter_game()
	jose.visits.stay()
	var heart := player.heart
	player.global_position = Vector3(18.5, 0.02, -8)
	jose.global_position = Vector3(10, 0.02, -8)
	jose.rotation.y = -PI / 2.0
	jose.process_mode = Node.PROCESS_MODE_INHERIT
	var ticks := 0
	while not heart.hunted and ticks < 300:
		await physics_frame
		ticks += 1
	check(jose.state == Jose.State.HUNT and heart.hunted, "he sees Lukas and comes: red after %.1f s" % (ticks / 60.0))
	jose.process_mode = Node.PROCESS_MODE_DISABLED
	await _steps(60)
	check(heart.fear == 1.0, "racing within a second")
	var racing := await _rate()
	check(absf(racing - Heart.HUNTED_RATE) < 10.0, "%.0f beats a minute" % racing)
	check(heart._sound.volume_db > -6.0, "and loud")
	jose.state = Jose.State.PATROL
	jose.global_position = Vector3(-6, 0.02, -8)
	await _steps(120)
	check(not heart.hunted and heart.fear > 0.6, "safe again: no longer red, but he calms down slowly")
	await _steps(60 * 6)
	check(heart.fear == 0.0, "calm after some 7 s")
	jose.state = Jose.State.HUNT
	await _steps(60)
	player.frozen = true
	await _steps(5)
	check(not heart.hunted, "caught: no red on the black screen")
	player.rest()
	check(heart.fear == 0.0 and not heart._sound.playing, "he wakes up calm")
	_finished = true


func _test_screen() -> void:
	await _enter_game()
	var vitals: Vitals = player.hud.get_node("Vitals")
	jose.global_position = Vector3(0, 0.02, -8)
	await _steps(300)
	var beats := player.heart.beats
	check(beats.size() >= 3 and beats[-1] < 1.0, "%d beats on the line" % beats.size())
	var newest := beats[-1]
	var peak := vitals._height(newest - 0.145) if newest > 0.145 else vitals._height(beats[-2] - 0.145)
	check(peak > 0.95, "each has its peak: %.2f" % peak)
	check(vitals._height(beats[-2] - 0.5) == 0.0, "and is flat in between")
	_finished = true


## Waits until his fear no longer changes.
func _settled() -> float:
	var last := -1.0
	while player.heart.fear != last:
		last = player.heart.fear
		await _steps(3)
	return last


## Beats per minute, counted.
func _rate() -> float:
	var count := 0
	var before := INF
	for i in 60 * 12:
		await physics_frame
		var newest: float = player.heart.beats[-1] if player.heart.beats else INF
		if newest < before:
			count += 1
		before = newest
	return count * 5.0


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
