extends SceneTree
## Missions 8 to 15 of Craben Hospital.
##   godot --headless --path . --fixed-fps 60 -s tests/craben_late.gd -- steam
##   (parts: stands, steam, valves, kettle, orderly, brian, cold, doc, held, narrow, visit, cups, fire, nursery, beds, icu, paddles, bar,
##   curtains, bella, serum, spin, saved, old_save, ways)

const LEVEL := "res://scenes/craben/craben.tscn"
const PARTS := ["stands", "steam", "valves", "kettle", "orderly", "brian", "cold", "doc", "held", "narrow", "visit", "cups", "fire", "nursery", "beds",
		"icu", "paddles", "bar", "curtains", "bella", "serum", "spin", "saved", "old_save", "ways"]


var level: Craben
var player: Player
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://craben_late_%d.json" % OS.get_process_id()
	SaveGame.erase()
	# What a run that was stopped has left under the same number.
	for map_id: String in ["craben_hospital", "bagakay"]:
		if FileAccess.file_exists(SaveGame.path_of(map_id)):
			DirAccess.remove_absolute(SaveGame.path_of(map_id))
	_run()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(_all()):
		await call("_test_" + part)
	check(true, "ran to the end")
	SaveGame.back_to_main()
	SaveGame.erase()
	if FileAccess.file_exists(SaveGame.path_of("craben_hospital")):
		DirAccess.remove_absolute(SaveGame.path_of("craben_hospital"))
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _all() -> Array:
	return PARTS


func check(good: bool, what: String) -> void:
	print(("ok   " if good else "FAIL ") + what)
	if not good:
		failures += 1


## Everything before this mission is done, and he stands there.
func _load(mission: int, at: Vector3, facing := 0.0) -> void:
	if level:
		level.free()
	level = load(LEVEL).instantiate()
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	await _wait(3)
	level.give_light()
	level.has_read = true
	level.doctor.load_state({"dead": true, "at": [26.0, 0.0, -14.0], "facing": 0.0})
	player.fight.take("axe", 0)
	player.items.append_array([Craben.KEY, DutyRoom.KEY])
	level.get_node("Films").load_state({"stage": CrabenFilms.Stage.DONE})
	level.get_node("GuardRoom").load_state({"stage": GuardRoom.Stage.CLEAR, "read": true, "gun": [6, 90]})
	level.get_node("DutyRoom").load_state({"stage": DutyRoom.Stage.DONE})
	for i in 3:
		level.get_node("Archive").draggers[i].load_state({"dead": true, "at": [6.0 + i, -4.0, -8.8], "facing": 1.0})
	level.get_node("Archive").load_state({"stage": Archive.Stage.CLEAR, "broken": true})
	level.get_node("GeneratorRoom").load_state({"stage": GeneratorRoom.Stage.ON, "fused": true, "tap": true})
	if mission > 8:
		level.part("SteamRoom").load_state({"stage": SteamRoom.Stage.DONE})
	if mission > 9:
		player.items.append(BrianFight.BADGE)
		level.part("BrianFight").load_state({"stage": BrianFight.Stage.DONE, "at": [-24.0, -4.0, -33.0], "facing": 0.0})
	if mission > 10:
		level.part("DocChase").load_state({"stage": DocChase.Stage.DONE})
	if mission > 11:
		player.items.append(Lounge.KEY)
		level.part("Lounge").load_state({"stage": Lounge.Stage.DONE, "name": true, "list": true, "opened": true})
		_bury("Lounge")
	if mission > 12:
		player.items.append(Nursery.KEY)
		level.part("Nursery").load_state({"stage": Nursery.Stage.DONE, "cot": true})
	if mission > 13:
		player.items.append(IntensiveCare.KEY)
		level.part("IntensiveCare").load_state({"stage": IntensiveCare.Stage.DONE, "bar": false})
		_bury("IntensiveCare")
	if mission > 14:
		player.items.append_array(["bell", Recovery.KEY_UP, Recovery.KEY_LAB, Recovery.VIRUS])
		level.part("Recovery").load_state({"stage": Recovery.Stage.DONE, "open": [true, true, true]})
		_bury("Recovery")
	# He cannot die in here: the level would start again.
	level.is_deadly = false
	player.wounds.deadly = false
	player.wake_at(at, facing, false)
	await _wait(12)


func _bury(part: String) -> void:
	for one: Hunter in level.part(part).guests:
		one.load_state({"dead": true, "at": [one.position.x, one.position.y, one.position.z], "facing": 0.0})


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame
	await process_frame


func _wait_for(what: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await physics_frame
	return what.call()


func _says() -> String:
	return (player.hud.get_node("Message") as Label).text


func _goal() -> String:
	await _wait(18)
	return (level.get_node("Goals") as CrabenGoals).step.id


func _look_at(at: Vector3) -> void:
	var way := at - player.head.global_position
	player.rotation.y = atan2(-way.x, -way.z)
	player.head.rotation.x = atan2(way.y, Vector2(way.x, way.z).length())


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)
	await _wait(4)


## Stands there and uses it. The place has to be free.
func _use(thing: Node3D, stand: Vector3, look := Vector3.ZERO) -> void:
	check(player.has_room(stand), "there is room to use %s" % thing.name)
	player.wake_at(stand, 0.0, false)
	await _wait(3)
	_look_at(thing.global_position + look)
	await _wait(4)
	check(player.interaction_target() == thing, "he reaches %s: %s" % [thing.name, player.interaction_target()])
	await _tap("interact")


func _kill(one: Hunter, far := 1.0) -> void:
	for i in 40:
		if one.dead:
			return
		one.hurt(20.0, one.global_position + one.global_basis.z * far)
		await _wait(4)


