extends "res://tests/craben_late.gd"
## Missions 16 to 20 of Craben Hospital, on what tests/craben_late.gd has.
##   godot --headless --path . --fixed-fps 60 -s tests/craben_end.gd -- gates
##   (parts: gates, ward, beds16, people, office, shotgun, chapel, clara, cold19, locker, braids, ceiling, blanket, doc_in, charge, pool, falls,
##   ride, resume, stands20, ways20)

const ENDS := ["gates", "ward", "beds16", "people", "office", "shotgun", "chapel", "clara", "cold19", "locker", "braids", "ceiling", "blanket", "doc_in", "charge",
		"pool", "falls", "ride", "resume", "stands20", "ways20"]


func _all() -> Array:
	return ENDS


func _load(mission: int, at: Vector3, facing := 0.0) -> void:
	await super(mission, at, facing)
	if mission > 15:
		player.items.append_array(["serum", "serum", "serum"])
		level.part("Laboratory").load_state({"stage": Laboratory.Stage.DONE})
	if mission > 16:
		player.items.append(FreeWard.DIRECTOR_KEY)
		level.part("FreeWard").load_state({"stage": FreeWard.Stage.DONE, "safe": [true, true, true]})
		_bury("FreeWard")
	if mission > 17:
		player.items.append_array([Director.CHAPEL_KEY, Director.COLD_KEY])
		level.part("Director").load_state({"stage": Director.Stage.DONE})
		_bury("Director")
		_gun().give_shotgun(2, 20)
	if mission > 18:
		player.items.append(SevenNames.LOCKER_KEY)
		level.part("Chapel").load_state({"stage": SevenNames.Stage.DONE, "read": true, "lit": [], "baby": true})
	if mission > 19:
		level.part("SealedRoom").load_state({"stage": SealedRoom.Stage.DONE, "lit": [], "sent": true, "tray": true})
		_bury("SealedRoom")
	player.wake_at(at, facing, false)
	await _wait(8)


func _gun() -> Revolver:
	return (level.get_node("GuardRoom") as GuardRoom).gun


func _sealed() -> SealedRoom:
	return level.part("SealedRoom")


func _last() -> LastRun:
	return level.part("LastRun")


# ---------------------------------------------------------------- mission 16

func _test_gates() -> void:
	await _load(16, Vector3(-13, 4, -12.0))
	var ward: FreeWard = level.part("FreeWard")
	await _wait(30)
	check(await _goal() == "gate", await _goal())
	check(level.get_node_or_null("StairsA/Gate") != null and level.get_node_or_null("StairsC/Gate") != null, "both gates are down")
	var map := player.get_world_3d().navigation_map
	# Up to the gate, on his own feet.
	level.door_up("x -13 -14").open(true)
	await _wait(5)
	await _run_along(Array(NavigationServer3D.map_get_path(map, Vector3(-13, 4, -12.0), Vector3(-11.5, 4, -15.7), true)).slice(1))
	Input.action_press("run")
	player.rotation.y = 0.0
	player.touch_move = Vector2(0, -1)
	await _wait(150)
	player.touch_move = Vector2.ZERO
	Input.action_release("run")
	check(player.global_position.y < 6.6, "the gate holds him at %s" % player.global_position)
	_look_at(FreeWard.GATES[0][1])
	await _wait(4)
	check(player.interaction_target() != null and player.interaction_target().name == "GateStairsA", "he reaches the lock: %s" % player.interaction_target())
	await _tap("interact")
	check(ward.stage == FreeWard.Stage.SEARCH, "it opens")
	await _wait(120)
	check(level.get_node_or_null("StairsA/Gate") == null and level.get_node_or_null("StairsC/Gate") == null, "both are up")
	check(await _saved("the stairs"), "saved")
	check(await _goal() == "third", await _goal())


func _test_ward() -> void:
	await _load(16, Vector3(-13, 8, -28.0))
	var ward: FreeWard = level.part("FreeWard")
	ward.load_state({"stage": FreeWard.Stage.SEARCH, "safe": [false, false, false]})
	check(await _goal() == "ward", await _goal())
	await _wait(20)
	check(ward.alive().size() == 4, "four stand in there: %d" % ward.alive().size())
	for one in ward.alive():
		check(_on_floor(one), "%s on the floor at %s" % [one.name, one.global_position])
	player.wake_at(Vector3(-13, 8, -34.5), 0.0, false)
	await _wait(6)
	check(ward.stage == FreeWard.Stage.FIGHT, "it begins")
	check(await _goal() == "ward_fight", await _goal())
	check(not level.is_quiet(), "nothing is saved now")
	var most := 0
	var seen := 0
	for wave in 3:
		var here := ward.alive()
		seen += here.size()
		most = maxi(most, here.size())
		for one in here:
			check(_on_floor(one), "%s stands on the floor at %s" % [one.name, one.global_position])
			if not one.away:
				await _kill(one)
		if wave < 2:
			check(await _wait_for(func() -> bool: return ward.alive().size() > 0, 20.0), "the next ones come")
	check(seen == 11 and most <= 5, "%d of them, %d at once" % [seen, most])
	check(await _wait_for(func() -> bool: return ward.stage == FreeWard.Stage.WALK, 8.0), "it is quiet")
	check(await _saved("the men's ward"), "saved: %s" % SaveGame.read().get("lantern"))
	check(await _goal() == "director_key", await _goal())
	await _use(level.get_node("DirectorsKey"), Vector3(8.3, 8, -37.7))
	check(player.items.has(FreeWard.DIRECTOR_KEY), "the key")
	check(await _goal() == "people", await _goal())


