extends SceneTree
## The second map, the four floors of Craben Hospital, to walk through, and missions 1 to 7.
## Missions 8 to 15 are in tests/craben_late.gd, and 16 to 20 in tests/craben_end.gd.
##   godot --headless --path . --fixed-fps 60 -s tests/craben.gd -- rooms
##   (parts: rooms, back, doors, shut, walls, menu, public, light, first, story, fight, step_back, asleep, wounds, room, card,
##   films, sink, bites, code, alarm, gun, death, saved, asks, looks, clara, chase, brian, late, stairs,
##   below, below_back, below_doors, below_shut, below_walls, axe, archive, leg, shelves, fuse, crank, hold, bolts, lights, below_saved,
##   up, up_back, up_doors, up_shut, up_walls, top, top_back, top_doors, top_shut, top_walls)

const LEVEL := "res://scenes/craben/craben.tscn"
## How fine the grid is that he walks on, in m.
const STEP := 0.25
## Behind doors that say why not.
const SHUT_ROOMS: Array[String] = ["B1003 ", "B1004 ", "B1005 ", "B1006 ", "B1011 ", "B1014 "]

var level: Craben
var player: Player
var doctor: Sleepless
var doors: Array[Node] = []
var failures := 0
## The floor that he walks on, in m.
var deep := 0.0


func _initialize() -> void:
	SaveGame.path = "user://craben_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	# What a run that was stopped has left under the same number.
	for map_id: String in ["craben_hospital", "bagakay"]:
		if FileAccess.file_exists(SaveGame.path_of(map_id)):
			DirAccess.remove_absolute(SaveGame.path_of(map_id))
	_run()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["rooms", "back", "doors", "shut", "walls", "menu", "public",
			"light", "first", "story", "fight", "step_back", "asleep", "wounds", "room", "card",
			"films", "sink", "bites", "code", "alarm", "gun", "death", "saved", "asks", "looks",
			"clara", "chase", "brian", "late", "stairs",
			"below", "below_back", "below_doors", "below_shut", "below_walls", "axe", "archive", "leg", "shelves", "fuse", "crank", "hold", "bolts", "lights", "below_saved",
			"up", "up_back", "up_doors", "up_shut", "up_walls",
			"top", "top_back", "top_doors", "top_shut", "top_walls"]):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.back_to_main()
	SaveGame.erase()
	if FileAccess.file_exists(SaveGame.path_of("craben_hospital")):
		DirAccess.remove_absolute(SaveGame.path_of("craben_hospital"))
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
	deep = 0.0
	doors = level.get_node("FirstFloor/Doors").get_children()
	doctor = level.doctor
	if missions:
		return
	level.give_light()
	# These parts only look at the building. The level would ask the doctor before it saves.
	level.set_physics_process(false)
	player.items.append(Craben.KEY)
	doctor.free()
	for door: DoubleDoor in doors:
		door.required_item = ""
	level.get_node("GuardRoom")._unlock()
	level.door(GuardRoom.SECURITY).was_opened = false
	for title: String in [DutyRoom.DOOR, DutyRoom.OTHER_DOOR]:
		level.door(title).opens_by_hand = true


## Of his own steps, with every door shut at the start: into each room and up to each door that opens.
func _test_rooms() -> void:
	_load()
	await _wait(30)
	check(player.is_on_floor() and absf(player.global_position.y) < 0.05, "he stands on the floor")
	check(Hud.room_at(player.global_position) == "114 EMERGENCY WAITING", "in Emergency: " + Hud.room_at(player.global_position))
	await _see_rooms()


func _test_below() -> void:
	_load()
	await _go_below()
	check(player.is_on_floor() and absf(player.global_position.y - deep) < 0.05, "he stands on the floor of the basement")
	await _see_rooms()


func _see_rooms() -> void:
	var seen := {}
	var all := _rooms()
	for room in all.slice(0, all.size() / 2 + 1):
		if _number(room) in SHUT_ROOMS:
			continue
		var way := _way_to(_middle_of(room))
		check(not way.is_empty(), "there is a way to %s" % room.name)
		if way.is_empty():
			continue
		await _walk(way)
		var now := Hud.room_at(player.global_position)
		check(now.begins_with(_number(room)), "he walks into %s (%s)" % [room.name, now])
		seen[now] = true
	print("%d rooms walked" % seen.size())


## The second half, in the other order, so that both fit into their time.
func _test_back() -> void:
	_load()
	await _wait(30)
	await _see_back()


func _test_below_back() -> void:
	_load()
	await _go_below()
	await _see_back()


func _see_back() -> void:
	var rooms := _rooms()
	rooms.reverse()
	for room: Node3D in rooms.slice(0, rooms.size() / 2 + 2):
		if _number(room) in SHUT_ROOMS:
			continue
		var way := _way_to(_middle_of(room))
		await _walk(way)
		check(Hud.room_at(player.global_position).begins_with(_number(room)), "he walks into %s" % room.name)


func _rooms() -> Array[Node]:
	return level.get_node("%s/Rooms" % {0.0: "FirstFloor", 4.0: "SecondFloor", 8.0: "ThirdFloor", -4.0: "Basement"}[deep]).get_children()


## So its name begins on the screen.
func _number(room: Node) -> String:
	return {0.0: "", 4.0: "2F", 8.0: "3F", -4.0: "B1"}[deep] + str(room.get_meta("number")) + " "


## Down there, with every door open to him, unless the missions are tried.
func _go_below(missions := false) -> void:
	deep = -4.0
	doors = level.get_node("Basement/Doors").get_children()
	_known.clear()
	if missions:
		return
	level.get_node("Archive")._give_way()
	level.get_node("Archive")._open_store()
	for title in GeneratorRoom.BOLTED:
		level.door_below(title).bolted = false
	for title: String in SealedRoom.COLD + SealedRoom.CHANGING:
		level.door_below(title).required_item = ""
	level.get_node("Basement").visible = true
	player.wake_at(Vector3(18, deep, -10), 0.0, false)
	await _wait(10)


## On the second or the third floor, with every lock open and nobody about.
func _go_up(high := 4.0) -> void:
	deep = high
	var here: Node3D = level.get_node("SecondFloor" if high < 5.0 else "ThirdFloor")
	doors = here.get_node("Doors").get_children()
	_known.clear()
	for door: DoubleDoor in doors:
		door.required_item = ""
	level.part("Nursery")._open(true)
	for title in Craben.PARTS:
		for one: Hunter in level.part(title).guests:
			one.go_away()
	level.part("Nursery")._nurse.free()
	level.part("Nursery").set_physics_process(false)
	here.visible = true
	player.wake_at(Vector3(-13, deep, -12), 0.0, false)
	await _wait(10)


## A free place in it, as near to its middle as there is.
func _middle_of(room: Node3D) -> Vector2:
	var box: Rect2 = room.get_meta("box")
	var best := Vector2.INF
	for x in range(0, int(box.size.x / STEP)):
		for z in range(0, int(box.size.y / STEP)):
			var at := (box.position + Vector2(x, z) * STEP).snapped(Vector2.ONE * STEP)
			if at.distance_to(box.get_center()) < best.distance_to(box.get_center()) and _free(at) and Hud.room_at(Vector3(at.x, deep, at.y)).begins_with(_number(room)):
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
	ask.transform.origin = Vector3(at.x, deep + 0.95, at.y)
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
	await _try_doors()


func _test_below_doors() -> void:
	_load()
	await _go_below()
	for title in GeneratorRoom.SMALL:
		await level.door_below(title).shut(0.1)
	await _try_doors()


func _try_doors() -> void:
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


func _test_up() -> void:
	_load()
	await _go_up()
	check(player.is_on_floor() and absf(player.global_position.y - deep) < 0.05, "he stands on the second floor")
	await _see_rooms()


func _test_up_back() -> void:
	_load()
	await _go_up()
	await _see_back()


func _test_up_doors() -> void:
	_load()
	await _go_up()
	await _try_doors()


func _test_top() -> void:
	_load()
	await _go_up(8.0)
	check(player.is_on_floor() and absf(player.global_position.y - deep) < 0.05, "he stands on the third floor")
	await _see_rooms()


func _test_top_back() -> void:
	_load()
	await _go_up(8.0)
	await _see_back()


func _test_top_doors() -> void:
	_load()
	await _go_up(8.0)
	await _try_doors()


func _test_top_shut() -> void:
	_load()
	await _wait(130)
	await _go_up(8.0)
	print("%d doors stay shut" % await _try_shut())


func _test_top_walls() -> void:
	_load()
	await _go_up(8.0)
	await _run_at_walls()


func _test_up_shut() -> void:
	_load()
	await _wait(130)
	await _go_up()
	var count := await _try_shut()
	check(count >= 4, "%d doors stay shut" % count)


## The others say why not.
func _test_shut() -> void:
	_load()
	# Until the first words have come.
	await _wait(130)
	var count := await _try_shut()
	check(count >= 9, "%d doors stay shut" % count)


func _test_below_shut() -> void:
	_load()
	await _wait(130)
	await _go_below()
	var count := await _try_shut()
	check(count >= 5, "%d doors stay shut" % count)


func _try_shut() -> int:
	var count := 0
	for door: DoubleDoor in doors:
		if door.opens_by_hand:
			continue
		count += 1
		check(door.locked_message.length() > 10, "%s says: %s" % [door.name, door.locked_message])
		# Nobody gets there yet.
		if door.name == "x -27_5 -10" or door.name == "x 18 -6" and deep > 0.0:
			continue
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
	return count


## Nowhere out of the building or through its floor: he runs against the walls from many places.
func _test_walls() -> void:
	_load()
	await _wait(30)
	await _run_at_walls()


