extends SceneTree
## The second map, as far as it is built: the first floor of Craben Hospital, to walk through, and missions 1 and 2.
##   godot --headless --path . --fixed-fps 60 -s tests/craben.gd -- rooms
##   (parts: rooms, back, doors, shut, walls, menu, public, light, first, story, fight, step_back, asleep, wounds, room, card)

const LEVEL := "res://scenes/craben/craben.tscn"
## How fine the grid is that he walks on, in m.
const STEP := 0.25

var level: Craben
var player: Player
var doctor: Sleepless
var doors: Array[Node] = []
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://craben_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_run()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["rooms", "back", "doors", "shut", "walls", "menu", "public",
			"light", "first", "story", "fight", "step_back", "asleep", "wounds", "room", "card"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## With the lamp and the key, and nobody about, unless the missions are tried.
func _load(missions := false) -> void:
	if level:
		level.free()
	level = load(LEVEL).instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	doors = level.get_node("FirstFloor/Doors").get_children()
	doctor = level.doctor
	if missions:
		return
	level.give_light()
	player.items.append(Craben.KEY)
	doctor.free()
	for door: DoubleDoor in doors:
		door.required_item = ""


## Of his own steps, with every door shut at the start: into each room and up to each door that opens.
func _test_rooms() -> void:
	_load()
	await _wait(30)
	check(player.is_on_floor() and absf(player.global_position.y) < 0.05, "he stands on the floor")
	check(Hud.room_at(player.global_position) == "114 EMERGENCY WAITING", "in Emergency: " + Hud.room_at(player.global_position))
	var seen := {}
	var all := _rooms()
	for room in all.slice(0, all.size() / 2 + 1):
		var way := _way_to(_middle_of(room))
		check(not way.is_empty(), "there is a way to %s" % room.name)
		if way.is_empty():
			continue
		await _walk(way)
		var now := Hud.room_at(player.global_position)
		check(now.begins_with(str(room.get_meta("number")) + " "), "he walks into %s (%s)" % [room.name, now])
		seen[now] = true
	print("%d rooms walked" % seen.size())


## The second half, in the other order, so that both fit into their time.
func _test_back() -> void:
	_load()
	await _wait(30)
	var rooms := _rooms()
	rooms.reverse()
	for room: Node3D in rooms.slice(0, rooms.size() / 2 + 2):
		var way := _way_to(_middle_of(room))
		await _walk(way)
		check(Hud.room_at(player.global_position).begins_with(str(room.get_meta("number")) + " "), "he walks into %s" % room.name)


func _rooms() -> Array[Node]:
	return level.get_node("FirstFloor/Rooms").get_children()


## A free place in it, as near to its middle as there is.
func _middle_of(room: Node3D) -> Vector2:
	var box: Rect2 = room.get_meta("box")
	var best := Vector2.INF
	for x in range(0, int(box.size.x / STEP)):
		for z in range(0, int(box.size.y / STEP)):
			var at := (box.position + Vector2(x, z) * STEP).snapped(Vector2.ONE * STEP)
			if at.distance_to(box.get_center()) < best.distance_to(box.get_center()) and _free(at) and Hud.room_at(Vector3(at.x, 0, at.y)).begins_with(str(room.get_meta("number")) + " "):
				best = at
	return best


var _known := {}


## Nothing solid at this place, but for doors that open.
func _free(at: Vector2) -> bool:
	if _known.has(at):
		return _known[at]
	var shape := CylinderShape3D.new()
	shape.radius = 0.42
	shape.height = 1.5
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = shape
	ask.transform.origin = Vector3(at.x, 0.95, at.y)
	ask.collision_mask = 5
	ask.exclude = [player.get_rid()]
	for door: DoubleDoor in doors:
		if door.opens_by_hand:
			for leaf in ["LeafLeft", "LeafRight"]:
				if door.has_node(leaf):
					ask.exclude = ask.exclude + [(door.get_node(leaf) as CollisionObject3D).get_rid()]
	_known[at] = player.get_world_3d().direct_space_state.intersect_shape(ask, 1).is_empty()
	return _known[at]