func _on_floor(one: Hunter) -> bool:
	var map := one.get_world_3d().navigation_map
	return NavigationServer3D.map_get_closest_point(map, one.global_position).distance_to(one.global_position) < 0.62


func _saved(place: String) -> bool:
	return await _wait_for(func() -> bool: return SaveGame.read().get("lantern") == place, 3.0)


# ---------------------------------------------------------------- places

## Whoever waits somewhere stands on free floor, and each place somebody comes from is free.
func _test_stands() -> void:
	await _load(9, Vector3(-18, -4, -8))
	await _wait(30)
	# The ways are made beside the game, in real time. The frames of a test run faster than that.
	var since := Time.get_ticks_msec()
	while NavigationServer3D.map_get_closest_point(player.get_world_3d().navigation_map, Vector3(-18, -4, -8)) == Vector3.ZERO and Time.get_ticks_msec() - since < 20000:
		await _wait(5)
	for title in Craben.PARTS:
		var part: CrabenPart = level.part(title)
		for one: Hunter in part.guests:
			if not one.away and not one is Dragger:
				check(_on_floor(one), "%s/%s stands on free floor at %s" % [title, one.name, one.global_position])
		if "FROM" in part.get_script().get_script_constant_map():
			for at: Vector3 in part.get_script().get_script_constant_map()["FROM"]:
				var near := NavigationServer3D.map_get_closest_point(player.get_world_3d().navigation_map, at)
				check(near.distance_to(at) < 0.62, str(near) + "%s: somebody can come from %s" % [title, at])
	for way: Array in DocChase.WALKS:
		for at: Vector3 in way:
			for up: float in [0.0, 4.0]:
				var here := at + Vector3.UP * up
				check(NavigationServer3D.map_get_closest_point(player.get_world_3d().navigation_map, here).distance_to(here) < 0.62, "Doc walks at %s, near %s" % [here, NavigationServer3D.map_get_closest_point(player.get_world_3d().navigation_map, here)])


# ---------------------------------------------------------------- mission 8

func _test_steam() -> void:
	await _load(8, Vector3(-18, -4, -20))
	var room: SteamRoom = level.part("SteamRoom")
	check(await _goal() == "boilers", "first to the boilers: " + await _goal())
	check(await _wait_for(func() -> bool: return not room._cook.away, 1.0) and room._cook.drinks, "the cook stands in there")
	for title: String in ["x -13 -14", "z -20 -28", "z -20 -32"]:
		check(not level.door_below(title).opens_by_hand and level.door_below(title).get_children().any(func(one: Node) -> bool: return one is Hair), "hair holds " + title)
	player.wake_at(Vector3(-9.0, -4, -31.5), 0.0, false)
	check(await _goal() in ["valves", "cooks"], "the valves: " + await _goal())
	await _use(level.get_node("Valve2"), Vector3(-10.2, -4, -34.1))
	check(room.stage == SteamRoom.Stage.FIGHT, "it begins")
	check(await _goal() == "cooks", await _goal())
	check(await _wait_for(func() -> bool: return room.alive().size() >= 6, 20.0), "they come: %d" % room.alive().size())
	check(not level.is_quiet(), "nothing is saved now")
	for one in room.guests:
		check(_on_floor(one), "%s stands on the floor at %s" % [one.name, one.global_position])
		await _kill(one)
	check(await _wait_for(func() -> bool: return room.stage == SteamRoom.Stage.CLEAR, 8.0), "all of them are dead")
	check(await _saved("the boiler room"), "saved: %s" % SaveGame.read().get("lantern"))
	player.wake_at(Vector3(-10.2, -4, -34.1), 0.0, false)
	await _wait(3)
	_look_at(level.get_node("Valve2").global_position)
	await _wait(4)
	Input.action_press("interact")
	check(await _wait_for(func() -> bool: return room.stage == SteamRoom.Stage.DONE, 6.0), "he opens the right valve")
	Input.action_release("interact")
	await _wait(190)
	for title: String in ["x -13 -14", "z -20 -28", "z -20 -32"]:
		check(level.door_below(title).opens_by_hand and not level.door_below(title).get_children().any(func(one: Node) -> bool: return one is Hair and one._mesh != null and is_instance_valid(one._mesh)), "the hair is gone from " + title)
	check(level.door("x -13 -14").opens_by_hand and level.get_node_or_null("StairsC/Hair/Mesh") == null, "and from the stairs")
	check(await _goal() == "kitchen", await _goal())


## A wrong valve burns him if he stays, and them.
func _test_valves() -> void:
	await _load(8, Vector3(-13.6, -4, -34.0))
	var room: SteamRoom = level.part("SteamRoom")
	room._cook.go_away()
	room.set("stage", SteamRoom.Stage.CLEAR)
	await _use(level.get_node("Valve1"), Vector3(-13.6, -4, -34.0))
	check(_says() == SteamRoom.HISSES, _says())
	var had := player.wounds.count
	check(await _wait_for(func() -> bool: return player.wounds.count > had, 3.0), "who stays is burnt")
	check(not room.right.done, "and the hair stays")
	await _wait(60 * 13)
	player.wake_at(Vector3(-12.0, -4, -31.0), 0.0, false)
	room._on_wrong(0)
	had = player.wounds.count
	var cook: Kettle = room.guests[1]
	cook.come(Vector3(-13.6, -4, -33.0), 0.0)
	check(await _wait_for(func() -> bool: return cook.dead, 4.0), "the steam kills a kettle")
	check(player.wounds.count <= had + 1, "%d wounds" % (player.wounds.count - had))