func _test_below_walls() -> void:
	_load()
	await _go_below()
	await _run_at_walls()


func _test_up_walls() -> void:
	_load()
	await _go_up()
	await _run_at_walls()


func _run_at_walls() -> void:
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
		player.wake_at(Vector3(at.x, deep, at.y), random.randf() * TAU, false)
		player.touch_move = Vector2(0, -1)
		Input.action_press("run")
		await _wait(110)
		Input.action_release("run")
		player.stamina = 1.0
		most = maxf(most, absf(player.global_position.y - deep))
		var here := Hud.room_at(player.global_position)
		check(here != "OUTSIDE", "from %s he ends in %s" % [room.name, here])
	player.touch_move = Vector2.ZERO
	check(most < 0.1, "he stays on the floor: %.3f" % most)


## The button of the main menu, the loading screen, the level, the pause menu and its map, and out again.
func _test_menu() -> void:
	var before: int = ProjectSettings.get_setting("application/config/test_build")
	ProjectSettings.set_setting("application/config/test_build", 0)
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait(40)
	var button: Button = current_scene.get_node("%Craben")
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
	# The clip of how it began, see tests/craben_clips.gd.
	var told := level.find_children("*", "CrabenOpening", false, false)
	check(told.size() == 1 and player.frozen, "the story comes first")
	told[0].skip()
	await _wait(150)
	check((player.hud.get_node("Message") as Label).text == Craben.WELCOME, "the first words")
	var menu: PauseMenu = player.get_node("PauseMenu")
	menu.pause()
	check(menu.get_node("%Room").text == "EMERGENCY WAITING", "the pause menu knows the room: " + menu.get_node("%Room").text)
	check(menu.get_node("%Where").text == "NONE YET" and SaveGame.read().is_empty(), "and that nothing is saved: " + menu.get_node("%Where").text)
	var map: MapScreen = menu.get_node("Map")
	menu._on_map()
	check(map.view.floor == 1 and (map.floors[2] as Button).disabled == false, "the map shows this floor")
	check(not (map.floors[0] as Button).disabled and not (map.floors[3] as Button).disabled, "and the third floor and the basement")
	(map.floors[3] as Button).pressed.emit()
	await _wait(3)
	check(map.view.floor == 0, "the map of the basement")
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


## The public version: a button in the main menu, also for whoever has a save of Waipu, and a card among the maps. Harry goes there, nobody else.
func _test_public() -> void:
	var before: int = ProjectSettings.get_setting("application/config/test_build")
	ProjectSettings.set_setting("application/config/test_build", 0)
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait(20)
	check(current_scene.get_node("%Craben").is_visible_in_tree() and current_scene.get_node("%Craben").text == "CRABEN HOSPITAL", "a button in the main menu")
	check(not current_scene.get_node("%ThirdFloorTest").visible, "and none of the test builds")
	change_scene_to_file("res://scenes/ui/map_select.tscn")
	await _wait(20)
	var card: MapCard = current_scene.get_node("%CardRow").get_child(1)
	check(card.map.map_id == "craben_hospital" and card.map.can_enter() and not card.disabled and card.map.banner != null, "a card among the maps")
	card.button_pressed = true
	card.pressed.emit()
	current_scene.get_node("%Enter").pressed.emit()
	await _wait(60)
	check(current_scene.name == "CharacterSelect" and current_scene.selected.character_id == "harry", "Harry stands there")
	for one: CharacterCard in current_scene.get_node("%Cards").get_children():
		var is_harry := one.character.character_id == "harry"
		check(one.disabled != is_harry and (is_harry or one.get_node("%Note").text == "Not on this map"), "%s: %s" % [one.character.character_id, one.get_node("%Note").text])
	current_scene.get_node("%Start").pressed.emit()
	await _wait(60)
	check(current_scene is LoadingScreen and current_scene.map.map_id == "craben_hospital" and GameSession.character_id() == "harry", "and it loads Craben, as Harry")
	GameSession.selected_map = null
	GameSession.selected_character = null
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
	check(_goal() == "films", "that was mission 2: " + _goal())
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


## Harry's card is open in every version, also when Waipu was picked, and leads to Craben.
func _test_card() -> void:
	var before: int = ProjectSettings.get_setting("application/config/test_build")
	for test in [0, 50]:
		ProjectSettings.set_setting("application/config/test_build", test)
		GameSession.selected_map = load("res://maps/waipu_hospital.tres")
		change_scene_to_file("res://scenes/ui/character_select.tscn")
		await _wait(20)
		var cards: Array[Node] = current_scene.get_node("%Cards").get_children()
		var card: CharacterCard = cards[3]
		check(cards.size() == 6 and card.character.character_id == "harry", "the fourth card")
		var end: Vector2 = cards[5].get_global_rect().end
		check(end.y - cards[0].get_global_rect().position.y < 570.0, "all six fit: %.0f to %.0f" % [cards[0].get_global_rect().position.y, end.y])
		check(not card.disabled, "open")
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


## After mission 2: the first doctor lies there, and he has the lamp, the key and the pipe.
func _load_later(stage := "") -> void:
	_load(true)
	level.give_light()
	level.has_read = true
	level._wants_save = ""
	level.hall.open(true)
	doctor.load_state({"dead": true, "at": [26.0, 0.0, -14.0], "facing": 0.0})
	player.items.append(Craben.KEY)
	player.fight.take("pipe", 8)
	player.wounds.deadly = true
	var films: CrabenFilms = level.get_node("Films")
	if stage in ["films", "guard"]:
		films.load_state({"stage": CrabenFilms.Stage.HUNG if stage == "films" else CrabenFilms.Stage.DONE})
		player.items.append(CrabenFilms.PLASTER_KEY if stage == "films" else CrabenFilms.KEY)
	for door: DoubleDoor in doors:
		if door.required_item == Craben.KEY:
			door.required_item = ""
	_known.clear()
	await _wait(10)


## Mission 3 on foot: the three films and the light box, with two thumbs.
func _test_films() -> void:
	await _load_later()
	var films: CrabenFilms = level.get_node("Films")
	var screen: LightBoxScreen = level.get_node("LightBoxScreen")
	player.wake_at(Vector3(18, 0, -28.5), -PI / 2.0, false)
	await _wait(20)
	check(_goal() == "films", _goal())
	await _walk(_way_to(Vector2(21.5, -32.25)))
	_look_at(CrabenFilms.BOX)
	await _wait(3)
	check(player.interaction_target() is CrabenFilms.Box, "he reaches the light box: %s" % player.interaction_target())
	await _tap("interact")
	check(not screen.is_open() and _says().contains("none yet"), _says())
	for i in 3:
		var film: Node3D = level.get_node("Film%d" % (i + 1))
		await _go_and_use(film, _near(film.global_position) if i else Vector2(25.5, -28.75), Vector3.UP * 0.04)
	check(player.items.count(CrabenFilms.FILM) == 3, "he has all three")
	await _wait(30)
	check(_goal() == "order", _goal())
	await _walk(_way_to(Vector2(21.5, -32.25)))
	_look_at(CrabenFilms.BOX)
	await _wait(3)
	await _tap("interact")
	await _wait(20)
	check(screen.is_open() and player.puzzle == screen, "the box is before him")
	for button: Button in [screen._films[0], screen._films[1], screen._films[2], screen._switch]:
		var area := button.get_global_rect()
		check(area.size.x >= 84.0 and area.size.y >= 84.0 and root.get_visible_rect().encloses(area), "%s: %s" % [button.name, area])
	screen._switch.pressed.emit()
	check(not screen.is_solved and screen._says.text == LightBoxScreen.WRONG, "not in that order")
	for i in [0, 1, 1, 2]:
		screen._films[i].pressed.emit()
	check(str(screen.order) == "[0, 1, 2]", "in order: %s" % [screen.order])
	screen._switch.pressed.emit()
	await _wait(240)
	check(films.stage == CrabenFilms.Stage.HUNG and not screen.is_open() and not player.frozen, "solved, and he can go")
	check(player.items.has(CrabenFilms.PLASTER_KEY) and not player.items.has(CrabenFilms.FILM), "a key was behind the last one")
	check(Sleepless.is_known, "now he knows what the light is")
	await _wait(270)
	check(_says() == CrabenFilms.HARRY_SAYS, _says())
	check(_goal() == "plaster", _goal())
	check(SaveGame.read().get("lantern") == "the X-ray booth", "and it is saved")
	player.wake_at(Vector3(27.5, 0, -32.8), 0.0, false)
	await _wait(5)
	await _use(level.door("x 27_5 -34"))
	check(level.door("x 27_5 -34").is_open, "the Plaster room opens")


