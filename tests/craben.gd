extends SceneTree
## The second map, as far as it is built: the first floor of Craben Hospital, to walk through.
##   godot --headless --path . --fixed-fps 60 -s tests/craben.gd -- rooms
##   (parts: rooms, back, doors, shut, walls, menu, public)

const LEVEL := "res://scenes/craben/craben.tscn"
## How fine the grid is that he walks on, in m.
const STEP := 0.25

var level: Craben
var player: Player
var doors: Array[Node] = []
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://craben_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	_run()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["rooms", "back", "doors", "shut", "walls", "menu", "public"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _load() -> void:
	if level:
		level.free()
	level = load(LEVEL).instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	doors = level.get_node("FirstFloor/Doors").get_children()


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


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func check(good: bool, what: String) -> void:
	print("%s %s" % ["ok  " if good else "FAIL", what])
	if not good:
		failures += 1
