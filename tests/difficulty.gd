extends SceneTree
## Checks Easy, Normal and Hard, that the visits grow with the story, and the tips of the first minute.
## One part per run, so they can run side by side:
##   godot --headless --path . --fixed-fps 60 -s tests/difficulty.gd -- levels
##   (parts: levels, monsters, hints, growth, tips, tips_off, menu)

const TRY := "user://try_difficulty.json"

var level: Node
var player: Player
var jose: Jose
var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["levels", "monsters", "hints", "growth", "tips", "tips_off", "menu"]):
		await call("_test_" + part)
	Settings.change("difficulty", "normal")
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _start() -> void:
	if level:
		level.free()
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	await _wait(10)
	for i in 300:
		if jose.visits._points().size() > 5:
			break
		OS.delay_msec(10)
		await physics_frame


func _test_levels() -> void:
	check(Difficulty.now() == "normal", "it starts on normal")
	for what: String in ["speed", "sight", "away", "stays", "breath"]:
		check(Difficulty.of(what) == 1.0, "normal leaves %s as it was" % what)
	for one: Array in [["speed", 1], ["sight", 1], ["stays", 1], ["away", -1], ["hint", 1], ["answer", 1], ["breath", -1]]:
		var values: Array[float] = []
		for of: String in ["easy", "normal", "hard"]:
			Settings.change("difficulty", of)
			values.append(Difficulty.of(one[0]))
		var rises: bool = values[0] <= values[1] and values[1] <= values[2] and values[0] < values[2]
		var falls: bool = values[0] >= values[1] and values[1] >= values[2] and values[0] > values[2]
		check(rises if one[1] == 1 else falls, "%s from easy to hard: %s" % [one[0], str(values)])


## Even on hard, who runs in time gets away.
func _test_monsters() -> void:
	await _start()
	var runs := {}
	for of: String in ["easy", "normal", "hard"]:
		Settings.change("difficulty", of)
		jose.visits.stay()
		player.global_position = Vector3(10, 0.02, -8.8)
		jose.global_position = Vector3(18.5, 0.02, -8.8)
		jose._last_known = player.global_position
		jose._unseen = 0.0
		jose._enter(Hunter.State.HUNT)
		var top := 0.0
		for i in 60:
			await physics_frame
			top = maxf(top, jose._speed())
		runs[of] = top
		jose.visits.stays = false
		jose.go_away()
	check(runs["easy"] < runs["normal"] and runs["normal"] < runs["hard"], "Dr. Jose hunts faster: %s" % str(runs))
	check(runs["hard"] < player.run_speed, "but not faster than Lukas runs, %.2f m/s" % player.run_speed)


func _test_hints() -> void:
	await _start()
	var line := player.hud.goal
	for one: Array in [["easy", "HINT"], ["normal", ""], ["hard", ""]]:
		Settings.change("difficulty", one[0])
		Goals.waited["log"] = 60.0
		await _wait(5)
		check(line.tag == one[1] or (one[1] == "" and line.help == ""), "%s, after a minute: '%s'" % [one[0], line.help])
	for one: Array in [["normal", "HINT"], ["hard", ""]]:
		Settings.change("difficulty", one[0])
		Goals.waited["log"] = 5000.0 if one[0] == "hard" else 130.0
		await _wait(5)
		check((line.tag == one[1] and line.help != "") if one[1] else line.help == "", "%s, later: '%s'" % [one[0], line.help])
	check(line.goal != "", "on hard there is still the goal")


## Rare and short in the first missions, often and long in the last.
func _test_growth() -> void:
	await _start()
	jose.visits.stays = true
	var means: Array[float] = []
	for mission: int in [1, 5, 10]:
		player.hud.goal.mission = mission
		var sum := 0.0
		for i in 60:
			jose.visits._begin_away(jose.visits.first)
			sum += jose.visits._left
		means.append(sum / 60.0)
	check(means[0] > means[1] * 1.15 and means[1] > means[2] * 1.15, "away for %.0f, %.0f and %.0f s" % means)
	check(means[2] > 20.0, "but never at once")
	jose.visits.stays = false


## In their order, each until he did it. No monster comes meanwhile.
func _test_tips() -> void:
	FirstSteps.for_tests = true
	await _start()
	var steps: FirstSteps = level.get_node("FirstSteps")
	var line := player.hud.goal
	var left := jose.visits._left
	await _until(func() -> bool: return line.tip.contains("look around"), 8.0)
	check(line.tip.contains("look around") and FirstSteps.is_on, "first how to look around: %s" % line.tip)
	await _wait(120)
	check(line.tip.contains("look around"), "it stays until he does")
	for i in 90:
		player.rotation.y += 0.03 if i < 45 else -0.03
		await physics_frame
	await _until(func() -> bool: return line.tip.contains("alk"), 6.0)
	check(steps.tip == FirstSteps.Tip.WALK, "then how to walk: %s" % line.tip)
	Input.action_press("move_forward")
	await _wait(120)
	Input.action_release("move_forward")
	await _until(func() -> bool: return line.tip.contains("lamp"), 6.0)
	check(steps.tip == FirstSteps.Tip.LIGHT, "then the lamp: %s" % line.tip)
	for i in 2:
		player.flashlight.visible = not player.flashlight.visible
		await _wait(20)
	await _until(func() -> bool: return line.tip.contains("low"), 6.0)
	check(steps.tip == FirstSteps.Tip.CROUCH, "then to crouch: %s" % line.tip)
	check(jose.away and absf(jose.visits._left - left) < 0.01, "and nobody comes meanwhile")
	player._set_crouched(true, true)
	await _until(func() -> bool: return line.tip.contains("hide"), 6.0)
	check(steps.tip == FirstSteps.Tip.HIDE, "then to hide: %s" % line.tip)
	await _until(func() -> bool: return not FirstSteps.is_on, 20.0)
	check(not FirstSteps.is_on and line.tip == "", "that was all")
	await _wait(30)
	check(jose.visits._left < left, "now they may come")
	FirstSteps.for_tests = false


## Who does nothing is not held up for ever, and on hard there are none.
func _test_tips_off() -> void:
	FirstSteps.for_tests = true
	await _start()
	await _until(func() -> bool: return FirstSteps.is_on, 5.0)
	check(FirstSteps.is_on, "tips on normal")
	await _until(func() -> bool: return not FirstSteps.is_on, 150.0)
	check(not FirstSteps.is_on, "over after a while, also if he does nothing")
	Settings.change("difficulty", "hard")
	await _start()
	await _wait(200)
	check(not FirstSteps.is_on and player.hud.goal.tip == "", "none on hard")
	FirstSteps.for_tests = false


## Chosen with the map, and the same setting as on the settings page.
func _test_menu() -> void:
	SaveGame.path = TRY
	change_scene_to_file("res://scenes/ui/map_select.tscn")
	await _wait(10)
	var row: Node = current_scene.get_node("%Difficulty")
	var buttons := row.find_children("*", "Button", true, false)
	check(buttons.size() == 3, "three to choose from: %s" % str(buttons.map(func(one: Button) -> String: return one.text)))
	(buttons[2] as Button).pressed.emit()
	await _wait(2)
	check(Difficulty.now() == "hard" and Settings.value("difficulty") == "hard", "HARD is taken over")
	(buttons[0] as Button).pressed.emit()
	await _wait(2)
	check(Difficulty.now() == "easy", "and EASY")


func _until(done: Callable, seconds: float) -> void:
	for i in int(seconds * 60):
		if done.call():
			return
		await physics_frame


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		failures += 1
