extends SceneTree
## Crawls into the chapel with real input, looks around, and saves at the altar:
##   godot --headless --path . --fixed-fps 60 -s tests/chapel.gd -- crawl
##   (parts: crawl, room, saved)

const INSIDE := Vector3(-25.9, 8.02, -10.05)

var level: Node
var player: Player
var chapel: Node3D
var failures := 0


func _initialize() -> void:
	SaveGame.erase()
	_load()
	_run()


func _load() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	chapel = level.get_node("Chapel")


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["crawl", "room", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## Doors, barricade, in standing, out crouched.
func _test_crawl() -> void:
	_put_jose_away()
	var doors: DoubleDoor = chapel.get_node("Doors")
	player.global_position = Vector3(-24.6, 8.02, -14.4)
	await _go([Vector2(-26, -14.0)])
	await _push(Vector2(-26, -5), 60)
	check(player.global_position.z < -12.2, "the doors are shut")
	await _look(Vector3(-26.3, 9.3, -11.95))
	await _use()
	check(doors.is_open and "inside" in _message(), "they open outward and show the stacked pews")
	await _wait(80)
	await _go([Vector2(-26, -14.0)])
	await _push(Vector2(-26, -5), 90)
	check(player.global_position.z < -12.0, "the pews block the way on foot")
	await _tap("crouch")
	await _push(Vector2(-26, -5), 90)
	check(player.global_position.z < -12.0, "and crouched")
	await _tap("crouch")
	await _look(Vector3(-26, 9.0, -11.9))
	check(player.interaction_target() is CrawlGap, "the gap is in reach")
	var ticks := await _crawl()
	check(ticks >= 115 and ticks <= 125, "crawling takes 2 s (%.2f)" % (ticks / 60.0))
	check(player.global_position.distance_to(INSIDE) < 0.1, "he comes out on the other side")
	check(not player.crouched and absf(player.head.position.y - 1.66) < 0.01, "and stands again")
	check(Hud.room_at(player.global_position) == "13 CHAPEL", "readout says 13 CHAPEL")
	check(not SaveGame.exists(), "nothing is saved at the door")

	await _tap("crouch")
	await _look(Vector3(-26, 8.6, -10.6))
	await _crawl()
	check(player.global_position.z < -12.2 and Hud.room_at(player.global_position) == "04 WEST WING", "the same way leads back out")
	check(player.crouched, "he stays crouched if he was")
	await _tap("crouch")
	check(not player.crouched and not player.frozen, "and can stand up")
	await _go([Vector2(-26, -13.4), Vector2(-22, -13.6)])
	check(player.global_position.x > -22.3, "the open doors leave the corridor free")


## Walk it, touch everything, reach the lantern.
func _test_room() -> void:
	_put_jose_away()
	player.global_position = INSIDE
	await _wait(5)
	await _go([Vector2(-25.3, -9.85)])
	await _look(Vector3(-24.7, 8.03, -9.6))
	await _use()
	check("Dead" in _message(), "the flashlights are dead")
	await _go([Vector2(-26, -9.9), Vector2(-28.4, -9.9)])
	await _look(Vector3(-29.4, 8.1, -10.3))
	await _use()
	check("Cold" in _message(), "the bedrolls are cold")
	await _go([Vector2(-26, -9.8), Vector2(-26, -7.5)])
	await _push(Vector2(-32, -7.5), 60)
	check(player.global_position.x > -27.2, "the pews are solid")
	await _go([Vector2(-26, -5.6)])
	await _look(Vector3(-26, 9.3, -3.4))
	await _go([Vector2(-26.2, -4.3)])
	check(absf(player.global_position.y - 8.3) < 0.05, "the step leads onto the dais")
	check(SaveGame.read().get("lantern") == "the chapel lantern" and SaveGame.read().get("floor") == "third floor", "the lantern on the altar saves the game")
	await _look(Vector3(-26.3, 9.3, -3.5))
	await _use()
	check("crossed out" in _message(), "the logbook can be read")
	await _push(Vector2(-26.2, 2), 60)
	check(player.global_position.z < -3.7, "the altar is solid")
	await _go([Vector2(-28.4, -4.1), Vector2(-28.4, -2.6)])
	await _push(Vector2(-28.4, 4), 60)
	check(player.global_position.z < -2.0, "the false wall holds")
	await _go([Vector2(-28.4, -4.1), Vector2(-29.6, -5.2), Vector2(-26, -5.4), Vector2(-26, -10.0)])
	check(absf(player.global_position.y - 8.0) < 0.05, "he can step down at the side, too")

	# The two lamps take turns, and between them the corridor goes dark.
	var violet: OmniLight3D = chapel.get_node("Window/Violet")
	var amber: OmniLight3D = chapel.get_node("Window/Amber")
	var leak: OmniLight3D = chapel.get_node("Leak")
	var seen := {}
	for i in 560:
		await process_frame
		if leak.light_energy < 0.01:
			seen["dark"] = true
		elif violet.light_energy > 2.4 and amber.light_energy < 1.0:
			seen["violet"] = true
		elif amber.light_energy > 1.8 and violet.light_energy < 1.0:
			seen["amber"] = true
	check(seen.size() == 3, "the window goes violet, amber and dark")


## CONTINUE at the altar: the doors are open, and he can get out.
func _test_saved() -> void:
	_put_jose_away()
	chapel.get_node("Doors").open()
	await _wait(80)
	player.global_position = Vector3(-26.2, 8.32, -4.3)
	await _wait(5)
	check(SaveGame.read().get("lantern") == "the chapel lantern", "saved at the altar")
	level.free()
	SaveGame.resuming = true
	_load()
	_put_jose_away()
	await _wait(10)
	check(player.global_position.distance_to(Vector3(-26.2, 8.3, -4.3)) < 0.1, "he wakes at the altar")
	check(chapel.get_node("Doors").is_open, "the doors are still open")
	var pause: PauseMenu = player.find_children("*", "PauseMenu", true, false).front()
	pause.pause()
	check(pause.get_node("%Room").text == "CHAPEL" and pause.get_node("%Floor").text == "THIRD FLOOR", "the pause menu names the place")
	pause.resume()
	await _go([Vector2(-26, -5.6), Vector2(-26, -10.0)])
	await _look(Vector3(-26, 8.8, -10.6))
	await _crawl()
	await _go([Vector2(-26, -13.4)])
	check(player.global_position.z < -13.0, "and gets out again")


## Uses the gap. Returns how many ticks he was busy.
func _crawl() -> int:
	Input.action_press("interact")
	await physics_frame
	await physics_frame
	Input.action_release("interact")
	var ticks := 1
	while player.frozen and ticks < 400:
		await physics_frame
		ticks += 1
	await _wait(5)
	return ticks


func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	await physics_frame
	Input.action_release(action)
	await _wait(5)


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1


func _message() -> String:
	return (player.get_node("Hud/Message") as Label).text

func _put_jose_away() -> void:
	level.get_node("Jose").process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("Jose").position.y = -20.0

func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame

func _face(at: Vector3) -> void:
	var to := at - player.head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())

func _look(at: Vector3) -> void:
	_face(at)
	await _wait(4)

func _use() -> void:
	Input.action_press("interact")
	await _wait(2)
	Input.action_release("interact")
	await _wait(4)

func _go(points: Array[Vector2]) -> void:
	for point in points:
		var left := 720
		Input.action_press("move_forward")
		while left > 0 and Vector2(player.global_position.x, player.global_position.z).distance_to(point) > 0.12:
			_face(Vector3(point.x, player.head.global_position.y, point.y))
			await physics_frame
			left -= 1
		Input.action_release("move_forward")
		if left == 0:
			check(false, "reach %s" % point)
	await _wait(15)


func _push(toward: Vector2, ticks: int) -> void:
	Input.action_press("move_forward")
	for i in ticks:
		_face(Vector3(toward.x, player.head.global_position.y, toward.y))
		await physics_frame
	Input.action_release("move_forward")
	await _wait(15)