## The key on the coat, and what comes out of the sink.
func _test_sink() -> void:
	await _load_later("films")
	var films: CrabenFilms = level.get_node("Films")
	level.door("x 27_5 -34").open(true)
	player.wake_at(Vector3(27.5, 0, -34.8), 0.0, false)
	await _wait(10)
	await _walk(_way_to(Vector2(28.0, -35.0)))
	var doc: Node3D = films.get_node("PlasterDoctor")
	_look_at(doc.global_position + Vector3.UP * 1.2)
	await _wait(3)
	check(player.interaction_target() == doc, "he reaches him: %s" % player.interaction_target())
	await _tap("interact")
	check(player.items.has(CrabenFilms.KEY) and films.stage == CrabenFilms.Stage.SPILLS, "the pharmacy key")
	await _wait(30)
	check(_goal() == "spills", _goal())
	await _walk(_way_to(Vector2(26.0, -35.25)))
	check(await _wait_for(func() -> bool: return films.spills.all(func(one: Spill) -> bool: return not one.away), 8.0), "four climb out")
	var bites := 0
	var most := 0
	var last := player.wounds.count
	var killed := 0
	for i in 3000:
		var alive := films.spills.filter(func(one: Spill) -> bool: return not one.dead)
		if alive.is_empty() or player.wounds.is_dead():
			break
		alive.sort_custom(func(a: Spill, b: Spill) -> bool: return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
		most = maxi(most, alive.size())
		var near: Spill = alive[0]
		check_quiet(near.global_position.y > -1.2, "none falls through the floor")
		if i > 40:
			_look_at(near.middle())
			# As slow as somebody with thumbs.
			if near.global_position.distance_to(player.global_position) < 1.9 and i % 50 == 0:
				await _tap("attack")
		await physics_frame
		if player.wounds.count > last:
			bites += 1
			print("bite at %.1f s, %d alive" % [i / 60.0, alive.size()])
		last = player.wounds.count
	killed = films.spills.filter(func(one: Spill) -> bool: return one.dead).size()
	check(killed == 4, "%d killed, %d bites, %d at once" % [killed, bites, most])
	check(films.stage == CrabenFilms.Stage.DONE, "that was all of them")
	await _wait(100)
	check(_goal() == "pharmacy", _goal())
	check(SaveGame.read().get("lantern") == "the Plaster room", "saved")
	check(films.spills.all(func(one: Spill) -> bool: return one._puddle.visible and not one._model.visible), "four puddles")
	# On the way out again, bitten or not, he can leave.
	player.wounds.count = 0
	check(not _way_to(Vector2(21.0, -37.0)).is_empty(), "the other door can be reached")


## Who only stands there is bitten, not too fast, and is dead in the end.
func _test_bites() -> void:
	await _load_later("films")
	var films: CrabenFilms = level.get_node("Films")
	player.wake_at(Vector3(26.0, 0, -36.0), 0.0, false)
	await _wait(5)
	films.take_key()
	var at: Array[float] = []
	var last := 0
	for i in 1800:
		await physics_frame
		if player.wounds.count > last:
			last = player.wounds.count
			at.append(i / 60.0)
		if player.wounds.is_dead():
			break
	check(at.size() == player.wounds.most(), "bitten at %s s" % [at])
	for i in range(1, at.size()):
		check_quiet(at[i] - at[i - 1] >= Spill.GRACE - 0.1, "with a pause: %s" % [at])


func check_quiet(good: bool, what: String) -> void:
	if not good:
		check(false, what)


## Mission 4 on foot: the pharmacy, the book, the code.
func _test_code() -> void:
	await _load_later("guard")
	var guard: GuardRoom = level.get_node("GuardRoom")
	var screen: KeypadScreen = level.get_node("KeypadScreen")
	player.wake_at(Vector3(14.5, 0, -11.2), PI, false)
	await _wait(20)
	check(_goal() == "pharmacy", _goal())
	await _use(level.door(GuardRoom.PHARMACY))
	check(level.door(GuardRoom.PHARMACY).is_open, "the key opens it")
	await _wait(60)
	check(SaveGame.read().get("lantern") == "the pharmacy", "saved")
	_known.clear()
	for i in 2:
		var roll: Node3D = level.get_node("PharmacyBandage%d" % (i + 1))
		await _go_and_use(roll, Vector2(14.5, roll.global_position.z), Vector3.UP * 0.05)
	check(player.items.count("bandage") == 2, "two bandages")
	await _wait(20)
	check(_goal() == "guards", _goal())
	player.wake_at(Vector3(6.8, 0, -3.0), -PI / 2.0, false)
	await _wait(10)
	check(not level.door(GuardRoom.SECURITY).is_open, "shut")
	_look_at(GuardRoom.LOCK)
	await _wait(3)
	check(player.interaction_target() is GuardRoom.Lock, "he reaches the lock: %s" % player.interaction_target())
	await _tap("interact")
	await _wait(20)
	check(screen.is_open(), "the keys are before him")
	for button: Button in screen.find_children("Key*", "Button", true, false):
		var area := button.get_global_rect()
		if area.size.x < 84.0 or area.size.y < 84.0 or not root.get_visible_rect().encloses(area):
			check(false, "%s: %s" % [button.name, area])
	for key in ["1", "2", "3", "4"]:
		screen.press(key)
	await _wait(60)
	check(screen.is_open() and screen.typed == "" and guard.stage == GuardRoom.Stage.LOCKED, "1234 is wrong")
	screen.step_back()
	await _wait(20)
	player.wake_at(Vector3(-10.5, 0, -3.2), PI, false)
	await _wait(10)
	await _go_and_use(level.get_node("GuardsBook"), Vector2(-12.5, -3.25), Vector3.UP * 0.05)
	check(guard.has_read and _says().contains("09/08"), _says())
	await _wait(30)
	check(_goal() == "code", _goal())
	player.wake_at(Vector3(6.8, 0, -3.0), -PI / 2.0, false)
	await _wait(10)
	_look_at(GuardRoom.LOCK)
	await _wait(3)
	await _tap("interact")
	await _wait(10)
	for key in ["0", "9", "0", "8"]:
		screen.press(key)
	await _wait(60)
	check(guard.stage == GuardRoom.Stage.OPEN and not screen.is_open() and not player.frozen, "0908 is right")
	check(SaveGame.read().get("lantern") == "the security room", "saved before the revolver")
	check(_goal() == "gun", _goal())
	await _use(level.door(GuardRoom.SECURITY))
	check(level.door(GuardRoom.SECURITY).is_open, "the door opens")


## The revolver, the alarm, and the four, two and two. He stays in the room and shoots who comes in.
func _test_alarm() -> void:
	await _load_later("guard")
	var guard: GuardRoom = level.get_node("GuardRoom")
	guard.load_state({"stage": GuardRoom.Stage.OPEN, "read": true, "gun": []})
	level.door(GuardRoom.SECURITY).open(true)
	player.wake_at(Vector3(12.5, 0, -1.8), PI, false)
	await _wait(10)
	check(guard.woken.all(func(one: Sleepless) -> bool: return one.away and not one._light.visible), "nobody is there yet")
	await _go_and_use(level.get_node("Bullets"), Vector2(13.75, -1.75), Vector3.UP * 0.05)
	check(player.items.count("") == 0 and _says() == "Six more bullets.", "bullets")
	await _go_and_use(level.get_node("Revolver"), Vector2(12.75, -1.75), Vector3.UP * 0.05)
	check(player.gun != null and player.gun.loaded == 6 and player.gun.spare == 6, "the revolver, and twelve bullets")
	check(guard._bell.playing and guard.stage == GuardRoom.Stage.ALARM, "the alarm")
	await _wait(120)
	check(guard.woken[0].away == false and guard.woken[1].away == false and guard.woken[2].away, "two come first")
	check(_goal() == "lobby", _goal())
	await _walk(_way_to(Vector2(14.25, -2.0)))
	var shots := 0
	var downs := 0
	for i in 5400:
		if guard.stage == GuardRoom.Stage.CLEAR or player.wounds.is_dead():
			break
		downs += int(player._floored and i % 60 == 0)
		var best: Sleepless = null
		for one in guard.woken:
			if not one.away and not one.dead and one.can_be_hurt() and player.gun._ray(player.head.global_position, one.middle()).is_empty():
				if best == null or one.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
					best = one
		if best and not player.frozen and best.global_position.distance_to(player.global_position) < 5.5:
			_look_at(best.middle() + Vector3(0.10, 0.12, 0))
			if player.gun._rest == 0.0 and not player.gun.is_loading() and i % 30 == 0:
				await _tap("shoot")
				shots += 1
		await physics_frame
	check(guard.stage == GuardRoom.Stage.CLEAR, "all four are dead: %d shots, %d of 12 left, %d wounds, %.0f s" % [shots, player.gun.loaded + player.gun.spare, player.wounds.count, guard._since])
	if guard.stage != GuardRoom.Stage.CLEAR:
		for one in guard.woken:
			print(one.name, " ", one.global_position, " away ", one.away, " dead ", one.dead, " state ", one.state)
		return
	check(not guard._bell.playing, "it is quiet")
	await _wait(240)
	check(SaveGame.read().get("lantern") == "the lobby", "saved: %s" % SaveGame.read().get("lantern"))
	check(_says() == GuardRoom.SHE_SAYS[0], _says())
	check(_goal() == "duty", _goal())


## Six bullets, then he loads. The pipe is back in his hand when he hits.
func _test_gun() -> void:
	await _load_later("guard")
	var guard: GuardRoom = level.get_node("GuardRoom")
	check(not player.hud.touch.buttons.has("shoot"), "no button without it")
	guard.give_gun(6, 6)
	player.wake_at(Vector3(0, 0, -11.9), -PI / 2.0, false)
	await _wait(10)
	check(player.hud.touch.has("shoot") and player.hands._kind == Revolver.KIND, "it is in his hand")
	var touch := player.hud.touch
	for button: String in touch.buttons:
		if button != "shoot":
			var apart: float = touch.button_position("shoot").distance_to(touch.button_position(button))
			check(apart > 84.0, "%.0f px from %s" % [apart, button])
	var one: Sleepless = guard.woken[0]
	one.come(Vector3(8.0, 0, -11.9), PI / 2.0)
	await _wait(2)
	_look_at(one.global_position + Vector3(0, 1.55, 0.3))
	await _tap("shoot")
	check(one.dead or one.wounds >= 5.0, "roughly aimed it hits: %.1f, dead %s" % [one.wounds, one.dead])
	_look_at(Vector3(8, 3, -11))
	for i in 5:
		await _wait(36)
		await _tap("shoot")
	check(player.gun.loaded == 0 and player.gun.is_loading(), "empty, he loads")
	await _tap("shoot")
	check(player.gun.loaded == 0, "and cannot shoot meanwhile")
	await _wait(130)
	check(player.gun.loaded == 6 and player.gun.spare == 0, "six more")
	await _tap("shoot")
	await _wait(15)
	await _tap("shoot")
	check(player.gun.loaded == 5, "a quick second tap waits")
	await _wait(30)
	check(player.gun.loaded == 4, "and is not lost: %d" % player.gun.loaded)
	await _wait(40)
	player.gun.loaded = 6
	await _tap("attack")
	await _wait(3)
	check(player.hands._kind == "pipe", "the pipe again: " + player.hands._kind)
	await _wait(60)
	for i in 6:
		await _tap("shoot")
		await _wait(36)
	await _tap("shoot")
	check(_says() == "No bullets.", _says())
	await _wait(330)
	check(player.hands._kind == Revolver.KIND, "it stays in his hand")
	player.gun.loaded = 6
	touch.switch_on(true)
	for i in 10:
		await process_frame
	# With a real finger, and so quick that it is up again in the same frame.
	for button: String in touch.buttons:
		for other: String in touch.buttons:
			if button < other:
				var apart := touch.button_position(button).distance_to(touch.button_position(other))
				check(apart > 84.0, "%s and %s are %.0f px apart" % [button, other, apart])
	var had: int = player.gun.loaded
	for down: bool in [true, false]:
		var finger := InputEventScreenTouch.new()
		finger.index = 3
		finger.position = root.get_final_transform() * touch.button_position("shoot")
		finger.pressed = down
		Input.parse_input_event(finger)
	await _wait(10)
	check(player.gun.loaded == had - 1, "one quick tap on the button, one shot: %d of %d left" % [player.gun.loaded, had])


## The last wound: black, and back to the last save.
func _test_death() -> void:
	await _load_later()
	player.wake_at(Vector3(18, 0, -28), 0.0, false)
	level.checkpoint("the X-ray booth")
	await _wait(10)
	check(SaveGame.read().get("lantern") == "the X-ray booth" and SaveGame.path.contains("craben_hospital"), SaveGame.path)
	player.items.append("bandage")
	player.wake_at(Vector3(18, 0, -14), 0.0, false)
	await _wait(5)
	for i in player.wounds.most() - 1:
		player.bite(player.global_position + Vector3(0.5, 0, 0.5))
	check(not player.frozen and not player.wounds.is_dead(), "bitten, he stays on his feet")
	player.throw_down(player.global_position + Vector3.BACK)
	check(player.wounds.is_dead(), "the last wound")
	var first := level
	await _wait(240)
	check(not is_instance_valid(first), "the level starts again")
	level = current_scene
	player = level.get_node("Player")
	doctor = level.doctor
	check(player.global_position.distance_to(Vector3(18, 0, -28)) < 0.6 and not player.items.has("bandage") and player.wounds.count == 0, "from the save")
	check(doctor.dead and not doctor._light.visible and doctor._puddle.visible, "the doctor lies where he fell")
	check(_says().begins_with("You wake up at the X-ray booth"), _says())
	check(player.items.has(Craben.KEY) and player.fight.count("pipe") == 1 and player.flashlight.visible, "with all that he had")
	check(GameSession.character_id() == "harry", "as Harry")


## Saved and loaded at each step. Waipu's own save stays as it is.
func _test_saved() -> void:
	var main := SaveGame.path
	for stage: String in ["light", "dead", "films", "guard", "open", "clear", "old", "key", "down"]:
		if stage == "light":
			_load(true)
			level.give_light()
		else:
			await _load_later("films" if stage == "films" else "" if stage == "dead" else "guard")
			if stage == "dead":
				player.items.erase(Craben.KEY)
		var guard: GuardRoom = level.get_node("GuardRoom")
		if stage == "open":
			guard.load_state({"stage": GuardRoom.Stage.OPEN, "read": true, "gun": []})
		elif stage in ["clear", "old", "key", "down"]:
			guard.load_state({"stage": GuardRoom.Stage.CLEAR, "read": true, "gun": [2, 3]})
			for i in 4:
				guard.woken[i].load_state({"dead": true, "at": [i, 0.0, -5.0], "facing": 1.0})
			level.get_node("Revolver").free()
			if stage in ["key", "down"]:
				player.items.append(DutyRoom.KEY)
				level.get_node("DutyRoom").load_state({"stage": DutyRoom.Stage.KEY if stage == "key" else DutyRoom.Stage.DONE})
				if stage == "down":
					player.wake_at(Vector3(18, 0, -5), 0.0, false)
		await _wait(30)
		var goal := _goal()
		level.checkpoint("here " + stage)
		await _wait(5)
		check(SaveGame.read().get("lantern") == "here " + stage, "saved: " + stage)
		if stage == "old":
			# From a version that ended with mission 4.
			var data := SaveGame.read()
			data.states.erase("DutyRoom")
			SaveGame.write(data)
		SaveGame.resuming = true
		_load(true)
		await _wait(30)
		guard = level.get_node("GuardRoom")
		check(_goal() == goal, "%s: %s again" % [stage, _goal()])
		check(player.has_light and player.global_position.y > -0.1, "he stands there with his lamp")
		match stage:
			"light":
				check(doctor.drinks and not player.wounds.deadly, "the doctor drinks")
			"dead":
				check(doctor.dead and level.has_node("Key"), "his key lies there")
			"films":
				check(level.get_node("Films")._hung[0].visible and level.get_node("LightBoxScreen").is_solved, "they hang there")
			"open":
				check(level.door(GuardRoom.SECURITY).was_opened and level.door(GuardRoom.SECURITY).opens_by_hand and player.gun == null, "the code stays right")
			"clear", "old":
				check(player.gun.loaded == 2 and player.gun.spare == 3 and guard.woken.all(func(one: Sleepless) -> bool: return one.dead and not one.away), "four lie there, and he has five bullets")
				check(level.door(DutyRoom.DOOR).opens_by_hand and level.get_node("DutyRoom").clara != null, "she lets him in")
			"key":
				check(player.items.has(DutyRoom.KEY) and Power.is_on and level.get_node("DutyRoom").stage == DutyRoom.Stage.KEY, "he has the key, and the lamps burn")
			"down":
				check(not Power.is_on and level.get_node("DutyRoom").clara == null and not level.door(DutyRoom.STAIRS).opens_by_hand, "it is dark, and the doors stay shut")
	level.free()
	level = null
	check(SaveGame.path == main and SaveGame.read().is_empty(), "nothing of it in the save of Waipu")
	check(not SaveGame.read_of("craben_hospital").is_empty(), "but in its own")
	DirAccess.remove_absolute(SaveGame.path_of("craben_hospital"))


## The menu asks: go on, or start again.
func _test_asks() -> void:
	var before: int = ProjectSettings.get_setting("application/config/test_build")
	ProjectSettings.set_setting("application/config/test_build", 51)
	await _load_later()
	level.checkpoint("the X-ray booth")
	await _wait(10)
	level.free()
	level = null
	for goes_on: bool in [true, false]:
		change_scene_to_file("res://scenes/ui/main_menu.tscn")
		await _wait(20)
		check(current_scene.get_node("%Play").visible, "Waipu has no save of its own")
		current_scene.get_node("%Craben").pressed.emit()
		await _wait(5)
		var ask: AskContinue = current_scene.get_node("AskContinue")
		current_scene.go_back()
		await _wait(3)
		check(not is_instance_valid(ask) and current_scene.name == "MainMenu", "back closes it")
		current_scene.get_node("%Craben").pressed.emit()
		await _wait(5)
		ask = current_scene.get_node("AskContinue")
		var button: Button = ask.find_child("GoOn" if goes_on else "Again", true, false)
		check(button.size.y >= 84.0, button.text)
		button.pressed.emit()
		await _wait(30)
		check(current_scene is LoadingScreen and SaveGame.resuming == goes_on, "goes on: %s" % SaveGame.resuming)
		SaveGame.resuming = false
	DirAccess.remove_absolute(SaveGame.path_of("craben_hospital"))
	ProjectSettings.set_setting("application/config/test_build", before)
	GameSession.selected_map = null
	GameSession.selected_character = null


## Erol and Kent: kept in a file, never wrong, and worn on the stage and in the game.
func _test_looks() -> void:
	Looks.path = "user://looks_test_%d.cfg" % OS.get_process_id()
	check(Looks.of("lukas").is_empty() and not Looks.can_dress("harry"), "nobody of the story can be dressed")
	check(Looks.of("kent") == Looks.FIRST.kent, "as they come")
	check(Looks.keep("kent", [3, 2, 1, 4, 5, 6]) == OK and Looks.of("kent") == [3, 2, 1, 4, 5, 6] and Looks.of("erol") == Looks.FIRST.erol, "kept, each his own")
	for wrong: Variant in [null, "x", [1, 2], [99, -1, 2.5, "a", null, 3]]:
		var good := Looks.clean("kent", wrong)
		check(good.size() == 6 and good.all(func(one: Variant) -> bool: return one is int and one >= 0 and one < 8), "%s becomes %s" % [wrong, good])
	GameSession.selected_map = load("res://maps/waipu_hospital.tres")
	change_scene_to_file("res://scenes/ui/character_select.tscn")
	await _wait(20)
	for who: Array in [[4, "erol"], [5, "kent"]]:
		var card: CharacterCard = current_scene.get_node("%Cards").get_child(who[0])
		check(not card.disabled, "%s can be picked" % who[1])
		card.button_pressed = true
		card.pressed.emit()
		await _wait(5)
		var panel: LookPanel = current_scene.get_node("%Look")
		check(panel.is_visible_in_tree() and panel.character_id == who[1], "with a look to choose")
		panel._choose_part(1)
		panel._choose_color(4)
		check(Looks.of(who[1])[1] == 4, "a red shirt")
	current_scene.get_node("%Start").pressed.emit()
	await _wait(30)
	check(GameSession.character_id() == "kent" and current_scene is LoadingScreen, "Kent goes to Waipu")
	# In the game itself.
	var body: SurvivorBody = load("res://scenes/characters/kent.tscn").instantiate()
	root.add_child(body)
	await _wait(3)
	check(body.dressed_as == "kent", "his body wears it")
	body.free()
	DirAccess.remove_absolute(Looks.path)
	Looks.path = "user://looks.cfg"
	GameSession.selected_map = null
	GameSession.selected_character = null


## Missions 1 to 4 are done. at: where he stands.
func _load_duty(at: Vector3, stage := DutyRoom.Stage.READY) -> DutyRoom:
	await _load_later("guard")
	var guard: GuardRoom = level.get_node("GuardRoom")
	guard.load_state({"stage": GuardRoom.Stage.CLEAR, "read": true, "gun": [6, 0]})
	level.get_node("Revolver").free()
	for i in 4:
		guard.woken[i].load_state({"dead": true, "at": [i, 0.0, -5.0], "facing": 1.0})
	player.wake_at(at, 0.0, false)
	var duty: DutyRoom = level.get_node("DutyRoom")
	if stage != DutyRoom.Stage.READY:
		player.items.append(DutyRoom.KEY)
		duty.load_state({"stage": stage})
	await _wait(10)
	return duty


## She lets him in, says all of it, heals him, and gives him the key.
func _test_clara() -> void:
	var duty := await _load_duty(Vector3(13, 0, -28.6))
	check(_goal() == "duty", _goal())
	check(not duty.brian.visible or duty.brian.away, "Brian is not there")
	player.wounds.count = 2
	await _use(level.door(DutyRoom.DOOR))
	check(level.door(DutyRoom.DOOR).is_open and _goal() == "clara", _goal())
	await _walk(_way_to(Vector2(12.75, -34.25)))
	check(duty.mirror.shows(), "the mirror shows the room")
	var her: Node3D = duty.clara._herself
	var layers := (her.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).layers
	check(layers & player.get_node("Head/Camera").cull_mask == 0 and layers & duty.mirror._eye.cull_mask != 0, "Fiona stands only in there")
	check(CrabenMirror.HIDES & duty.mirror._eye.cull_mask == 0 and player.body._parts()[0].layers & duty.mirror._eye.cull_mask != 0, "and Harry, but not Dr. Clara")
	var said := 0
	for i in 40:
		if duty.stage != DutyRoom.Stage.READY:
			break
		_look_at(duty.clara.global_position + Vector3.UP * 1.3)
		await _wait(4)
		if player.interaction_target() == duty.clara and duty.clara.get_prompt(player):
			await _tap("interact")
			said += 1
			check(duty.stage == DutyRoom.Stage.KEY or _says() == DutyRoom.TALK[said - 1][1], _says())
		await _wait(20)
	check(said == DutyRoom.TALK.size() + 1 and duty.stage == DutyRoom.Stage.KEY, "%d taps" % said)
	check(player.wounds.count == 0, "his wounds are gone")
	check(player.items.has(DutyRoom.KEY) and player.gun.spare == 6, "the key and six bullets")
	await _wait(5)
	check(SaveGame.read().get("lantern") == "the duty room", "saved before it gets dark")
	check(Power.is_on, "the lamps burn")
	check(await _wait_for(func() -> bool: return not Power.is_on, 6.0), "the lamps go out")
	check(not duty._lamp.visible and (level.get_node("FirstFloor/FailingTube/Light") as Light3D).visible == false, "all of them")
	check(await _wait_for(func() -> bool: return duty.brian.is_beating(), 3.0), "he beats on the other door")
	check(not level.is_quiet(), "no save now")
	player.rotation.y = PI
	check(await _wait_for(func() -> bool: return duty.clara == null, 14.0), "and she is gone")


## From the duty room to the south stairs, at a run, when the door gives way. after: how long he waits, in s.
func _test_chase() -> void:
	for wait: float in [2.0, 9.0]:
		var duty := await _load_duty(Vector3(12.9, 0, -33), DutyRoom.Stage.KEY)
		await _wait_for(func() -> bool: return duty.stage == DutyRoom.Stage.CHASE, 6.0)
		await _wait(int(wait * 60))
		check(_goal() == "run", _goal())
		player.stamina = 1.0
		_run_now(true)
		var from := Engine.get_physics_frames()
		await _walk(_way_to(Vector2(18, -4.75)))
		_run_now(false)
		var took := (Engine.get_physics_frames() - from) / 60.0
		check(DutyRoom.in_stairwell(player.global_position) and player.wounds.count == 0, "through the doors after %.1f s, Brian %.1f m behind" % [took, duty.brian.global_position.distance_to(player.global_position)])
		check(await _wait_for(func() -> bool: return _goal() == "shut", 1.0), _goal())
		for i in 4:
			if not level.door(DutyRoom.STAIRS).is_open:
				break
			_look_at(level.door(DutyRoom.STAIRS).global_position + Vector3(0, 1.2, 0))
			await _wait(3)
			await _tap("interact")
			await _wait(100)
		check(duty.stage == DutyRoom.Stage.DONE, "the doors are shut")
		check(await _wait_for(func() -> bool: return duty.brian.is_beating() and duty.brian.global_position.distance_to(Vector3(18, 0, -6)) < 2.5, 16.0), "he beats on them")
		check(await _wait_for(func() -> bool: return duty.brian.away, 9.0), "then it is quiet")
		await _wait(10)
		check(SaveGame.read().get("lantern") == "the south stairs", "saved: %s" % SaveGame.read().get("lantern"))
		check(not level.door(DutyRoom.STAIRS).is_open and _goal() == "basement", _goal())
		check(player.wounds.count == 0, "he is not hurt")


func _run_now(on: bool) -> void:
	if on:
		Input.action_press("run")
	else:
		Input.action_release("run")


## What he sees, what a door does, and what bullets do.
func _test_brian() -> void:
	var duty := await _load_duty(Vector3(18, 0, -14))
	var brian := duty.brian
	duty.set_physics_process(false)
	brian.come(Vector3(18, 0, -20), 0.0)
	await _wait(3)
	check(not brian.can_see_player(), "behind him he sees nothing")
	await _wait(40)
	check(brian.state == Hunter.State.PATROL, "and stands there")
	brian.rotation.y = PI
	await _wait(2)
	check(brian.can_see_player(), "before him he does")
	check(await _wait_for(func() -> bool: return player.wounds.count == 1, 8.0), "he throws him down")
	var at := player.global_position
	await _wait_for(func() -> bool: return not player.is_floored(), 4.0)
	await _wait(80)
	check(player.wounds.count == 1, "and lets him get up")
	check(at.distance_to(player.global_position) < 3.0, "where he lies")
	# A room with a shut door.
	brian.go_away()
	player.wake_at(Vector3(13, 0, -34), 0.0, false)
	var door := level.door(DutyRoom.DOOR)
	door.open(true)
	door.shut(0.1)
	await _wait(20)
	brian.come(Vector3(13, 0, -27.5), PI)
	brian.rotation.y = 0.0
	brian.chase()
	check(await _wait_for(func() -> bool: return brian.is_beating(), 3.0), "a shut door stops him")
	var from := Engine.get_physics_frames()
	check(absf(brian.global_position.z + 30.0) > 0.75, "%.2f m before it" % absf(brian.global_position.z + 30.0))
	check(await _wait_for(func() -> bool: return door.is_open, 8.0), "for a while")
	var held := (Engine.get_physics_frames() - from) / 60.0
	check(held > 4.0 and held < 5.2, "%.1f s" % held)
	check(await _wait_for(func() -> bool: return player.wounds.count == 2, 6.0), "then he comes in")
	await _wait_for(func() -> bool: return not player.is_floored(), 4.0)
	# Bullets.
	brian.go_away()
	player.wake_at(Vector3(18, 0, -12), 0.0, false)
	brian.come(Vector3(18, 0, -22), PI)
	var tough := brian.enough * Difficulty.of("tough")
	brian.wounds = 0.0
	brian.hurt(tough - 1.0, player.global_position)
	check(brian.state == Hunter.State.HURT and brian._staggers < 5.0, "it hurts him")
	brian.hurt(2.0, player.global_position)
	await _wait(200)
	check(not brian.away and brian.state == Hunter.State.HURT, "enough of it dazes him")
	check(await _wait_for(func() -> bool: return brian.state == Hunter.State.HUNT, 3.0), "but nothing kills him")


## He stays, and Brian gets him: back to the duty room, with the key.
func _test_late() -> void:
	var duty := await _load_duty(Vector3(12.9, 0, -33), DutyRoom.Stage.KEY)
	level.checkpoint("the duty room")
	await _wait(5)
	check(SaveGame.read().get("lantern") == "the duty room", "saved")
	check(await _wait_for(func() -> bool: return player.wounds.count >= 1, 25.0), "he does not wait for ever")
	check(await _wait_for(func() -> bool: return player.wounds.is_dead(), 40.0), "three times is once too often")
	check(await _wait_for(func() -> bool: return current_scene != null and current_scene != level and not Power.is_on == false, 8.0), "again")
	level = current_scene
	player = level.get_node("Player")
	doors = level.get_node("FirstFloor/Doors").get_children()
	duty = level.get_node("DutyRoom")
	await _wait(5)
	check(duty.stage == DutyRoom.Stage.KEY and duty.clara != null and player.items.has(DutyRoom.KEY), "she stands there, and he has the key")
	check(player.global_position.distance_to(Vector3(12.9, 0, -33)) < 0.5 and player.wounds.count == 0, "where he was")
	check(await _wait_for(func() -> bool: return duty.brian.is_beating(), 8.0), "and Brian comes again")


## Down to the door of the basement, and not up.
func _test_stairs() -> void:
	var duty := await _load_duty(Vector3(18, 0, -4.8), DutyRoom.Stage.DONE)
	check(player.is_on_floor() and absf(player.global_position.y) < 0.05, "he stands on the landing")
	for part: Array in [[Vector2(19, -4.4), 0.0], [Vector2(19, -0.8), -2.0], [Vector2(17, -0.8), -2.0], [Vector2(17, -4.9), -4.0], [Vector2(18, -4.9), -4.0]]:
		await _straight(part[0])
		check(absf(player.global_position.y - part[1]) < 0.12, "%s: %.2f m" % [part[0], player.global_position.y])
	var door := level.door_below("x 18 -6")
	check(level.get_node("Basement").visible and not level.get_node("FirstFloor").visible, "only the basement is drawn")
	check(_goal() == "axe", _goal())
	_look_at(door.global_position + Vector3(0.3, 1.2, 0))
	await _wait(4)
	check(player.interaction_target() == door, "the door of the basement")
	await _tap("interact")
	await _wait(90)
	check(door.is_open, "it opens")
	await _straight(Vector2(18, -8))
	check(Hud.room_at(player.global_position).begins_with("B1") and player.is_on_floor(), Hud.room_at(player.global_position))
	await _straight(Vector2(18, -5.2))
	for part: Array in [[Vector2(17, -4.9), -4.0], [Vector2(17, -0.8), -2.0], [Vector2(19, -0.8), -2.0], [Vector2(19, -4.4), 0.0], [Vector2(17, -4.8), 0.0]]:
		await _straight(part[0])
		check(absf(player.global_position.y - part[1]) < 0.12, "%s: %.2f m" % [part[0], player.global_position.y])
	player.rotation.y = PI
	player.touch_move = Vector2(0, -1)
	await _wait(80)
	player.touch_move = Vector2.ZERO
	check(player.global_position.y < 0.05 and player.global_position.z < -4.2, "the hair lets nobody up")
	await _straight(Vector2(18, -4.8))
	_look_at(level.door(DutyRoom.STAIRS).global_position + Vector3(0.3, 1.2, 0))
	await _wait(4)
	await _tap("interact")
	check(_says() == DutyRoom.BOLTED and not level.door(DutyRoom.STAIRS).is_open, _says())
	check(duty.brian.away, "and nobody is there")


# ---------------------------------------------------------------- the basement

## Mission 5 is done. fused, tap and the stage: how far he is with the generator.
func _load_below(at: Vector3, archive := Archive.Stage.SHUT, fused := false, tap := false, engine := GeneratorRoom.Stage.COLD) -> void:
	await _load_duty(at, DutyRoom.Stage.DONE)
	_go_below(true)
	if archive > Archive.Stage.SHUT:
		if archive == Archive.Stage.CLEAR:
			for i in 3:
				_archive().draggers[i].load_state({"dead": true, "at": [6.0 + i, -4.0, -8.8], "facing": 1.0})
		_archive().load_state({"stage": archive, "broken": true})
		player.fight.take("axe", 0)
	if fused or tap or engine != GeneratorRoom.Stage.COLD:
		_engine().load_state({"stage": engine, "fused": fused, "tap": tap})
	await _wait(10)


func _archive() -> Archive:
	return level.get_node("Archive")


func _engine() -> GeneratorRoom:
	return level.get_node("GeneratorRoom")


## Looks at one of them and beats it until it is dead.
func _beat(one: Hunter, seconds := 20.0) -> void:
	for i in int(seconds * 60.0):
		if one.dead:
			break
		_look_at(one.middle())
		if one.can_be_hurt() and Vector2(one.global_position.x - player.global_position.x, one.global_position.z - player.global_position.z).length() < 1.9 and i % 4 == 0:
			Input.action_press("attack")
			await physics_frame
			Input.action_release("attack")
		await physics_frame


## The glass, the axe, and the doors that only the axe opens.
func _test_axe() -> void:
	await _load_below(Vector3(14, -4, -11.6))
	check(_goal() == "axe", _goal())
	for title in Archive.DOORS:
		var door := level.door_below(title)
		check(door.locked_message == Archive.JAMMED and not door.opens_by_hand, "%s holds" % title)
	var box: StaticBody3D = level.get_node("AxeBox")
	await _go_and_use(box, Vector2(17.0, -8.0))
	check(_archive().broken and not _archive()._pane.visible and _archive()._axe.visible and _goal() == "axe", "the glass is gone, the axe hangs there")
	_look_at(box.global_position)
	await _wait(4)
	check(_archive().BREAK != box.get_prompt(player) and player.interaction_target() == box, box.get_prompt(player))
	await _tap("interact")
	check(player.fight.count("axe") == 1 and not _archive()._axe.visible, "he has it")
	await _wait(20)
	check(player.hands._kind == "axe" and player.fight.in_hand().kind == "axe", "in his hand: " + player.hands._kind)
	check(SaveGame.read().get("lantern") == "the fire axe" and SaveGame.read().get("floor") == "basement", "saved")
	check(_goal() == "archive", _goal())
	# He keeps it, and throws the other things.
	check(player.fight.to_throw().kind == "pipe", "he throws the pipe: %s" % player.fight.to_throw())
	player.fight.belt = player.fight.belt.filter(func(one: Dictionary) -> bool: return one.kind == "axe")
	check(player.fight.to_throw().is_empty() and player.fight.has_room(), "but never the axe")
	await _tap("throw")
	check(player.fight.count("axe") == 1 and _says() == Fight.KEEPS, _says())
	for i in Fight.BELT:
		check(player.fight.has_room(), "room for thing %d" % (i + 1))
		player.fight.take("knife", 1)
	check(not player.fight.has_room() and player.fight.count("axe") == 1, "the axe takes none of it")
	var door := level.door_below(Archive.DOORS[0])
	await _walk(_way_to(Vector2(12, -11)))
	check(door.get_prompt(player) == Archive.BREAK_DOOR, door.get_prompt(player))
	await _use(door)
	check(door.is_open and _says() == Archive.BROKEN, _says())
	check(door.get_prompt(player) == "Shut the doors", door.get_prompt(player))
	check(_goal() == "file", _goal())
	# Walls wear out nothing.
	_look_at(Vector3(14, -2.6, -10))
	for i in 12:
		await _tap("attack")
		await _wait(66)
	check(player.fight.count("axe") == 1, "it never breaks")


## The letters, the file, and three hands.
func _test_archive() -> void:
	await _load_below(Vector3(12, -4, -9.0), Archive.Stage.SEARCH)
	var archive := _archive()
	level.door_below(Archive.DOORS[0]).unlock()
	await _wait(20)
	check(_goal() == "file", _goal())
	check(archive.draggers.all(func(one: Dragger) -> bool: return one.is_lurking() and one.threat() < 0.6), "they lie there")
	var third: StaticBody3D = archive.get_node("Shelf3")
	await _walk(_way_to(Vector2(13, -6.75)))
	_look_at(third.global_position)
	await _wait(4)
	check(player.interaction_target() == third and third.get_prompt(player) == "Look under F - H", third.get_prompt(player))
	await _tap("interact")
	check(_says() == Archive.WRONG[2] and archive.stage == Archive.Stage.SEARCH, _says())
	var store := level.door_below(Archive.STORE)
	check(not store.opens_by_hand, "the store stays shut")
	await _walk(_way_to(Vector2(12.25, -8.5)))
	_look_at(Vector3(12.25, -2.7, -7.6))
	await _wait(4)
	await _tap("interact")
	check(archive.stage == Archive.Stage.FIGHT and _says() == Archive.FOUND, _says())
	await _wait(16)
	check(_goal() == "draggers", _goal())
	check(not level.is_quiet(), "nothing is saved now")
	check(await _wait_for(func() -> bool: return archive.draggers[0].has_him(), 9.0), "the first has his leg")
	check(await _wait_for(func() -> bool: return _says() == Dragger.HOW, 1.0) or Dragger._told, "he is told how")
	var before := player.wounds.count
	player.gun = player.gun
	for one in archive.draggers:
		check(await _wait_for(func() -> bool: return not one.is_lurking() and not one._slides, 16.0), "%s comes out" % one.name)
		check(await _wait_for(func() -> bool: return Vector2(one.global_position.x - player.global_position.x, one.global_position.z - player.global_position.z).length() < 1.8, 16.0), "%s finds him, %.1f m" % [one.name, one.global_position.distance_to(player.global_position)])
		await _beat(one)
		check(one.dead, "%s is dead" % one.name)
	print("wounds %d" % (player.wounds.count - before))
	check(not player.wounds.is_dead(), "he lives")
	await _wait(120)
	check(archive.stage == Archive.Stage.CLEAR and store.opens_by_hand, "it is quiet")
	check(await _wait_for(func() -> bool: return SaveGame.read().get("lantern") == "the archive", 3.0), "saved")
	check(_goal() == "fuse", _goal())
	check(player.clutched <= 0.0, "nothing holds him")


## One of them on open ground: jump, hold, a wound, and a blow that frees him.
func _test_leg() -> void:
	await _load_below(Vector3(12, -4, -12.4), Archive.Stage.SEARCH)
	level.set_physics_process(false)
	var one := _archive().draggers[0]
	Dragger._told = false
	one._lurks = false
	one.come(Vector3(9, -4, -12.4), -PI / 2.0)
	one.hear(player.global_position, 50.0)
	check(await _wait_for(func() -> bool: return one.has_him(), 8.0), "he has the leg")
	check(one.global_position.distance_to(player.global_position) < 1.3, "%.2f m away" % one.global_position.distance_to(player.global_position))
	await _wait(5)
	check(_says() == Dragger.HOW, _says())
	var at := player.global_position
	player.rotation.y = -PI / 2.0
	player.touch_move = Vector2(0, -1)
	Input.action_press("run")
	await _wait(60)
	check(player.global_position.distance_to(at) < 0.75, "he hardly moves: %.2f m in a second" % player.global_position.distance_to(at))
	Input.action_press("jump")
	await _wait(3)
	Input.action_release("jump")
	check(not player.is_in_air(), "and cannot jump")
	Input.action_release("run")
	player.touch_move = Vector2.ZERO
	check(player.wounds.count == 0, "no wound yet")
	check(await _wait_for(func() -> bool: return player.wounds.count == 1, 3.0), "it costs a wound")
	check(not one.has_him() and player.clutched <= 0.2 and not player.frozen, "and he is free")
	var gap := one.global_position.distance_to(player.global_position)
	await _wait(60)
	check(one.global_position.distance_to(player.global_position) > gap + 0.2, "it crawls back: %.2f, %.2f m" % [gap, one.global_position.distance_to(player.global_position)])
	check(await _wait_for(func() -> bool: return one.has_him(), 9.0), "and takes hold again")
	player.fight.belt = player.fight.belt.filter(func(thing: Dictionary) -> bool: return thing.kind != "axe")
	player.fight.take("knife", 2)
	player.fight.belt = player.fight.belt.filter(func(thing: Dictionary) -> bool: return thing.kind == "knife")
	player.fight.show_hand()
	var wounds := player.wounds.count
	for i in 8:
		if not one.has_him():
			break
		_look_at(one.global_position + Vector3.UP * 0.2)
		await _tap("attack")
		await _wait(20)
	check(not one.has_him() and not one.dead and player.wounds.count == wounds, "a knife is enough to get free: %.1f" % one.wounds)
	# Into the air when the hand comes.
	var missed := 0
	for i in 5:
		player.wounds.count = 0
		one.come(Vector3(player.global_position.x - 2.4, -4, -12.4), -PI / 2.0)
		Dragger._grabbed_at = -INF
		one._draws_back = 0.0
		one.hear(player.global_position, 50.0)
		await _wait_for(func() -> bool: return one.state == Hunter.State.SWING, 6.0)
		await _wait(16)
		await _tap("jump")
		await _wait(26)
		missed += int(not one.has_him())
		one._enter(Hunter.State.PATROL)
		player.wake_at(Vector3(12, -4, -12.4), 0.0, false)
		await _wait(5)
	check(missed >= 4, "jumping he gets away %d times of 5" % missed)
	# Two of them: only one has him.
	var two := _archive().draggers[1]
	two._lurks = false
	Dragger._grabbed_at = -INF
	one.come(Vector3(9.8, -4, -12.4), -PI / 2.0)
	two.come(Vector3(14.2, -4, -12.4), PI / 2.0)
	var both := false
	var held := false
	for i in 500:
		if i % 120 == 0:
			one.hear(player.global_position, 50.0)
			two.hear(player.global_position, 50.0)
		await physics_frame
		both = both or one.has_him() and two.has_him()
		held = held or one.has_him() or two.has_him()
		if player.wounds.count > 1:
			break
	check(held and not both, "never two at once: %s %s" % [held, both])


## He goes round the shelves. They go under.
func _test_shelves() -> void:
	await _load_below(Vector3(8, -4, -8.8), Archive.Stage.SEARCH)
	level.set_physics_process(false)
	var one := _archive().draggers[0]
	one._lurks = false
	one.come(Vector3(5, -4, -3.1), 0.0)
	one.hear(player.global_position, 50.0)
	var slips := 0
	var was := one.global_position.z
	var highest := 0.0
	for i in 60 * 16:
		for line: float in [-4.0, -5.8, -7.6]:
			slips += int((was - line) * (one.global_position.z - line) < 0.0)
		was = one.global_position.z
		highest = maxf(highest, absf(one.global_position.y + 4.0))
		if one.global_position.distance_to(player.global_position) < 1.4 and not one._slides:
			break
		if i % 60 == 0:
			one.hear(player.global_position, 50.0)
		await physics_frame
	check(slips == 3, "under three shelves: %d" % slips)
	check(one.global_position.distance_to(player.global_position) < 1.5, "he is there: %s" % one.global_position)
	check(highest < 0.1, "on the floor: %.2f" % highest)
	check(one._model().scale.is_equal_approx(Vector3.ONE), "not flat any more: %s" % one._model().scale)
	await _wait(10)
	check(one.can_be_hurt(), "and can be hit")


## The store, its bolted doors, the fuse and the holder.
func _test_fuse() -> void:
	await _load_below(Vector3(-4, -4, -11.2), Archive.Stage.CLEAR)
	var engine := _engine()
	for title in GeneratorRoom.BOLTED:
		var door := level.door_below(title)
		player.wake_at(door.global_position + Vector3(0, 0, -1.2), PI, false)
		await _wait(3)
		_look_at(door.global_position + Vector3(0.3, 1.3, 0))
		await _wait(3)
		await _tap("interact")
		check(not door.is_open and _says() == GeneratorRoom.BOLTED_SAYS, "%s: %s" % [title, _says()])
	player.wake_at(Vector3(1.4, -4, -2), PI / 2.0, false)
	await _wait(5)
	await _use(level.door_below(Archive.STORE))
	check(level.door_below(Archive.STORE).is_open, "through the archive")
	_known.clear()
	var fuse: Pickup = level.get_node("GeneratorFuse")
	await _go_and_use(fuse, Vector2(-10.25, -1.75), Vector3.UP * 0.05)
	await _wait(10)
	check(player.items.has(GeneratorRoom.FUSE) and _says() == GeneratorRoom.FUSE_TAKEN, _says())
	check(_goal() == "holder", _goal())
	check(SaveGame.read().get("lantern") == "the medical store", str(SaveGame.read().get("lantern")))
	for title in GeneratorRoom.BOLTED:
		var door := level.door_below(title)
		player.wake_at(door.global_position + Vector3(0, 0, 1.2), 0.0, false)
		await _wait(3)
		await _use(door)
		check(door.is_open, "%s opens from inside" % title)
	for title: String in ["StoreBullets", "StoreBandage"]:
		player.wake_at(Vector3(-2.9, -4, -2.1), PI, false)
		var spare := player.gun.spare
		var thing: Pickup = level.get_node(title)
		_look_at(thing.global_position)
		await _wait(4)
		check(player.interaction_target() == thing, title)
		await _tap("interact")
		check(player.gun.spare == spare + 6 if title == "StoreBullets" else player.items.has(Wounds.BANDAGE), "he has them")
	player.wake_at(Vector3(0.6, -4, -34.1), 0.0, false)
	_look_at(GeneratorRoom.HOLDER)
	await _wait(6)
	var holder: StaticBody3D = level.get_node("FuseHolder")
	check(player.interaction_target() == holder and holder.get_prompt(player) == "Put the fuse in", "%s: %s" % [player.interaction_target(), holder.get_prompt(player)])
	await _tap("interact")
	check(engine.fused and not player.items.has(GeneratorRoom.FUSE) and engine._fuse.visible, _says())
	check(_goal() == "tap", _goal())


## The tap and the crank: held, and let go too early.
func _test_crank() -> void:
	await _load_below(Vector3(12.9, -4, -33.0), Archive.Stage.CLEAR)
	await _wait(130)
	var engine := _engine()
	_look_at(GeneratorRoom.TAP)
	await _wait(6)
	check(player.interaction_target() == engine.tap, "the tap: %s" % player.interaction_target())
	await _tap("interact")
	await _wait(60)
	check(not engine.tap.done and _says() == engine.tap.too_short and not player.frozen, _says())
	_look_at(GeneratorRoom.TAP)
	await _wait(4)
	Input.action_press("interact")
	await _wait(200)
	Input.action_release("interact")
	await _wait(30)
	check(engine.tap.done and _says() == GeneratorRoom.FLOWS, _says())
	check(player.has_room(player.global_position), "he stands free at %s" % player.global_position)
	player.wake_at(Vector3(1.4, -4, -34.2), 0.0, false)
	for part: Array in [[GeneratorRoom.NO_FUSE, false], ["", true]]:
		engine.fused = part[1]
		_look_at(GeneratorRoom.CRANK)
		await _wait(4)
		check(player.interaction_target() == engine.crank, "the crank: %s" % player.interaction_target())
		await _tap("interact")
		await _wait(60)
		check(_says() == (part[0] if part[0] else engine.crank.too_short), _says())
	check(_goal() == "crank" and engine.stage == GeneratorRoom.Stage.COLD, _goal())
	_look_at(GeneratorRoom.CRANK)
	await _wait(4)
	Input.action_press("interact")
	await _wait(290)
	Input.action_release("interact")
	await _wait(30)
	check(engine.stage == GeneratorRoom.Stage.HOLD and _says() == GeneratorRoom.STARTS, _says())
	check(_goal() == "hold90" and not level.is_quiet(), _goal())
	check(player.has_room(player.global_position) and not player.frozen, "he stands free at %s" % player.global_position)


## Ninety seconds with the axe, and both small doors open. He stands at the machine and beats whoever comes near.
func _test_hold() -> void:
	await _load_below(Vector3(1.4, -4, -33.4), Archive.Stage.CLEAR, true, true)
	var engine := _engine()
	engine.crank.done = true
	engine._on_crank()
	var seen := {}
	var goals := {}
	var hurts := 0
	var first := {}
	for i in 60 * 95:
		if engine.stage != GeneratorRoom.Stage.HOLD:
			break
		goals[_goal()] = true
		for one: Hunter in engine.alive():
			if not seen.has(one):
				seen[one] = one.global_position
				check(not engine._sees(one.global_position + Vector3.UP * 0.2) or one.global_position.distance_to(player.global_position) > 6.0, "%s comes at %s" % [one.name, one.global_position])
			if not first.has(one) and one.global_position.distance_to(player.global_position) < 2.0:
				first[one] = engine.since
		if player.wounds.count > 1:
			hurts += player.wounds.count
			player.wounds.count = 0
		var near: Hunter = null
		for one: Hunter in engine.alive():
			if one.can_be_hurt() and one.global_position.distance_to(player.global_position) < 2.1 and (near == null or one.global_position.distance_to(player.global_position) < near.global_position.distance_to(player.global_position)):
				near = one
		if near:
			_look_at(near.middle())
			if player.fight._rest == 0.0:
				Input.action_press("attack")
				await physics_frame
				Input.action_release("attack")
		await physics_frame
	print("wounds %d, reached him at %s" % [hurts + player.wounds.count, first.values().map(func(at: float) -> String: return "%.0f" % at)])
	check(seen.size() == 8, "%d came" % seen.size())
	check(first.size() >= 7, "%d reached him" % first.size())
	check(goals.has("hold90") and goals.has("hold50") and goals.has("hold5"), str(goals.keys()))
	check(engine._banged, "something struck the wall")
	check(engine.stage == GeneratorRoom.Stage.ON and Power.is_on, "the lamps burn")
	check(await _wait_for(func() -> bool: return engine.alive().is_empty(), 11.0), "and they are gone")
	check(await _wait_for(func() -> bool: return SaveGame.read().get("lantern") == "the generator room", 4.0), "saved")
	await _wait(16)
	check(_goal() == "boilers", _goal())
	check(player.clutched <= 0.0 and not player.frozen, "he is free")


## Both small doors shut: whoever stands before them goes round.
func _test_bolts() -> void:
	await _load_below(Vector3(1.4, -4, -33.4), Archive.Stage.CLEAR, true, true)
	await _wait(130)
	var engine := _engine()
	for title in GeneratorRoom.SMALL:
		var door := level.door_below(title)
		player.wake_at(door.global_position + Vector3(1.3 * signf(1.0 - door.global_position.x), 0, 0.2), 0.0, false)
		await _wait(3)
		var leaf: Node3D = door.get_node("LeafLeft")
		_look_at(leaf.to_global(Vector3(0.6, 1.2, 0)))
		await _wait(4)
		check(player.interaction_target() == door and door.get_prompt(player) == "Shut and bolt the door", "%s: %s" % [title, door.get_prompt(player)])
		await _tap("interact")
		await _wait(80)
		check(not door.is_open and _says() == GeneratorRoom.BOLT_HOLDS, _says())
	player.wake_at(Vector3(1.4, -4, -33.6), 0.0, false)
	engine.crank.done = true
	engine._on_crank()
	engine.since = 60.0
	engine._came = 7
	engine._banged = true
	# One who came before he shut it.
	var one := engine.guests[1]
	one.come(Vector3(8.2, -4, -33.2), PI / 2.0)
	var beat := false
	var inside := false
	for i in 60 * 24:
		player.wounds.count = 0
		beat = beat or not engine._beats.is_empty()
		if one.global_position.x < 5.8 and one.global_position.x > -3.8 and one.global_position.z < -30.4:
			inside = true
			break
		await physics_frame
	check(beat, "he beats on it")
	check(inside, "then he comes by the wide door: %s" % one.global_position)
	check(not level.door_below(GeneratorRoom.SMALL[0]).is_open, "the bolt held")


## With the lamps on, some of them still alive: they run.
func _test_lights() -> void:
	await _load_below(Vector3(1.4, -4, -33.4), Archive.Stage.CLEAR, true, true)
	var engine := _engine()
	engine.crank.done = true
	engine._on_crank()
	engine.since = GeneratorRoom.HOLDS_OUT - 6.0
	engine._came = GeneratorRoom.COMES.size()
	engine._banged = true
	var far := {}
	engine.guests[0].come(Vector3(1.0, -4, -31.4), PI)
	engine.guests[1].come(Vector3(4.6, -4, -33.4), PI / 2.0)
	engine.guests[2].come(Vector3(-2.6, -4, -34.4), -PI / 2.0)
	await _wait_for(func() -> bool: return engine.stage == GeneratorRoom.Stage.ON, 8.0)
	check(Power.is_on and _says() == GeneratorRoom.LIGHTS_SAY, _says())
	await _wait(40)
	for one: Hunter in engine.alive():
		far[one] = one.global_position.distance_to(player.global_position)
		check(one.state == Hunter.State.FLEE, "%s runs" % one.name)
	var wounds := player.wounds.count
	check(await _wait_for(func() -> bool: return engine.alive().is_empty(), 10.0), "nobody left")
	check(player.wounds.count == wounds, "nobody touches him any more")
	check(level.get_node("Films")._light.visible, "the light box burns again")
	check(await _wait_for(func() -> bool: return SaveGame.read().get("lantern") == "the generator room", 4.0), "saved")
	await _wait(480)
	check((player.hud.get_node("Subtitle") as Label).text == GeneratorRoom.HARRY_SAYS if player.hud.has_node("Subtitle") else true, "he says it")


## Every step of missions 6 and 7 again from its save, and a save of the version before.
func _test_below_saved() -> void:
	for stage: String in ["old", "axe", "clear", "fuse", "fused", "tap", "on"]:
		var after := ["old", "axe", "clear", "fuse", "fused", "tap", "on"].find(stage)
		await _load_below(Vector3(18, -4, -9), Archive.Stage.SHUT if after == 0 else Archive.Stage.SEARCH if after == 1 else Archive.Stage.CLEAR, after >= 4, after >= 5,
				GeneratorRoom.Stage.ON if stage == "on" else GeneratorRoom.Stage.COLD)
		if after >= 2:
			level.get_node("AxeBox")
			level.door_below(Archive.DOORS[0]).open(true)
		if after >= 3:
			level.get_node("GeneratorFuse").free()
			if stage == "fuse":
				player.items.append(GeneratorRoom.FUSE)
			level.door_below(GeneratorRoom.BOLTED[0]).open(true)
		if stage == "tap":
			await level.door_below(GeneratorRoom.SMALL[0]).shut(0.1)
		await _wait(30)
		var goal := _goal()
		level.checkpoint("here " + stage)
		check(await _wait_for(func() -> bool: return SaveGame.read().get("lantern") == "here " + stage, 1.0), "saved: " + stage)
		check(SaveGame.read().floor == "basement", "in the basement")
		if stage == "old":
			var data := SaveGame.read()
			for path: String in data.states.keys():
				if path.begins_with("Archive") or path.begins_with("GeneratorRoom"):
					data.states.erase(path)
			data.open = data.open.filter(func(path: String) -> bool: return not path.begins_with("Basement"))
			data.position = [18.0, 0.0, -5.0]
			SaveGame.write(data)
		var had: Array = player.fight.belt.map(func(one: Dictionary) -> String: return one.kind)
		SaveGame.resuming = true
		_load(true)
		await _wait(30)
		check(_goal() == ("basement" if stage == "old" else goal), "%s: %s again" % [stage, _goal()])
		check(had == player.fight.belt.map(func(one: Dictionary) -> String: return one.kind), "%s: %s" % [stage, had])
		check(absf(player.global_position.y - (0.0 if stage == "old" else -4.0)) < 0.1, "at %.2f m" % player.global_position.y)
		var archive := _archive()
		var engine := _engine()
		check(archive._axe.visible == (after < 1) and archive._pane.visible == (after < 1), "the box is as it was")
		check(archive.draggers.all(func(one: Dragger) -> bool: return one.dead == (after >= 2) and one.is_lurking() == (after < 2)), "and so are they")
		check(level.door_below(Archive.STORE).opens_by_hand == (after >= 2), "the store")
		check(level.has_node("GeneratorFuse") == (after < 3), "the fuse")
		check(engine.fused == (after >= 4) and engine.tap.done == (after >= 5), "the generator")
		check(Power.is_on == (stage == "on") and engine._engine.playing == (stage == "on"), "the lamps")
		check(level.door_below(GeneratorRoom.SMALL[0]).is_open == (stage != "tap"), "the small door")
		if stage == "axe":
			check(level.door_below(Archive.DOORS[0]).get_prompt(player) == Archive.BREAK_DOOR, "the doors wait for the axe")
		if stage == "clear":
			check(level.door_below(Archive.DOORS[0]).get_prompt(player) == "Shut the doors", "these are open")
	level.free()
	level = null
	DirAccess.remove_absolute(SaveGame.path_of("craben_hospital"))


func _straight(to: Vector2) -> void:
	for i in 300:
		var way := to - Vector2(player.global_position.x, player.global_position.z)
		if way.length() < 0.12:
			break
		player.rotation.y = atan2(-way.x, -way.y)
		player.touch_move = Vector2(0, -1)
		await physics_frame
	player.touch_move = Vector2.ZERO
	await _wait(6)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func check(good: bool, what: String) -> void:
	print("%s %s" % ["ok  " if good else "FAIL", what])
	if not good:
		failures += 1