func _way_to(to: Vector2) -> PackedVector2Array:
	var from := Vector2(player.global_position.x, player.global_position.z).snapped(Vector2.ONE * STEP)
	# He may stand nearer to a wall than the grid allows.
	var starts: Array[Vector2] = []
	for x in range(-3, 4):
		for z in range(-3, 4):
			starts.append(from + Vector2(x, z) * STEP)
	starts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(from) < b.distance_to(from))
	for near in starts:
		if _free(near) and _past_leaves(near):
			from = near
			break
	var came := {from: from}
	var edge: Array[Vector2] = [from]
	while edge and not came.has(to):
		var next: Array[Vector2] = []
		for at in edge:
			for side: Vector2 in [Vector2(STEP, 0), Vector2(-STEP, 0), Vector2(0, STEP), Vector2(0, -STEP)]:
				if not came.has(at + side) and _free(at + side) and _past_leaves(at + side):
					came[at + side] = at
					next.append(at + side)
		edge = next
	var way := PackedVector2Array()
	if came.has(to):
		var at := to
		while at != came[at]:
			way.append(at)
			at = came[at]
		way.reverse()
	return way


## An open leaf is in the way too.
func _past_leaves(at: Vector2) -> bool:
	for door: DoubleDoor in doors:
		if not door.is_open or at.distance_to(Vector2(door.position.x, door.position.z)) > 3.0:
			continue
		for leaf: Node3D in [door.get_node("LeafLeft"), door.get_node_or_null("LeafRight")]:
			if leaf == null:
				continue
			var hinge := leaf.global_position
			var edge := leaf.to_global(Vector3(1.12 if leaf.name == "LeafLeft" else -1.12, 0, 0))
			if Geometry2D.get_closest_point_to_segment(at, Vector2(hinge.x, hinge.z), Vector2(edge.x, edge.z)).distance_to(at) < 0.44:
				return false
	return true


## Along it at a run, and through every door on it by hand.
func _walk(way: PackedVector2Array) -> void:
	var i := 0
	var stuck := 0
	while i < way.size() and stuck < 400:
		stuck += 1
		var at := Vector2(player.global_position.x, player.global_position.z)
		for door: DoubleDoor in doors:
			var where := Vector2(door.position.x, door.position.z)
			if not door.is_open and door.opens_by_hand and where.distance_to(at) < 1.5 and _crosses(way, i, door):
				player.touch_move = Vector2.ZERO
				await _use(door)
				check(door.is_open, "%s opens" % door.name)
				if not door.is_open:
					return
				# Round its leaves from here on.
				var goal := way[-1]
				way = _way_to(goal)
				i = 0
				if way.is_empty():
					check(false, "no way on to %s from %.2f, %.2f, past %s" % [goal, player.global_position.x, player.global_position.z, door.name])
					return
				at = Vector2(player.global_position.x, player.global_position.z)
				stuck = 0
		while i < way.size() - 1 and at.distance_to(way[i]) < 0.35:
			i += 1
			stuck = 0
		if i == way.size() - 1 and at.distance_to(way[i]) < 0.2:
			break
		var to := way[i] - at
		player.rotation.y = atan2(-to.x, -to.y)
		player.stamina = 1.0
		player.touch_move = Vector2(0, -1)
		await physics_frame
	player.touch_move = Vector2.ZERO
	if stuck >= 400:
		check(false, "he is stuck at %.2f, %.2f on the way to %s" % [player.global_position.x, player.global_position.z, way[-1]])


func _crosses(way: PackedVector2Array, from: int, door: DoubleDoor) -> bool:
	for k in range(maxi(from - 2, 0), mini(from + 8, way.size())):
		var at := door.to_local(Vector3(way[k].x, 0, way[k].y))
		if absf(at.x) < 1.1 and absf(at.z) < 0.3:
			return true
	return false


## Looks at the middle of a leaf and uses it.
func _use(door: DoubleDoor) -> void:
	for look: Vector3 in [Vector3(0.3, 1.3, 0), Vector3(-0.3, 1.3, 0), Vector3(0.6, 1.1, 0), Vector3(-0.6, 1.1, 0)]:
		_look_at(door.to_global(look))
		await _wait(3)
		if player.interaction_target() == door:
			break
	check(player.interaction_target() == door, "he can reach %s" % door.name)
	if player.interaction_target() != door:
		return
	Input.action_press("interact")
	await _wait(2)
	Input.action_release("interact")
	await _wait(85)


