extends SceneTree
## Uses everything in the surgery suite with real input:
##   godot --headless --path . --fixed-fps 60 -s tests/surgery.gd -- table
##   (parts: table, tools, gallery, walls, saved)

const CORRIDOR := Vector3(11.6, 8.02, -8.9)
const ALCOVE := Vector3(16.0, 8.02, -8.5)
const THEATRE := Vector3(19.4, 8.02, -8.5)

var level: Node
var player: Player
var suite: SurgerySuite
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
	suite = level.get_node("SurgerySuite")


func _run() -> void:
	await _wait(10)
	_put_jose_away()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["table", "tools", "gallery", "walls", "saved"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## In, to the table, shut in, to the chute, and out.
func _test_table() -> void:
	var swing: SterileDoors = suite.get_node("SterileDoors")
	player.global_position = CORRIDOR
	await _wait(5)
	await _go([Vector2(13.0, -8.6), Vector2(15.4, -8.5), Vector2(16.6, -8.5)])
	check(Hud.room_at(player.global_position) == "12 SURGERY", "readout says 12 SURGERY")
	await _look(Vector3(17.0, 8.95, -7.1))
	check(player.interaction_target() == suite.hatch, "the chute is in reach")
	await _use()
	check("very long way" in _message() and not player.frozen, "but he will not go down it now")
	await _wait(200)
	check(suite.door.is_open and not suite.awake, "asleep, the growth does not care")
	await _go([Vector2(17.4, -8.5)])
	check(swing.angle > 1.0, "the swinging doors give way, away from him")
	await _go([Vector2(19.3, -8.5)])
	await _wait(60 * 6)
	check(swing.angle == 0.0, "and come to rest behind him")
	check(suite.in_theatre() and not suite.awake and suite.threat() > 0.0, "he is in the theatre; it still sleeps")
	await _push(Vector2(22, -8.3), 40)
	check(suite.awake and suite.holds, "near the table it wakes")
	await _wait(80)
	check(not suite.door.is_open and absf(suite.door.rotation.y) < 0.01, "and the door slams")
	check(suite.threat() > 0.7, "his heart races")
	await _wait(60 * 6)
	check(suite.grown == 1.0, "it is fully grown after 6 s")
	await _go([Vector2(19.0, -8.5), Vector2(15.4, -8.5)])
	await _push(Vector2(12, -8.5), 90)
	check(player.global_position.x > 14.0, "the door holds")
	await _look(Vector3(14.1, 9.1, -8.5))
	check(player.interaction_target() == suite.door, "he can pull at it")
	await _use()
	check("holds it shut" in _message() and not suite.door.is_open, "in vain")
	await _go([Vector2(16.6, -8.5)])
	await _look(Vector3(17.0, 8.95, -7.1))
	check("Climb" in suite.hatch.get_prompt(player), "now he would climb into the chute")
	await _use()
	await _wait(60 * 9)
	check(player.global_position.y < -3.5 and not player.frozen, "it takes him down to the basement")
	check(suite.door.is_open and not suite.holds, "behind him the door is free")
	check(is_equal_approx(suite.grown, SurgerySuite.LET_GO), "and the growth has drawn back")
	player.global_position = ALCOVE
	await _wait(5)
	await _go([Vector2(15.4, -8.5), Vector2(13.0, -8.7), Vector2(11.4, -9.0)])
	check(player.global_position.x < 12.0, "later he can walk in and out")
	player.global_position = THEATRE
	await _push(Vector2(22, -8.3), 60)
	await _wait(120)
	check(suite.door.is_open, "it does that only once")


func _test_tools() -> void:
	player.global_position = Vector3(23.3, 8.02, -4.6)
	await _wait(5)
	Input.action_press("crouch")
	await _wait(2)
	Input.action_release("crouch")
	await _wait(5)
	var patch: Node3D = suite.get_node("Tools").get_child(0)
	await _push(Vector2(patch.global_position.x, patch.global_position.z), 60)
	check(player.crouched and not suite.awake, "crouched he gets over the instruments in silence")
	player.global_position = Vector3(23.3, 8.02, -4.6)
	Input.action_press("crouch")
	await _wait(2)
	Input.action_release("crouch")
	await _wait(5)
	await _push(Vector2(patch.global_position.x, patch.global_position.z), 40)
	check(not player.crouched and suite._clatter.playing, "on foot they clatter")
	check(suite.awake, "and that wakes it")
	await _wait(60)
	check(not suite.door.is_open, "the door slams here too")


func _test_gallery() -> void:
	player.global_position = CORRIDOR
	await _wait(5)
	await _go([Vector2(13.1, -9.4), Vector2(13.15, -13.0), Vector2(13.6, -15.0), Vector2(15.4, -15.0)])
	await _push(Vector2(21, -15.0), 200)
	check(player.global_position.x < 19.0 and player.global_position.y > 9.2, "on foot he bumps into the low ceiling")
	Input.action_press("crouch")
	await _wait(2)
	Input.action_release("crouch")
	await _wait(5)
	await _go([Vector2(19.5, -15.0), Vector2(19.5, -13.0), Vector2(19.6, -12.3)])
	check(absf(player.global_position.y - 10.2) < 0.1, "crouched he gets into the gallery at 10.2 m")
	Input.action_press("crouch")
	await _wait(2)
	Input.action_release("crouch")
	await _wait(5)
	check(player.crouched and "No room" in _message(), "he cannot stand up there")
	await _go([Vector2(24.1, -12.3)])
	check(not suite.awake and not suite.in_theatre(), "up here he does not wake it")
	await _look(Vector3(25.1, 10.8, -12.75))
	check(player.interaction_target() == suite.recorder, "the recorder is in reach")
	await _use()
	check("TAPE" in _message() and suite.recorder.is_playing() and suite.recorder._voice.playing, "the tape speaks")
	var first := _message()
	await _wait(60 * 6)
	check(_message() != first and "TAPE" in _message(), "line by line")
	await _wait(60 * 17)
	check(not suite.recorder.is_playing() and not suite.recorder._voice.playing and suite.recorder.get_prompt(player) == "", "once")
	for to: Vector2 in [Vector2(22, -5), Vector2(30, -12.2), Vector2(24.3, -20)]:
		await _push(to, 120)
	var at := player.global_position
	check(at.z < -11.6 and at.z > -13.9 and at.x < 25.9 and at.y > 10.1, "glass and walls hold")
	await _go([Vector2(24.0, -12.3), Vector2(19.6, -12.3), Vector2(19.5, -15.0), Vector2(14.6, -15.0)])
	check(absf(player.global_position.y - 8.0) < 0.1, "and back down the stair")


func _test_walls() -> void:
	suite.awake = true
	for spot: Array in [[THEATRE, [Vector2(19.4, 5), Vector2(19.4, -30), Vector2(10, -11), Vector2(10, -5)]], [Vector3(24.6, 8.02, -5.2), [Vector2(40, -5.2), Vector2(24.6, 5)]],
			[Vector3(25.2, 8.02, -12.6), [Vector2(40, -12.6), Vector2(25.2, -30)]], [ALCOVE, [Vector2(16, 5), Vector2(17, 5), Vector2(16, -30)]]]:
		for to: Vector2 in spot[1]:
			player.global_position = spot[0]
			await _push(to, 150)
			var at := player.global_position
			check(at.x > 14.1 and at.x < 25.9 and at.z > -13.9 and at.z < -4.1 and at.y > 7.95 and at.y < 8.1, "holds from %s toward %s" % [spot[0], to])
	player.global_position = Vector3(13.2, 8.02, -12.0)
	for to: Vector2 in [Vector2(0, -12), Vector2(30, -12), Vector2(13.2, -30)]:
		await _push(to, 120)
	check(player.global_position.x > 12.5 and player.global_position.z > -15.9, "the corridor holds")
	# All the way round the table.
	player.global_position = THEATRE
	await _go([Vector2(20.0, -8.3), Vector2(20.4, -7.3), Vector2(22, -7.1), Vector2(23.8, -7.4), Vector2(23.7, -9.2), Vector2(22, -9.6), Vector2(20.4, -9.0), Vector2(19.4, -8.5)])
	check(true, "he can walk round the table")


func _test_saved() -> void:
	suite.wake()
	await _wait(60)
	suite.release()
	await _wait(5)
	suite.recorder.set_played()
	player.global_position = Vector3(-8.6, 8.02, -6.4)
	await _wait(5)
	check(SaveGame.exists(), "saved at the psychiatry lantern")
	level.free()
	SaveGame.resuming = true
	_load()
	_put_jose_away()
	await _wait(10)
	check(suite.awake and not suite.holds and suite.door.is_open, "it is awake, and the door is free")
	check(is_equal_approx(suite.grown, SurgerySuite.LET_GO) and is_equal_approx(suite.growth.get_shader_parameter("grown"), SurgerySuite.LET_GO), "as far grown as before")
	check(suite.recorder.played, "the tape has been played")
	level.free()
	SaveGame.erase()
	_load()
	await _wait(10)
	check(not suite.awake and not suite.recorder.played and is_equal_approx(suite.growth.get_shader_parameter("grown"), SurgerySuite.ASLEEP), "a new game starts with it asleep")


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