## A bed holds a door, for a while.
func _test_beds16() -> void:
	await _load(16, Vector3(-13, 8, -34.6))
	var ward: FreeWard = level.part("FreeWard")
	ward.load_state({"stage": FreeWard.Stage.SEARCH, "safe": [false, false, false]})
	for one in ward.alive():
		one.go_away()
	await _wait(5)
	ward._wave = 1
	ward._until = 0.0
	var bed := ward.beds[0]
	var door := level.door_top("x -13 -30")
	await _use(bed, Vector3(-11.4, 8, -33.3), Vector3(0.7, 0.6, 0))
	await _wait(70)
	check(bed.blocks and bed.global_position.distance_to(FreeWard.AT_DOOR[0]) < 0.1, "the bed is before the door")
	check(not bed.shape.disabled, "and solid")
	ward.push(1) # Not waited for.
	await _wait(70)
	var one: Sleepless = ward.guests[4]
	one.come(Vector3(-13, 8, -26.5), 0.0)
	one.hear(player.global_position, 100.0)
	var since := 0
	while not door.is_open and since < 60 * 40:
		if since % 90 == 0:
			one.hear(player.global_position, 100.0)
		await physics_frame
		since += 1
	check(door.is_open and since > 60 * 12, "it held him for %.1f s" % (since / 60.0))
	await _wait(60)
	check(not bed.blocks and bed.global_position.distance_to(FreeWard.AT_REST[0]) < 0.1, "the bed is back")
	check(await _wait_for(func() -> bool: return one.global_position.z < -30.6, 6.0), "he comes in: %s" % one.global_position)
	await _kill(one)
	# He himself gets out again.
	await _use(ward.beds[1], Vector3(2, 8, -32.0), Vector3.UP * 0.6)
	await _wait(70)
	check(not level.door_top("x 2 -30").holds_them and not ward.beds[1].blocks, "he pulls it back")


func _test_people() -> void:
	await _load(16, Vector3(-13, 8, -36.0))
	var ward: FreeWard = level.part("FreeWard")
	_bury("FreeWard")
	player.items.append(FreeWard.DIRECTOR_KEY)
	ward.load_state({"stage": FreeWard.Stage.WALK, "safe": [false, false, false]})
	for one in ward.people:
		one.hide_again()
	var stands: Array[Vector3] = [Vector3(-13.6, 8, -37.1), Vector3(-4.0, 8, -37.1), Vector3(3.2, 8, -37.1)]
	var bullets := _gun().spare
	for i in 3:
		await _use(ward.people[i], stands[i], Vector3.UP * 0.5)
		check(ward.people[i].state == WardPatient.State.FOLLOWS, "%s comes along" % ward.people[i].name)
	check(await _goal() == "women", await _goal())
	for title: String in ["x 2 -30", "z 20 -29"]:
		level.door_top(title).open(true)
	await _wait(5)
	var way := [stands[2], Vector3(3.9, 8, -34.4), Vector3(3.9, 8, -32.2), Vector3(2, 8, -31.4), Vector3(2, 8, -28), Vector3(17, 8, -28), Vector3(18, 8, -29), Vector3(22, 8, -29), Vector3(24.6, 8, -33)]
	player.wake_at(stands[2], 0.0, false)
	await _run_along(way.slice(1))
	check(await _wait_for(func() -> bool: return not ward.safe.has(false), 14.0), "all three are safe: %s" % [ward.safe])
	check(ward.stage == FreeWard.Stage.DONE and _gun().spare > bullets and player.items.count(Wounds.BANDAGE) >= 2, "with thanks")
	for one in ward.people:
		check(one.global_position.distance_to(one.seat.origin) < 0.05, "%s sits at %s" % [one.name, one.global_position])
	check(await _saved("the women's ward"), "saved")
	check(await _goal() == "portraits", await _goal())


# ---------------------------------------------------------------- mission 17