func _test_kettle() -> void:
	await _load(8, Vector3(-9.0, -4, -28.0))
	var room: SteamRoom = level.part("SteamRoom")
	var cook: Kettle = room.guests[1]
	cook.come(Vector3(-3.0, -4, -28.0), PI / 2.0)
	cook.hear(player.global_position, 100.0)
	check(await _wait_for(func() -> bool: return player.wounds.count > 0, 8.0), "he spits, and hits who stands still")
	# Whoever walks to the side is not hit.
	player.wounds.count = 0
	var spits := 0
	for i in 60 * 12:
		player.touch_move = Vector2(1 if i / 80 % 2 else -1, 0)
		_look_at(cook.middle())
		if cook._threw and cook.state == Hunter.State.SWING and i % 60 == 0:
			spits += 1
		await physics_frame
	player.touch_move = Vector2.ZERO
	check(player.wounds.count <= 2, "stepping aside he takes %d wounds in 12 s" % player.wounds.count)
	# Killed from afar he bursts, and takes another one along.
	var other: Kettle = room.guests[2]
	other.come(cook.global_position + Vector3(1.0, 0, 0.6), 0.0)
	await _kill(cook, 5.0)
	check(await _wait_for(func() -> bool: return other.dead, 3.0), "he bursts, and the other one with him")


func _test_orderly() -> void:
	await _load(13, Vector3(2.0, 4, -34.5))
	var one: Orderly = level.part("IntensiveCare").guests[0]
	var from := one.global_position - one.global_basis.z * 3.0
	one.hurt(5.0, from)
	check(one.wounds == 0.0, "nothing gets through from the front")
	await _wait(5)
	check(one._clang.playing, "it clangs")
	one.hurt(5.0, one.global_position + one.global_basis.z * 2.0)
	check(is_equal_approx(one.wounds, 5.0), "from behind it does: %.1f" % one.wounds)
	check(one.hits_home(one.global_position + one.global_basis.z * 2.0 + Vector3.UP * 1.6, (one.middle() - (one.global_position + one.global_basis.z * 2.0 + Vector3.UP * 1.6)).normalized()), "and there is the light")
	one.shock(4.0)
	await _wait(20)
	var at := one.global_position
	var turned := one.rotation.y
	await _wait(120)
	check(one.global_position.distance_to(at) < 0.05 and absf(one.rotation.y - turned) < 0.05, "the paddles hold him")
	check(await _wait_for(func() -> bool: return one.global_position.distance_to(at) > 0.5 or one.state == Hunter.State.SWING, 8.0), "and then he comes on")
	player.wounds.count = 0
	player.wake_at(one.global_position - one.global_basis.z * 2.5, one.rotation.y + PI, false)
	check(await _wait_for(func() -> bool: return player.wounds.count > 0, 8.0), "he rams")


# ---------------------------------------------------------------- mission 9

func _test_brian() -> void:
	await _load(9, Vector3(-18, -4, -28))
	var fight: BrianFight = level.part("BrianFight")
	var boss := fight.brian
	await _wait(5)
	check(not boss.away and boss.waits, "he is there")
	check(await _goal() == "kitchen", await _goal())
	level.door_below("z -20 -28").open(true)
	check(await _goal() == "stores", await _goal())
	await _use(level.get_node("BottleCrate"), Vector3(-26.4, -4, -23.6), Vector3(0, 0.2, 0)) if player.has_room(Vector3(-28.3, -4, -23.9)) == false else await _use(level.get_node("BottleCrate"), Vector3(-28.3, -4, -23.9), Vector3(0, 0.2, 0))
	check(player.fight.count("bottle") == 1, "a bottle out of the crate")
	# He dodges, and it costs him nothing.
	boss.hurt(5.0, player.global_position)
	await _wait(3)
	check(boss.lost == 0.0 and fight.stage == BrianFight.Stage.FIGHT, "warm he dodges everything")
	check(await _goal() == "brian", await _goal())
	player.wake_at(Vector3(-21.4, -4, -33.0), 0.0, false)
	player.set_physics_process(false)
	for round in 3:
		boss.turn_up(Vector3(-25.0, -4, -31.6), PI)
		boss.chase()
		await _wait(10)
		LooseThings.it.heard(Vector3(-23.4, -3.9, -38.4), Arms.KINDS.bottle.loud)
		check(boss.is_lured(), "it falls in the freezer: he looks up")
		check(await _wait_for(func() -> bool: return Freezer.holds(boss.global_position) and boss._sniffs > 0.0, 10.0), "he goes in, at %s" % boss.global_position)
		check((await _goal()) == "shut_him", await _goal())
		fight.freezer.shut()
		check(await _wait_for(func() -> bool: return boss.is_shut_in(), 1.5), "the door is shut, and he is in there")
		check(await _wait_for(func() -> bool: return boss.cold > 0.0, 7.0) and fight.freezer.is_open, "he beats it open, and is stiff")
		check(boss.hunt_speed < 2.6, "slow: %.1f" % boss.hunt_speed)
		for i in 20:
			if boss.cold <= 0.0 or boss.dead:
				break
			boss.hurt(3.0, player.global_position)
			await _wait(5)
		check(is_equal_approx(boss.lost, boss.most() * (round + 1) / 3.0), "a third of him is gone: %.1f of %.1f" % [boss.lost, boss.most()])
	check(boss.dead, "he is dead")
	player.set_physics_process(true)
	check(await _wait_for(func() -> bool: return level.has_node("NameTag"), 4.0), "his name tag lies there")
	check(await _goal() == "tag", await _goal())
	var tag: Pickup = level.get_node("NameTag")
	tag.interact(player)
	check(player.items.has(BrianFight.BADGE) and await _saved("the food stores"), "saved")
	check(await _goal() == "leave", await _goal())


