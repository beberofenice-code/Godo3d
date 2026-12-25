extends SceneTree
## Checks what makes the monsters scary: the scene when one catches him, the small frights and signs while they are away,
## the lockers, and that one of them listens in front of the place he hides in.
## One part per run, so they can run side by side:
##   godot --headless --path . --fixed-fps 60 -s tests/dread.gd -- catch
##   (parts: catch, cornered, black, far, listen, lockers, face, shadow, hand, prints, doors, quiet, turns)

const FIRST_LOCKERS: Array[String] = ["Emergency/Props/Locker/Hiding", "Lobby/Locker/Hiding", "Hallway/Locker/Hiding", "Emergency/Props/Gurney4"]

var level: Node
var player: Player
var jose: Jose
var nurse: NightNurse
var stalker: Stalker
var haunts: Haunts
var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	Haunts.for_tests = true
	level = load("res://scenes/greybox.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	jose = level.get_node("Jose")
	nurse = level.get_node("Nurse")
	stalker = level.get_node("Stalker")
	haunts = level.get_node("Haunts")
	haunts._left = INF
	await _wait(10)
	for i in 300:
		if jose.visits._points().size() > 5 and nurse.visits._points().size() > 5:
			break
		OS.delay_msec(10)
		await physics_frame
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["catch", "cornered", "black", "far", "listen", "lockers", "face", "shadow", "hand", "prints", "doors", "quiet", "turns"]):
		await call("_test_" + part)
	print("%d failed" % failures)
	quit(1 if failures else 0)


# ---------------------------------------------------------------- caught

func _scene() -> CatchScene:
	for one in level.get_children():
		if one is CatchScene:
			return one
	return null


func _off(at: Vector3) -> float:
	return rad_to_deg((-player.head.global_basis.z).angle_to(at - player.head.global_position))


## Each of the three shows its face before it goes black, and he looks at it.
func _test_catch() -> void:
	for one: Array in [[jose, Vector3(14, 0.02, -8.3), "Dr. Jose"], [nurse, Vector3(22, 4.02, -11.5), "the nurse"], [stalker, Vector3(-18, 8.02, -13), "the stalker"]]:
		var by: Hunter = one[0]
		_stand(one[1], PI / 2)
		if by.visits:
			by.visits.stay()
		else:
			stalker.put(player.global_position + Vector3(1.0, 0, 0), 0)
		by.global_position = player.global_position + Vector3(1.0, 0, 0.4)
		by.caught_player.emit()
		await _wait(2)
		var scene := _scene()
		check(scene != null and player.frozen and by.holds and not player.hud.visible, one[2] + " has him")
		by.caught_player.emit()
		await _wait(20)
		check(level.get_children().filter(func(node: Node) -> bool: return node is CatchScene).size() == 1, "only once")
		check(_off(by.face()) < 12.0, "he looks at it, %.0f degrees off" % _off(by.face()))
		var near := by.face().distance_to(player.head.global_position)
		check(near > 0.3 and near < 1.1, "from %.2f m" % near)
		var before := player.head.global_position.y
		var seconds := 22.0 / 60.0
		while _scene() and _scene()._runs and seconds < 4.0:
			await physics_frame
			seconds += 1.0 / 60.0
		check(seconds > 1.0 and seconds < 1.8, "it lasts %.1f s" % seconds)
		check(player.head.global_position.y > before - 0.05, "his feet leave the floor")
		await _wait(5)
		check((player.hud.get_node("Black") as Control).visible and player.hud.visible, "then it is black")
		await _until(func() -> bool: return not player.frozen, 4.0)
		check(player.global_position.distance_to(level._start.origin) < 0.3 and absf(player.head.position.y - player.eye_height()) < 0.01, "he wakes on his feet")
		check(not by.holds and _scene() == null and by.global_position.distance_to(level._start.origin) > 5.0, "and it is gone")