func _test_office() -> void:
	await _load(17, Vector3(-18, 8, -14.9))
	var office: Director = level.part("Director")
	check(level.door_top("z -20 -15").is_locked(), "the door is locked")
	await _use(level.door_top("z -20 -15"), Vector3(-18.9, 8, -14.6), DoubleDoor.MIDDLE)
	check(not level.door_top("z -20 -15").is_locked() or level.door_top("z -20 -15").is_open, "the key fits")
	for i in 4:
		var one: Node3D = office.get_node_or_null("Portrait" + Director.PORTRAITS[i][0])
		one = one if one else level.get_node("Portrait" + Director.PORTRAITS[i][0])
		await _use(one, Vector3(one.global_position.x, 8, -21.3))
	check(not office.seen.has(false), "all four: %s" % [office.seen])
	check(await _goal() == "safe", await _goal())
	var years := Director.PORTRAITS.map(func(one: Array) -> int: return int(one[0]))
	years.sort()
	check("".join(years.map(func(one: int) -> String: return str(one % 10))) == Director.CODE, "the years make the code")
	await _use(office.get_node("Safe"), Vector3(-27.7, 8, -10.8))
	await _wait(40)
	var screen: KeypadScreen = level.get_node("KeypadScreen")
	check(player.puzzle == screen or screen.is_open(), "the lock is before him")
	screen.solved.emit("1111")
	check(office.stage == Director.Stage.SHUT, "not with another code")
	screen.solved.emit(Director.CODE)
	screen.step_back()
	await _wait(60)
	check(office.stage == Director.Stage.OPEN, "open")
	check(await _saved("the director's room"), "saved")
	check(await _goal() == "safe_loot", await _goal())
	await _use(level.get_node_or_null("Loot"), Vector3(-27.7, 8, -10.7))
	check(player.items.has(Director.CHAPEL_KEY) and player.items.has(Director.COLD_KEY) and _gun().has_shotgun and _gun().shells == 2, "two keys and the shotgun")
	check(await _wait_for(func() -> bool: return office.alive().size() == 1, 20.0), "somebody comes")
	check(_on_floor(office.guests[0]), "at %s" % office.guests[0].global_position)
	var before := office.guests[0].global_position
	check(await _wait_for(func() -> bool: return office.guests[0].global_position.distance_to(before) > 2.0, 8.0), "and gets in: %s" % office.guests[0].global_position)
	await _kill(office.guests[0])
	check(await _wait_for(func() -> bool: return office.stage == Director.Stage.DONE, 8.0), "done")
	check(await _goal() == "newspaper", await _goal())


func _test_shotgun() -> void:
	await _load(18, Vector3(-10, 8, -28))
	var gun := _gun()
	var one: Sleepless = level.part("FreeWard").guests[4]
	one = load("res://scenes/characters/sleepless.tscn").instantiate()
	one.player = player
	one.life = 60.0
	one.enough = 60.0
	level.add_child(one)
	one.come(Vector3(0, 8, -28), PI / 2.0)
	await _wait(4)
	one.set_physics_process(false)
	_look_at(one.middle())
	await _wait(4)
	check(gun.kind() == Revolver.KIND, "from ten meters it is the revolver")
	one.global_position = Vector3(-6.4, 8, -28)
	_look_at(one.middle())
	await _wait(4)
	check(gun.kind() == Revolver.SHOTGUN, "from near the shotgun")
	var before := one.wounds
	await _tap("shoot")
	check(gun.shells == 1 and (one.dead or one.wounds >= before + 5.0), "one shell, and he feels it: %.1f" % one.wounds)
	check(gun.loaded == 6, "no bullet is gone")
	await _wait(80)
	await _tap("shoot")
	check(gun.shells == 0 and gun.is_loading(), "it loads by itself")
	await _wait(130)
	check(gun.shells == 2 and gun.spare_shells == 18, "%d, and %d" % [gun.shells, gun.spare_shells])
	var state: Dictionary = level.get_node("GuardRoom").save_state()
	check(state.gun == [6, gun.spare, true, 2, 18], "saved: %s" % [state.gun])
	level.get_node("GuardRoom").load_state({"stage": GuardRoom.Stage.CLEAR, "read": true, "gun": [3, 4]})
	check(not _gun().has_shotgun, "a save from before has none")


# ---------------------------------------------------------------- mission 18

func _test_chapel() -> void:
	await _load(18, Vector3(24, 8, -14.4))
	var room: SevenNames = level.part("Chapel")
	check(await _goal() == "newspaper", await _goal())
	await _use(level.get_node("Newspaper"), Vector3(24.1, 8, -15.1))
	check(room.has_read and _says() == SevenNames.PAPER_SAYS, _says())
	check(await _goal() == "candles", await _goal())
	await _use(level.door_top("z -20 -32"), Vector3(-19.0, 8, -31.8), DoubleDoor.MIDDLE)
	check(not level.door_top("z -20 -32").is_locked(), "the key fits")
	for who: String in ["Rosa", "Ben", "Toto"]:
		await _use(level.get_node("Candle" + who), Vector3(-25.0 + 0.31 * (SevenNames.STAND.find(who) - 3), 8, -38.3), Vector3.UP * 0.2)
	await _wait(70)
	check(room.lit.is_empty() and _says() == SevenNames.WRONG, "in the wrong order they go out: " + _says())
	for who: String in SevenNames.NAMES:
		await _use(level.get_node("Candle" + who), Vector3(-25.0 + 0.31 * (SevenNames.STAND.find(who) - 3), 8, -38.3), Vector3.UP * 0.2)
	check(room.stage == SevenNames.Stage.CLARA, "all seven")