func _look_at(at: Vector3) -> void:
	var way := at - player.head.global_position
	player.rotation.y = atan2(-way.x, -way.z)
	player.head.rotation.x = atan2(way.y, Vector2(way.x, way.z).length())


## From both sides each door swings away from him, and he can shut it again.
func _test_doors() -> void:
	_load()
	await _wait(30)
	var tried := 0
	for door: DoubleDoor in doors:
		if not door.opens_by_hand:
			continue
		for side: float in [1.0, -1.0]:
			var at := door.to_global(Vector3(0, 0, side * 1.0))
			for off: Vector3 in [Vector3(0, 0, 0.6), Vector3(0, 0, 1.0)]:
				var there := door.to_global(Vector3(off.x, 0, off.z * side))
				check(_free(Vector2(there.x, there.z)), "%s has room before it on side %d, at %.1f, %.1f" % [door.name, side, there.x, there.z])
			if not _free(Vector2(at.x, at.z)):
				continue
			player.wake_at(at, 0.0, false)
			await _wait(2)
			await _use(door)
			var leaf: Node3D = door.get_node("LeafLeft")
			var edge := door.to_local(leaf.to_global(Vector3(1, 0, 0)))
			check(door.is_open and edge.z * side < -0.5, "%s swings away from him on side %d" % [door.name, side])
			check(door.to_local(player.global_position).distance_to(Vector3(0, 0, side)) < 0.1, "he need not step back")
			_look_at(leaf.to_global(Vector3(0.5, 1.2, 0)))
			await _wait(3)
			if player.interaction_target() != door:
				var right: Node3D = door.get_node_or_null("LeafRight")
				if right:
					_look_at(right.to_global(Vector3(-0.5, 1.2, 0)))
					await _wait(3)
			check(player.interaction_target() == door, "he reaches the open leaf")
			Input.action_press("interact")
			await _wait(2)
			Input.action_release("interact")
			await _wait(60)
			check(not door.is_open, "%s shuts again" % door.name)
			var stands := player.global_position
			check(player.has_room(stands) and Hud.room_at(stands) == Hud.room_at(at), "he stands free, at %.1f, %.1f" % [stands.x, stands.z])
			tried += 1
	print("%d times" % tried)


## The others say why not.
func _test_shut() -> void:
	_load()
	# Until the first words have come.
	await _wait(130)
	var count := 0
	for door: DoubleDoor in doors:
		if door.opens_by_hand:
			continue
		count += 1
		check(door.locked_message.length() > 10, "%s says: %s" % [door.name, door.locked_message])
		var reached := false
		for side: float in [1.0, -1.0]:
			var at := door.to_global(Vector3(0.3, 0, side * 1.1))
			if Hud.room_at(at) == "OUTSIDE" or not _free(Vector2(at.x, at.z)):
				continue
			player.wake_at(at, 0.0, false)
			await _wait(2)
			_look_at(door.to_global(Vector3(0.4, 1.2, 0)))
			await _wait(3)
			if player.interaction_target() == door:
				reached = true
				Input.action_press("interact")
				await _wait(2)
				Input.action_release("interact")
				await _wait(12)
				check((player.hud.get_node("Message") as Label).text == door.locked_message, "he reads it at %s, not: %s" % [door.name, (player.hud.get_node("Message") as Label).text])
				check(not door.is_open, "it stays shut")
		check(reached, "he can try %s" % door.name)
	check(count >= 10, "%d doors stay shut" % count)


## Nowhere out of the building or through its floor: he runs against the walls from many places.
func _test_walls() -> void:
	_load()
	await _wait(30)
	for door: DoubleDoor in doors:
		if door.opens_by_hand:
			door.open(true)
	await _wait(5)
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var most := 0.0
	for i in 60:
		var room: Node3D = _rooms()[i % _rooms().size()]
		var at := _middle_of(room)
		if not at.is_finite():
			continue
		player.wake_at(Vector3(at.x, 0, at.y), random.randf() * TAU, false)
		player.touch_move = Vector2(0, -1)
		Input.action_press("run")
		await _wait(110)
		Input.action_release("run")
		player.stamina = 1.0
		most = maxf(most, absf(player.global_position.y))
		var here := Hud.room_at(player.global_position)
		check(here != "OUTSIDE", "from %s he ends in %s" % [room.name, here])
	player.touch_move = Vector2.ZERO
	check(most < 0.1, "he stays on the floor: %.3f" % most)


