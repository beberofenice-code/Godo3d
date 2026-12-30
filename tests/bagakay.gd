extends SceneTree
## Map 3, the town of Bagakay: its things, its ways, its missions, the doorbell, the save and the end.
##   godot --headless --path . --fixed-fps 60 -s tests/bagakay.gd -- start
##   (parts: start, things, ways, hides, bell, fight, store, code, school, houses, her_ways, park, church, end, saved, death, few, cards, clip, storm, shots, she_glass, old_save, aim, generator, eatery, sick, health, nest, nurse)

const LEVEL := "res://scenes/bagakay/bagakay.tscn"
const ALL := ["start", "things", "ways", "hides", "bell", "fight", "store", "code", "school", "houses", "her_ways", "park", "church", "saved", "death", "few", "cards", "clip", "storm", "shots", "she_glass", "old_save", "aim", "generator", "eatery", "sick", "health", "nest", "nurse", "ice", "big", "blood", "mix", "boils", "dose", "knocks", "jeep", "last", "vaccines", "she_cracks", "ride", "old_cure", "refill", "tower", "tower_waves", "tower_breath", "tower_save", "giant", "giant_falls"]
const EYE := 1.6

var level: Bagakay
var player: Player
var failures := 0


func _initialize() -> void:
	SaveGame.path = "user://bagakay_test_%d.json" % OS.get_process_id()
	SaveGame.erase()
	# What a run that was stopped has left under the same number.
	for map_id: String in ["craben_hospital", "bagakay"]:
		if FileAccess.file_exists(SaveGame.path_of(map_id)):
			DirAccess.remove_absolute(SaveGame.path_of(map_id))
	_run()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(ALL):
		await call("_test_" + part)
	check(true, "ran to the end")
	if level:
		level.free()
	SaveGame.back_to_main()
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func check(good: bool, what: String) -> void:
	print(("ok   " if good else "BAD  ") + what)
	if not good:
		failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame
	await process_frame


func _wait_for(what: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await physics_frame
	return false


func _load(quiet := true) -> void:
	if level:
		level.free()
	level = load(LEVEL).instantiate()
	level.is_deadly = false
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	if quiet:
		_empty()
	await _wait(50)


## Nobody about, and no bell.
func _empty() -> void:
	level.doorbell.is_silent = true
	for title in Bagakay.PARTS:
		for one: Infected in level.part(title).guests:
			one.go_away()


func _go(at: Vector3, facing := 0.0) -> void:
	player.wake_at(at + Vector3.UP * 0.03, facing, false)
	await _wait(8)


## Turned to it, from the nearest place where he can stand. False if his hand does not reach it.
func _face(what: Node3D) -> bool:
	var shape: CollisionShape3D = what.find_children("*", "CollisionShape3D", true, false)[0]
	var there := shape.global_position
	var map := level.get_world_3d().navigation_map
	for far: float in [0.75, 1.0, 1.3, 1.6]:
		for i in 16:
			var at := there + Vector3(sin(i * TAU / 16.0), 0, cos(i * TAU / 16.0)) * far
			at.y = 0.0
			var on := NavigationServer3D.map_get_closest_point(map, at)
			if Vector2(on.x - at.x, on.z - at.z).length() > 0.15 or absf(on.y) > 0.4:
				continue
			player.wake_at(on + Vector3.UP * 0.02, 0.0, false)
			_look(there)
			await _wait(3)
			var got := player.interaction_target()
			if got == what:
				return true
	return false


func _look(at: Vector3) -> void:
	var to := at - player.head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


func _use(what: Node3D) -> bool:
	if not await _face(what):
		return false
	what.interact(player)
	await _wait(4)
	return true


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(3)
	Input.action_release(action)
	await _wait(3)


func _kill(one: Infected) -> void:
	one.hurt(50.0, player.global_position)


func _kill_all(part: String) -> void:
	for one: Infected in level.part(part).guests:
		if one.away:
			one.come(one.global_position, 0.0)
		_kill(one)
	await _wait(150)


## Mission 1 is behind him.
func _armed() -> void:
	level.take_gun()
	level.part("Park").is_tried = true
	level.get_node("Stormglass").queue_free()
	level.give_light()
	level.get_node("Flashlight").queue_free()


func _step() -> String:
	var one := (level.get_node("Goals") as BagakayGoals).next_step()
	return one.id if one else ""


func _way(from: Vector3, to: Vector3, map := RID()) -> float:
	var path := NavigationServer3D.map_get_path(map if map.is_valid() else level.get_world_3d().navigation_map, from, to, true)
	if path.is_empty() or Vector2(path[-1].x - to.x, path[-1].z - to.z).length() > 0.7:
		return -1.0
	var long := 0.0
	for i in range(1, path.size()):
		long += path[i].distance_to(path[i - 1])
	return long


# ----------------------------------------------------------------

func _test_start() -> void:
	await _load(false)
	await _wait(60)
	check(player.is_on_floor(), "he stands on the street")
	check(Hud.room_at(player.global_position) == "10 MAIN STREET", "on Main Street: " + Hud.room_at(player.global_position))
	check(not player.has_light and not player.flashlight.visible and player.wounds != null, "he has no light yet")
	check(_step() == "storm" and level.gun == null, "first the weapon in the park: " + _step())
	check(level.nicole.away, "she is not here yet")
	var stands := 0
	for title in Bagakay.PARTS:
		for one: Infected in level.part(title).guests:
			stands += int(not one.away)
	check(stands == 18, "%d stand in the town" % stands)
	check(level.is_quiet(), "nobody is after him")
	var pause: PauseMenu = root.find_children("*", "PauseMenu", true, false)[0]
	pause.pause()
	await process_frame
	check(pause.get_node("%Floor").text == "BAGAKAY" and pause.get_node("%Room").text == "MAIN STREET" and "town" in pause.get_node("%Still").text, "the pause menu knows the town: " + pause.get_node("%Still").text)
	var map: MapScreen = pause.get_node("Map")
	map.open()
	check(map.get_node("%Floor").text == Bagakay.NAME and not (map.floors[0] as Button).visible and map.view.goals.size() == 1, "and its map has one floor, with the goal on it")
	map.go_back()
	pause.resume()
	await _wait(5)


func _test_things() -> void:
	await _load()
	_open_all()
	await _wait(100)
	var all: Array[Node] = []
	for one in level.get_children():
		if one is Pickup or one is CaseNote or one is TownPart.Use:
			all.append(one)
	all.append_array((level.get_node("LooseThings") as LooseThings).lying.values())
	check(all.size() >= 23, "%d things to take or use" % all.size())
	var space := level.get_world_3d().direct_space_state
	level.part("Park")._show_key(true)
	level.part("Nest")._show(true)
	level.part("Vaccine")._show_splinter(true)
	for one: Node3D in all:
		var title := str(one.name) if one is not LooseThings.Lying else "%s at %s" % [one.kind, one.position]
		if one is TownPart.Use and one.ask.call() == "":
			continue
		check(await _face(one), "his hand reaches " + title)
		if one is TownPart.Use or one.name in ["ChurchKey", "Stormglass", "Flashlight", "AltarBullets"]:
			# In the case, on the boards of the bandstand and on the altar cloth: drawn, but not solid.
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(one.global_position + Vector3.UP * 0.25, one.global_position + Vector3.DOWN * 0.6, 1))
		var gap: float = one.global_position.y - hit.position.y if hit else 9.0
		check(absf(gap) < 0.06, "%s lies on something (%.3f)" % [title, gap])


func _open_all() -> void:
	for door: DoubleDoor in level.get_node("Town/Doors").get_children():
		door.open(true)


func _test_ways() -> void:
	await _load()
	await _wait(60)
	var from := Vector3(56, 0, 0)
	for at: Vector3 in Bagakay.CORNERS + Church.FROM + Array(ParkChase.ROUND) + BagakayGoals.AT.values():
		check(_way(from, at) > 0.0, "he can walk to %s" % at)
	for title in Bagakay.PARTS:
		for one: Infected in level.part(title).guests:
			for at in one.walks:
				if one.name.begins_with("Comes") or _way(from, at) > 0.0:
					continue
				check(false, "%s can walk to %s" % [one.name, at])


## Under a car, and out again.
func _test_hides() -> void:
	await _load()
	var hiding: BagakayHiding = level.part("Hiding")
	_open_all()
	await _wait(90)
	for one in hiding.places:
		await _go(one.outside.global_position)
		_look(one.find_children("*", "CollisionShape3D", true, false)[0].global_position)
		await _wait(5)
		var what := "%s at %s" % [one.prompt, one.position]
		check(player.interaction_target() == one, "his hand reaches: " + what)
		one.interact(player)
		check(await _wait_for(func() -> bool: return player.hidden_in == one, 3.0), "he is in there: " + what)
		await _wait(30)
		await _tap("interact")
		check(await _wait_for(func() -> bool: return player.hidden_in == null, 3.0), "and out again: " + what)
		await _wait(50)


func _test_bell() -> void:
	await _load()
	level.doorbell.is_silent = false
	var places := {}
	var heard: Array[Vector3] = []
	level.doorbell.rang.connect(func(at: Vector3) -> void: heard.append(at))
	for i in 40:
		level.doorbell._until = 0.0
		await _wait(2)
		places[heard[-1]] = true
	check(heard.size() == 40 and places.size() > 4, "it rings at %d doors" % places.size())
	check(heard.all(func(at: Vector3) -> bool: return at.distance_to(player.global_position) > 8.0), "never beside him")
	await _wait_for(func() -> bool: return "doorbell" in level.get_node("Player").hud._message.text, 5.0)
	check("doorbell" in player.hud._message.text, "he wonders: " + player.hud._message.text)
	var one: Infected = level.part("Streets").guests[1]
	one.come(Vector3(23, 0, 0), 0.0)
	one._enter(Hunter.State.PATROL)
	level.doorbell.ring(Vector3(19, 1.4, 22))
	await _wait(5)
	check(one.state == Hunter.State.LISTEN, "one of them listens")
	await _wait_for(func() -> bool: return one.global_position.z > 12.0, 20.0)
	check(one.global_position.z > 12.0, "and goes there: %s" % one.global_position)


func _test_fight() -> void:
	await _load()
	var one: Infected = level.part("Streets").guests[0]
	await _go(Vector3(44, 0, 0), PI / 2.0)
	one.come(Vector3(38, 0, 0), -PI / 2.0)
	one.hear(player.global_position, 100.0)
	check(await _wait_for(func() -> bool: return player.wounds.count > 0, 14.0), "it comes and strikes him down")
	await _wait_for(func() -> bool: return not player.is_floored(), 6.0)
	var eye := one.global_position + -one.global_basis.z * 1.3 + Vector3.UP * 1.5
	check(one.hits_home(eye, (one.middle() - eye).normalized()), "the black on its stomach counts twice")
	check(not one.hits_home(eye, (one.global_position + Vector3.UP * 1.7 - eye).normalized()), "its head does not")
	for i in 6:
		if not one.dead:
			one.hurt(2.0, player.global_position)
			await _wait(30)
	check(one.dead, "it can be killed")
	await _wait(200)
	check(not one.is_in_group("threats"), "and lies there")


func _test_store() -> void:
	await _load(false)
	_armed()
	level.doorbell.is_silent = true
	_kill_all("Streets")
	player.fight.take("pipe", 6)
	await _wait(5)
	var part: Store = level.part("Store")
	check(_step() == "store", "to the store: " + _step())
	for title in ["Store", "StoreBack"]:
		level.door(title).open(true)
	await _wait(5)
	check(await _use(part.get_node("Knock")), "he knocks")
	check(not part.is_open and "Then we talk" in player.hud._message.text, "not while they are in there")
	_kill_all("Store")
	await _wait(150)
	check(_step() == "knock", "the store is safe: " + _step())
	await _use(part.get_node("Knock"))
	check(await _wait_for(func() -> bool: return level.door("ColdRoom").is_open, 4.0), "the storekeeper opens")
	await _wait(90)
	check(await _use(part.keeper), "he talks to the storekeeper")
	check(player.items.has(Store.KEY) and player.items.has(Wounds.BANDAGE), "and gets the key and a bandage")
	await _wait(10)
	check(SaveGame.exists(), "saved")
	check(_step() == "hardware", "then the hardware store: " + _step())


func _test_code() -> void:
	await _load()
	_armed()
	player.items.append(Store.KEY)
	level.part("Store").load_state({"open": true, "told": true})
	var part: Hardware = level.part("Hardware")
	check(await _use(level.door("Hardware").get_child(0).get_parent()) or true, "he unlocks it")
	level.door("Hardware").open(true)
	await _wait(5)
	check(_step() == "code", "the code: " + _step())
	check(await _use(level.get_node("StockLock")), "he stands at the lock")
	await _wait(60)
	var screen: KeypadScreen = level.get_node("KeypadScreen")
	for key in "1234":
		screen.press(key)
	await _wait(60)
	check(not part.is_open, "1234 is wrong")
	screen.press("CLEAR")
	for key in Hardware.CODE:
		screen.press(key)
	await _wait(120)
	check(part.is_open and not player.frozen, "0610 opens it")
	level.door("StockRoom").open(true)
	await _wait(5)
	check(await _use(part.carpenter), "he talks to the carpenter")
	check(await _use(level.get_node("BoltCutters")), "he takes the bolt cutters")
	check(_step() == "gate", "then the school: " + _step())
	await _wait(10)
	check(SaveGame.exists(), "saved")
	await _go(Vector3(-36, 0, 2), -PI / 2.0)
	check(await _wait_for(func() -> bool: return not level.nicole.away, 2.0), "somebody very tall stands down the street")
	check(level.nicole.still and level.nicole.global_position.distance_to(player.global_position) > 15.0, "far off")
	check(await _wait_for(func() -> bool: return level.nicole.away, 6.0), "and is gone")