## By hand: he runs into it after Harry, and the door is shut with INTERACT. And nobody shuts himself in.
func _test_cold() -> void:
	await _load(9, Vector3(-23.4, -4, -34.9))
	var fight: BrianFight = level.part("BrianFight")
	fight.brian.go_away()
	fight.set_physics_process(false)
	await _wait(5)
	_look_at(Vector3(-23.4, -2.9, -36.62))
	await _wait(4)
	check(player.interaction_target() == fight.freezer._handle, "he reaches the door: %s" % player.interaction_target())
	await _tap("interact")
	check(await _wait_for(func() -> bool: return not fight.freezer.is_open, 1.5), "he shuts it")
	await _wait(50)
	check(player.has_room(player.global_position), "and stands free at %s" % player.global_position)
	await _tap("interact")
	check(await _wait_for(func() -> bool: return fight.freezer.is_open, 1.5), "and opens it")
	await _wait(40)
	player.wake_at(Vector3(-23.4, -4, -36.0), 0.0, false)
	player.touch_move = Vector2(0, -1)
	await _wait(35)
	player.touch_move = Vector2.ZERO
	check(Freezer.holds(player.global_position), "he can walk in: %s" % player.global_position)
	fight.freezer.use(player)
	check(fight.freezer.is_open, "but not shut himself in")
	# A real chase through the stores: he does not stick anywhere.
	player.wake_at(Vector3(-28.4, -4, -34.0), 0.0, false)
	fight.brian.settle(Vector3(-22.0, -4, -31.5), 0.0)
	fight.set_physics_process(true)
	fight.brian.hear(player.global_position, 60.0)
	check(await _wait_for(func() -> bool: return player.wounds.count > 0, 12.0), "he gets him between the shelves: he is at %s" % fight.brian.global_position)


# ---------------------------------------------------------------- mission 10

## Harry runs all the way, along the corridors, and shuts the doors.
func _run_along(points: Array) -> bool:
	player.set_physics_process(true)
	Input.action_press("run")
	for to: Vector3 in points:
		var tries := 0
		while Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length() > 0.5:
			tries += 1
			if tries > 60 * 9:
				Input.action_release("run")
				player.touch_move = Vector2.ZERO
				check(false, "he is stuck at %s on the way to %s" % [player.global_position, to])
				return false
			var way := to - player.global_position
			player.rotation.y = atan2(-way.x, -way.z)
			player.head.rotation.x = 0.0
			player.touch_move = Vector2(0, -1)
			await physics_frame
	player.touch_move = Vector2.ZERO
	Input.action_release("run")
	return true


const UP_STAIRS := [Vector3(-13, -4, -15.4)]


func _test_doc() -> void:
	await _load(10, Vector3(-21.6, -4, -27.4))
	var chase: DocChase = level.part("DocChase")
	level.door_below("z -20 -28").open(true)
	check(await _goal() == "leave", await _goal())
	check(chase.doc.away, "nobody is there")
	await _run_along([Vector3(-18.6, -4, -27.6)])
	check(await _wait_for(func() -> bool: return chase.stage == DocChase.Stage.CHASE, 1.0), "the wall breaks")
	check(_says() == DocChase.COMES_SAYS and await _goal() == "doc", _says())
	await _run_along([Vector3(-18, -4, -13.0), Vector3(-14.4, -4, -12.4)])
	check(await _wait_for(func() -> bool: return not chase.doc.is_coming_through(), 3.0), "he is out")
	player.global_position = Vector3(-13.0, player.global_position.y, -12.8)
	await _wait(3)
	_look_at(level.door_below(DocChase.STAIRS).to_global(Vector3(0.4, 1.2, 0)))
	await _wait(3)
	await _tap("interact")
	check(await _wait_for(func() -> bool: return level.door_below(DocChase.STAIRS).is_open, 1.0), "the stairs open")
	var before := chase.doc.global_position
	await _wait(100)
	check(chase.doc.global_position.distance_to(before) > 2.0, "he runs after him, at %s" % chase.doc.global_position)
	# Up there, and the doors.
	player.wake_at(Vector3(-13.0, 4, -15.2), PI, false)
	await _wait(3)
	var up := level.door_up(DocChase.STAIRS)
	_look_at(up.to_global(Vector3(0.4, 1.2, 0)))
	await _wait(4)
	check(up.get_prompt(player) == "Hold the name tag to the slot", up.get_prompt(player))
	await _tap("interact")
	check(await _wait_for(func() -> bool: return up.is_open, 1.0), "the name tag opens it")
	await _run_along([Vector3(-13, 4, -11.4)])
	check(await _goal() == "up", await _goal())
	player.wake_at(Vector3(-13, 4, -12.2), 0.0, false)
	await _wait(3)
	up._shut_by(player)
	check(await _wait_for(func() -> bool: return chase.stage == DocChase.Stage.DONE, 12.0), "and holds: %s" % _says())
	check(chase.doc.away, "he goes")
	check(await _saved("the second floor") and SaveGame.read().get("floor") == "second floor", "saved")
	check(await _goal() == "cups", await _goal())