## In a corner it still finds a side where it can stand.
func _test_cornered() -> void:
	for at: Vector3 in [Vector3(43.4, 0.02, -19.4), Vector3(8.7, 0.02, -7.9), Vector3(-7.5, 0.02, -0.5)]:
		_stand(at, 0.0)
		jose.visits.stay()
		jose.global_position = at + Vector3(0.9, 0, 0.9)
		jose.caught_player.emit()
		await _wait(10)
		check(jose._clear(player.head.global_position, jose.face()), "nothing stands between their faces at %s" % at)
		await _until(func() -> bool: return not player.frozen, 5.0)


## The visitor of the morgue and the veins have no scene of their own, only hands and veins over the picture.
func _test_black() -> void:
	for one: Array in [[(level.get_node("Morgue") as Morgue).visitor, CatchScene.Kind.COLD_HANDS], [(level.get_node("BoilerRoom") as BoilerRoom).crawl, CatchScene.Kind.VEINS]]:
		_stand(Vector3(14, 0.02, -8.3), 0.0)
		one[0].caught_player.emit()
		await _wait(2)
		check(_scene() != null and _scene().kind == one[1], "something else has him")
		await _until(func() -> bool: return not player.frozen, 5.0)
		check(not player.frozen and _scene() == null, "he wakes")


# ---------------------------------------------------------------- the visits

## His lamp flickers, it stands far ahead, the lamp flickers, and it is gone.
func _test_far() -> void:
	seed(3)
	_stand(Vector3(18.6, 0.02, -8.6), PI / 2)
	player.flashlight.visible = true
	var visits := jose.visits
	visits._count = 1
	visits._far = true
	check(visits._try_far(), "there is room for it down the hall")
	await process_frame
	await process_frame
	var far := jose.global_position.distance_to(player.global_position)
	check(not jose.away and jose.still and far >= VisitDirector.FAR.x - 0.5 and far <= VisitDirector.FAR.y + 0.5, "it stands %.1f m ahead" % far)
	check(player.flashlight.light_energy == 0.0, "in the moment his lamp fails")
	await _wait(30)
	check(player.flashlight.light_energy > 0.0 and _off(jose.global_position + Vector3.UP * 1.5) < 15.0, "he sees it")
	check(player.heart.fear > 0.3 and player.heart.fear < 0.8 and jose.threat() == 0.0, "his heart is faster: %.2f" % player.heart.fear)
	var dark := [false]
	await _until(func() -> bool:
		dark[0] = dark[0] or player.flashlight.light_energy == 0.0
		return jose.away, 3.0)
	check(jose.away and dark[0], "the lamp fails again, and nobody is there")
	# Nowhere to stand: right before a wall.
	_stand(Vector3(12, 0.02, -8.0), PI)
	check(not visits._try_far(), "not in a wall")


## He hides. It comes, stops in front of him, listens, and does not find him.
func _test_listen() -> void:
	for one: Array in [[jose, "Hallway/Locker/Hiding", Vector3(10, 0.02, -8.6)], [nurse, "Ward/Beds/Under3/Hiding", Vector3(26, 4.02, -11.5)]]:
		var by: Hunter = one[0]
		var place: HidingPlace = level.get_node(one[1])
		var caught := [0]
		by.caught_player.connect(func() -> void: caught[0] += 1)
		_stand(place.outside.global_position, place.outside.global_rotation.y + PI)
		player.hide_in(place)
		await _until(func() -> bool: return player.hidden_in != null, 3.0)
		by.visits.stays = false
		by.turn_up(one[2], 0.0)
		by.visits._arrive()
		by.listen_at(place)
		var out := place.outside.global_position
		var state := [0, 0]
		await _until(func() -> bool:
			if by._flat_distance(out) < Hunter.LISTENS_FROM and by._speed() < 0.2:
				state[0] += 1
				if by._angle_to(place.inside.global_position) < 0.3:
					state[1] += 1
			return state[0] > 60 and by._flat_distance(out) > 2.5, 40.0)
		check(state[0] > 60 * 3.5, "%s stops there for %.1f s" % [by.name, state[0] / 60.0])
		check(state[1] > 60 * 2, "and looks at the place he is in")
		check(caught[0] == 0 and player.hidden_in == place, "but does not find him")
		check(by._flat_distance(out) > 2.5, "and goes on")
		by.go_away()
		player._come_out()
		await _until(func() -> bool: return not player.frozen, 4.0)