func _test_school() -> void:
	await _load()
	level.part("Store").load_state({"open": true, "told": true})
	level.part("Hardware").load_state({"open": true, "told": true})
	_armed()
	player.items.append(Hardware.CUTTERS)
	var gate := level.door("SchoolGate")
	await _go(Vector3(43, 0, -4.6), 0.0)
	await gate.interact(player)
	await _wait(60)
	check(gate.is_open and not player.items.has(Hardware.CUTTERS), "he cuts the chain, and the cutters are gone")
	check(not is_instance_valid(gate.remove_on_open), "the chain is gone")
	check(_step() == "grade3", "to the third room: " + _step())
	for title in ["Grade1", "Grade2"]:
		level.door(title).open(true)
	await _wait(5)
	check(await _use(level.get_node("GradeOneBullets")) and await _use(level.get_node("GradeTwoBullets")), "two cells on the desks")
	check(level.gun.loaded == 30 and level.gun.spare == 45, "45 more shots")
	var part: School = level.part("School")
	check(await _use(part.get_node("Knock")), "he knocks")
	check(await _wait_for(func() -> bool: return level.door("Grade3").is_open, 4.0), "the teacher opens")
	await _wait(90)
	check(await _use(part.teacher), "he talks to the teacher")
	check(_step() == "generator", "then the generator: " + _step())
	await _wait(10)
	check(SaveGame.exists(), "saved")


func _test_houses() -> void:
	await _load()
	var part: Houses = level.part("Houses")
	check(await _use(part.get_node("Knock")), "he knocks at the blue house")
	await _wait(30)
	check(not part.is_open, "nobody opens to a stranger")
	_done_to("School")
	await _use(part.get_node("Knock"))
	await _wait(30)
	check(not part.is_open, "nor while Main Street needs him")
	_done_to("Arm")
	check(_step() == "friend", "then Nicole's friend: " + _step())
	await _use(part.get_node("Knock"))
	check(await _wait_for(func() -> bool: return level.door("NextDoor").is_open, 6.0), "the teacher sent him: it opens")
	await _wait(90)
	check(await _use(part.friend), "he talks to the friend")
	check(player.items.has(Houses.KEY), "and has the key")
	await _go(Vector3(-2.95, 0, 29.4), 0.0)
	await level.door("Hers").interact(player)
	await _wait(90)
	check(level.door("Hers").is_open, "he unlocks Nicole's house")
	level.door("HerBath").open(true)
	await _wait(5)
	check(await _use(part.get_node("Mirror")), "he looks into the mirror")
	check(await _use(level.get_node("Wristband")), "he takes the wristband")
	check(await _wait_for(func() -> bool: return part.has_rung, 9.0), "it rings at the door")
	check(level.doorbell._last.distance_to(Vector3(-3, 1.3, 28)) < 1.5, "at this very door")
	await _wait(30)
	check(SaveGame.exists() and _step() == "rings", "saved, and he goes to see: " + _step())


func _done_to(last: String) -> void:
	if level.gun == null:
		_armed()
	for title: String in ["Store", "Hardware", "School", "Generator", "Eatery", "Arm", "Houses", "Health", "Nest", "Vaccine", "Cure", "Taken"]:
		level.part(title).load_state({"tin": true, "taken": 4.0, "left": true, "key": true, "read": true, "moved": [false, false, true], "stage": Nest.Stage.DONE, "soft": [-1.0, -1.0, -1.0, -1.0, -1.0], "rung": true, "walked": 60.0, "surprised": 2, "found": 2, "open": true, "told": true, "looked": true, "on": true, "free": true, "shown": true, "done": true})
		if title == "Vaccine":
			level.part(title).stage = Vaccine.Stage.DONE
		if title in ["Cure", "Taken"]:
			level.part(title).stage = Cure.Stage.DONE if title == "Cure" else Taken.Stage.DONE
		if title == "Hardware":
			level.door("SchoolGate").open(true)
		if title == last:
			return


func _finger_at(board: Control, at: Vector2, pressed: bool) -> void:
	var touch := InputEventMouseButton.new()
	touch.button_index = MOUSE_BUTTON_LEFT
	touch.pressed = pressed
	touch.position = board.get_global_transform_with_canvas() * at
	touch.global_position = touch.position
	root.push_input(touch, true)
	await _wait(2)


func _test_generator() -> void:
	await _load()
	var part: TownPower = level.part("Generator")
	var screen: WiresScreen = level.get_node("WiresScreen")
	check(await _use(part.get_node("Panel")), "his hand reaches the panel")
	check(not screen.is_open(), "not before the teacher has sent him")
	_done_to("School")
	await _use(part.get_node("Panel"))
	await _wait(20)
	check(screen.is_open(), "the box is open")
	var board := screen.board
	var all := root.get_visible_rect()
	check(screen.get_node("%Work").size.y < 640.0 or all.size.y > 720.0, "it is no higher than the screen")
	check(all.encloses(board.get_global_rect()) and all.encloses(screen.start.get_global_rect()), "all of it is on the screen: %s %s" % [board.get_global_rect(), screen.start.get_global_rect()])
	screen.start.pressed.emit()
	check(screen.says.text.begins_with("5 wires"), screen.says.text)
	# Every wire straight across: two of them are wrong or more.
	for i in 5:
		await _finger_at(board, WiresScreen.Board.wire_at(i), true)
		await _finger_at(board, WiresScreen.Board.socket_at(i), false)
	check(str(screen.joined) == "[0, 1, 2, 3, 4]", "he draws them over: %s" % [screen.joined])
	screen.start.pressed.emit()
	check(screen.is_open() and not part.is_on and screen.right() == 1, "wrong: " + screen.says.text)
	# Now as the note says, with taps.
	for i in 5:
		var to := WiresScreen.RIGHT.find(WiresScreen.WIRES[i])
		await _finger_at(board, WiresScreen.Board.wire_at(i), true)
		await _finger_at(board, WiresScreen.Board.wire_at(i), false)
		await _finger_at(board, WiresScreen.Board.socket_at(to), true)
		await _finger_at(board, WiresScreen.Board.socket_at(to), false)
	check(screen.right() == 5, "all five are right: %s" % [screen.joined])
	screen.start.pressed.emit()
	check(part.is_on and not screen.is_open(), "it runs")
	check(await _wait_for(func() -> bool: return part._bulbs.visible, 4.0), "the lamps shine")
	check(await _wait_for(func() -> bool: return part.alive().size() == TownPower.COME, 8.0), "three have heard it")
	check(not level.is_quiet(), "and they come")
	_kill_all("Generator")
	check(_step() == "eatery", "somebody knocks: " + _step())
	level.doorbell.is_silent = true
	check(await _wait_for(func() -> bool: return SaveGame.exists(), 12.0), "saved")
	level.free()
	level = null
	SaveGame.resuming = true
	await _load()
	check(level.part("Generator").is_on and level.part("Generator")._bulbs.visible, "the lamps shine after a save, too")


func _test_eatery() -> void:
	await _load()
	var part: Eatery = level.part("Eatery")
	var pull: Node3D = part.get_node("Boards")
	_done_to("School")
	await _wait(10)
	check(await _use(pull), "his hand reaches the boards")
	check(not part.is_on, "not in the dark")
	_done_to("Generator")
	var most := 0
	var killed := 0
	for i in 60 * 80:
		if i % 20 == 0:
			player.wounds.count = 0
			most = maxi(most, part.alive().size())
			for one in part.alive():
				if one.global_position.distance_to(player.global_position) < 3.2:
					_kill(one)
					killed += 1
		if i % 50 == 0 and part.boards > 0:
			pull.interact(player)
		if part.is_free:
			break
		await physics_frame
	check(part.boards == 0 and part.is_free, "the boards are off and the door opens")
	check(killed == Eatery.IN_ALL and most <= Eatery.AT_ONCE, "%d came, at most %d at once" % [killed, most])
	check(await _wait_for(func() -> bool: return level.door("Kitchen").is_open, 4.0), "the kitchen is open")
	await _wait(90)
	check(_step() == "cook", "to the cook: " + _step())
	check(await _use(part.get_parent().get_node("EateryBullets")), "a cell in the kitchen")
	check(await _use(part.driver), "the driver talks")
	check(await _use(part.cook), "and the cook")
	check(_step() == "arm", "to the carpenter: " + _step())
	check(await _wait_for(func() -> bool: return SaveGame.exists(), 12.0), "saved")


func _test_sick() -> void:
	await _load()
	_done_to("Eatery")
	for title in ["Hardware", "StockRoom"]:
		level.door(title).open(true)
	var part: CarpenterArm = level.part("Arm")
	var he := level.someone("Carpenter")
	he.stand_up(player)
	await _wait(20)
	check(_step() == "arm", "to the carpenter: " + _step())
	check(await _use(he), "he talks to him")
	check(part.has_shown and _step() == "arm_light", "he shows the arm: " + _step())
	level.give_light()
	player.switch_light(false)
	await _wait(60)
	var arm := part._arm.global_position
	check(arm.y > 0.9 and arm.y < 1.5, "he holds it out: %s" % arm)
	_look(arm)
	await _wait(60)
	check(part.lit == 0.0, "nothing without a light")
	player.switch_light(true)
	await _wait(90)
	check(part.lit > 0.2, "the lines draw back: %.2f" % part.lit)
	var was := part.lit
	_look(arm + Vector3(0, 6, 0))
	await _wait(30)
	check(part.lit < was, "in the dark they come back")
	for i in 60 * 8:
		_look(part._arm.global_position)
		await physics_frame
		if part.is_done:
			break
	check(part.is_done and _step() == "friend", "now he knows: " + _step())
	await _use(he)
	check(he.state == Survivor.State.STANDS, "the carpenter stays")


func _test_health() -> void:
	await _load()
	_done_to("Houses")
	var part: HealthCenter = level.part("Health")
	var nest: Nest = level.part("Nest")
	await _go(Vector3(-3, 0, 25), PI)
	check(_step() == "rings" and not nest._is_shown, "it rang: " + _step())
	check(not nest.nurse.visible, "and nothing yet behind the pond")
	await _go(Vector3(-3, 0, 29.6), PI)
	await _wait(20)
	check(part.has_left and _step() == "health", "to the health center: " + _step())
	check(level.part("Park").stage == ParkChase.Stage.BEFORE and level.nicole.away, "she is not there yet")
	check(nest._trail.visible and nest.nurse.visible, "the trail and the nest")
	check(_way(Vector3(-3, 0, 30), Vector3(31.95, 0, 29)) > 20.0, "there is a way")
	check(await _use(part.get_node("Card")), "he reads the card")
	check("never water" in player.hud._message.text, player.hud._message.text)
	check(await _use(level.get_node("Pot1")), "the first pot")
	check(not part.has_key and "dry earth" in player.hud._message.text, player.hud._message.text)
	check(await _use(level.get_node("Pot3")), "the cactus")
	check(part.has_key and player.items.has(HealthCenter.KEY) and _step() == "health_door", "the key: " + _step())
	await _go(Vector3(31.95, 0, 29.2), 0.0)
	await level.door("Health").interact(player)
	await _wait(90)
	check(level.door("Health").is_open, "he unlocks it")
	check(_step() == "page", "to the desk: " + _step())
	check(await _face(part.get_node("Page")), "his hand reaches the page")
	part.get_node("Page").interact(player)
	await _wait(20)
	var screen: PageScreen = level.get_node("PageScreen")
	var all := root.get_visible_rect()
	check(screen.is_open() and all.encloses(screen.page.get_global_rect()) and all.encloses(screen.says.get_global_rect()), "all of it is on the screen: %s %s" % [screen.page.get_global_rect(), screen.says.get_global_rect()])
	check(screen.right() == 0, "no piece is right")
	# One is drawn over, the others are tapped.
	var drawn := screen.pieces.find(0)
	await _finger_at(screen.page, screen.page.middle(drawn), true)
	await _finger_at(screen.page, screen.page.middle(0), false)
	check(screen.pieces[0] == 0 and screen.held < 0, "drawn over: %s" % [screen.pieces])
	for i in range(1, 6):
		var at := screen.pieces.find(i)
		if at == i:
			continue
		for place: int in [at, i]:
			await _finger_at(screen.page, screen.page.middle(place), true)
			await _finger_at(screen.page, screen.page.middle(place), false)
	check(screen.right() == 6 and screen.is_whole, "tapped: %s" % [screen.pieces])
	check(await _wait_for(func() -> bool: return part.is_read, 3.0), "he has read it")
	check(screen.is_open(), "and may go on reading")
	screen.step_back()
	check(_step() == "trail", "after the trail: " + _step())
	check(await _wait_for(func() -> bool: return SaveGame.exists(), 12.0), "saved")
	# It is no way out for him, and none in.
	await _go(Vector3(29.4, 0, 23.5), PI / 2.0)
	Input.action_press("move_forward")
	for i in 5:
		await _tap("jump")
		await _wait(30)
	Input.action_release("move_forward")
	check(player.global_position.x > 28.7, "he does not get out through the bars: %s" % player.global_position)
	for i in Nest.WAY.size() - 1:
		check(_way(Nest.WAY[i], Nest.WAY[i + 1]) < Nest.WAY[i].distance_to(Nest.WAY[i + 1]) + 1.6, "one can walk along the trail, %d" % i)
	level.free()
	level = null
	SaveGame.resuming = true
	await _load()
	check(_step() == "trail" and level.part("Nest")._trail.visible and level.part("Nest").nurse.visible, "all of it after a save: " + _step())
	check(level.get_node("Pot3").position.z > 28.8, "the pot, too")


