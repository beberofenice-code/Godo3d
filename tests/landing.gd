extends SceneTree
## Climbs from the lobby to the second floor landing with real input, and meets Pedro:
##   godot --headless --path . --fixed-fps 60 -s tests/landing.gd -- climb
##   (parts: climb, pedro, dark, safe)

var level: Node
var player: Player
var pedro: Pedro
var failures := 0


func _initialize() -> void:
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	player = level.get_node("Player")
	pedro = level.get_node("Landing/Pedro")
	_run()


func _run() -> void:
	await _wait(10)
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["climb", "pedro", "dark", "safe"]):
		await call("_test_" + part)
	print("%d failed" % failures)
	quit(1 if failures else 0)


## Fetch the card, open a gate, climb, try every way out, and walk back down.
func _test_climb() -> void:
	_put_jose_away()
	# The card readers need it.
	(level.get_node("BoilerRoom") as BoilerRoom).generator.run()
	player.global_position = Vector3(5.8, 0.02, -7.6)
	var gate: Gate = level.get_node("Lobby/GrandStair/FlightEast/CardGate")
	await _go([Vector2(4.15, -8.0)])
	await _push(Vector2(4.15, -13), 240)
	await _look(Vector3(4.15, 3.2, -12))
	await _use()
	check(not gate.is_open and player.global_position.z > -11.9, "card gate stays shut without the keycard")

	check(level.get_node_or_null("Lobby/TemporaryKeycard") == null, "no keycard on the reception counter any more")
	# tests/pharmacy.gd walks to the cage for it.
	(level.get_node("Pharmacy/Cage/Keycard") as Pickup).interact(player)
	check(player.items.has("keycard"), "he has the keycard from the pharmacy cage")
	await _go([Vector2(4.15, -8.0), Vector2(4.15, -11.45)])
	await _look(Vector3(4.15, 3.2, -12))
	await _use()
	check(gate.is_open and player.items.has("keycard"), "keycard opens the gate and is not used up")
	await _wait(100)
	await _go([Vector2(4.0, -13), Vector2(2.85, -13)])
	check(absf(player.global_position.y - 2.0) < 0.1, "through the gate onto the half landing")
	check(Hud.room_at(player.global_position) == "01 LOBBY", "half landing counts as the lobby")
	await _go([Vector2(2.85, -8.2)])
	check(absf(player.global_position.y - 4.0) < 0.1, "second flight climbs to the second floor at 4.0 m")
	check(Hud.room_at(player.global_position) == "01b LANDING", "readout says 01b LANDING")

	var third: Gate = level.get_node("Landing/ThirdFloorGate")
	await _go([Vector2(4.15, -7.8)])
	await _look(Vector3(4.15, 5.2, -8.7))
	await _use()
	check(not third.is_open and "third floor key" in _message(), "third floor gate is locked and says why")
	await _push(Vector2(4.15, -12), 60)
	check(player.global_position.z > -8.4, "third floor gate blocks the way")
	await _go([Vector2(-1.1, -8.4)])
	await _push(Vector2(-1.1, -12), 90)
	check(player.global_position.z > -9.8 and player.global_position.y > 3.9, "cannot fall onto the stuck car")
	await _go([Vector2(1.1, -8.4)])
	await _push(Vector2(1.1, -12), 90)
	check(player.global_position.z > -9.8 and player.global_position.y > 3.9, "cannot fall into the empty shaft")
	await _go([Vector2(0, -8.2), Vector2(-4.15, -7.2)])
	await _push(Vector2(-4.15, -12), 90)
	check(player.global_position.z > -8.4, "rubble blocks the west stair")
	await _go([Vector2(-7.4, -7.0)])
	await _push(Vector2(-12, -9), 90)
	check(player.global_position.x > -10.0, "west wing doors are blocked")
	var west: BarricadedDoors = level.get_node("Landing").west_doors
	west.interact(player)
	check(not west.is_open and "Barricaded" in _message(), "and cannot be opened from this side")
	await _go([Vector2(-7.0, -5.4), Vector2(8.2, -5.4), Vector2(8.6, -9)])
	await _push(Vector2(16, -9), 240)
	check(player.global_position.x > 13.0 and player.global_position.x < 13.8, "the way to the ward is open, its doors are shut")
	await _go([Vector2(8.6, -9), Vector2(8.2, -5.4), Vector2(0, -5.4), Vector2(0, -1.0)])
	await _push(Vector2(0, 3), 60)
	check(player.global_position.z < 0.0, "windows hold")

	# The west stair down has its own gate, which opens from above too.
	await _go([Vector2(0, -5.4), Vector2(-2.85, -8.2), Vector2(-2.85, -13), Vector2(-4.0, -13)])
	await _look(Vector3(-4.15, 3.2, -12))
	await _use()
	await _wait(100)
	await _go([Vector2(-4.15, -13), Vector2(-4.15, -8.0)])
	check(absf(player.global_position.y) < 0.1, "west stair leads back down to the lobby")