## He comes up the stairs by himself, and through double doors.
func _test_held() -> void:
	await _load(10, Vector3(-13.0, 4, -11.8))
	var chase: DocChase = level.part("DocChase")
	chase.stage = DocChase.Stage.CHASE
	level.door_below(DocChase.STAIRS).unlock()
	chase.doc.turn_up(Vector3(-13.0, -4, -12.4), 0.0)
	chase.doc.chase()
	level.door_up(DocChase.STAIRS).open(true)
	var high := [-4.0]
	var came := await _wait_for(func() -> bool:
		high[0] = maxf(high[0], chase.doc.global_position.y)
		return player.wounds.count > 0, 25.0)
	check(came, "he is up in time: %.1f, at %s, %s" % [high[0], chase.doc.global_position, Hunter.State.keys()[chase.doc.state]])


## Behind a door with one leaf Harry is safe.
func _test_narrow() -> void:
	await _load(11, Vector3(-12.2, 0, -23.2))
	var chase: DocChase = level.part("DocChase")
	chase.stage = DocChase.Stage.CHASE
	level.door("x -12_2 -26").open(true)
	chase.doc.turn_up(Vector3(-12.2, 0, -28.6), PI)
	chase.doc.chase()
	var most := [-100.0]
	var left := await _wait_for(func() -> bool:
		most[0] = maxf(most[0], chase.doc.global_position.z)
		return chase.stage == DocChase.Stage.DONE, 20.0)
	check(left, "he gives up: %s" % _says())
	check(most[0] < -26.3, "and never came through: %.2f" % most[0])
	check(player.wounds.count == 0, "Harry is well")
	chase.doc.hurt(50.0, player.global_position)
	check(not chase.doc.away and chase.doc.enough > 100.0, "no bullet kills him")


func _test_visit() -> void:
	await _load(12, Vector3(0, 0, -5))
	var chase: DocChase = level.part("DocChase")
	chase._until_walk = 0.1
	check(await _wait_for(func() -> bool: return not chase.doc.away, 25.0), "he walks by")
	check(chase.doc.state == Hunter.State.PATROL, "and does not know about Harry")
	check(await _wait_for(func() -> bool: return chase.doc.away, 60.0), "and is gone again: %s" % chase.doc.global_position)
	check(chase._until_walk > 200.0, "for a long time: %.0f s" % chase._until_walk)


# ---------------------------------------------------------------- mission 11

func _test_cups() -> void:
	await _load(11, Vector3(-18, 4, -32))
	var room: Lounge = level.part("Lounge")
	check(await _goal() == "cups", await _goal())
	for one in room.guests:
		if not one is Kettle:
			check(not one.away and one.drinks, "%s drinks" % one.name)
	# He goes on tiptoe: none of them turns round.
	for i in 5:
		room.guests[i].set_physics_process(false)
	player._set_crouched(true)
	var stands := [Vector3(-25.0, 4, -35.0), Vector3(-26.8, 4, -34.0), Vector3(-27.9, 4, -35.6), Vector3(-26.2, 4, -36.8), Vector3(-25.0, 4, -35.6)]
	for i in 5:
		var cup: Node3D = level.get_node("Cup%d" % (i + 1))
		var stand: Vector3 = stands[i]
		if not player.has_room(stand):
			for turn in 16:
				var other := Vector3(-26.4, 4, -35.4) + Vector3.RIGHT.rotated(Vector3.UP, turn * PI / 8.0) * 1.3
				if player.has_room(other) and Vector2(other.x - cup.global_position.x, other.z - cup.global_position.z).length() < 1.3:
					stand = other
					break
		await _use(cup, stand, Vector3.UP * 0.05)
	check(room.knows_name, "he has seen the full one")
	check(await _goal() == "list", await _goal())
	await _use(level.get_node("LockerList"), Vector3(-21.4, 4, -33.7))
	check(room.knows_list and await _goal() == "locker", await _goal())
	await _use(level.get_node("Locker7"), Vector3(-14.3, 4, -35.24), Vector3.UP * 1.2)
	check(room.opened and player.items.has(Lounge.KEY), "it opens")
	check(LooseThings.it.lying.has("fire1"), "burning bottles")
	await _tap("interact")
	check(await _goal() == "fire", await _goal())


func _test_fire() -> void:
	await _load(11, Vector3(-13.6, 4, -38.6))
	var room: Lounge = level.part("Lounge")
	room.knows_name = true
	room.knows_list = true
	room._open_locker()
	await _wait(5)
	LooseThings.it.lying["fire1"].interact(player)
	await _wait(3)
	check(player.fight.count("fire") == 1 and player.fight.to_throw().kind == "fire", "he has one, and throws it first: %s" % player.fight.to_throw())
	check(await _wait_for(func() -> bool: return room.guests.any(func(one: Hunter) -> bool: return not one.away and one.global_position.distance_to(player.global_position) < 6.5), 40.0), "they find him")
	# Three in a heap.
	for i in 3:
		room.guests[i].come(Vector3(-18.4 + 0.7 * i, 4, -8.0), 0.0)
	room.guests[5].come(Vector3(-17.8, 4, -9.0), 0.0)
	Flames.light(LooseThings.it, player, Vector3(-17.8, 4.02, -8.2))
	await _wait(8)
	for i in 3:
		check(room.guests[i].dead, "%s burns: %.1f" % [room.guests[i].name, room.guests[i].wounds])
	check(await _wait_for(func() -> bool: return room.guests[5].dead, 4.0), "the kettle too")
	for one in room.guests:
		await _kill(one)
	check(await _wait_for(func() -> bool: return room.stage == Lounge.Stage.DONE, 6.0), "all are dead")
	check(await _saved("the doctors' lounge") and await _goal() == "nursery", await _goal())
	# A thrown one lights the place where it breaks.
	player.wake_at(Vector3(-18, 4, -20), 0.0, false)
	player.fight.belt.clear()
	player.fight.take("fire", 1)
	_look_at(Vector3(-18, 4.2, -27))
	Input.action_press("throw")
	await _wait(12)
	Input.action_release("throw")
	check(await _wait_for(func() -> bool: return get_nodes_in_group("flames").size() > 0, 3.0), "it burns where it breaks")
	check(await _wait_for(func() -> bool: return get_nodes_in_group("flames").is_empty(), 6.0), "and goes out")