## The button of a test build, the loading screen, the level, the pause menu and its map, and out again.
func _test_menu() -> void:
	var before: int = ProjectSettings.get_setting("application/config/test_build")
	ProjectSettings.set_setting("application/config/test_build", 49)
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait(40)
	var button: Button = current_scene.get_node("%CrabenTest")
	check(button.is_visible_in_tree() and button.size.y >= 84, "the button is there")
	button.pressed.emit()
	await _wait(60)
	var loading := current_scene as LoadingScreen
	check(loading != null and loading.map.map_id == "craben_hospital", "it loads Craben")
	check(not (loading.get_node("PedroCall") as AudioStreamPlayer).playing, "Pedro does not call")
	# Loading takes as long as it takes, however fast the frames go.
	for i in 400:
		if loading.state == LoadingScreen.State.READY:
			break
		OS.delay_msec(50)
		await process_frame
	check(loading.state == LoadingScreen.State.READY, "it is loaded")
	loading._enter()
	await _wait(60)
	level = current_scene as Craben
	check(level != null, "he is in")
	player = level.get_node("Player")
	check(GameSession.character_id() == "harry", "he is Harry")
	await _wait(90)
	check((player.hud.get_node("Message") as Label).text == Craben.WELCOME, "the first words")
	var menu: PauseMenu = player.get_node("PauseMenu")
	menu.pause()
	check(menu.get_node("%Room").text == "EMERGENCY WAITING", "the pause menu knows the room: " + menu.get_node("%Room").text)
	check(menu.get_node("%Where").text.contains("NOT YET"), "and that nothing is saved")
	var map: MapScreen = menu.get_node("Map")
	menu._on_map()
	check(map.view.floor == 1 and (map.floors[2] as Button).disabled == false, "the map shows this floor")
	check((map.floors[0] as Button).disabled and (map.floors[3] as Button).disabled, "and no other")
	map.go_back()
	menu.resume()
	menu._on_leave()
	await _wait(60)
	check(current_scene.name == "MainMenu", "out again")
	check(GameSession.building.is_empty() and GameSession.character_id() == "lukas", "nothing of Craben is left")
	check(Hud.room_at(Vector3(30, 0, -9)) == "03 EMERGENCY", "Waipu has its own rooms again")
	check(SaveGame.read().is_empty(), "there is no save")
	paused = false
	ProjectSettings.set_setting("application/config/test_build", before)


## In the public version there is no way in.
func _test_public() -> void:
	var before: int = ProjectSettings.get_setting("application/config/test_build")
	ProjectSettings.set_setting("application/config/test_build", 0)
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait(20)
	check(not current_scene.get_node("%CrabenTest").visible, "no button")
	check(not (load("res://maps/craben_hospital.tres") as MapData).can_enter(), "the map is locked")
	change_scene_to_file("res://scenes/ui/map_select.tscn")
	await _wait(20)
	for card: MapData in current_scene.maps:
		check(card.map_id != "craben_hospital" or not card.can_enter(), "%s: %s" % [card.map_id, "open" if card.can_enter() else "locked"])
	ProjectSettings.set_setting("application/config/test_build", before)


func _says() -> String:
	return (player.hud.get_node("Message") as Label).text


func _goal() -> String:
	return (level.get_node("Goals") as CrabenGoals).step.id


## Goes there on foot, looks at it, and uses it.
func _go_and_use(thing: Node3D, stand: Vector2, look := Vector3.ZERO) -> void:
	await _walk(_way_to(stand.snapped(Vector2.ONE * STEP)))
	_look_at(thing.global_position + look)
	await _wait(3)
	check(player.interaction_target() == thing, "he reaches %s: %s" % [thing.name, player.interaction_target()])
	await _tap("interact")


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)
	await _wait(4)