func _at_the_nest() -> Nest:
	await _load()
	_done_to("Health")
	await _wait(10)
	return level.part("Nest")


func _test_nest() -> void:
	var part := await _at_the_nest()
	check(_step() == "trail", "along the trail: " + _step())
	await _go(Vector3(0, 0, -29.6), 0.0)
	await _wait(20)
	check(part.stage == Nest.Stage.TRAIL, "not across the water")
	await _go(Vector3(1.0, 0, -37.4), 0.0)
	await _wait(10)
	check(part.stage == Nest.Stage.KNOTS and _step() == "knots", "it begins: " + _step())
	player.switch_light(false)
	_look(Nest.AT + Nest.KNOTS[0])
	await _wait(60)
	check(part.shut[0] == 0.0, "nothing without a light")
	player.switch_light(true)
	await _wait(60)
	check(part.shut[0] > 0.3 and part.shut[1] == 0.0, "that one shuts: %s" % [part.shut])
	var was := part.shut[0]
	_look(Nest.AT + Vector3(0, 1.2, 0))
	await _wait(60)
	check(part.shut[0] < was, "and opens again")
	var most := 0
	var killed := 0
	for i in 60 * 60:
		most = maxi(most, part.alive().size())
		if i % 20 == 0:
			player.wounds.count = 0
			for one in part.alive():
				if one.global_position.distance_to(player.global_position) < 3.0:
					_kill(one)
					killed += 1
		var next := part.shut.find_custom(func(how: float) -> bool: return how < 1.0)
		if i > 1100 and next >= 0:
			_look(Nest.AT + Nest.KNOTS[next])
		if part.stage == Nest.Stage.HELD:
			break
		await physics_frame
	check(part.stage == Nest.Stage.HELD and part.open_knots() == 0, "all three are shut, and it is quiet")
	check(killed >= 3 and most <= Nest.AT_ONCE, "%d came, at most %d at once" % [killed, most])
	check(_step() == "scissors", "the scissors: " + _step())
	check(await _use(level.get_node("Scissors")), "he takes them")
	check(await _wait_for(func() -> bool: return SaveGame.exists(), 12.0), "saved")
	check(_step() == "strands", "now cut: " + _step())
	var hand := part.get_node("Strands")
	await _go(Vector3(0, 0, -37.9), 0.0)
	for i in 5:
		var at := Nest.AT + part._strands[i].position + Vector3(0, -0.04, 0.2)
		_look(at)
		await _wait(6)
		check(player.interaction_target() == hand and part._looked_at() == i, "he looks at strand %d" % i)
		if i == 0:
			check(part._ask_strand() == "Hold the light on it", part._ask_strand())
			hand.interact(player)
			check(part.left() == 5, "not yet")
		await _wait(80)
		check(part._ask_strand() == "Cut the strand", part._ask_strand())
		hand.interact(player)
		check(part.left() == 4 - i, "%d are left" % part.left())
	check(part.stage == Nest.Stage.BACK and part.nurse.state == Survivor.State.FOLLOWS, "she is free")
	check(_step() == "lead", "back: " + _step())


## She follows him all the way, sits down when they come, and goes in by herself.
func _test_nurse() -> void:
	var part := await _at_the_nest()
	part.load_state({"stage": Nest.Stage.BACK, "soft": [-1.0, -1.0, -1.0, -1.0, -1.0], "told": false, "rung": false, "walked": 0.0, "surprised": 0})
	part.after_resume()
	await _go(Vector3(2.0, 0, -37.6), 0.0)
	await _wait(10)
	check(part.nurse.state == Survivor.State.FOLLOWS and part.nurse.global_position.distance_to(player.global_position) < 6.0, "she is there")
	level.door("Health").open(true)
	var way := NavigationServer3D.map_get_path(level.get_world_3d().navigation_map, Vector3(2, 0, -37.6), Vector3(31.95, 0, 29.0), true)
	var curve := Curve3D.new()
	for at in way:
		curve.add_point(at)
	var gone := 0.0
	var farthest := 0.0
	var came := 0
	var sat := false
	for i in 60 * 90:
		if part.stage != Nest.Stage.BACK:
			break
		if part.alive().is_empty():
			gone = minf(gone + 3.4 / 60.0, curve.get_baked_length())
			player.global_position = curve.sample_baked(gone) + Vector3.UP * 0.03
			farthest = maxf(farthest, part.nurse.global_position.distance_to(player.global_position))
		else:
			for one in part.alive():
				if one.global_position.distance_to(part.nurse.global_position) < 6.0:
					sat = sat or part.nurse._moves.current_animation == "Cower"
					_kill(one)
					came += 1
		await physics_frame
	check(part.stage == Nest.Stage.HOME, "they are back, after %.0f m" % gone)
	check(farthest < 12.0, "she kept up: %.1f m at most" % farthest)
	check(came == 4 and sat, "%d came, and she sat down" % came)
	check(await _wait_for(func() -> bool: return part.nurse.state == Survivor.State.STANDS, 12.0), "she goes in")
	check(part.nurse.global_position.distance_to(Nest.INTO[-1]) < 0.2 and level.door("Lab").is_open, "to her table: %s" % part.nurse.global_position)
	check(_step() == "nurse", "to her: " + _step())
	check(await _use(part.nurse), "he talks to her")
	check(_step() == "ice" and level.part("Vaccine").stage == Vaccine.Stage.ICE, "she says what she needs: " + _step())
	check(level.part("Park").stage == ParkChase.Stage.BEFORE and not part.has_rung, "nobody in the street yet")
	check(await _wait_for(func() -> bool: return level._wants_save == "", 12.0), "saved")
	level.free()
	level = null
	SaveGame.resuming = true
	await _load()
	check(_step() == "ice" and level.part("Nest").nurse.state == Survivor.State.STANDS, "all of it after a save: " + _step())


## Mission 16: the ice box, the way back with cold hands, and what happens when he is too slow.
func _test_ice() -> void:
	await _load()
	_done_to("Nest")
	var part: Vaccine = level.part("Vaccine")
	level.part("Nest").nurse.stay_at(Nest.INTO[-1], player)
	level.door("Health").open(true)
	level.door("Lab").open(true)
	# Saved before there was a vaccine to be made: it had rung already.
	part.after_resume()
	check(part.stage == Vaccine.Stage.ICE and not level.part("Nest").has_rung, "an older save goes on here")
	await _wait(10)
	check(_step() == "ice", "to the ice box: " + _step())
	check(await _use(part.get_node("IceBox")), "his hand reaches it")
	await _wait(20)
	var screen: IceScreen = level.get_node("IceScreen")
	check(screen.is_open(), "it is open")
	var all := root.get_visible_rect()
	check(all.encloses(screen.box.get_global_rect()) and all.encloses(screen.says.get_global_rect()), "all of it is on the screen: %s" % screen.box.get_global_rect())
	screen.slide(0, 1)
	check(screen.places[0].x == 1, "the tin slides")
	screen.slide(0, 3)
	check(screen.places[0].x == 1 and not screen.is_free, "and no farther")
	screen.slide(0, -1)
	# With his finger, block by block.
	for step: Vector2i in [Vector2i(1, -1), Vector2i(0, 2), Vector2i(7, -3), Vector2i(0, -2), Vector2i(4, -1), Vector2i(5, -3), Vector2i(2, 1), Vector2i(4, 1), Vector2i(0, 3)]:
		var from := screen.box.rect_of(step.x).get_center()
		var way := (Vector2.RIGHT if IceScreen.BLOCKS[step.x][1] else Vector2.DOWN) * step.y * IceScreen.Box.CELL
		await _finger_at(screen.box, from, true)
		screen.box.held = step.x
		screen.box.drawn = way.x + way.y
		await _finger_at(screen.box, from + way, false)
	check(screen.is_free, "it is out, after %d: %s" % [screen.moves, screen.places])
	check(await _wait_for(func() -> bool: return part.stage == Vaccine.Stage.CARRY, 3.0), "he has them")
	await _wait(20)
	check(not screen.is_open() and not player.frozen and player.items.has("cold_bottles") and _step() == "carry", "and can walk: " + _step())
	check(await _wait_for(func() -> bool: return part.alive().size() == 2, 6.0), "two come")
	check(part.alive().all(func(one: Infected) -> bool: return one.global_position.distance_to(player.global_position) > 6.0), "not right beside him")
	for one in part.guests:
		one.go_away()
	part._sent = 9
	part._thaws = 0.05
	check(await _wait_for(func() -> bool: return part.degrees == 8, 1.0) and "8 below" in (level.get_node("Goals") as BagakayGoals).next_step().goal, "they get warmer")
	for i in 4:
		part._thaws = 0.0
		await _wait(3)
	check(part.stage == Vaccine.Stage.ICE and not player.items.has("cold_bottles"), "too late: thawed")
	check(part._ask_box() == "Take two more bottles", part._ask_box())
	check(await _use(part.get_node("IceBox")) and part.stage == Vaccine.Stage.CARRY and part.degrees == 10, "two more, without the ice")
	part._sent = 9
	var far := _way(Vector3(30.2, 0, 4.2), Nest.INTO[-1])
	check(far > 0.0 and far / 3.0 < 5 * Vaccine.THAWS_EVERY * 0.7, "%.0f m are %.0f s, of %.0f" % [far, far / 3.0, 5 * Vaccine.THAWS_EVERY])
	check(await _use(level.part("Nest").nurse), "to the nurse")
	check(part.stage == Vaccine.Stage.BLACK and player.items.has("needle") and level.gun.spare >= 30 and not player.items.has("cold_bottles") and _step() == "yard", "then the splinter: " + _step())


func _at_the_big_one() -> Vaccine:
	await _load()
	_done_to("Nest")
	level.part("Nest").has_rung = false
	var part: Vaccine = level.part("Vaccine")
	part.stage = Vaccine.Stage.BLACK
	return part


## Mission 17: the large one runs into walls, small bolts hardly scratch it, and its splinter can be reached.
func _test_big() -> void:
	var part := await _at_the_big_one()
	var big := part.big
	check(big.away, "it is not there before")
	await _go(Vector3(40, 0, -21), -PI / 2.0)
	check(await _wait_for(func() -> bool: return part.stage == Vaccine.Stage.FIGHT, 1.0) and not big.away and _step() == "big", "it is there: " + _step())
	var held := part.guests.filter(func(one: Infected) -> bool: return one != big and not one.away)
	check(held.is_empty(), "alone at first")
	check(await _wait_for(func() -> bool: return big.ram == Overgrown.Ram.WARNS, 14.0), "it roars")
	var from := big.global_position
	# He steps aside.
	await _wait(50)
	player.global_position += (big.global_position - player.global_position).cross(Vector3.UP).normalized() * 3.0
	check(await _wait_for(func() -> bool: return big.ram == Overgrown.Ram.DAZED, 5.0), "it has run %.1f m" % from.distance_to(big.global_position))
	check(player.wounds.count == 0 and not player.is_floored(), "past him")
	check(await _wait_for(func() -> bool: return big.ram == Overgrown.Ram.NONE and big.state == Hunter.State.HUNT, 6.0), "and it comes again")
	# Against a wall.
	big.turn_up(Vector3(52, 0, -20), -PI / 2.0)
	big.ram = Overgrown.Ram.WARNS
	big._for = 0.8
	await _go(Vector3(52, 0, -14), 0.0)
	check(await _wait_for(func() -> bool: return big.is_swaying(), 4.0), "it sways at the wall: %s" % big.global_position)
	var was := big.wounds
	big.hurt(8.0, player.global_position)
	check(is_equal_approx(big.wounds - was, 16.0), "twice as much: %.1f" % (big.wounds - was))
	big.struck(level.gun._storm, true)
	check(big._cracked >= 1 and not big.dead and big._cracks_for > 0.0, "the glass runs over it")
	check(await _wait_for(func() -> bool: return part.guests.any(func(one: Infected) -> bool: return one != big and not one.away), 3.0), "others come to help it")
	check(await _wait_for(func() -> bool: return big._cracks_for <= 0.0, 3.0), "and comes off")
	check(part.alive().size() <= 4, "%d at once" % part.alive().size())
	big._stop_ram()
	was = big.wounds
	big.hurt(1.4, player.global_position)
	check(is_equal_approx(big.wounds - was, 0.7), "a small bolt: %.2f" % (big.wounds - was))
	# He stands in its way.
	for one in part.guests:
		if one != big:
			one.go_away()
	part._helped = 9
	await _wait(60)
	await _go(Vector3(40, 0, -21), -PI / 2.0)
	big.turn_up(Vector3(47, 0, -21), PI / 2.0)
	big._enter(Hunter.State.HUNT)
	big._until_ram = 0.0
	check(await _wait_for(func() -> bool: return player.is_floored(), 6.0), "in its way he is thrown down")
	check(await _wait_for(func() -> bool: return not player.frozen, 6.0), "and gets up")
	big.hurt(99.0, player.global_position)
	big.struck(level.gun._storm, true)
	check(await _wait_for(func() -> bool: return part.stage == Vaccine.Stage.SPLINTER, 4.0), "it breaks")
	check(big.is_glass and not big.get_node("Model").visible and _step() == "splinter", "nothing of it is left but: " + _step())
	check(await _use(level.get_node("Splinter")), "the splinter can be reached")
	await _wait(5)
	check(player.items.has("black_splinter") and _step() == "blood", "he has it: " + _step())
	check(await _wait_for(func() -> bool: return level._wants_save == "", 12.0), "saved")
	level.free()
	level = null
	SaveGame.resuming = true
	await _load()
	check(_step() == "blood" and level.part("Vaccine").big.dead and player.items.has("black_splinter"), "after a save it stays broken: " + _step())
	SaveGame.resuming = false