## His size, his pose, his talk.
func _test_pedro() -> void:
	_put_jose_away()
	player.global_position = Vector3(6.4, 4.02, -5.4)
	player.rotation.y = 0.0
	var skeleton: Skeleton3D = pedro.get_node("Model/Skeleton3D")
	var body: MeshInstance3D = skeleton.get_node("Pedro")
	var cap: MeshInstance3D = skeleton.get_node("Cap")
	# 23 on the sheet, plus one per hand for the fingers, plus the key ring.
	check(skeleton.get_bone_count() == 26, "26 bones: %d" % skeleton.get_bone_count())
	var tall := body.get_aabb().merge(cap.get_aabb()).size.y
	check(absf(tall - 1.74) < 0.01, "1.74 m to the top of his cap: %.3f" % tall)
	check(cap.visible, "cap is its own part")
	await _wait(120)
	var head := skeleton.find_bone("Head")
	var jaw := skeleton.find_bone("Jaw")
	var hips := skeleton.find_bone("Hips")
	var feet := [skeleton.find_bone("LeftFoot"), skeleton.find_bone("RightFoot")]
	var at := func(bone: int) -> Vector3: return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
	check(at.call(head).z - at.call(hips).z > 0.06, "hunched: head %.2f m ahead of the hips" % (at.call(head).z - at.call(hips).z))
	check(at.call(feet[0]).y > 4.0 and at.call(feet[0]).y < 4.13, "stands on the second floor")
	var face: Vector3 = (skeleton.global_basis * skeleton.get_bone_global_pose(head).basis).z
	var to: Vector3 = player.head.global_position - at.call(head)
	var off := rad_to_deg(Vector2(face.x, face.z).angle_to(Vector2(to.x, to.z)))
	check(absf(off) > 8.0 and absf(off) < 20.0, "looks past the player by %.0f degrees" % absf(off))
	var glow: Node3D = pedro.get_node("Radio")
	check(not glow.visible, "radio is dark while he is silent")

	var said: Array[String] = []
	var widest := 0.0
	var narrowest := INF
	for i in pedro.lines.size() + 1:
		await _look(pedro.global_position + Vector3(0, 1.4, 0))
		await _use()
		if not pedro.speaking or not glow.visible:
			check(false, "line %d starts and the radio lights up" % (i + 1))
		said.append(_message())
		while pedro.speaking:
			await physics_frame
			var angle := rad_to_deg(skeleton.get_bone_pose_rotation(jaw).get_angle())
			widest = maxf(widest, angle)
			if pedro.speaking:
				narrowest = minf(narrowest, angle)
	check(said[0] != said[1] and said[1] != said[2] and said[2] != said[3], "he has %d lines" % pedro.lines.size())
	check(said[3] == said[4], "the last line repeats")
	check(widest > 7.0 and widest < 14.1 and narrowest < 1.5, "jaw follows his voice, %.1f to %.1f degrees" % [narrowest, widest])
	check(not glow.visible, "radio goes dark after he speaks")
	var ankle: Vector3 = at.call(feet[1])
	var moved := 0.0
	for i in 400:
		await physics_frame
		moved = maxf(moved, ankle.distance_to(at.call(feet[1])))
	check(moved < 0.01, "feet stay planted: %.1f mm" % (moved * 1000.0))