func _test_clara() -> void:
	await _load(18, Vector3(-25, 8, -37.9))
	var room: SevenNames = level.part("Chapel")
	room.has_read = true
	room.lit.assign(SevenNames.NAMES.keys())
	room._all_lit()
	check(await _wait_for(func() -> bool: return room.clara != null, 4.0), "she is there")
	check(await _goal() == "she" and room.mirror.is_on, await _goal())
	await _use(room.clara, Vector3(-22.9, 8, -33.5), Vector3.UP * 1.2)
	check(await _wait_for(func() -> bool: return room.stage == SevenNames.Stage.KEY, 20.0), "she says it, and is gone")
	await _wait(5)
	check(room.clara == null and not room.mirror.is_on, "without a trace")
	await _use(level.get_node("LockerKey"), Vector3(-22.9, 8, -33.5))
	check(player.items.has(SevenNames.LOCKER_KEY) and room.stage == SevenNames.Stage.DONE, "her key")
	check(await _saved("the chapel"), "saved")
	check(await _wait_for(func() -> bool: return room.baby_safe, 24.0), "the nurse takes the baby")
	check(await _wait_for(func() -> bool: return room.get_node_or_null("ChapelNurse") == null, 12.0), "and goes")
	check(await _goal() == "under", await _goal())


# ---------------------------------------------------------------- mission 19

func _test_cold19() -> void:
	await _load(19, Vector3(18, -4, -15))
	var room := _sealed()
	check(await _goal() == "drawer", await _goal())
	check(level.door_below("z 20 -15").is_locked(), "it is locked")
	await _use(level.door_below("z 20 -15"), Vector3(18.9, -4, -14.6), DoubleDoor.MIDDLE)
	check(not level.door_below("z 20 -15").is_locked(), "the key fits")
	for i in 10:
		var one: Node3D = room.get_node("Drawer%d" % (i + 1))
		await _use(one, Vector3(26.9, -4, one.global_position.z + (0.35 if i > 7 else 0.0)))
		if i != 8:
			check(room.stage == SealedRoom.Stage.SHUT, "not in %d" % (i + 1)) if i < 8 else null
	check(room.stage == SealedRoom.Stage.BAND, "number 9")
	await _wait(80)
	await _use(level.get_node("Wristband"), Vector3(26.7, -4, -15.6))
	check(player.items.has(SealedRoom.WRISTBAND), "the wristband")
	await _wait(60)
	check(room.alive().size() == 4, "four of them: %d" % room.alive().size())
	check(room.is_fighting(), "a fight")
	for one in room.alive():
		check(_on_floor(one), "%s at %s" % [one.name, one.global_position])
		await _kill(one)
	check(await _wait_for(func() -> bool: return room.all_dead(), 6.0), "dead")
	check(await _saved("the cold room"), "saved")
	check(await _goal() == "last_locker", await _goal())


func _test_locker() -> void:
	await _load(19, Vector3(-18, -4, -15))
	var room := _sealed()
	await _use(level.door_below("z -20 -15"), Vector3(-18.9, -4, -14.6), DoubleDoor.MIDDLE)
	check(not level.door_below("z -20 -15").is_locked(), "her key fits")
	await _use(room.get_node("LastLocker"), Vector3(-27.5, -4, -12.0))
	check(_says() == SealedRoom.LOCKER_SAYS and room.stage == SealedRoom.Stage.SHUT, _says())
	player.items.append(SealedRoom.WRISTBAND)
	room.stage = SealedRoom.Stage.BAND
	await _use(room.get_node("LastLocker"), Vector3(-27.5, -4, -12.0))
	check(room.stage == SealedRoom.Stage.OPEN, "it opens")
	check(await _saved("the old changing room"), "saved")
	check(await _goal() == "behind", await _goal())
	await _wait(100)
	await _use(level.door_below("x -27_5 -10"), Vector3(-27.5, -4, -11.3), DoubleDoor.MIDDLE)
	await _wait(60)
	check(level.door_below("x -27_5 -10").is_open, "and the door behind it")
	await _run_along([Vector3(-27.5, -4, -9.4), Vector3(-26.5, -4, -8.0)])
	check(room.stage == SealedRoom.Stage.BRAIDS, "she is there: %s" % player.global_position)
	await _wait(60)
	check(not level.door_below("x -27_5 -10").is_open and level.door_below("x -27_5 -10").is_locked() or not level.door_below("x -27_5 -10").opens_by_hand, "hair shuts the door")
	check(await _saved("the sealed room"), "saved before the fight")
	check(await _wait_for(func() -> bool: return room.mother.part == Mother.Part.BRAIDS, 6.0), "it begins")