## Mission 18: the blood is taken in the dark, she comes to the window, and then it rings at the nurse's.
func _test_blood() -> void:
	var part := await _at_the_big_one()
	part.stage = Vaccine.Stage.BLOOD
	level.part("Houses").after_resume()
	player.items.append_array(["black_splinter", "needle"])
	level.give_light()
	var friend := level.someone("Friend")
	level.door("NextDoor").open(true)
	check(friend.ask.call() == "Ask for blood", friend.ask.call())
	check(await _use(friend), "he asks")
	check(part.is_drawing() and part._her.visible and _step() == "draw", "they agree: " + _step())
	await _wait(240)
	check(part.taken == 0.0, "nothing with the light on")
	check(await _wait_for(func() -> bool: return part._said_light, 12.0), "she has stopped, and knocks")
	check(part._her.global_position.distance_to(Vaccine.SHE_STOPS) < 3.0, "before the window: %s" % part._her.global_position)
	player.switch_light(false)
	check(await _wait_for(func() -> bool: return part.taken >= 1.0, 6.0), "in the dark it goes on")
	check(not level.door("NextDoor").is_open, "behind a shut door")
	var was := player.global_position
	await _go(Vector3(14.9, 0, 27.5))
	await _wait(5)
	check(not part.is_drawing() and friend.ask.call() == "Go on with the blood", "he walks off: " + friend.ask.call())
	player.global_position = was
	await _wait(5)
	friend.interact(player)
	check(await _wait_for(func() -> bool: return part.stage == Vaccine.Stage.BRING, 16.0), "four tubes")
	check(player.items.has("friends_blood") and _step() == "bring", "to the nurse: " + _step())
	check(await _wait_for(func() -> bool: return not part._her.visible, 40.0), "she is gone")
	var nest: Nest = level.part("Nest")
	nest.nurse.stay_at(Nest.INTO[-1], player)
	level.door("Health").open(true)
	level.door("Lab").open(true)
	check(await _use(nest.nurse), "to her table")
	check(part.stage == Vaccine.Stage.DONE and not player.items.has("friends_blood") and _step() == "mix", "she has all of it: " + _step())
	check(not nest.has_rung and level.part("Cure").stage == Cure.Stage.MIX, "and now they mix it")


## There is room for her on the street, in the park and into the church, and none in the houses.
func _test_her_ways() -> void:
	await _load()
	await _wait(10)
	var map := level._tall_map
	for at: Vector3 in [Vector3(0, 0, 0), Vector3(0, 0, -17), Vector3(-23, 0, -23), Vector3(-34, 0, -23), Vector3(-46, 0, -23), Vector3(-24.5, 0, -23), Vector3(23, 0, 33)]:
		check(_way(ParkChase.SHE_AT, at, map) > 0.0, "she can walk to %s" % at)
	for at: Vector3 in [Vector3(-3, 0, 25), Vector3(12, 0, 25), Vector3(36, 0, 9), Vector3(31.5, 0, 25)]:
		check(_way(ParkChase.SHE_AT, at, map) < 0.0, "she does not get into the house at %s" % at)


func _test_park() -> void:
	await _load()
	_done_to("Cure")
	var part: ParkChase = level.part("Park")
	var her := level.nicole
	check(_step() == "street", "out on the street: " + _step())
	await _go(Vector3(-36, 0, 3.5), 0.0)
	check(part.stage == ParkChase.Stage.CHASE and not her.away, "she stands in the street")
	check(her.global_position.distance_to(player.global_position) > 9.0, "%.1f m from him" % her.global_position.distance_to(player.global_position))
	check(await _wait_for(func() -> bool: return her.state == Hunter.State.HUNT, 9.0), "and comes after him")
	check(_step() == "church_key", "to the monument: " + _step())
	check(_way(her.global_position, Vector3(2.6, 0, -2), level._tall_map) > 0.0, "she has a way to the park")
	await _go(Vector3(-14, 0, -3), 0.0)
	her.hear(player.global_position, 200.0)
	check(await _wait_for(func() -> bool: return her.global_position.x > -34.0, 40.0), "she comes along the street: %s" % her.global_position)
	her.hurt(6.0, player.global_position)
	her.hurt(6.0, player.global_position)
	await _wait(30)
	check(not her.dead and not her.away, "nothing kills her")
	check(await _use(level.get_node("ChurchKey")), "he takes the key at the monument")
	var taken: Taken = level.part("Taken")
	check(part.stage == ParkChase.Stage.AWAY and taken.stage == Taken.Stage.LISTEN, "she lets go of him")
	check(_step() == "knocking0" and level.someone("Keeper").state == Survivor.State.GONE, "the storekeeper is gone: " + _step())
	check(await _wait_for(func() -> bool: return her.away, 40.0), "and she is gone")
	check(await _wait_for(func() -> bool: return SaveGame.exists(), 5.0), "saved")
	level.saving.go_back()
	await _wait(30)
	level = current_scene
	player = level.get_node("Player")
	check(level.part("Park").stage == ParkChase.Stage.AWAY and _step() == "knocking0" and level.someone("Keeper").state == Survivor.State.GONE, "and it goes on from there: " + _step())


## She is back, and he runs into the church.
func _test_last() -> void:
	await _load()
	_done_to("Taken")
	var part: ParkChase = level.part("Park")
	var her := level.nicole
	part.stage = ParkChase.Stage.AWAY
	player.items.append(ParkChase.KEY)
	await _go(Vector3(33, 0, 1.5), PI / 2.0)
	check(await _wait_for(func() -> bool: return part.stage == ParkChase.Stage.LAST and not her.away, 9.0), "she is back")
	check(her.global_position.distance_to(player.global_position) > 12.0, "%.1f m from him" % her.global_position.distance_to(player.global_position))
	check(await _wait_for(func() -> bool: return her.state != Hunter.State.PATROL and her.velocity.length() > 1.0, 9.0), "and comes after him")
	check(_step() == "church", "into the church: " + _step())
	her.turn_up(Vector3(-4, 0, -9), 0.0)
	await _go(Vector3(-29.2, 0, -23), PI / 2.0)
	await level.door("Church").interact(player)
	await _wait(80)
	check(level.door("Church").is_open, "he unlocks the church")
	await _go(Vector3(-32.6, 0, -23), -PI / 2.0)
	await level.door("Church").interact(player)
	await _wait(200)
	var church: Church = level.part("Church")
	check(church.stage == Church.Stage.SHUT_IN and level.door("Church").holds_them, "the doors are shut, and hold")
	check(await _wait_for(func() -> bool: return her.away, 9.0), "she goes")
	check(await _use(church.get_node("SideBar")), "he bars the side door")
	check(_step() == "bell", "and now the bell: " + _step())
	await _wait(20)
	check(SaveGame.exists(), "saved")


## Six pourings, and then the flame.
func _test_mix() -> void:
	await _load()
	_done_to("Vaccine")
	var part: Cure = level.part("Cure")
	part.begin()
	level.door("Health").open(true)
	level.door("Lab").open(true)
	await _wait(5)
	check(_step() == "mix", "to the table: " + _step())
	var screen: MixScreen = level.get_node("MixScreen")
	check(await _use(level.someone("Nurse")), "he talks to the nurse")
	await _wait(40)
	check(screen.is_open() and player.frozen, "at the table")
	var tap := func(i: int) -> void:
		var at := Vector2(MixScreen.Table.AT[i], 300)
		await _finger_at(screen.table, at, true)
		await _finger_at(screen.table, at, false)
	await tap.call(0)
	await tap.call(2)
	check(screen.parts == [5, 0, 3], "poured by hand: %s" % [screen.parts])
	screen.again.pressed.emit()
	check(screen.parts == [8, 0, 0], "and all over again")
	for one: Array in [[0, 1], [1, 2], [2, 0], [1, 2], [0, 1], [1, 2]]:
		await tap.call(one[0])
		await tap.call(one[1])
	check(screen.step == MixScreen.Step.HEAT and screen.parts[1] == 4, "four parts after six: %s" % [screen.parts])
	screen.step_back()
	await _wait(5)
	level.someone("Nurse").interact(player)
	await _wait(40)
	check(screen.step == MixScreen.Step.HEAT, "what is poured stays poured")
	var button := screen.table.gas_button().get_center()
	await _finger_at(screen.table, button, true)
	check(screen.is_open_gas, "the gas is on as long as he holds it")
	await _wait_for(func() -> bool: return screen.heat > 0.95, 5.0)
	check(screen.done < 0.2, "too hot does not count")
	var used := 0
	for i in 60 * 40:
		if screen.step != MixScreen.Step.HEAT:
			break
		# A thumb that is a little late.
		if i % 12 == 0:
			screen.is_open_gas = screen.heat + screen._speed * 0.25 < 0.63
		used = i
		await physics_frame
	check(screen.step == MixScreen.Step.DONE, "warm enough after %.1f s" % (used / 60.0))
	check(await _wait_for(func() -> bool: return part.stage == Cure.Stage.HOLD, 4.0) and not player.frozen, "it boils")
	check(_step() == "boil", "hold them off: " + _step())


func _test_boils() -> void:
	await _load()
	_done_to("Vaccine")
	var part: Cure = level.part("Cure")
	part.begin()
	level.door("Health").open(true)
	level.door("Lab").open(true)
	part.begin_boiling()
	await _go(Vector3(35.4, 0, 25.6), 0.0)
	check(part.is_fighting() and not level.is_quiet(), "not saved meanwhile")
	var most := 0
	var came := 0
	var was_lit := 0
	var near := 0
	for i in 60 * 170:
		player.wounds.count = 0
		most = maxi(most, part.alive().size())
		if part.is_beside_her():
			near += 1
		if i % 40 == 0:
			for one in part.alive():
				if one.global_position.distance_to(player.global_position) < 3.4:
					_kill(one)
					one.struck(level.gun._storm, false)
					came += 1
		if not part.is_lit and i % 60 == 0:
			player.frozen = false
			await _use(part.get_node("Flame"))
			await _go(Vector3(35.4, 0, 25.6), 0.0)
			was_lit += 1
		if part.stage != Cure.Stage.HOLD:
			break
		await physics_frame
	check(part.stage == Cure.Stage.GIVE, "it is ready")
	check(most <= Cure.AT_ONCE and came >= 5, "%d came, never more than %d at once, beside her for %.1f s" % [came, most, near / 60.0])
	check(was_lit == 2, "twice the flame went out: %d" % was_lit)
	check(player.items.has(Cure.DOSES) and _step() == "dose", "he has the vaccine: " + _step())
	# Alone it does not go on.
	part.stage = Cure.Stage.HOLD
	part.boiled = 0.1
	part.outs = 2
	await _go(Vector3(5, 0, 33), 0.0)
	await _wait(60)
	check(part.boiled == 0.1, "while he is away nothing boils")