# ---------------------------------------------------------------- mission 12

func _test_nursery() -> void:
	await _load(12, Vector3(6.4, 4, -11.4))
	var room: Nursery = level.part("Nursery")
	check(await _goal() == "nursery", await _goal())
	var door := level.door_up("x 6_5 -10")
	_look_at(door.to_global(Vector3(0.2, 1.2, 0)))
	await _wait(4)
	await _tap("interact")
	check(await _wait_for(func() -> bool: return door.is_open, 1.0), "the key opens it")
	check(await _goal() == "cots", await _goal())
	await _use(level.get_node("EmptyCot"), Vector3(0.2, 4, -7.3), Vector3.UP * 0.6)
	check(room.seen_cot and await _goal() == "lullaby", await _goal())
	check(not level.door_up(Nursery.DOOR).opens_by_hand, "the nurse has shut herself in")
	var stand := Vector3(5.75, 4, -5.0)
	for title: String in ["star", "moon", "star", "star", "bird"]:
		await _use(level.get_node("Key" + title.capitalize()), stand, Vector3.UP * 0.02)
	check(room.stage == Nursery.Stage.PLAYED, "it plays")
	check(await _wait_for(func() -> bool: return room._song.playing, 2.0) and await _wait_for(func() -> bool: return level.door_up(Nursery.DOOR).is_open, 4.0), "the lullaby, and the door opens")
	check(await _saved("the nursery") and await _goal() == "nurse", await _goal())
	for i in Nursery.TALK.size() + 1:
		await _use(room._nurse, Vector3(11.4, 4, -3.5), Vector3.UP * 1.3)
	check(room.stage == Nursery.Stage.DONE and player.items.has(Nursery.KEY), "she gives him the key")
	check(await _goal() == "icu", await _goal())
	check(get_nodes_in_group("hunters").filter(func(one: Hunter) -> bool: return not one.away and Rect2(-2, -10, 18, 10).has_point(Vector2(one.global_position.x, one.global_position.z)) and one.global_position.y > 3.0).is_empty(), "nobody else is in there")


func _test_beds() -> void:
	await _load(12, Vector3(-9, 4, -5))
	var room: Nursery = level.part("Nursery")
	for one: Dragger in room.guests:
		check(one.is_lurking() and level.is_quiet(), "%s sleeps" % one.name)
		player.wake_at(one.global_position + Vector3(1.4, 0, 0) if player.has_room(one.global_position + Vector3(1.4, 0, 0)) else Vector3(one.global_position.x, 4, -5.2), 0.0, true)
	player.wake_at(Vector3(-11.8, 4, -4.1), 0.0, true)
	await _wait(40)
	check(room.guests[0].is_lurking(), "crouching he gets by at %.1f m" % player.global_position.distance_to(room.guests[0].global_position))
	player.wake_at(Vector3(-11.8, 4, -3.9), 0.0, false)
	await _wait(20)
	check(not room.guests[0].is_lurking(), "standing he does not")
	await _wait(200)
	check(_on_floor(room.guests[0]), "he comes out, to %s" % room.guests[0].global_position)
	await _kill(room.guests[0])
	check(room.guests[0].dead, "and can be killed")


# ---------------------------------------------------------------- mission 13

func _test_icu() -> void:
	await _load(13, Vector3(4, 4, -28))
	var room: IntensiveCare = level.part("IntensiveCare")
	check(await _goal() == "icu", await _goal())
	level.door_up("x 4 -30").open(true)
	await _wait(60)
	check(room.stage == IntensiveCare.Stage.SEARCH, "they do not notice the door")
	player.wake_at(Vector3(7.0, 4, -34.4), 0.0, false)
	LooseThings.it.heard(player.global_position, 60.0)
	check(await _wait_for(func() -> bool: return room.stage == IntensiveCare.Stage.FIGHT, 3.0) and await _goal() == "strong", await _goal())
	var at := [room.guests[0].global_position, room.guests[1].global_position]
	await _wait(240)
	for i in 2:
		check(room.guests[i].global_position.distance_to(at[i]) > 0.8, "%s walks, to %s" % [room.guests[i].name, room.guests[i].global_position])
	await _wait_for(func() -> bool: return room._sent == 2, 40.0)
	check(room.alive().size() == 4, "two more come: %d" % room.alive().size())
	for one in room.guests:
		await _kill(one, 1.5)
	check(await _wait_for(func() -> bool: return level.has_node("SurgeryKey"), 6.0), "the key falls")
	check(await _goal() == "surgery_key", await _goal())
	(level.get_node("SurgeryKey") as Pickup).interact(player)
	check(room.stage == IntensiveCare.Stage.DONE and player.items.has(IntensiveCare.KEY) and await _saved("Intensive care"), "saved")
	check(await _goal() == "surgery", await _goal())