## The return from the ward: no lantern, no Pedro, only his radio.
func _test_dark() -> void:
	_put_jose_away()
	var landing: Landing = level.get_node("Landing")
	var lantern: Lantern = landing.get_node("GuardDesk/Lantern")
	var radio: DeskRadio = landing.get_node("GuardDesk/DeskRadio")
	check(lantern.lit and pedro.visible and not radio.visible, "first visit: lantern lit, Pedro there, no radio on the desk")
	# tests/ward.gd walks to the nurses' station for it.
	(level.get_node("Ward/ThirdFloorKey") as Pickup).interact(player)
	player.global_position = Vector3(12.5, 4.02, -9)
	await _go([Vector2(9.2, -9)])
	check(player.items.has("key_3f"), "back with the third floor key")
	check(not lantern.lit and not (lantern.get_node("Light") as Light3D).visible, "lantern is out")
	check(not pedro.is_visible_in_tree() and radio.visible, "Pedro is gone, his radio is on the desk")
	var blinks := 0
	var lit := 0
	var before := radio.is_lit()
	for i in 480:
		await physics_frame
		lit += int(radio.is_lit())
		blinks += int(radio.is_lit() and not before)
		before = radio.is_lit()
	check(blinks == 5 and lit > 120 and lit < 180, "radio blinks: %d times in 8 s, lit %d of 480 ticks" % [blinks, lit])

	await _go([Vector2(8.2, -7.7), Vector2(5.2, -7.7)])
	check(player.global_position.x < 5.4, "nobody stands behind the desk")
	await _go([Vector2(4.9, -7.7), Vector2(4.9, -5.4), Vector2(6.0, -5.5)])
	await _look(Vector3(6.75, 4.9, -6.75))
	await _use()
	check("static" in _message(), "radio can be used")

	var third: Gate = landing.get_node("ThirdFloorGate")
	await _go([Vector2(4.9, -5.4), Vector2(4.15, -7.6)])
	await _look(Vector3(4.15, 5.2, -8.7))
	await _use()
	check(third.is_open, "the key opens the third floor gate")
	await _wait(100)
	await _go([Vector2(4.0, -7.2), Vector2(4.05, -12.6), Vector2(2.85, -13)])
	check(absf(player.global_position.y - 6.0) < 0.1, "stairs climb to the upper half landing at 6.0 m")
	await _go([Vector2(2.85, -8.2)])
	check(absf(player.global_position.y - 8.0) < 0.1, "the next flight climbs to the third floor at 8.0 m")
	await _go([Vector2(2.85, -13), Vector2(-4.0, -13)])
	await _push(Vector2(-4.0, -9), 90)
	check(player.global_position.y > 5.9, "cannot fall down the west stairwell")

	landing.dark = false
	await _wait(5)
	check(lantern.lit and pedro.visible and pedro.can_process() and not radio.visible, "the landing can go back to the first visit")


## Jose must not notice anything up here, even with the gates open.
func _test_safe() -> void:
	var jose: Jose = level.get_node("Jose")
	jose.visits.stay()
	level.get_node("Lobby/GrandStair/FlightEast/CardGate").open()
	level.get_node("Lobby/GrandStair/FlightWest/CardGate").open()
	jose._ignoring = 0.0
	player.global_position = Vector3(-4, 4.02, -6.2)
	await _wait(120)
	jose.reset()
	var noticed := false
	for lap in 6:
		Input.action_press("run")
		for point: Vector2 in [Vector2(6, -5.4), Vector2(-6, -5.4)]:
			var left := 400
			Input.action_press("move_forward")
			while left > 0 and Vector2(player.global_position.x, player.global_position.z).distance_to(point) > 0.4:
				_face(Vector3(point.x, player.head.global_position.y, point.y))
				await physics_frame
				left -= 1
				noticed = noticed or jose.state != Jose.State.PATROL
			Input.action_release("move_forward")
		Input.action_release("run")
	check(not noticed, "Jose does not notice running on the second floor")
	var map: RID = jose.get_world_3d().navigation_map
	var path := NavigationServer3D.map_get_path(map, Vector3(4, 0, -7), Vector3(2.85, 4, -8), true)
	var highest := 0.0
	for point in path:
		highest = maxf(highest, point.y)
	check(highest < 2.3, "no path leads him upstairs: highest point %.1f m" % highest)
	# Led to the open gate, he still stays below it.
	for side: float in [1.0, -1.0]:
		player.frozen = false
		player.global_position = Vector3(2.85 * side, 2.02, -13.2)
		jose.global_position = Vector3(4.15 * side, 0.02, -7.6)
		jose.rotation.y = 0.0
		player.frozen = true
		jose._last_known = player.global_position
		jose._enter(Jose.State.SEARCH)
		var farthest := 0.0
		for i in 900:
			await physics_frame
			farthest = minf(farthest, jose.global_position.z)
		check(farthest > -12.0 and farthest < -10.0, "he stops at the open card gate: Z %.1f" % farthest)


func check(ok: bool, what: String) -> void:
	print("%s  %s   (at %.2v)" % ["ok  " if ok else "FAIL", what, player.global_position])
	if not ok:
		failures += 1


func _message() -> String:
	return (player.get_node("Hud/Message") as Label).text


func _put_jose_away() -> void:
	# The night nurse has tests of its own, tests/nurse.gd.
	level.get_node("Nurse").process_mode = Node.PROCESS_MODE_DISABLED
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


## Holds the forward key toward each point; gives up after 12 s so a blocked path fails.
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