func _in_sealed(part: SealedRoom.Stage) -> SealedRoom:
	await _load(19, Vector3(-25, -4, -7.4))
	var room := _sealed()
	player.items.append(SealedRoom.WRISTBAND)
	_bury("SealedRoom")
	room.load_state({"stage": part, "lit": [false, false, false, false], "sent": true, "tray": true})
	room.after_resume()
	return room


func _test_braids() -> void:
	var room := await _in_sealed(SealedRoom.Stage.BRAIDS)
	var she := room.mother
	check(await _wait_for(func() -> bool: return she.part == Mother.Part.BRAIDS, 5.0), "she comes")
	check(not she.hurt(4.0, player.global_position), "nothing reaches her while no braid sticks")
	# Who stands there is hit, who crouches is not.
	check(await _wait_for(func() -> bool: return she._does == "sticks", 10.0) and player.wounds.count == 1, "her scissors hit him: %d" % player.wounds.count)
	await _wait_for(func() -> bool: return not player.frozen, 4.0)
	player._set_crouched(true)
	await _wait_for(func() -> bool: return she._does == "", 6.0)
	for i in 4:
		check(await _wait_for(func() -> bool: return she._does == "sticks", 14.0), "a braid sticks")
		check(player.wounds.count == 1, "who crouches is not hit")
		check(she.middle().distance_to(player.global_position) < 4.0 and she.middle().y < -2.2, "he can reach it at %s" % she.middle())
		# With the axe, as he would.
		player.wake_at(she.middle() * Vector3(1, 0, 1) + Vector3(0, -4, 0) + (player.global_position - she.middle()).normalized() * Vector3(1, 0, 1) * 1.3, 0.0, false)
		var had := she.braids_left
		for blow in 3:
			check(she.hurt(4.0, player.global_position), "a blow lands")
			await _wait(20)
		if Difficulty.of("tough") > 1.0 and she.braids_left == had:
			she.hurt(12.0, player.global_position)
		check(she.braids_left == 3 - i, "%d braids left" % she.braids_left)
		player._set_crouched(true)
	check(room.stage == SealedRoom.Stage.DARK, "the lights go out")
	check(await _saved("the sealed room"), "saved")
	check((await _goal()).begins_with("four"), await _goal())


func _test_ceiling() -> void:
	var room := await _in_sealed(SealedRoom.Stage.DARK)
	var she := room.mother
	check(await _wait_for(func() -> bool: return she.part == Mother.Part.CEILING, 6.0), "she hangs up there")
	# Who stands still is hit.
	check(await _wait_for(func() -> bool: return player.wounds.count > 0, 8.0), "she comes down on him")
	await _wait_for(func() -> bool: return not player.frozen, 4.0)
	# Who walks is not, if he sees the ring.
	player.wounds.count = 0
	var drops := 0
	var tells := false
	var off := Vector3.ZERO
	for i in 60 * 14:
		if she.is_dropping:
			if not tells:
				off = (Vector3(-25, -4, -5.4) - player.global_position) * Vector3(1, 0, 1)
				off = off if off.length() > 1.0 else Vector3(1, 0, -0.4)
			player.rotation.y = atan2(-off.x, -off.z)
			player.touch_move = Vector2(0, -1)
			Input.action_press("run")
		else:
			player.touch_move = Vector2.ZERO
			Input.action_release("run")
		tells = she.is_dropping
		if she._does == "lies" and she._at < 0.02:
			drops += 1
		await physics_frame
	player.touch_move = Vector2.ZERO
	Input.action_release("run")
	check(drops >= 2 and player.wounds.count == 0, "%d times beside him, %d wounds" % [drops, player.wounds.count])
	she.set_physics_process(false)
	await _wait_for(func() -> bool: return not player.frozen, 4.0)
	for i in 4:
		var at: Vector3 = SealedRoom.CANDLES[i]
		var in_from := (Vector3(-25, -4, -5.4) - at).normalized() * 0.95
		await _use(level.get_node("BigCandle%d" % (i + 1)), at + in_from, Vector3.UP * 0.7)
		check(room.lit[i], "candle %d burns" % (i + 1))
	she.set_physics_process(true)
	check(room.stage == SealedRoom.Stage.BLANKET, "all four")