# ---------------------------------------------------------------- hiding

func _test_lockers() -> void:
	for path in FIRST_LOCKERS:
		var place: HidingPlace = level.get_node(path)
		_stand(place.outside.global_position, place.outside.global_rotation.y + PI)
		player.flashlight.visible = true
		player.head.rotation.x = -0.35 if place.stands else -0.62
		await _wait(5)
		check(player.interaction_target() == place, "%s: he can use it from where he stands" % path)
		check(jose.visits._on_floor(place.outside.global_position) != Vector3.INF, "Dr. Jose can walk up to it")
		place.interact(player)
		await _until(func() -> bool: return player.hidden_in == place, 3.0)
		check(player.hidden_in == place and player.is_away() and not player.flashlight.visible, "he is in, in the dark")
		check(absf(player.head.global_position.y - place.eye) < 0.05, "his eyes are %.2f m up" % player.head.global_position.y)
		await _wait(25)
		if place.left_leaf:
			check(absf(place.left_leaf.rotation.y) < 0.01 and absf(place.right_leaf.rotation.y) < 0.01, "the door is shut")
		jose.visits.stay()
		jose.global_position = place.outside.global_position - place.outside.global_basis.z * 1.5
		jose._turn_to(player.global_position, 10.0)
		check(not jose.can_see_player(), "nobody sees him in there")
		jose.global_position = place.outside.global_position
		player._come_out()
		await _wait(5)
		check(player.hidden_in == place, "with somebody before it he stays in")
		jose.visits.stays = false
		jose.go_away()
		player._come_out()
		await _until(func() -> bool: return not player.frozen, 4.0)
		check(player.global_position.distance_to(place.outside.global_position) < 0.1 and player.crouched != place.stands, "and out again")
		check(player.flashlight.visible and absf(player.head.position.y - player.eye_height()) < 0.01, "his lamp is on, and he looks from the right height")
		await _wait(25)
		player._set_crouched(false, true)


# ---------------------------------------------------------------- signs and small frights

func _ghosts() -> int:
	return haunts._ghosts.filter(func(one: MeshInstance3D) -> bool: return one.visible).size()


func _test_face() -> void:
	_stand(Vector3(18.4, 0.02, -8.5), -PI / 2)
	player.flashlight.visible = true
	await _wait(3)
	check(haunts._is_quiet() and haunts.attempt(Haunts.Kind.FACE), "a face at the fire doors")
	var ghost: MeshInstance3D = haunts._ghosts[0]
	check(ghost.visible and ghost.global_position.distance_to(Vector3(19.95, 1.55, -8.45)) < 0.05, "on his side of the glass: %s" % ghost.global_position)
	check(ghost.global_basis.z.dot(player.global_position - ghost.global_position) > 0.0, "it looks at him")
	check(haunts._sting.playing and player.heart.fear > 0.8, "his heart jumps")
	await _wait(60)
	check(not ghost.visible, "gone")
	player.heart.fear = 0.0
	# From the other side too, and not at an open door.
	_stand(Vector3(21.6, 0.02, -8.5), PI / 2)
	await _wait(3)
	check(haunts.attempt(Haunts.Kind.FACE) and ghost.global_position.x > 20.0, "from the other side it is on that side")
	await _wait(60)
	var door: DoubleDoor = level.get_node("Hallway/Doors/FireDoors")
	door.open(true)
	check(not haunts.attempt(Haunts.Kind.FACE), "not in an open door")
	_stand(Vector3(18.4, 0.02, -8.5), PI / 2)
	door.take_open(false)
	await _wait(60)
	check(not haunts.attempt(Haunts.Kind.FACE), "not when he looks away")
	# Upstairs it is the other face.
	_stand(Vector3(24.6, 4.02, -5.05), -PI / 2)
	await _wait(3)
	check(haunts.attempt(Haunts.Kind.FACE) and (ghost.material_override as ShaderMaterial).get_shader_parameter("picture") == haunts._pictures["nurse"], "on the second floor it has no face")
	await _wait(60)