func _test_paddles() -> void:
	await _load(13, Vector3(5.0, 4, -34.2))
	var room: IntensiveCare = level.part("IntensiveCare")
	for i in 2:
		var stands := [Vector3(4.6, 4, -32.75), Vector3(11.4, 4, -32.75)]
		await _use(level.get_node("Paddles%d" % (i + 1)), stands[i], Vector3.UP * 0.6)
		check(_says() == IntensiveCare.LOADS_SAYS, _says())
		var one: Hunter = room.guests[i]
		one.come(IntensiveCare.CARTS[i] + Vector3(0, 0, -1.6), 0.0)
		check(await _wait_for(func() -> bool: return one.shocked > 3.0, 3.0), "it holds %s" % one.name)
		check(player.wounds.count == 0, "but not Harry")
		await _tap("interact")
		check(_says() == IntensiveCare.NOT_LOADED, _says())
		one.go_away()


func _test_bar() -> void:
	await _load(12, Vector3(18, 4, -8))
	var door := level.door_up(IntensiveCare.STAIRS)
	check(not door.opens_by_hand, "barred")
	await _use(level.get_node("StairsBar"), Vector3(18, 4, -7.4))
	check(await _wait_for(func() -> bool: return door.opens_by_hand, 2.0), "he lifts it")
	await _wait(10)
	_look_at(door.to_global(Vector3(0.4, 1.2, 0)))
	await _wait(3)
	await _tap("interact")
	check(await _wait_for(func() -> bool: return door.is_open, 1.0), "and opens the doors: %s, %s" % [player.interaction_target(), door.get_prompt(player)])


# ---------------------------------------------------------------- mission 14

func _test_curtains() -> void:
	await _load(14, Vector3(18.6, 4, -30))
	var room: Recovery = level.part("Recovery")
	check(await _goal() == "surgery", await _goal())
	player.wake_at(Vector3(23.4, 4, -30.4), 0.0, false)
	check(await _goal() == "rings", await _goal())
	var heard := {}
	for i in 60 * 18:
		heard[_says()] = true
		await physics_frame
	for words in Recovery.SAY:
		check(heard.has(words), words)
	await _use(level.get_node("Curtain1"), Vector3(22.4, 4, -30.0), Vector3.UP * 1.2)
	check(_says() == Recovery.SPEAKS and room.alive().size() == 1, "a loudspeaker, and somebody comes")
	await _kill(room.alive()[0])
	await _wait(150)
	await _use(level.get_node("Curtain2"), Vector3(26.0, 4, -28.6), Vector3.UP * 1.2)
	check(room.stage == Recovery.Stage.FIGHT and not room.bella.away, "Bella")
	check(await _goal() == "bella", await _goal())
	await _wait(60)
	check(_on_floor(room.bella), "she stands on the floor at %s" % room.bella.global_position)


func _test_bella() -> void:
	await _load(14, Vector3(23.0, 4, -29.8))
	var room: Recovery = level.part("Recovery")
	var bella := room.bella
	room._pull(1)
	var each := Bella.EACH * Difficulty.of("tough")
	await _wait(10)
	bella.hurt(5.0, player.global_position)
	check(bella.wounds < 1.5, "shut, her mouths feel little: %.1f" % bella.wounds)
	var most := 0
	player.set_physics_process(false)
	player.wounds.set_physics_process(false)
	var screams := 0
	while not bella.dead and screams < 12:
		if not await _wait_for(func() -> bool: return bella.is_open, 14.0):
			break
		screams += 1
		var had := bella.left()
		bella.hurt(each, player.global_position)
		await _wait(3)
		check(bella.left() == had - 1 or bella.dead, "a mouth closes: %d left" % bella.left())
		most = maxi(most, room.alive().size())
		bella.hurt(each, player.global_position)
		await _wait(200)
	check(bella.dead and screams <= 6, "dead after %d screams" % screams)
	check(most >= 3 and room._rang == 2, "she rang %d times, %d at once" % [room._rang, most])
	for one in room.guests:
		if not one.away:
			await _kill(one)
	player.set_physics_process(true)
	check(await _wait_for(func() -> bool: return level.has_node("BellasBell"), 6.0), "her bell")
	check(await _goal() == "bell", await _goal())
	(level.get_node("BellasBell") as Pickup).interact(player)
	check(player.items.has(Recovery.KEY_LAB) and player.items.has(Recovery.VIRUS) and await _saved("the recovery room"), "saved")
	check(await _goal() == "first", await _goal())


# ---------------------------------------------------------------- mission 15

func _test_serum() -> void:
	await _load(15, Vector3(24.0, 0, -32.5))
	var lab: Laboratory = level.part("Laboratory")
	check(await _goal() == "silver", await _goal())
	await _use(level.get_node("Silver"), Vector3(21.5, 0, -32.1), Vector3.UP * 0.1)
	check(player.items.has(Laboratory.SILVER) and await _goal() == "blood", await _goal())
	await _use(level.get_node("BloodA"), Vector3(8.6, 0, -34.3), Vector3.UP * 0.03)
	check(not player.items.has(Laboratory.BLOOD) and _says().begins_with("Group A"), _says())
	await _use(level.get_node("Blood0"), Vector3(8.6, 0, -34.0), Vector3.UP * 0.03)
	check(player.items.has(Laboratory.BLOOD) and not level.get_node("Blood0").visible and await _goal() == "lab", await _goal())
	await _use(level.get_node("Poster"), Vector3(4.6, 0, -33.6))
	var stand := Vector3(1.0, 0, -33.8)
	await _use(level.get_node("Machine"), stand, Vector3.UP * 0.2)
	check(lab.stage == Laboratory.Stage.MIX and not player.items.has(Laboratory.SILVER) and await _goal() == "mix", await _goal())
	await _use(level.get_node("FillBlood"), Vector3(2.0, 0, -33.8), Vector3.UP * 0.05)
	await _use(level.get_node("FillVirus"), Vector3(1.6, 0, -33.8), Vector3.UP * 0.05)
	check(_says() == Laboratory.FOAMS and level.get_node("FillBlood").visible, _says())
	for title: String in ["FillBlood", "FillSilver", "FillVirus"]:
		await _use(level.get_node(title), Vector3(2.0, 0, -33.8), Vector3.UP * 0.05)
	check(lab.stage == Laboratory.Stage.READY and await _saved("the laboratory") and await _goal() == "spinner", await _goal())