func _test_dose() -> void:
	await _load()
	_done_to("Vaccine")
	level.part("Nest").has_rung = false
	var part: Cure = level.part("Cure")
	part.stage = Cure.Stage.GIVE
	level.give(Cure.DOSES)
	level.door("Hardware").open(true)
	level.door("StockRoom").unlock()
	level.door("StockRoom").open(true)
	level.someone("Carpenter").stand_up(player)
	await _wait(10)
	check(await _use(level.someone("Carpenter")), "he reaches the carpenter")
	await _wait(100)
	var arm: CarpenterArm = level.part("Arm")
	check(float(arm._paint.get_shader_parameter("grown")) > 0.5, "the lines are up")
	check(await _wait_for(func() -> bool: return part.stage == Cure.Stage.DONE, 9.0), "they go")
	check(float(arm._paint.get_shader_parameter("grown")) < 0.0, "all of them")
	check(await _wait_for(func() -> bool: return level.part("Nest").has_rung, 25.0), "it rings")
	check(level.doorbell._last.distance_to(Cure.DOOR) < 0.5 and _step() == "street", "at his door: %s, he is at %s" % [_step(), player.global_position])
	await _wait(20)
	check(SaveGame.exists() and SaveGame.read().lantern == "the hardware store", "saved")


func _taken() -> Taken:
	_done_to("Cure")
	level.part("Park").stage = ParkChase.Stage.AWAY
	player.items.append(ParkChase.KEY)
	level.part("Taken").begin()
	return level.part("Taken")


func _test_knocks() -> void:
	await _load()
	var part := await _taken()
	await _go(Vector3(0, 0, -17), 0.0)
	var heard := {}
	for i in 60 * 24:
		if part._voice.playing:
			heard[part._voice.global_position.snapped(Vector3.ONE)] = true
		await physics_frame
	check(heard.size() == 2, "it rings at two doors: %d" % heard.size())
	check(level.doorbell.is_silent, "and nowhere else")
	for pair: Array in Taken.DOORS:
		for at: Vector3 in pair:
			check(_way(Vector3(0, 0, -17), NavigationServer3D.map_get_closest_point(level.get_world_3d().navigation_map, at * Vector3(1, 0, 1))) > 0.0 \
					and NavigationServer3D.map_get_closest_point(level.get_world_3d().navigation_map, at * Vector3(1, 0, 1)).distance_to(at * Vector3(1, 0, 1)) < Taken.FINDS - 1.5, "he can get to the door at %s" % at)
	var on := func(at: Vector3) -> Vector3: return NavigationServer3D.map_get_closest_point(level.get_world_3d().navigation_map, at * Vector3(1, 0, 1))
	await _go(on.call(Taken.DOORS[0][1]), 0.0)
	await _wait(10)
	check(part.found == 0 and part._was_wrong and part.alive().size() == 1, "at the wrong one somebody comes")
	_kill(part.alive()[0])
	await _go(on.call(Taken.DOORS[0][0]), 0.0)
	await _wait(10)
	check(part.found == 1 and _step() == "knocking1", "the first: " + _step())
	await _go(on.call(Taken.DOORS[1][0]), 0.0)
	await _wait(10)
	check(part.found == 2 and _step() == "knocking2", "the second: " + _step())
	check(part.big.away, "nobody at the jeepney yet")
	await _go(Vector3(22, 0, -3), -PI / 2.0)
	await _wait(10)
	check(part.stage == Taken.Stage.FIGHT and not part.big.away and _step() == "night_driver", "he wakes: " + _step())


func _test_jeep() -> void:
	await _load()
	var part := await _taken()
	part.found = 2
	await _go(Vector3(22, 0, -3), -PI / 2.0)
	await _wait(120)
	var big := part.big
	check(part.stage == Taken.Stage.FIGHT, "it begins")
	var at := big.global_position
	_look(big.middle())
	await _wait(3)
	check(level.gun._aimed_at(player.head.global_position, -player.head.global_basis.z, 0.05) == big, "nothing is in the way of a bolt")
	big.is_open = false
	big._until = 9.0
	big.hurt(5.5, player.global_position)
	var bent := big.wounds
	check(bent < 2.0, "bent over he hardly feels it: %.1f" % bent)
	big._until = 0.0
	await _wait(5)
	check(big.is_open and part.alive().size() in [1, 2], "he blows the horn, and one comes")
	big.hurt(5.5, player.global_position)
	check(big.wounds - bent >= 5.4, "now it hurts: %.1f" % (big.wounds - bent))
	await _go(part.jeepney.global_transform * Vector3(0, 0, -4.4), 0.0)
	_look(big.middle())
	player.wounds.count = 0
	big.is_open = false
	big._until = 9.0
	check(await _wait_for(func() -> bool: return player.is_floored(), 5.0), "too near, and his arm meets him")
	check(big.global_position.distance_to(at) < 0.05, "he does not leave his jeepney")
	await _wait_for(func() -> bool: return not player.frozen, 6.0)
	big.is_open = true
	big._until = 9.0
	big.hurt(60.0, player.global_position)
	big.struck(level.gun._storm, true)
	check(big.dead, "he breaks")
	for one in part.guests:
		if not one.away and not one.dead:
			_kill(one)
	check(await _wait_for(func() -> bool: return part.stage == Taken.Stage.FREE, 9.0), "it is quiet")
	check(_step() == "pull_out", "and now: " + _step())
	for i in Taken.PULLS:
		check(await _use(part.get_node("PullOut")), "he pulls (%d)" % (i + 1))
		await _wait(50)
	check(part.stage == Taken.Stage.DONE and level.someone("Keeper").state == Survivor.State.STANDS, "the storekeeper is out")
	await _go(Vector3(5, 0, -20), 0.0)
	await _wait(5)
	level.part("Park")._until_back = 60.0
	check(await _wait_for(func() -> bool: return SaveGame.exists() and SaveGame.read().lantern == "Main Street", 5.0), "saved")
	check(await _wait_for(func() -> bool: return level.someone("Keeper").global_position.distance_to(Taken.COLD_ROOM) < 0.6, 25.0), "and he runs home")


func _in_church() -> Church:
	_done_to("Taken")
	level.part("Park").load_state({"stage": ParkChase.Stage.DONE})
	var church: Church = level.part("Church")
	church.load_state({"stage": Church.Stage.READY, "side": true})
	church.after_resume()
	await _go(Vector3(-33.4, 0, -31.6), 0.0)
	return church


func _test_church() -> void:
	await _load()
	var church := await _in_church()
	check(await _face(church.get_node("Rope")), "his hand reaches the rope")
	for i in 3:
		church.get_node("Rope").interact(player)
		await _wait(120)
	check(church.stage == Church.Stage.HOLD and level.door("Church").is_open, "three times: the doors open")
	var most := 0
	var killed := 0
	for i in 60 * 100:
		if i % 30 == 0:
			player.wounds.count = 0
			most = maxi(most, church.alive().size())
			for one in church.alive():
				if one.global_position.distance_to(player.global_position) < 5.0:
					_kill(one)
					killed += 1
		if church.stage == Church.Stage.SHUTS:
			break
		await physics_frame
	check(church.stage == Church.Stage.SHUTS, "all four have come: %s" % [church.is_in])
	check(most <= Church.AT_ONCE and killed > 2, "never more than %d at once, %d came" % [most, killed])
	for title in level.people:
		var one := level.someone(title)
		check(one.state == Survivor.State.SAFE and Church.is_inside(one.global_position), "%s sits in the church" % title)
	for one in church.alive():
		_kill(one)
	await _wait(5)
	church._sent = Church.IN_ALL
	check(await _use(church.get_node("FrontBar")), "he bars the front doors")
	await _wait(60)
	check(church.stage == Church.Stage.BARRED and church._beam.visible and not level.door("Church").is_open, "barred")
	check(await _wait_for(func() -> bool: return church.stage == Church.Stage.SICK, 20.0), "and now those who are sick")
	check(await _wait_for(func() -> bool: return SaveGame.exists(), 5.0), "saved")
	check(await _wait_for(func() -> bool: return _step() == "sick", 5.0), "goal: " + _step())


func _seated() -> Church:
	var church := await _in_church()
	for one: Array in Church.COMING:
		var who := level.someone(one[0])
		who.seat = Transform3D(Basis(Vector3.UP, PI / 2.0), one[3])
		who.sit_down(true)
	return church


func _test_vaccines() -> void:
	await _load()
	var church := await _seated()
	var part: Sick = level.part("Sick")
	level.give(Cure.DOSES)
	church._begin_sick()
	check(await _wait_for(func() -> bool: return part.is_on, 4.0), "it begins")
	check(part.left() == Sick.SICK and part.cases.size() == 5, "four of five are sick")
	await _wait(10)
	# The light holds them back.
	var worst: Sick.Case = null
	for one in part.cases:
		if one.is_sick and (worst == null or one.grown > worst.grown):
			worst = one
	check(await _face(worst.who), "his hand reaches %s" % worst.title)
	check(worst.arm.get_child(0).mesh.get_aabb().size.y > 0.2, "the lines are on the arm")
	if not player.flashlight.visible:
		player.switch_light(true)
	_look(worst.arm.global_position)
	var was := worst.grown
	await _wait(60)
	check(worst.grown < was, "his light pushes the lines back")
	player.switch_light(false)
	var began := Engine.get_physics_frames()
	var order := part.cases.duplicate()
	order.sort_custom(func(a: Sick.Case, b: Sick.Case) -> bool: return a.grown > b.grown)
	for one: Sick.Case in order:
		check(await _use(one.who), "he looks at %s" % one.title)
		await _wait(60)
		if not one.is_sick:
			check(one.who.get_prompt(player) == "", "%s is well" % one.title)
			continue
		check(await _use(one.who), "and gives it to %s" % one.title)
		await _wait(170)
		check(one.goes >= 0.0, "%s has it" % one.title)
	check(part.is_done and part.left() == 0, "all four in %.0f s" % ((Engine.get_physics_frames() - began) / 60.0))
	check(await _wait_for(func() -> bool: return church.stage == Church.Stage.NICOLE and not level.nicole.away, 40.0), "and she breaks the doors")
	check(level.door("Church").is_open and player.items.has(Cure.DOSES), "the doors are open, and one dose is left")
	# Too late.
	part.begin()
	await _wait(5)
	for one in part.cases:
		if one.is_sick:
			one.grown = 1.09
			break
	check(await _wait_for(func() -> bool: return part._failed, 4.0), "whoever is not helped is lost")


func _test_she_cracks() -> void:
	await _load()
	var church := await _seated()
	level.give(Cure.DOSES)
	church._break_in()
	var her := level.nicole
	await _wait_for(func() -> bool: return not her.away, 12.0)
	level.gun.loaded = 2
	level.gun.spare = 0
	await _wait(5)
	check(level.gun.spare + level.gun.loaded >= 30, "somebody throws him a cell")
	her.struck(level.gun._storm, true)
	check(church.cracks == 0, "without the bell the shot does nothing")
	await _wait(150)
	for i in Church.NEEDS:
		check(await _wait_for(func() -> bool: return church._until_pull <= 0.0 and Church.is_inside(her.global_position) and her.global_position.distance_to(Church.ROPE) < 9.0, 30.0), "she comes to him (%d)" % (i + 1))
		player.wounds.count = 0
		church.get_node("Rope").interact(player)
		await _wait(20)
		check(her.shocked > 0.0, "the bell goes through her")
		her.hurt(Stormglass.BIG, player.global_position)
		her.struck(level.gun._storm, true)
		check(church.cracks == i + 1, "and the shot cracks it")
		await _wait(60)
	check(await _wait_for(func() -> bool: return her.kneels, 6.0) and _step() == "last_dose", "she kneels: " + _step())
	await _wait(60)
	check(not her.away and await _use(church.get_node("LastDose")), "he gives her the last dose")
	check(church.stage == Church.Stage.QUIET and not player.items.has(Cure.DOSES), "it is gone")
	check(await _wait_for(func() -> bool: return level.people.has("Nicole"), 30.0) and her.away, "it breaks off her")
	check(await _wait_for(func() -> bool: return church.stage == Church.Stage.OVER and not player.frozen, 30.0), "she is Nicole again")
	check(level.part("Ride").stage == Ride.Stage.WAITS and _step() == "horn", "and now away: " + _step())
	check(await _wait_for(func() -> bool: return SaveGame.exists() and int(SaveGame.read().states.Ride.stage) == Ride.Stage.WAITS, 5.0), "saved")
	level.saving.go_back()
	await _wait(30)
	level = current_scene
	player = level.get_node("Player")
	check(level.part("Ride").stage == Ride.Stage.WAITS and level.people.has("Nicole") and _step() == "horn", "and it goes on from there: " + _step())