func _test_shadow() -> void:
	_stand(Vector3(14.6, 0.02, -8.2), -PI / 2)
	await _wait(3)
	check(haunts.attempt(Haunts.Kind.SHADOW), "a shadow behind the fire doors")
	check(_ghosts() == 2, "in both panes")
	var first := Vector2.ZERO
	await _wait(10)
	first = (haunts._ghosts[0].material_override as ShaderMaterial).get_shader_parameter("shift")
	check(absf(first.y + haunts._ghosts[0].global_position.y - Haunts.SHADOW_MIDDLE) < 0.01, "its feet are on the floor")
	await _wait(90)
	var later: Vector2 = (haunts._ghosts[0].material_override as ShaderMaterial).get_shader_parameter("shift")
	check(later.x - first.x > 2.0, "it walks past, %.1f m" % (later.x - first.x))
	await _wait(40)
	check(_ghosts() == 0 and player.heart.fear < 0.05, "gone, and no fright")


func _test_hand() -> void:
	for one: Array in [[Vector3(30.25, 0.02, -11.04), deg_to_rad(26.0), 0.0], [Vector3(18.2, 4.02, -11.2), 0.0, 4.0]]:
		_stand(one[0], one[1])
		player.head.rotation.x = -0.2
		await _wait(3)
		check(haunts.attempt(Haunts.Kind.HAND), "somebody lies under that bed")
		var first := haunts._hand.global_position
		await _wait(20)
		check(haunts._hand.visible and haunts._slap.playing and player.heart.fear > 0.8, "a hand slaps on the floor")
		var place := haunts._hand.global_position
		check(absf(place.y - (one[2] as float)) < 0.1 and place.distance_to(player.global_position) > 1.0, "%.1f m from him" % place.distance_to(player.global_position))
		check((-haunts._hand.global_basis.z).angle_to((player.global_position - place) * Vector3(1, 0, 1)) < 0.6, "it reaches for him")
		await _wait(100)
		check(not haunts._hand.visible and not player.frozen, "gone")
		player.heart.fear = 0.0
	_stand(Vector3(36, 0.02, -9), 0.0)
	await _wait(3)
	check(not haunts.attempt(Haunts.Kind.HAND), "nowhere near a bed there is none")


func _test_prints() -> void:
	seed(5)
	_stand(Vector3(16.4, 0.02, -8.2), -PI / 2)
	await _wait(3)
	var did := false
	for i in 60:
		did = haunts.attempt(Haunts.Kind.PRINTS)
		if did:
			break
	check(did and haunts._prints.visible, "wet steps behind him")
	var prints := haunts._prints.multimesh
	check(prints.visible_instance_count >= 5, "%d prints" % prints.visible_instance_count)
	var stops := haunts._print_middle.distance_to(player.global_position)
	check(stops > 1.0 and stops < 2.6, "the last one is %.1f m from him" % stops)
	check((-player.global_basis.z).angle_to((haunts._print_middle - player.global_position) * Vector3(1, 0, 1)) > deg_to_rad(80.0), "where he does not look")
	await _wait(5)
	check(haunts._step.playing, "he hears them")
	check(player.heart.fear < 0.05, "and nothing else happens")
	haunts._printed = Haunts.PRINTS_LAST + Haunts.PRINTS_FADE
	await _wait(3)
	check(not haunts._prints.visible, "they dry")