func _test_blanket() -> void:
	var room := await _in_sealed(SealedRoom.Stage.BLANKET)
	var she := room.mother
	check(await _wait_for(func() -> bool: return she.is_offering, 14.0), "she holds it out")
	check(await _goal() == "blanket" and player.wounds.count == 0, "and does nothing to him")
	she.hurt(4.0, player.global_position)
	check(player.is_floored() and not she.is_offering, "who hits her lies on the floor")
	check(await _wait_for(func() -> bool: return she.is_offering and not player.frozen, 20.0), "she comes again")
	await _wait(6)
	_look_at(she.global_position + Vector3.UP * 1.15)
	await _wait(4)
	check(player.interaction_target() != null and player.interaction_target().name == "Blanket", "he reaches it: %s" % player.interaction_target())
	await _tap("interact")
	check(room.stage == SealedRoom.Stage.DONE and not player.items.has(SealedRoom.WRISTBAND), "her son is with her")
	check(she.part == Mother.Part.RESTS and not she.can_be_hurt() and she.threat() == 0.0, "she rests")
	check(level.door_below("x -27_5 -10").opens_by_hand, "the door is free")
	check(await _wait_for(func() -> bool: return _last().stage == LastRun.Stage.CHASE, 26.0), "and then Doc")


# ---------------------------------------------------------------- mission 20

func _test_doc_in() -> void:
	await _load(20, Vector3(-25.0, -4, -7.4))
	var run := _last()
	var doc: Doc = level.part("DocChase").doc
	run.get_ready()
	run.begin()
	await _wait(20)
	check(run._in.is_down and doc.is_coming_through(), "through the bricks")
	check(await _wait_for(func() -> bool: return not doc.is_coming_through(), 6.0), "he is in")
	check(doc.hunt_speed < 5.0, "not at his fastest")
	# Out by the lockers or past him: here with somebody who runs past the altar side.
	player.wake_at(Vector3(-27.4, -4, -8.6), 0.0, false)
	doc._last_known = player.global_position
	await _wait_for(func() -> bool: return doc.global_position.distance_to(player.global_position) < 3.4, 8.0)
	player.wounds.count = 0
	level.door_below("z -20 -15").open(true)
	level.door_below("x -27_5 -10").open(true)
	await _wait(3)
	var map := player.get_world_3d().navigation_map
	var stand := Vector3(-18, -4, -5)
	player.wake_at(stand, 0.0, false)
	var to := Vector3(7.4, -4, -15.0)
	level.door_below("x 9 -14").open(true)
	var path := await _path(map, stand, to)
	check(not path.is_empty() and path[-1].distance_to(to) < 0.6, "a way to the sorting room")
	await _run_along([Vector3(-18, -4, -12), Vector3(9, -4, -12), Vector3(9, -4, -15.8)])
	check(player.wounds.count <= 1, "%d wounds on the way" % player.wounds.count)
	check(await _goal() == "ring", await _goal())
	await _use(run.get_node("RingHere"), Vector3(7.5, -4, -16.2))
	check(run.stage == LastRun.Stage.CHARGE, "it rings")
	check(await _saved("the sorting room"), "saved")
	await _run_along([Vector3(7.6, -4, -17.4)])
	check(await _wait_for(func() -> bool: return run.stage == LastRun.Stage.POOL, 14.0), "and he runs into the pool: %s" % doc.global_position)
	check(run._out.is_down, "through the wall")
	check(player.wounds.count <= 1, "past who stands aside: %d" % player.wounds.count)
	check(await _goal() == "serum", await _goal())


## Who stands in the middle is thrown down, once.
func _test_charge() -> void:
	await _load(20, Vector3(8.6, -4, -16.0))
	var run := _last()
	run.stage = LastRun.Stage.CHASE
	run.get_ready()
	run._ring()
	check(await _wait_for(func() -> bool: return run.stage == LastRun.Stage.POOL, 14.0), "into the pool")
	check(player.wounds.count == 1, "%d wound" % player.wounds.count)
	var doc: Doc = level.part("DocChase").doc
	check(doc.is_sunk and doc.global_position.distance_to(LastRun.RUNS[-1]) < 0.3, "at %s" % doc.global_position)
	await _wait_for(func() -> bool: return not player.frozen, 4.0)
	await _wait(10)
	await _run_along([Vector3(8.6, -4, -16), Vector3(5.0, -4, -16), Vector3(4.6, -4, -16.6)])
	check(player.global_position.x < 5.4, "he walks through the wall after him")