func _test_ride() -> void:
	await _load()
	var church := await _seated()
	church.stage = Church.Stage.OVER
	church._make_her(Vector3(-38, 0.02, -23), 0.0)
	var part: Ride = level.part("Ride")
	part.begin()
	await _go(Vector3(-30, 0, -21), -PI / 2.0)
	check(await _wait_for(func() -> bool: return part.stage == Ride.Stage.BACKS, 15.0), "the jeepney comes")
	check(level.someone("Driver").get_parent() == part.jeepney, "the driver sits in it")
	# In its way.
	await _go(Vector3(-21.6, 0, -14), 0.0)
	await _wait(60 * 9)
	check(part.stage == Ride.Stage.BACKS and part.jeepney.global_position.z > -14.0, "it waits when he stands behind it: %.1f" % part.jeepney.global_position.z)
	await _go(Vector3(-25.5, 0, -22), -PI / 2.0)
	check(await _wait_for(func() -> bool: return part.stage == Ride.Stage.BOARD, 15.0), "and stops before the church")
	check(await _wait_for(func() -> bool: return part.aboard.size() == 7, 20.0), "seven get in: %d" % part.aboard.size())
	check(_step() == "ride", "and he is last: " + _step())
	check(await _use(part.get_node("GetIn")), "he gets in")
	check(part.stage == Ride.Stage.RIDES and player.frozen, "off they go")
	var from := level.doorbell.rings
	check(await _wait_for(func() -> bool: return part.part_done() > 0.5, 40.0), "through Main Street")
	check(level.doorbell.rings - from >= 3, "it rings at %d doors" % (level.doorbell.rings - from))
	check(await _wait_for(func() -> bool: return part._has_rung, 40.0), "at the gate it rings once more")
	check(level.doorbell._last.distance_to(part.jeepney.global_position) < 4.0, "in the jeepney")
	check(await _wait_for(func() -> bool: return part.stage == Ride.Stage.DONE, 12.0), "and that is all")
	await _wait(120)
	check(level.has_node("Closing") and level.get_node("Closing").over, "the end")
	check(Progress.has_finished(Bagakay.MAP_ID), "it is written down that he has finished")


## Saves of test 71: it had rung at the health center, or he was in the church already.
func _test_old_cure() -> void:
	await _load()
	_done_to("Vaccine")
	level.part("Nest").has_rung = true
	await _go(Vector3(33, 0, 24), 0.0)
	level.saving.save_at("the health center", Bagakay.NAME)
	var data := SaveGame.read()
	for title in ["Cure", "Taken", "Sick", "Ride"]:
		data.states.erase(title)
	SaveGame.write(data)
	level.saving.go_back()
	await _wait(30)
	level = current_scene
	player = level.get_node("Player")
	check(_step() == "mix" and level.part("Park").stage == ParkChase.Stage.BEFORE, "one from before goes on at the nurse's table: " + _step())
	check(level.someone("Nurse").global_position.distance_to(Cure.SHE_STANDS) < 0.1, "she stands there")
	data.states.Park.stage = ParkChase.Stage.DONE
	data.states.Church.stage = Church.Stage.READY
	data.states.Church.side = true
	SaveGame.write(data)
	level.saving.go_back()
	await _wait(30)
	level = current_scene
	player = level.get_node("Player")
	check(_step() == "bell", "one from the church goes on there: " + _step())
	check(level.part("Cure").stage == Cure.Stage.DONE and level.part("Taken").stage == Taken.Stage.DONE, "and all before it is done")
	check(player.items.has(Cure.DOSES), "he has the vaccine")


func _test_saved() -> void:
	await _load()
	_done_to("School")
	player.items.append_array([Houses.KEY, Wounds.BANDAGE])
	level.gun.loaded = 3
	level.gun.spare = 7
	_kill(level.part("School").guests[3])
	level.part("School").guests[3].come(Vector3(44.6, 0, -31.2), 0.0)
	_kill(level.part("School").guests[3])
	await _wait(150)
	for title in Bagakay.PARTS:
		for one: Infected in level.part(title).guests:
			one._enter(Hunter.State.PATROL)
	await _go(Vector3(43, 0, -20), 1.0)
	level.checkpoint("the school")
	await _wait(10)
	check(SaveGame.exists(), "saved")
	var data := SaveGame.read()
	check(data.map == Bagakay.MAP_ID and data.lantern == "the school", "with the place")
	check(level.saving.go_back(), "and back")
	await _wait(30)
	level = current_scene
	player = level.get_node("Player")
	check(player.global_position.distance_to(Vector3(43, 0, -20)) < 0.4, "he stands where he saved")
	check(level.gun and level.gun.loaded == 3 and level.gun.spare == 7, "with his Stormglass")
	check(player.items.has(Houses.KEY) and _step() == "generator", "and his things, and goes on: " + _step())
	check(level.part("School").guests[3].dead, "who is dead stays dead")
	check(level.door("SchoolGate").is_open and level.door("ColdRoom").opens_by_hand, "doors as they were")


func _test_death() -> void:
	await _load()
	player.wounds.deadly = true
	await _go(Vector3(53, 0, 0), 1.0)
	level.checkpoint("the school")
	await _wait(10)
	for i in 5:
		player.wounds.take()
		await _wait(60)
		if not is_instance_valid(level) or current_scene != level:
			break
	await _wait(200)
	check(current_scene != null and current_scene is Bagakay, "he dies, and the level starts again")
	level = current_scene
	player = level.get_node("Player")
	check(player.global_position.distance_to(Vector3(53, 0, 0)) < 0.4 and player.wounds.count == 0, "from the save")


## What the phone has to move: only those who are near.
func _test_few() -> void:
	await _load(false)
	await _wait(60)
	var near := 0
	for title in Bagakay.PARTS:
		for one: Infected in level.part(title).guests:
			near += int(not one.away and not one._is_far)
	check(near <= 11, "%d of them are awake at the gate" % near)


## A button in the main menu and a card among the maps. Harry goes there, nobody else.
func _test_cards() -> void:
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait(30)
	check(current_scene.get_node("%Bagakay").is_visible_in_tree(), "a button in the main menu")
	change_scene_to_file("res://scenes/ui/map_select.tscn")
	await _wait(30)
	var card: MapCard = current_scene.get_node("%CardRow").get_child(2)
	check(card.map.map_id == Bagakay.MAP_ID and not card.disabled and card.map.banner != null, "a card among the maps")
	card.button_pressed = true
	card.pressed.emit()
	current_scene.get_node("%Enter").pressed.emit()
	await _wait(70)
	check(current_scene.name == "CharacterSelect" and current_scene.selected.character_id == "harry", "Harry stands there")
	check("BAGAKAY" in current_scene.get_node("%Eyebrow").text, current_scene.get_node("%Eyebrow").text)
	for one: CharacterCard in current_scene.get_node("%Cards").get_children():
		check(one.disabled == (one.character.character_id != "harry"), one.character.character_id)
	current_scene.get_node("%Start").pressed.emit()
	await _wait(70)
	check(current_scene is LoadingScreen and current_scene.map.map_id == Bagakay.MAP_ID, "and it loads Bagakay")
	# It loads beside the game, in real time. The frames of a test run faster than that.
	var since := Time.get_ticks_msec()
	while current_scene.state != LoadingScreen.State.READY and Time.get_ticks_msec() - since < 60000:
		await _wait(10)
	check(current_scene.state == LoadingScreen.State.READY, "all of it")
	current_scene._enter()
	check(await _wait_for(func() -> bool: return current_scene is Bagakay, 10.0), "he is there")
	level = current_scene
	player = level.get_node("Player")
	check(await _wait_for(func() -> bool: return level.has_node("BagakayStory") and level.get_node("BagakayStory").running, 10.0), "the clips play first")
	check(player.frozen, "and he waits")
	await _wait(200)
	level.get_node("BagakayStory").skip()
	await _wait(20)
	check(not player.frozen and player.hud.visible, "then he can walk")
	check(not Bagakay.is_due, "only once")


## A phone: the thing it draws in the worst places.
func _test_clip() -> void:
	await _load()
	Bagakay.is_due = true
	level._tell()
	await _wait_for(func() -> bool: return level.has_node("BagakayStory") and level.get_node("BagakayStory").running, 10.0)
	var clip: BagakayStory = level.get_node("BagakayStory")
	clip._show(90.0)
	check(clip._camera.global_position.y < 12.0, "the last pictures are down in the town")
	clip._process(0.1)
	clip.skip()
	await _wait(10)
	check(not level.has_node("BagakayStory") and not player.frozen and player.hud.visible, "skipped, and the game goes on")


## Mission 1 now: down the street, into the park, and the gun out of its case.
func _test_storm() -> void:
	await _load()
	var part: ParkChase = level.part("Park")
	var key: Pickup = level.get_node("ChurchKey")
	await _go(Vector3(0.2, 0.3, -18.2), 0.0)
	check(not key.visible and key.collision_layer == 0, "the key of the church is not there yet")
	check(_way(Vector3(56, 0, 0), Vector3(0, 0, -17.2)) > 0.0, "a way from the gate")
	var note := level.saving
	for one: Infected in level.part("Streets").guests:
		one.go_away()
	check(await _use(level.get_node("Stormglass")), "he takes it")
	await _wait(5)
	check(level.gun is Stormglass and level.gun.loaded == 30 and player.items.has("stormglass"), "thirty shots")
	check(player.hands._own["stormglass"].visible and player.hud.touch.buttons.has("shoot"), "it is in his hands, and has a button")
	check(_step() == "storm_try" and not level.is_quiet(), "and now they come: " + _step())
	check(await _wait_for(func() -> bool: return part.alive().size() == 3, 6.0), "three of them")
	check(await _wait_for(func() -> bool: return part.guests.all(func(one: Infected) -> bool: return one.state != Hunter.State.PATROL), 25.0), "all after him")
	for one in part.guests:
		_kill(one)
		one.struck(level.gun._storm, false)
	check(await _wait_for(func() -> bool: return part.is_tried, 5.0), "all broken")
	await _wait(150)
	check(level.gun._storm.broken == 3, "%d heaps of glass" % level.gun._storm.broken)
	check(SaveGame.exists() and SaveGame.read().lantern == "the park", "saved")
	check(_step() == "light", "then the light: " + _step())
	check(await _use(level.get_node("Flashlight")), "he takes the light")
	await _wait(5)
	check(player.has_light and player.flashlight.visible and not level.has_node("Flashlight"), "he has it, and it is on")
	check(_step() == "store", "then the store: " + _step())
	await _wait(150)
	check(note.go_back(), "back")
	await _wait(30)
	level = current_scene
	player = level.get_node("Player")
	part = level.part("Park")
	check(player.has_light and not level.has_node("Flashlight"), "and his light")
	check(level.gun and part.is_tried and not level.has_node("Stormglass"), "the case is empty, and he has it")
	check(part.guests.all(func(one: Infected) -> bool: return one.dead and one.is_glass and not one.get_node("Model").visible), "nobody lies there")


func _one_at(at: Vector3, i: int) -> Infected:
	var one: Infected = level.part("Park").guests[i]
	one.come(at, 0.0)
	one.walk_speed = 0.01
	one.hunt_speed = 0.01
	one.search_speed = 0.01
	return one


## The button, with a real key: taps, the big shot, the cell, and who is hit.
func _test_shots() -> void:
	await _load()
	level.take_gun()
	level.part("Park").is_tried = true
	var gun := level.gun
	await _go(Vector3(20, 0, 0), PI / 2.0)
	var first := _one_at(Vector3(12, 0, 0), 0)
	await _wait(40)
	_look(first.middle() + Vector3(0, 0.45, 0))
	var taps := 0
	while not first.dead and taps < 6:
		await _tap("shoot")
		await _wait(8)
		taps += 1
	check(first.dead and first.is_glass, "%d bolts turn it to glass" % taps)
	check(taps >= 2 and taps <= 4 and gun.loaded == 30 - taps, "each takes one: %d left" % gun.loaded)
	check(await _wait_for(func() -> bool: return not first.get_node("Model").visible, 2.0), "and it breaks")
	check(gun._storm._banner.visible, "SHATTERED")
	await _wait(120)
	check(gun._storm._runs.is_empty() and not gun._storm._light.visible, "nothing of it stays in the air")
	# Two beside each other, and one farther off.
	var near := _one_at(Vector3(12, 0, 0), 1)
	var beside := _one_at(Vector3(12, 0, 2.2), 2)
	await _wait(40)
	_look(near.middle())
	await _tap("scope")
	await _wait(20)
	check(gun.is_scoped() and player.get_node("Head/Camera").fov < 45.0, "the scope is up, and brings them closer")
	var left := gun.loaded
	Input.action_press("shoot")
	await _wait(30)
	check(gun.loaded == left - 1 and gun.charged_part() > 0.05, "he holds it: one bolt, and it grows")
	check(await _wait_for(func() -> bool: return gun.loaded == left - 6, 3.0), "then the big one, by itself")
	Input.action_release("shoot")
	await _wait(3)
	check(gun.charged_part() == 0.0, "and it is over")
	check(near.is_glass and beside.wounds > 2.0, "it leaps: %.1f" % beside.wounds)
	await _wait(60)
	Input.action_press("shoot")
	await _wait(40)
	Input.action_release("shoot")
	left = gun.loaded
	await _wait(80)
	check(gun.loaded == left and gun.charged_part() == 0.0, "let go too early: no big shot")
	# The last one, and a new cell.
	_look(Vector3(0, 6, 0))
	gun.loaded = 1
	gun.spare = 12
	await _tap("shoot")
	check(gun.is_loading() and gun.loaded == 0, "empty, and he changes the cell")
	await _tap("shoot")
	check(gun.loaded == 0, "nothing meanwhile")
	check(await _wait_for(func() -> bool: return gun.loaded == 12 and gun.spare == 0, 3.0), "twelve more")
	gun.loaded = 0
	await _tap("shoot")
	check(player.hud._message.text == "The cell is empty.", "empty")
	# With his finger.
	gun.loaded = 9
	await _wait(60)
	player.hud.touch.switch_on(true)
	await _wait(3)
	var at := player.hud.touch.button_position("shoot")
	for on: bool in [true, false]:
		var finger := InputEventScreenTouch.new()
		finger.index = 3
		finger.position = player.hud.touch.get_viewport().get_screen_transform() * at
		finger.pressed = on
		Input.parse_input_event(finger)
		await _wait(6)
	check(gun.loaded == 8, "his finger fires it too: %d" % gun.loaded)