func _test_doors() -> void:
	var before := {}
	for door: DoubleDoor in level.find_children("*", "DoubleDoor", true, false):
		before[door] = door.is_open
	_stand(Vector3(34, 0.02, -12), PI)
	await _wait(3)
	check(haunts.attempt(Haunts.Kind.DOOR), "a door creaks somewhere")
	await _wait(90)
	var opened := before.keys().filter(func(door: DoubleDoor) -> bool: return door.is_open != before[door])
	check(opened.size() == 1 and str(level.get_path_to(opened[0])) in Haunts.DOORS, "it stands open: %s" % str(opened.map(func(door: Node) -> String: return str(level.get_path_to(door)))))
	for i in 12:
		haunts.attempt(Haunts.Kind.DOOR)
	for door: DoubleDoor in before:
		if door.required_item or door.bolted or not door.opens_by_hand:
			check(not door.is_open, "%s stays shut" % level.get_path_to(door))
	# The door of 204 opens before his eyes, and shuts again.
	var swings: SwingDoor = level.get_node("Room204/Door")
	_stand(Vector3(22.0, 4.02, -5.0), -PI / 2)
	await _wait(3)
	check(haunts.attempt(Haunts.Kind.DOOR) and swings.is_open, "the door of 204 opens by itself")
	await _until(func() -> bool: return not swings.is_open, 12.0)
	check(not swings.is_open, "and shuts again")
	_stand(Vector3(25.2, 4.02, -5.0), -PI / 2)
	await _wait(3)
	check(not swings.open_by_itself(player) or not player.frozen, "it never hits him")


## Not while something is there or hunts him, at a puzzle, or in his first minute.
func _test_quiet() -> void:
	_stand(Vector3(14.6, 0.02, -8.2), -PI / 2)
	await _wait(3)
	check(haunts._is_quiet(), "alone in the hallway something may happen")
	jose.visits.stay()
	check(not haunts._is_quiet(), "not while Dr. Jose is there")
	jose.visits.stays = false
	jose.go_away()
	player.heart.fear = 0.6
	check(not haunts._is_quiet(), "not while his heart races")
	player.heart.fear = 0.0
	FirstSteps.is_on = true
	check(not haunts._is_quiet(), "not in the first minute")
	FirstSteps.is_on = false
	for at: Vector3 in [Vector3(-20, -3.98, -10), Vector3(-18, 8.02, -13), Vector3(38, 0.02, 6)]:
		player.global_position = at
		check(not haunts._is_quiet(), "not at %s" % at)
	player.global_position = Vector3(14.6, 0.02, -8.2)


## By itself, for ten minutes: some of all kinds, never two frights in a row.
func _test_turns() -> void:
	seed(11)
	jose.visits._left = INF
	haunts._rest()
	check(haunts._left > 20.0, "the first one takes %.0f s" % haunts._left)
	var seen: Array[int] = []
	var spots := [[Vector3(18.3, 0.02, -8.5), -PI / 2], [Vector3(30.25, 0.02, -11.04), deg_to_rad(26.0)], [Vector3(14.6, 0.02, -8.2), -PI / 2]]
	for i in 60 * 480:
		if i % 90 == 0:
			var spot: Array = spots[(i / 90) % 3]
			_stand(spot[0], spot[1])
			player.head.rotation.x = -0.12
		await physics_frame
		if haunts.last >= 0:
			seen.append(haunts.last)
			haunts.last = -1
	check(seen.size() >= 5 and seen.size() <= 13, "%d in 8 minutes" % seen.size())
	var twice := false
	for i in range(1, seen.size()):
		twice = twice or seen[i] in Haunts.FRIGHTS and seen[i - 1] in Haunts.FRIGHTS
	check(not twice, "never two frights in a row: %s" % str(seen))
	check(seen.any(func(kind: int) -> bool: return kind in Haunts.FRIGHTS) and seen.any(func(kind: int) -> bool: return kind in Haunts.SIGNS), "frights and signs")


# ---------------------------------------------------------------- helpers

func _stand(at: Vector3, facing: float) -> void:
	player.global_position = at
	player.rotation.y = facing
	player.velocity = Vector3.ZERO
	player.head.rotation = Vector3.ZERO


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