func _test_pool() -> void:
	await _load(20, Vector3(4.6, -4, -16.6))
	var run := _last()
	run.load_state({"stage": LastRun.Stage.POOL})
	run.after_resume()
	var doc: Doc = level.part("DocChase").doc
	await _wait(10)
	check(await _goal() == "serum", await _goal())
	doc.hurt(10.0, player.global_position)
	check(is_equal_approx(doc.life, 100.0 - 2.5 / Difficulty.of("tough")), "a quarter: %.1f" % doc.life)
	# He swings at who comes near.
	player.wake_at(Vector3(0.0, -4, -16.9), PI, false)
	check(await _wait_for(func() -> bool: return player.wounds.count > 0, 8.0), "he reaches him")
	await _wait_for(func() -> bool: return not player.frozen, 4.0)
	for i in 3:
		doc._since = -5.0
		await _use(run.get_node("Serum"), Vector3(0.0, -4, -17.3))
		check(doc.calms > 0.0 and player.items.count("serum") == 2 - i, "the serum, %d left" % player.items.count("serum"))
		check(await _goal() == "now", await _goal())
		check(run.alive().size() <= 5, "%d small ones" % run.alive().size())
		var before := doc.life
		doc.hurt(10.0, player.global_position)
		check(is_equal_approx(doc.life, before - 10.0 / Difficulty.of("tough")), "now he feels it: %.1f" % doc.life)
		player.wounds.count = 0
		check(await _wait_for(func() -> bool: return doc.calms <= 0.0, 11.0), "ten seconds")
		for one in run.alive():
			await _wait_for(func() -> bool: return one._climbs == false, 3.0)
			one.hurt(5.0, player.global_position)
		await _wait(60)
	doc.hurt(1000.0, player.global_position)
	check(doc.is_dead, "he is dead")
	check(await _wait_for(func() -> bool: return run.stage == LastRun.Stage.FALLS, 6.0), "and the house falls")
	check(await _saved("the old cistern"), "saved")
	check(await _goal() == "ambulance", await _goal())


## From the cistern to the ambulance, on his own feet, and there is time left.
func _test_falls() -> void:
	await _load(20, Vector3(4.4, -4, -16.4))
	var run := _last()
	run.load_state({"stage": LastRun.Stage.FALLS})
	run.after_resume()
	await _wait(5)
	var map := player.get_world_3d().navigation_map
	var to := Vector3(26.4, 0, -14.4)
	for title: String in ["x 9 -14"]:
		level.door_below(title).open(true)
	await _run_along([Vector3(4.6, -4, -16), Vector3(9, -4, -15.8), Vector3(9, -4, -12)])
	var way := NavigationServer3D.map_get_path(map, player.global_position, to, true)
	check(way[-1].distance_to(to) < 0.7, "there is a way: it ends at %s" % way[-1])
	for floor: String in ["Basement", "FirstFloor"]:
		for door: DoubleDoor in level.get_node(floor + "/Doors").get_children():
			for i in way.size() - 1:
				if Geometry3D.get_closest_point_to_segment(door.global_position, way[i], way[i + 1]).distance_to(door.global_position) < 0.9:
					check(door.opens_by_hand and (not door.is_locked() or player.items.has(door.required_item)) or door.is_open, "%s/%s opens" % [floor, door.name])
					door.open(true)
	# Round the open leaf of the stairs.
	var points: Array = Array(way).slice(1).filter(func(at: Vector3) -> bool: return at.y < -0.2 or at.z > -5.6)
	points.append_array([Vector3(18, 0, -6), Vector3(18, 0, -8.3), Vector3(21.5, 0, -8.0), Vector3(24, 0, -12), to])
	await _run_along(points)
	check(player.global_position.distance_to(to) < 1.0 and run.left > 25.0, "he is there with %.0f s left" % run.left)
	await _use(run.get_node("Ambulance"), Vector3(28.6, 0, -15.4))
	check(run.stage == LastRun.Stage.FALLS and _says() == LastRun.MAN_SAYS, _says())
	await _use(run.get_node("Stretcher/Nameless"), Vector3(27.4, 0, -14.4))
	check(run.has_man, "he takes him along")
	check(await _goal() == "drive", await _goal())
	run.left = 0.1
	player.wounds.count = 0
	await _wait(30)
	check(player.wounds.count >= 1, "who is too late is hit")


func _test_ride() -> void:
	Progress.path = "user://craben_end_progress_%d.cfg" % OS.get_process_id()
	await _load(20, Vector3(26.4, 0, -15.4))
	var run := _last()
	run.load_state({"stage": LastRun.Stage.FALLS})
	run.after_resume()
	run._take_man()
	await _wait(110)
	await _use(run.get_node("Ambulance"), Vector3(28.4, 0, -16.3))
	var closing: CrabenClosing = level.get_node_or_null("Closing")
	check(closing != null and Progress.has_finished(Craben.MAP_ID), "he drives, and it is written down")
	for i in 60 * 5:
		if closing.clip and closing.clip.running:
			break
		await physics_frame
	check(closing.clip is CrabenEnding and closing.clip.running and not player.hud.visible, "the clip of the three years after it")
	for i in 60 * 70:
		if closing.over:
			break
		await physics_frame
	check(closing.over and not closing.clip.skipped and not closing.clip.running, "it plays to its end")
	await _wait(150)
	check(closing._title.modulate.a > 0.1, "the title")
	Progress.erase()