func _test_spin() -> void:
	await _load(15, Vector3(1.0, 0, -33.8))
	var lab: Laboratory = level.part("Laboratory")
	lab.load_state({"stage": Laboratory.Stage.READY})
	await _use(level.get_node("Machine"), Vector3(1.0, 0, -33.8), Vector3.UP * 0.2)
	check(lab.stage == Laboratory.Stage.SPIN and (await _goal()).begins_with("spin"), await _goal())
	player.wake_at(Vector3(8.0, 0, -37.4), PI / 2.0, false)
	player.set_physics_process(false)
	var doc := level.part("DocChase").doc as Doc
	var doc_was := false
	var most := -100.0
	for i in 60 * 121:
		if not doc.away:
			doc_was = true
			most = maxf(most, doc.global_position.x)
		for one: Hunter in lab.alive():
			if not (one is Dragger and one.is_lurking()) and i % 400 == 0:
				one.hurt(20.0, one.global_position + one.global_basis.z)
		await physics_frame
		if lab.stage != Laboratory.Stage.SPIN:
			break
	check(doc_was and doc.away, "Doc was there, and is gone")
	check(most < 5.6, "he did not come through the narrow door: %.1f" % most)
	check(lab.guests.all(func(one: Hunter) -> bool: return one.dead or not one.away), "all of them came")
	check(lab.stage == Laboratory.Stage.STOPPED, "it stops")
	player.set_physics_process(true)
	for one: Hunter in lab.guests:
		await _kill(one)
	check(await _goal() == "syringes", await _goal())
	await _use(level.get_node("Syringes"), Vector3(0.25, 0, -33.8), Vector3.UP * 0.03)
	check(player.items.count(Laboratory.SERUM) == 3 and lab.stage == Laboratory.Stage.DONE, "three syringes")
	check(await _saved("the laboratory") and await _goal() == "second", await _goal())


# ---------------------------------------------------------------- saving

## After each mission: what is saved comes back.
func _test_saved() -> void:
	for mission in range(9, 16):
		await _load(mission, Vector3(-18, 4, -8) if mission > 10 else Vector3(-18, -4, -8))
		await _wait_for(func() -> bool: return level.is_quiet(), 5.0)
		level.checkpoint("here %d" % mission)
		check(await _saved("here %d" % mission), "saved: %s" % SaveGame.read().get("lantern"))
		var goal := await _goal()
		var items := player.items.duplicate()
		SaveGame.resuming = true
		reload_current_scene()
		await _wait(8)
		level = current_scene
		player = level.get_node("Player")
		await _wait(20)
		check(await _goal() == goal, "%d: %s, and it was %s" % [mission, await _goal(), goal])
		check(player.items == items, "with his things")
		check(level.is_hair_gone and level.door_below("z -20 -28").opens_by_hand, "without the hair")
		level.free()
		level = null


## A save of test 53 knows nothing of all this.
func _test_old_save() -> void:
	await _load(8, Vector3(-2, -4, -32.4))
	level.checkpoint("the generator room")
	check(await _saved("the generator room"), "saved")
	var data := SaveGame.read()
	for path: String in (data.states as Dictionary).keys():
		if Craben.PARTS.any(func(title: String) -> bool: return path.begins_with(title)):
			data.states.erase(path)
	SaveGame.write(data)
	SaveGame.resuming = true
	reload_current_scene()
	await _wait(8)
	level = current_scene
	player = level.get_node("Player")
	check(await _goal() == "boilers", "it goes on: " + await _goal())
	check(player.global_position.y < -3.0, "in the basement")


## The stairs on foot, from the basement to the second floor, by the navigation that they use.
func _test_ways() -> void:
	await _load(12, Vector3(-13, -4, -12.4))
	level.part("DocChase").set_physics_process(false)
	for door: DoubleDoor in [level.door_below("x -13 -14"), level.door("x -13 -14"), level.door_up("x -13 -14"), level.door_up("x 18 -6")]:
		door.open(true)
	level.part("IntensiveCare")._free_stairs()
	await _wait(5)
	var map := player.get_world_3d().navigation_map
	# On a busy computer the map of the ways takes real time to come.
	for i in 600:
		if not NavigationServer3D.map_get_path(map, Vector3(-13, -4, -12.4), Vector3(-13, 4, -12.0), true).is_empty():
			break
		OS.delay_msec(5)
		await physics_frame
	for way: Array in [[Vector3(-13, -4, -12.4), Vector3(-13, 4, -12.0)], [Vector3(-13, 4, -12.0), Vector3(-13, -4, -12.4)], [Vector3(18, 0, -4.8), Vector3(18, 4, -8.0)], [Vector3(18, 4, -8.0), Vector3(18, 0, -4.8)]]:
		player.wake_at(way[0], 0.0, false)
		await _wait(5)
		var path := NavigationServer3D.map_get_path(map, way[0], way[1], true)
		check(not path.is_empty() and path[-1].distance_to(way[1]) < 0.5, "a way from %s to %s" % way)
		await _run_along(Array(path).slice(1))
		check(player.global_position.distance_to(way[1]) < 0.8, "he is at %s" % player.global_position)