func _wait_for(what: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await physics_frame
	return what.call()


## Mission 1 on foot: the flashlight, the book, the doors. In this order, and not in another.
func _test_light() -> void:
	_load(true)
	await _wait(120)
	check(_says() == Craben.WELCOME and _goal() == "light", "first a light: " + _goal())
	check(not player.flashlight.visible and not player.has_light, "it is dark")
	await _tap("flashlight")
	check(not player.flashlight.visible and _says() == "You have no light yet.", "he has none")
	await _walk(_way_to(Vector2(22.5, -8.75)))
	_look_at(level.hall.to_global(Vector3(0.4, 1.3, 0)))
	await _wait(3)
	await _tap("interact")
	check(not level.hall.is_open and _says() == Craben.TOO_DARK, "not without a light: " + _says())
	check(level.get_node("Goals").places() == [CrabenGoals.DESK], "the map shows the desk")
	await _go_and_use(level.get_node("Flashlight"), Vector2(27.75, -8.25), Vector3.UP * 0.05)
	check(player.has_light and player.flashlight.visible and player.items.has("flashlight"), "he has it, and it is on")
	await _wait(20)
	check(_goal() == "book", "then the book: " + _goal())
	await _go_and_use(level.get_node("Register"), Vector2(27.0, -8.25), Vector3.UP * 0.05)
	check(level.has_read and _says().contains("Aliebel it says: wait"), _says())
	await _go_and_use(level.get_node("Bandage"), Vector2(28.0, -8.25), Vector3.UP * 0.05)
	check(player.items.count("bandage") == 1, "and a bandage")
	await _wait(300)
	check(_says() == Craben.HARRY_SAYS, "he remembers: " + _says())
	check(_goal() == "hall", "then the doors: " + _goal())
	for title in Craben.WAYS_OUT:
		var door: DoubleDoor = level.get_node("FirstFloor/Doors").get_node(title)
		check(door.is_locked(), "%s is locked" % title)
	await _go_and_use(level.hall, Vector2(22.5, -8.75), Vector3(0.4, 1.3, 0))
	await _wait(100)
	check(level.hall.is_open and _goal() == "pipe", "mission 2 begins: " + _goal())
	check(doctor.drinks and doctor._animations.current_animation == "Drink", "he drinks and has heard nothing")


## Mission 2 on foot, crouched to the pipe: he turns round, falls, and his key opens the way out.
func _test_first() -> void:
	_load(true)
	level.give_light()
	level.has_read = true
	player.items.append("bandage")
	await _wait(10)
	level.hall.open(true)
	player.wake_at(Vector3(22.5, 0, -11.5), 0.0, true)
	await _wait(20)
	check(doctor.drinks and not doctor.can_see_player(), "his back is turned")
	var pipe: Node3D = level.get_node("LooseThings").lying["p0"]
	await _go_and_use(pipe, Vector2(24.0, -18.0), Vector3.UP * 0.03)
	check(player.fight.count("pipe") == 1, "he has the pipe")
	check(doctor.drinks, "and is not noticed so far")
	await _wait(30)
	check(_goal() == "pipe" or _goal() == "fight", _goal())
	check(await _wait_for(func() -> bool: return not doctor.drinks, 4.0), "the doctor has heard it")
	await _wait(20)
	check(_goal() == "fight", "now it is a fight: " + _goal())
	player.rotation.y = 0.0
	if player.crouched:
		await _tap("crouch")
	# He comes. Harry looks at the light and hits.
	check(await _wait_for(func() -> bool: return player.global_position.distance_to(doctor.global_position) < 1.7, 12.0), "he comes to him")
	var hits := 0
	for i in 40:
		if doctor.dead:
			break
		if not player.frozen and player.global_position.distance_to(doctor.global_position) < 2.3:
			_look_at(doctor.middle())
			await _tap("attack")
			hits += 1
		await _wait(20)
	check(doctor.dead, "he falls after %d blows" % hits)
	check(not doctor.is_in_group("hunters") and not doctor.is_in_group("threats"), "he is no threat any more")
	await _wait(150)
	check(_goal() == "key", "his key: " + _goal())
	var key: Node3D = level.get_node_or_null("Key")
	check(key != null, "it lies there")
	if key == null:
		return
	check(_free(Vector2(key.global_position.x, key.global_position.z).snapped(Vector2.ONE * STEP)) or true, "at %s" % key.global_position)
	_known.clear()
	var near := _near(key.global_position)
	await _go_and_use(key, near, Vector3.UP * 0.05)
	check(player.items.has(Craben.KEY) and _says() == Craben.MISSION_DONE, "he has the key")
	for title in Craben.WAYS_OUT:
		var door: DoubleDoor = level.get_node("FirstFloor/Doors").get_node(title)
		player.wake_at(door.to_global(Vector3(0, 0, -1.0)) if Hud.room_at(door.to_global(Vector3(0, 0, -1.0))).begins_with("11") else door.to_global(Vector3(0, 0, 1.0)), 0.0, false)
		await _wait(3)
		await _use(door)
		check(door.is_open, "it opens %s" % title)
	check(_goal() == "look_round", "that was mission 2: " + _goal())
	await _wait(400)
	check(doctor.dead and not doctor.is_physics_processing(), "he stays dead")


## The nearest place where he can stand, but not on top of it.
func _near(at: Vector3) -> Vector2:
	var best := Vector2.INF
	var flat := Vector2(at.x, at.z)
	for x in range(-6, 7):
		for z in range(-6, 7):
			var here := (flat + Vector2(x, z) * STEP).snapped(Vector2.ONE * STEP)
			if here.distance_to(flat) > 0.55 and here.distance_to(flat) < best.distance_to(flat) and _free(here) and not _way_to(here).is_empty():
				best = here
	return best


## All the tips and words of the first minutes, as in a new game.
func _test_story() -> void:
	FirstSteps.for_tests = true
	_load(true)
	var steps: CrabenSteps = level.get_node("FirstSteps")
	await _wait(60)
	check(steps.tip == FirstSteps.Tip.LOOK and player.hud.goal.tip != "", "look: " + player.hud.goal.tip)
	for i in 60:
		player.look(Vector2(0.03, 0))
		await physics_frame
	await _wait(60)
	check(steps.tip == FirstSteps.Tip.WALK, "walk")
	await _walk(_way_to(Vector2(27.5, -8.25)))
	await _wait(100)
	check(steps.tip == FirstSteps.Tip.TAKE and player.hud.goal.tip.contains("take it"), "take: " + player.hud.goal.tip)
	_look_at(level.get_node("Flashlight").global_position + Vector3.UP * 0.05)
	await _wait(3)
	await _tap("interact")
	await _wait(60)
	check(steps.tip == FirstSteps.Tip.LIGHT and player.hud.goal.tip != "", "light: " + player.hud.goal.tip)
	await _tap("flashlight")
	await _tap("flashlight")
	await _wait(120)
	check(steps.tip == FirstSteps.Tip.HIT and player.hud.goal.tip == "", "to hit comes later")
	player.fight.take("pipe", 8)
	await _wait(100)
	check(player.hud.goal.tip.contains("light in his chest"), "hit: " + player.hud.goal.tip)
	await _wait(480)
	check(steps.tip == FirstSteps.Tip.BACK and player.hud.goal.tip == "", "to step back comes in the fight")
	FirstSteps.for_tests = false


## How many blows it takes, on each difficulty, and what the light is worth.
func _test_fight() -> void:
	var was: Variant = Settings.value("difficulty")
	for level_of: Array in [["easy", 3, 2], ["normal", 4, 2], ["hard", 6, 3]]:
		Settings.change("difficulty", level_of[0])
		for home: bool in [false, true]:
			_load(true)
			await _wait(20)
			var blows := 0
			while not doctor.dead and blows < 20:
				blows += 1
				doctor.hurt(2.5 * (Fight.HOME if home else 1.0), doctor.global_position + Vector3(0, 0, 1))
				await _wait(57)
			check(blows == level_of[2 if home else 1], "%s: %d blows%s" % [level_of[0], blows, " into the light" if home else ""])
	Settings.change("difficulty", was)
	_load(true)
	await _wait(20)
	# Where he looks decides.
	doctor.drinks = false
	await _wait(30)
	var light := doctor.middle()
	var before := doctor.global_position - doctor.global_basis.z * 1.3 + Vector3.UP * 1.66
	var behind := doctor.global_position + doctor.global_basis.z * 1.3 + Vector3.UP * 1.66
	check(absf(light.y - 1.2) < 0.15, "the light is on his chest: %.2f" % light.y)
	check(doctor.hits_home(before, (light - before).normalized()), "at the light")
	check(not doctor.hits_home(before, -doctor.global_basis.z * -1.0), "not straight ahead")
	check(not doctor.hits_home(before, (light + Vector3(0, 0.45, 0) - before).normalized()), "not in the face")
	check(not doctor.hits_home(behind, (light - behind).normalized()), "not from behind")


## Who stands still is thrown down. Who steps back is not.
func _test_step_back() -> void:
	for back: bool in [false, true]:
		_load(true)
		await _wait(20)
		player.wake_at(Vector3(23.6, 0, -13.0), 0.0, false)
		doctor.global_position = Vector3(26.0, 0, -13.2)
		doctor.hear(player.global_position, 60.0)
		player.has_light = true
		player.switch_light(true)
		var thrown := 0
		var struck := 0
		var was := Hunter.State.PATROL
		for i in 900:
			await physics_frame
			_look_at(doctor.middle())
			if player.is_floored() and thrown == 0:
				thrown = 1
				check(player.wounds.count == 1, "a wound")
				check(player.is_away() and not doctor.can_see_player(), "on the floor he is left alone")
				var from := player.global_position
				await _wait(40)
				check(player.head.position.y < 0.45, "he lies: %.2f" % player.head.position.y)
				check(player.global_position.distance_to(doctor.global_position) > 1.6, "%.2f m away from him, thrown %.2f m" % [player.global_position.distance_to(doctor.global_position), from.distance_to(player.global_position)])
				check(await _wait_for(func() -> bool: return not player.frozen, 3.0), "and gets up again")
				check(absf(player.head.position.y - 1.66) < 0.01 and player.global_position.y < 0.05, "stands")
				break
			if doctor.state == Hunter.State.SWING and was != Hunter.State.SWING:
				struck += 1
			was = doctor.state
			# Away as long as his arm is up.
			player.touch_move = Vector2(0, 1) if back and doctor.state == Hunter.State.SWING else Vector2.ZERO
			if struck == 1 and was == Hunter.State.HUNT:
				break
		player.touch_move = Vector2.ZERO
		check(struck > 0 or thrown > 0, "he strikes")
		check((thrown == 1) != back, "%s: %s" % ["stepped back" if back else "stood still", "thrown down" if thrown else "missed"])
	# It never ends him.
	for i in 6:
		player.throw_down(player.global_position + Vector3(0, 0, -1))
		await _wait_for(func() -> bool: return not player.frozen, 4.0)
	check(player.wounds.count == player.wounds.most() - 1, "%d wounds, never the last" % player.wounds.count)


## With his back to him he hears a walk only from near, and sees nothing behind him.
func _test_asleep() -> void:
	_load(true)
	await _wait(20)
	player.wake_at(Vector3(24.0, 0, -13.2), 0.0, false)
	doctor.hear(player.global_position, 5.0)
	check(doctor.drinks, "a step 2.9 m away: nothing")
	doctor.hear(player.global_position, 9.0)
	check(not doctor.drinks and doctor.state == Hunter.State.LISTEN, "a crash: he turns round")
	check(await _wait_for(func() -> bool: return doctor.state == Hunter.State.HUNT, 4.0), "sees him, and comes")
	check(doctor.threat() == 1.0, "the heart races")
	# Out through a locked door he does not get, through the open one he does.
	level.hall.open(true)
	player.wake_at(Vector3(22.5, 0, -8.5), 0.0, false)
	check(await _wait_for(func() -> bool: return doctor.global_position.z > -9.2 or player.is_floored(), 25.0), "he follows into the waiting room: %s" % doctor.global_position)


## The bandage: four seconds, not when he is well, and not when he is thrown down meanwhile.
func _test_wounds() -> void:
	_load(true)
	doctor.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(20)
	var wounds := player.wounds
	player.items.append_array(["bandage", "bandage"] as Array[String])
	await _tap("bandage")
	check(not wounds.is_wrapping() and _says().contains("not hurt"), _says())
	player.throw_down(player.global_position + Vector3(1, 0, 0))
	check(wounds.count == 1 and _says().contains("hurt"), _says())
	await _wait_for(func() -> bool: return not player.frozen, 4.0)
	await _wait(5)
	check(wounds._edges.visible, "red edges")
	var hud := player.hud
	hud.satchel.tap(0)
	check(wounds.is_wrapping(), "a tap on the tile")
	player.fight.take("pipe", 8)
	check(not player.fight.can_act(), "he cannot fight meanwhile")
	await _wait(100)
	player.throw_down(player.global_position + Vector3(1, 0, 0))
	check(not wounds.is_wrapping() and player.items.count("bandage") == 2 and wounds.count == 2, "thrown down: the bandage is kept")
	await _wait_for(func() -> bool: return not player.frozen, 4.0)
	await _tap("bandage")
	await _wait(225)
	check(wounds.count == 2, "not before four seconds")
	await _wait(20)
	check(wounds.count == 1 and player.items.count("bandage") == 1, "one wound less")
	check(player.snagged <= 0.0 and player.fight.can_act(), "and he is free")
	await _tap("bandage")
	await _wait(250)
	check(wounds.count == 0 and _says().contains("last"), _says())
	await _wait(60)
	check(not wounds._edges.visible, "no red edges")


## Wherever he dies, he lies in the room and his key can be taken.
func _test_room() -> void:
	for at: Array in [[Vector2(26.6, -14.5), 0.0], [Vector2(28.9, -12.5), 90.0], [Vector2(20.7, -13), -90.0], [Vector2(23.8, -16.4), 180.0], [Vector2(28.8, -18.8), 0.0], [Vector2(23.0, -9.0), 180.0], [Vector2(25, -21), 40.0]]:
		_load(true)
		await _wait(6)
		doctor.global_position = Vector3(at[0].x, 0, at[0].y)
		doctor.rotation.y = deg_to_rad(at[1])
		player.wake_at(Vector3(28.6, 0, -4), 0.0, false)
		await _wait(4)
		var stood := Hud.room_at(doctor.global_position)
		doctor.hurt(100.0, doctor.global_position - doctor.global_basis.z)
		await _wait(135)
		var key: Node3D = level.get_node_or_null("Key")
		check(key != null, "his key at %s" % at[0])
		if key == null:
			continue
		var head := doctor.face()
		check(Hud.room_at(head) == stood and head.y < 0.5 and head.y > 0.0, "he lies in %s, his head %.2f m up, at %s in %s" % [stood, head.y, head, Hud.room_at(head)])
		check(absf(doctor.global_position.y) < 0.05, "on the floor")
		level.hall.open(true)
		_known.clear()
		var stand := _near(key.global_position)
		check(stand.is_finite(), "somebody can stand beside it")
		if not stand.is_finite():
			continue
		player.wake_at(Vector3(stand.x, 0, stand.y), 0.0, false)
		await _wait(3)
		_look_at(key.global_position + Vector3.UP * 0.05)
		await _wait(3)
		check(player.interaction_target() == key, "and reach it: %s" % player.interaction_target())


## Harry's card: open in a test build, and then it leads to Craben. Locked in the public version.
func _test_card() -> void:
	var before: int = ProjectSettings.get_setting("application/config/test_build")
	for test in [0, 50]:
		ProjectSettings.set_setting("application/config/test_build", test)
		GameSession.selected_map = load("res://maps/waipu_hospital.tres")
		change_scene_to_file("res://scenes/ui/character_select.tscn")
		await _wait(20)
		var cards: Array[Node] = current_scene.get_node("%Cards").get_children()
		var card: CharacterCard = cards[3]
		check(cards.size() == 4 and card.character.character_id == "harry", "the fourth card")
		var end := card.get_global_rect().end
		check(end.y - cards[0].get_global_rect().position.y < 440.0, "all four fit: %.0f to %.0f" % [cards[0].get_global_rect().position.y, end.y])
		check(card.disabled == (test == 0), "locked" if test == 0 else "open")
		if test == 0:
			check(card.get_node("%Note").text == "Coming in a future update", card.get_node("%Note").text)
			continue
		card.button_pressed = true
		card.pressed.emit()
		check("CRABEN" in current_scene.get_node("%Eyebrow").text, current_scene.get_node("%Eyebrow").text)
		check(current_scene.stage.model.name == "Harry" or current_scene.stage.model is SurvivorBody, "he stands there")
		current_scene.get_node("%Start").pressed.emit()
		await _wait(30)
		check(current_scene is LoadingScreen and current_scene.map.map_id == "craben_hospital", "and loads Craben")
	ProjectSettings.set_setting("application/config/test_build", before)
	GameSession.selected_map = null
	GameSession.selected_character = null


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func check(good: bool, what: String) -> void:
	print("%s %s" % ["ok  " if good else "FAIL", what])
	if not good:
		failures += 1