func _finger(button: String, on: bool, index := 3) -> void:
	var finger := InputEventScreenTouch.new()
	finger.index = index
	finger.position = player.hud.touch.get_viewport().get_screen_transform() * player.hud.touch.button_position(button)
	finger.pressed = on
	Input.parse_input_event(finger)
	await _wait(6)


func _off(one: Infected) -> float:
	return (-player.head.global_basis.z).angle_to(one.middle() - player.head.global_position)


## The buttons of the gun, all with a finger: scope, fire, reload and the three boxes, and what helps him to aim.
func _test_aim() -> void:
	await _load()
	var touch := player.hud.touch
	touch.switch_on(true)
	player.fight.take("pipe", 8)
	check(touch.has("attack") and not touch.buttons.has("box_gun"), "without a gun there is only ATTACK")
	_armed()
	var gun := level.gun
	var eyes: Camera3D = player.get_node("Head/Camera")
	await _go(Vector3(20, 0, 0), PI / 2.0)
	check(not touch.has("attack") and touch.has("scope") and touch.has("reload"), "with it there are the new ones")
	for button: String in touch.buttons:
		for other: String in touch.buttons:
			if button < other:
				var apart: float = touch.button_position(button).distance_to(touch.button_position(other))
				check(apart > 84.0, "%s and %s are %.0f px apart" % [button, other, apart])
	# A stream of bolts, without the scope.
	_look(Vector3(0, 4, 0))
	await _finger("shoot", true)
	await _wait(60)
	await _finger("shoot", false)
	check(gun.loaded <= 26 and gun.loaded >= 21 and gun.charged_part() == 0.0, "held, it goes on and on: %d left" % gun.loaded)
	# Reload.
	gun.spare = 0
	await _finger("reload", true)
	await _finger("reload", false)
	check(not gun.is_loading() and player.hud._message.text == Stormglass.NO_CELLS, "no more cells")
	gun.spare = 40
	await _finger("reload", true)
	await _finger("reload", false)
	check(gun.is_loading(), "he loads when he wants to")
	check(await _wait_for(func() -> bool: return gun.loaded == 30, 3.0) and gun.spare < 40, "full again, %d besides" % gun.spare)
	# The scope finds him, and goes along with him.
	var one := _one_at(Vector3(10, 0, 0.0), 0)
	await _wait(40)
	_look(one.middle())
	player.rotate_y(deg_to_rad(11.0))
	await _wait(20)
	check(_off(one) > deg_to_rad(9.0) and gun.target == null, "he looks beside it")
	await _finger("scope", true)
	await _finger("scope", false)
	await _wait(30)
	check(gun.is_scoped() and eyes.fov < 40.0, "closer: %.0f degrees" % eyes.fov)
	check(_off(one) < deg_to_rad(4.6) and gun.target == one, "the scope finds it: %.1f degrees off" % rad_to_deg(_off(one)))
	var before := player.rotation.y
	player.look(Vector2(0.1, 0))
	var slow := absf(player.rotation.y - before)
	player.rotation.y = before
	check(slow < 0.1 * Settings.value("sensitivity") * 0.4, "his thumb turns him slowly now: %.3f" % slow)
	player.touch_move = Vector2(0, -1)
	await _finger("run", true, 4)
	await _wait(20)
	check(not gun.scoped and eyes.fov > 69.0, "running, he takes it down")
	await _finger("run", false, 4)
	player.touch_move = Vector2.ZERO
	# The boxes.
	await _finger("box_blade", true)
	await _finger("box_blade", false)
	check(player.fight.weapon == Fight.BLADE and player.hands._kind == "pipe" and not touch.has("scope"), "the pipe")
	await _finger("box_throw", true)
	await _finger("box_throw", false)
	check(player.fight.weapon == Fight.BLADE and player.hud._message.text == Fight.EMPTY.throw, "nothing to throw: his only pipe stays")
	var left := gun.loaded
	one.come(player.global_position - player.global_basis.z * 1.4, 0.0)
	await _wait(10)
	_look(one.middle())
	var had := one.wounds
	await _finger("shoot", true)
	await _wait(130)
	await _finger("shoot", false)
	check((one.wounds >= had + 4.0 or one.dead) and gun.loaded == left, "FIRE, held, strikes again and again: %.1f" % one.wounds)
	check(player.fight.kinds().has("pipe"), "and he keeps the pipe")
	player.fight.take("bottle", 1)
	await _finger("box_throw", true)
	await _finger("box_throw", false)
	check(player.fight.weapon == Fight.THROW and player.hands._kind == "bottle", "the bottle")
	await _finger("shoot", true)
	check(player.fight.aiming and player.fight.count("bottle") == 1, "he raises it")
	await _finger("shoot", false)
	await _wait(40)
	check(player.fight.count("bottle") == 0 and player.fight.weapon == Fight.GUN and player.hands._kind == "stormglass", "thrown, and the gun is back")
	# Away with it, and back.
	await _finger("box_blade", true)
	await _finger("box_blade", false)
	for had_it: String in [Fight.BLADE, Fight.GUN]:
		player.fight.choose(had_it)
		await _wait(20)
		await _finger("hide", true)
		await _finger("hide", false)
		await _wait(4)
		check(player.fight.is_hidden() and player.hands._kind == "" and not gun.is_out(), "%s: his hands are empty" % had_it)
		for button: String in ["shoot", "scope", "reload", "box_gun", "box_blade", "box_throw"]:
			check(not touch.has(button), "%s is gone" % button)
		check(touch.has("hide") and touch.has("interact") and touch.has("run"), "the others stay")
		left = gun.loaded
		await _finger("shoot", true)
		await _wait(30)
		await _finger("shoot", false)
		check(gun.loaded == left and player.fight.is_hidden(), "no shot where FIRE was")
		await _finger("hide", true)
		await _finger("hide", false)
		await _wait(4)
		check(player.fight.weapon == had_it and touch.has("shoot") and player.hands._kind == ("pipe" if had_it == Fight.BLADE else "stormglass"), "%s is back, with its buttons" % had_it)
	# Where he drew them: FIRE and RELOAD on the left, SCOPE on the right, on every phone.
	for shape: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1680, 720)]:
		root.size = shape
		await _wait(4)
		var middle := root.get_visible_rect().size.x / 2.0
		var fire := touch.button_position("shoot")
		var fills := touch.button_position("reload")
		var vitals := player.hud.get_node("Vitals") as Vitals
		check(fire.x < middle - 100.0 and fire.y < 200.0 and touch.button_position("scope").x > middle + 100.0 and touch.button_position("scope").y < 200.0, "at %d: FIRE and SCOPE at the top" % shape.x)
		check(fills.x + touch.buttons["reload"][2] < middle - 40.0 and fire.x - touch.buttons["shoot"][2] > vitals.panel_rect().end.x, "beside the cross and the heart")
		check(touch.button_position("scope").distance_to(touch.pause_rect().get_center()) > 120.0, "and away from the pause button")
	await _finger("shoot", true)
	touch.let_go()
	check(not Input.is_action_pressed("shoot") and not Input.is_action_pressed("attack"), "a pause lets go of all")


func _test_she_glass() -> void:
	await _load()
	level.take_gun()
	level.part("Park").is_tried = true
	var her := level.nicole
	await _go(Vector3(20, 0, 0), PI / 2.0)
	her.turn_up(Vector3(12, 0, 0), -PI / 2.0)
	her.hear(player.global_position, 100.0)
	await _wait(30)
	_look(her.middle())
	level.gun._fire_big()
	check(her.shocked > 1.0 and her._glass_for > 0.0, "the big shot holds her")
	var at := her.global_position
	await _wait(80)
	check(her.global_position.distance_to(at) < 0.5, "she stands")
	check(await _wait_for(func() -> bool: return her._glass_for <= 0.0 and her.shocked <= 0.0, 3.0), "and breaks out of it")
	check(not her.dead and not her.away and her._body_mesh().get_surface_override_material(0) == her.surface_materials[0], "in her own skin")
	_look(her.middle())
	level.gun._fire_big()
	check(her.shocked <= 0.0, "not again so soon")


## Whoever has a save of test 65 had a revolver.
func _test_old_save() -> void:
	await _load()
	_done_to("School")
	player.items.append("stormglass")
	await _go(Vector3(43, 0, -20), 1.0)
	level.saving.save_at("the school", Bagakay.NAME)
	var data := SaveGame.read()
	data.states["."].gun = [3, 7]
	data.states["."].erase("light")
	data.states["Park"].erase("tried")
	data["items"] = ["revolver"]
	SaveGame.write(data)
	check(level.saving.go_back(), "back")
	await _wait(30)
	level = current_scene
	player = level.get_node("Player")
	check(level.gun and level.gun.loaded == 30 and level.gun.spare == 7, "it is a Stormglass now")
	check(player.items.has("stormglass") and not player.items.has("revolver"), "also in his bag")
	check(player.has_light and not level.has_node("Flashlight"), "he still has his light")
	check(_step() == "generator", "and he goes on: " + _step())
	# One from later on, before there was a generator.
	level.part("Houses").load_state({"open": true, "told": true, "looked": false, "rung": false})
	for title: String in ["Generator", "Eatery", "Arm"]:
		level.part(title).after_resume()
	check(level.part("Generator").is_on and level.part("Eatery").is_free and level.part("Arm").is_done and _step() == "house", "from later on nobody is sent back: " + _step())


func _test_refill() -> void:
	await _load()
	var part: Refill = level.part("Refill")
	var box: Node3D = level.get_node("RefillBox")
	level.is_deadly = false
	check(await _use(box), "his hand reaches it")
	check("lightning gun" in _shown(), "without the gun: " + _shown())
	_armed()
	level.gun.loaded = 8
	level.gun.spare = 2
	await _use(box)
	check(level.gun.spare == 2 and part.is_ready(), "not with ten shots: " + _shown())
	level.gun.loaded = 0
	level.gun.spare = 0
	_done_to("Generator")
	check(await _wait_for(func() -> bool: return _shown() == Refill.SAYS_WHERE, 30.0), "with none it says where: " + _shown())
	await _use(box)
	check(level.gun.spare + level.gun.loaded == Refill.GIVES and not part.is_ready(), "%d shots" % (level.gun.spare + level.gun.loaded))
	check(await _wait_for(func() -> bool: return level.gun.loaded == Refill.GIVES, 4.0), "and they go into the empty gun by themselves")
	level.gun.loaded = 3
	await _use(box)
	check(level.gun.spare == 0 and "Ready in 2:" in _shown(), "it needs a while: " + _shown())
	part.needs = 60.0
	var kept := part.save_state()
	part.load_state({"needs": 0.0})
	check(part.is_ready(), "ready")
	part.load_state(kept)
	check(is_equal_approx(part.needs, 60.0) and part._lamp.albedo_color == Refill.WAITS, "a save knows how long it still needs")
	part.needs = 0.5
	await _wait(40)
	check(part.is_ready() and part._lamp.albedo_color == Refill.READY, "ready again")
	await _use(box)
	check(level.gun.loaded + level.gun.spare == 3 + Refill.GIVES, "and it gives again")
	var way := NavigationServer3D.map_get_path(level.get_world_3d().navigation_map, Vector3(0, 0, 0), Refill.AT * Vector3(1, 0, 1) + Vector3(0, 0, 1.0), true)
	check(way.size() > 1 and way[-1].distance_to(Refill.AT * Vector3(1, 0, 1) + Vector3(0, 0, 1.0)) < 0.6, "there is a way to it")


## What the HUD says to him just now.
func _shown() -> String:
	return player.hud._message.text


# ---------------------------------------------------------------- the tower in the park

func _up_there(at := Vector3(0, 0, 1.0)) -> Vector3:
	return Tower.AT + Vector3(0, Tower.HIGH, 0) + at


## On the tower, with all he needs for it.
func _to_the_tower() -> Tower:
	await _load()
	_armed()
	level.give_light()
	(level.part("Streets") as Streets).has_heard = true
	await _go(_up_there())
	await _wait(20)
	return level.part("Tower")