## On a busy computer the map of the ways takes real time to come.
func _path(map: RID, from: Vector3, to: Vector3) -> PackedVector3Array:
	for i in 600:
		var path := NavigationServer3D.map_get_path(map, from, to, true)
		if not path.is_empty():
			return path
		OS.delay_msec(5)
		await physics_frame
	return PackedVector3Array()


## Each part of missions 16 to 20 begins again where he was.
func _test_resume() -> void:
	var states := [["FreeWard", FreeWard.Stage.WALK, 16, "director_key", Vector3(-13, 8, -34)], ["Director", Director.Stage.OPEN, 17, "safe_loot", Vector3(-27.5, 8, -12.6)], ["Chapel", SevenNames.Stage.KEY, 18, "she_key", Vector3(-25, 8, -37.8)],
			["SealedRoom", SealedRoom.Stage.OPEN, 19, "behind", Vector3(-26, -4, -12.2)], ["SealedRoom", SealedRoom.Stage.DARK, 19, "four4", Vector3(-25, -4, -6)], ["LastRun", LastRun.Stage.CHASE, 20, "ring", Vector3(-18, -4, -8)],
			["LastRun", LastRun.Stage.POOL, 20, "serum", Vector3(4.6, -4, -16.6)], ["LastRun", LastRun.Stage.FALLS, 20, "ambulance", Vector3(4.6, -4, -16.6)]]
	for one: Array in states:
		await _load(one[2], one[4])
		if one[0] == "FreeWard":
			_bury("FreeWard")
		elif one[0] == "SealedRoom":
			_bury("SealedRoom")
		var state: Dictionary = level.part(one[0]).save_state()
		state.stage = one[1]
		if one[0] == "SealedRoom":
			state.sent = true
			player.items.append(SealedRoom.WRISTBAND)
		level.part(one[0]).load_state(state)
		level.saving.save_at("test", level.floor_name())
		await _wait(6)
		var items := player.items.duplicate()
		SaveGame.resuming = true
		reload_current_scene()
		await _wait(8)
		level = current_scene
		player = level.get_node("Player")
		level.is_deadly = false
		player.wounds.deadly = false
		await _wait(20)
		check(await _goal() == one[3], "%s %d: %s" % [one[0], one[1], await _goal()])
		check(player.items == items, "with his things")
		check(player.global_position.distance_to(one[4]) < 1.0, "where he was: %s" % player.global_position)
		await _wait(200)
		level.free()
		level = null


## Whoever waits or comes from somewhere stands on free floor.
func _test_stands20() -> void:
	await _load(16, Vector3(-18, 8, -20))
	await _wait(20)
	var map := player.get_world_3d().navigation_map
	# It is made ready on another thread, in real time, and a test runs faster than that.
	var began := Time.get_ticks_msec()
	while NavigationServer3D.map_get_closest_point(map, Vector3(-18, 8, -21)) == Vector3.ZERO and Time.get_ticks_msec() - began < 10000:
		await process_frame
	var places: Array = FreeWard.FROM + SealedRoom.DRAGGERS_FROM + [Director.COMES_FROM, SealedRoom.HER_PLACE, SevenNames.NURSE_FROM, LastRun.RUNS_FROM]
	for at: Vector3 in places:
		var near := NavigationServer3D.map_get_closest_point(map, at)
		check(near.distance_to(at) < 0.75, "%s is free: %s" % [at, near])
	for i in 3:
		check(level.part("FreeWard").people[i].global_position.y > 7.9, "a patient")


func _test_ways20() -> void:
	await _load(17, Vector3(-13, 4, -12.0))
	await _wait(20)
	level.part("DocChase").set_physics_process(false)
	for floor: String in ["SecondFloor", "ThirdFloor"]:
		for door: DoubleDoor in level.get_node(floor + "/Doors").get_children():
			if door.name in ["x -13 -14", "x 18 -6"]:
				door.open(true)
	level.part("IntensiveCare")._free_stairs()
	await _wait(5)
	var map := player.get_world_3d().navigation_map
	for way: Array in [[Vector3(-13, 4, -12.0), Vector3(-13, 8, -12.0)], [Vector3(-13, 8, -12.0), Vector3(-13, 4, -12.0)], [Vector3(18, 4, -8.0), Vector3(18, 8, -8.0)], [Vector3(18, 8, -8.0), Vector3(18, 4, -8.0)]]:
		player.wake_at(way[0], 0.0, false)
		await _wait(5)
		var path := await _path(map, way[0], way[1])
		check(not path.is_empty() and path[-1].distance_to(way[1]) < 0.6, "a way from %s to %s" % way)
		await _run_along(Array(path).slice(1))
		check(player.global_position.distance_to(way[1]) < 0.8, "he is at %s" % player.global_position)