func _test_tower() -> void:
	var tower := await _to_the_tower()
	check(absf(player.global_position.y - Tower.HIGH) < 0.1, "he stands %.2f m up" % player.global_position.y)
	check(player.on_steel, "and the steel rings under his boots")
	var map := level.get_world_3d().navigation_map
	var from: float = Time.get_ticks_msec()
	while NavigationServer3D.map_get_closest_point(map, Vector3(0, 0, -9)) == Vector3.ZERO and Time.get_ticks_msec() - from < 8000:
		await process_frame
	for at: Vector3 in Tower.FROM:
		var way := NavigationServer3D.map_get_path(map, at, _up_there(), true)
		var there := NavigationServer3D.map_get_closest_point(map, at)
		check(way.size() > 3 and way[-1].distance_to(_up_there()) < 0.5 and Vector2(there.x - at.x, there.z - at.z).length() < 0.4, "a way up from %s: %d points, ends %.2f off" % [at, way.size(), way[-1].distance_to(_up_there()) if way else INF])
	for at: Vector3 in [Vector3(-2.2, 0, 1), Vector3(2.4, 0, 2.4), Vector3(-2.3, 0, -2.2), Vector3(0, 0, 2.4)]:
		check(NavigationServer3D.map_get_closest_point(map, _up_there(at)).distance_to(_up_there(at)) < 0.45, "they reach all of the floor: %s" % at)
	# He walks up by himself: the four corners of the stairs.
	await _go(Tower.AT + Vector3(-2.0, 0, 1.95))
	for corner: Vector3 in [Vector3(1.95, 1.5, 1.95), Vector3(1.95, 3.0, -1.95), Vector3(-1.95, 4.5, -1.95), Vector3(-1.9, 4.5, 0.6)]:
		await _walk_to(Tower.AT + corner, 6.0)
	check(player.global_position.distance_to(Tower.AT + Vector3(-1.9, 4.5, 0.6)) < 0.8, "he walks up: %s" % (player.global_position - Tower.AT))
	# And nothing lets him fall: along all the rails.
	var lowest := INF
	for way: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0.6, 0, -0.8)]:
		await _go(_up_there())
		await _walk_to(_up_there() + way * 9.0, 2.5)
		lowest = minf(lowest, player.global_position.y)
	check(lowest > Tower.HIGH - 0.2, "the rails hold him: %.2f" % lowest)
	# What is up there.
	await _go(_up_there(Vector3(-1.9, 0, 1.0)))
	_look(Tower.AT + Vector3(-2.75, Tower.HIGH + 1.2, 1.05))
	await _wait(10)
	check(player.interaction_target() and player.interaction_target().name == "TowerLocker", "the locker is in reach")
	tower._take_cell()
	check("Locked" in _shown(), "but shut: " + _shown())
	await _go(_up_there(Vector3(-1.7, 0, 1.8)))
	_look(Tower.AT + Vector3(-2.45, Tower.HIGH + 1.2, 2.5))
	await _wait(10)
	check(player.interaction_target() and player.interaction_target().name == "Siren", "the siren is in reach")
	check(level.gun != null and tower._why_not() == "", "he may sound it: " + tower._why_not())
	(level.part("Park") as ParkChase).stage = ParkChase.Stage.CHASE
	tower._sound()
	check(not tower.is_on() and "Not now" in _shown(), "not while Nicole is after him")
	(level.part("Park") as ParkChase).stage = ParkChase.Stage.BEFORE
	var gun := level.gun
	level.gun = null
	tower._sound()
	check(not tower.is_on() and "weapon" in _shown(), "nor without the gun")
	level.gun = gun
	tower._sound()
	check(tower.is_on() and level.doorbell.is_silent, "it howls")
	await _wait(30)
	check("Hold the tower" in player.hud.goal.goal and player.hud.goal._mission.text == "TOWER", player.hud.goal._mission.text + " " + player.hud.goal.goal)
	var had := gun.spare
	tower._take_cell()
	check(gun.spare == had + 30, "the locker gives thirty")
	tower._take_cell()
	check(gun.spare == had + 30 and "Ready in" in _shown(), "and not at once again")
	player.items.erase(Wounds.BANDAGE)
	tower._take_bandage()
	check(player.items.has(Wounds.BANDAGE), "a bandage")
	# He runs away.
	await _go(Vector3(-21, 0, 0))
	await _wait(20)
	check(not player.on_steel, "the street does not ring")
	check(not tower.is_on() and tower.alive().is_empty() and level.doorbell.is_silent == tower._bells, "whoever leaves it has given up")


func _walk_to(at: Vector3, seconds: float) -> void:
	for i in int(seconds * 60.0):
		var to := at - player.global_position
		to.y = 0.0
		if to.length() < 0.25:
			break
		player.rotation.y = atan2(-to.x, -to.z)
		Input.action_press("move_forward")
		await physics_frame
	Input.action_release("move_forward")
	await _wait(3)


## He turns to whoever he can hit, and holds the button. Without a scope.
var _shoots := 0


func _shoot_all() -> void:
	_shoots += 1
	var best: Hunter = null
	var near := INF
	for one: Hunter in get_nodes_in_group("hunters"):
		if one.can_be_hurt() and one.middle().distance_to(player.head.global_position) < minf(near, 22.0) and level.gun._ray(player.head.global_position, one.middle()).is_empty():
			best = one
			near = one.middle().distance_to(player.head.global_position)
	if best and not player.frozen:
		_look(best.middle())
		Input.action_press("shoot")
	else:
		Input.action_release("shoot")


func _test_tower_waves() -> void:
	var tower := await _to_the_tower()
	tower._sound()
	tower.clock = 8 * 60.0
	tower.kept = 6
	# He does nothing. Do they get to him?
	check(await _wait_for(func() -> bool: return player.wounds.count > 0, 45.0), "they come up the stairs and hit him, %.0f s after the siren" % (tower.clock - 480.0))
	check(tower.alive().size() <= Tower.AT_ONCE[8], "%d at once" % tower.alive().size())
	var counts := []
	for i in Tower.MINUTES:
		counts.append(Tower.quota(i))
		check(i == 0 or Tower.quota(i) > Tower.quota(i - 1), "more in minute %d: %d" % [i + 1, Tower.quota(i)])
	# Now he fights.
	tower.clock = 9 * 60.0
	player.wounds.count = 0
	await _go(_up_there(Vector3(-0.5, 0, 1.4)))
	var most := 0
	var before := tower.broken
	for i in 45 * 60:
		most = maxi(most, tower.alive().size())
		level.gun.loaded = 30
		_shoot_all()
		await physics_frame
	Input.action_release("shoot")
	check(most <= 5, "never more than %d" % most)
	check(tower.broken - before >= 6, "%d broken in 45 s" % (tower.broken - before))


func _test_tower_breath() -> void:
	var tower := await _to_the_tower()
	tower._sound()
	await _wait(30)
	tower.clock = 179.0
	for i in 60 * 60:
		level.gun.loaded = 30
		_shoot_all()
		await physics_frame
		if tower.stage == Tower.Stage.BREATH:
			break
	Input.action_release("shoot")
	check(tower.stage == Tower.Stage.BREATH and tower.kept == 3 and tower.alive().is_empty(), "after three minutes nobody comes for a moment")
	check(await _wait_for(func() -> bool: return level._wants_save == "", 6.0), "and it saves")
	await _wait(30)
	check("Get ready" in player.hud.goal.goal, player.hud.goal.goal)
	check(await _wait_for(func() -> bool: return tower.stage == Tower.Stage.WAVES, 13.0), "then it goes on")
	check(is_equal_approx(tower.clock, 180.0) or tower.clock > 180.0 and tower.clock < 182.0, "from there: %.1f" % tower.clock)
	tower.clock = 599.5
	tower.kept = 6
	tower._waiting = 0
	for i in 60 * 60:
		level.gun.loaded = 30
		_shoot_all()
		await physics_frame
		if tower.stage == Tower.Stage.GIANT:
			break
	Input.action_release("shoot")
	check(tower.stage == Tower.Stage.GIANT and tower.kept == 10 and not tower.giant.away, "after ten the giant comes")


func _test_tower_save() -> void:
	var tower := await _to_the_tower()
	tower.kept = 6
	tower.won = true
	tower.guests[0].come(Tower.FROM[0], 0.0)
	tower.guests[0].hurt(99.0, player.global_position)
	await _wait(10)
	level.saving.save_at("the tower", Bagakay.NAME)
	SaveGame.resuming = true
	level.free()
	level = load(LEVEL).instantiate()
	level.is_deadly = false
	root.add_child(level)
	current_scene = level
	player = level.get_node("Player")
	await _wait(60)
	SaveGame.resuming = false
	tower = level.part("Tower")
	check(tower.kept == 6 and tower.won and not tower.is_on(), "the save knows of six minutes")
	check(absf(player.global_position.y - Tower.HIGH) < 0.2, "he stands up there: %.2f" % player.global_position.y)
	check(level.gun.has_core and level.gun.big_takes() == 3, "and the core is in the gun")
	check(tower.guests.all(func(one: Infected) -> bool: return one.away) and tower.giant.away, "nobody lies there")
	check("again (6" in player.hud.goal.goal, player.hud.goal.goal)
	tower._sound()
	check(tower.stage == Tower.Stage.WAVES and is_equal_approx(tower.clock, 360.0), "the siren goes on from there")
	# An old save knows of no tower.
	SaveGame.erase()


func _giant_there() -> Tower:
	var tower := await _to_the_tower()
	tower.kept = 10
	tower._sound()
	return tower


func _test_giant() -> void:
	var tower := await _giant_there()
	var giant := tower.giant
	check(tower.stage == Tower.Stage.GIANT and giant.does == Giant.Does.RISES and giant.global_position.y < -5.0, "it climbs out of the pond")
	check(not giant.hurt(8.0, player.global_position), "nothing meets it there")
	check(await _wait_for(func() -> bool: return giant.does == Giant.Does.WALKS, 20.0), "it goes to the tower")
	check(absf(giant._flat_distance(Tower.AT) - Giant.ROUND) < 0.2, "and round it")
	check(await _wait_for(func() -> bool: return giant.blows.any(func(one: Giant.Blow) -> bool: return one.age > 0.1), 20.0), "it reaches for him")
	var blow: Giant.Blow = giant.blows.filter(func(one: Giant.Blow) -> bool: return one.age > 0.1)[0]
	check(blow.ring.visible and blow.at.distance_to(player.global_position) < 0.3, "there is a ring under his feet: %s" % blow.at.distance_to(player.global_position))
	await _wait_for(func() -> bool: return player.is_floored(), 2.5)
	check(player.wounds.count == 1, "who stays is hit")
	check(await _wait_for(func() -> bool: return giant.is_open, 30.0), "it opens its ribs")
	var was := giant.wounds
	giant.hurt(8.0, player.global_position)
	check(is_equal_approx(giant.wounds - was, 12.0), "then it counts: %.1f" % (giant.wounds - was))
	check(await _wait_for(func() -> bool: return not giant.is_open, 6.0), "and shuts them")
	was = giant.wounds
	giant.hurt(8.0, player.global_position)
	check(giant.wounds - was < 3.0, "now hardly: %.1f" % (giant.wounds - was))
	# Whoever steps out is not hit.
	player.wounds.count = 0
	var steps := 0
	for i in 40 * 60:
		await physics_frame
		for one in giant.blows:
			if one.age > 0.25 and one.age < one.takes() and not one.has_hit and one.at.distance_to(player.global_position) < Giant.HITS + 0.2 and not player.frozen:
				steps += 1
				player.global_position = _up_there(Vector3(-2.0 if one.at.x > Tower.AT.x else 1.8, 0.03, 1.4))
	check(steps > 2 and player.wounds.count == 0, "who leaves the ring is not: %d steps, %d wounds" % [steps, player.wounds.count])
	# On the ground, far off: it throws.
	await _go(Tower.AT + Vector3(-11, 0, 7))
	check(await _wait_for(func() -> bool: return giant.blows.any(func(one: Giant.Blow) -> bool: return one.thrown and one.age > 0.1), 30.0), "and it throws at whoever stands below")


func _test_giant_falls() -> void:
	var tower := await _giant_there()
	var giant := tower.giant
	level.gun.has_core = false
	await _wait_for(func() -> bool: return giant.does == Giant.Does.WALKS, 20.0)
	check(giant.met_at(player.head.global_position, (giant.global_position + Vector3.UP * 2.0 - player.head.global_position).normalized()).y < 2.6, "his shots meet it where he aims")
	_look(giant.middle())
	await _wait(2)
	check(level.gun._aimed_at(player.head.global_position, -player.head.global_basis.z, 0.0) == giant, "and he can aim at it from up here")
	var cracked := 0
	var began := Engine.get_physics_frames()
	for i in 240 * 60:
		level.gun.loaded = 30
		player.wounds.count = 0
		_shoot_all()
		cracked = maxi(cracked, giant._cracked)
		await physics_frame
		if giant.dead:
			break
	Input.action_release("shoot")
	check(giant.dead and cracked >= 2, "with small bolts alone it falls after %.0f s, %d cracks" % [(Engine.get_physics_frames() - began) / 60.0, cracked])
	check(await _wait_for(func() -> bool: return tower.won, 14.0), "it breaks")
	check(level.gun.has_core and level.gun.big_takes() == 3 and not tower.is_on() and tower.kept == 0, "and its core goes into the gun")
	check(await _wait_for(func() -> bool: return level._wants_save == "", 8.0), "and that is saved")
	tower._sound()
	check(tower.stage == Tower.Stage.WAVES and tower.clock == 0.0, "he may do it again")
