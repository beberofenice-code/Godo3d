extends "res://tests/coop_craben.gd"
## Bagakay with friends: real copies of the game, each its own process, see tests/coop.gd:
##   godot --headless --path . --fixed-fps 60 -s tests/coop_bagakay.gd -- part

const TOWN := "res://maps/bagakay.tres"
const TOWN_UNTIL := preload("res://tests/bagakay_until.gd")

var town: Bagakay


func _go_in_town(friends := 1) -> void:
	GameSession.selected_map = null
	var why := net.host(load(TOWN), online)
	await until(func() -> bool: return net.phase == Network.Phase.LOBBY)
	check(why == "", "a room for Bagakay is open %s" % why)
	for i in friends:
		_call_friend("world")
		await until(func() -> bool: return GameSession.players.size() == i + 2 and net.all_ready(), 40.0)
	net.start_match()
	net.report_loaded()
	await until(func() -> bool: return net.phase == Network.Phase.MATCH)
	change_scene_to_file(GameSession.selected_map.entry_scene_path)
	await until(func() -> bool: return _at("Bagakay"), 60.0)
	for i in friends:
		await until(func() -> bool: return "is inside" in said(i), 60.0)
	_look_town()
	town.doorbell.is_silent = true


func _look_town() -> void:
	level = current_scene
	town = level as Bagakay
	player = level.get_node("Player")


## Both are in the town, and everything up to this part is done.
func _in(last: String, here: Vector3, there: Vector3) -> void:
	await _go_in_town()
	await ask("load(\"res://tests/bagakay_until.gd\").done(level, player, \"%s\")" % last)
	TOWN_UNTIL.done(town, player, last)
	await _put(here)
	await _put(there, 0)
	await _wait(0.8)


func _in_church(stage: int, sits := true) -> Church:
	await _go_in_town()
	await ask("load(\"res://tests/bagakay_until.gd\").seated(level, player, %d, %s)" % [stage, sits])
	TOWN_UNTIL.seated(town, player, stage, sits)
	await _put(Vector3(-33.4, 0, -31.6))
	await _put(Vector3(-40.0, 0, -23.0), 0)
	await _wait(0.8)
	return town.part("Church")


func _use_it(part: String, title: String, who := -1) -> void:
	if who < 0:
		town.part(part)._uses[title].interact(player)
	else:
		await ask("level.part(\"%s\")._uses[\"%s\"].interact(player)" % [part, title], who)
	await _wait(0.3)


func _talk_to(title: String, who := -1) -> void:
	if who < 0:
		town.someone(title).interact(player)
	else:
		await ask("level.someone(\"%s\").interact(player)" % title, who)
	await _wait(0.3)


## Whoever comes is broken, until this is so.
func _break_until(part: String, what: Callable, seconds: float) -> bool:
	for i in int(seconds * 5.0):
		if what.call():
			return true
		for one: Infected in town.part(part).alive():
			one.hurt(60.0, one.global_position + one.global_basis.z)
		await _wait(0.2)
	return what.call()


func _of(part: String, what: String, want: Variant, text: String) -> void:
	await _same("level.part(\"%s\").%s" % [part, what], want, text)


func _look_at_it(at: Vector3, who := -1) -> void:
	var body := "var to: Vector3 = %s - player.head.global_position\nplayer.rotation.y = atan2(-to.x, -to.z)\nplayer.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())" % var_to_str(at)
	if who >= 0:
		await ask(body, who)
		return
	var to := at - player.head.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


# ---------------------------------------------------------------- the beginning

func _test_choose() -> void:
	var map: MapData = load(TOWN)
	check(not map.is_solo and map.keeps_squad, "the squad can go to Bagakay, and goes on another day")
	await _host()
	_call_friend("join")
	await until(func() -> bool: return GameSession.players.size() == 2 and net.all_ready(), 30.0)
	net.change_map(map)
	await _wait(0.4)
	check(GameSession.players.values().map(func(one: Dictionary) -> String: return one.character_id) == ["harry", "erol"], "Harry and Erol")


## Through the screens, as a player does: CHANGE MAP, a tap on Bagakay, START.
func _test_screens() -> void:
	await _open("res://scenes/ui/squad_lobby.tscn")
	await _wait(0.5)
	await _choose_map(2)
	check("BAGAKAY" in _text("MapName") and net.me().character_id == "harry", "the host has chosen Bagakay")
	_call_friend("play")
	await until(func() -> bool: return net.all_ready() and GameSession.players.size() == 2, 40.0)
	await _tap("Start")
	await until(func() -> bool: return _at("LoadingScreen") and current_scene.state == LoadingScreen.State.READY, 60.0)
	await _tap_at(Vector2(640, 200))
	await until(func() -> bool: return _at("Bagakay"), 60.0)
	check(_at("Bagakay") and Network.in_match(), "the host is in Bagakay")
	await until(func() -> bool: return "starts at" in said(0), 60.0)
	check("starts at" in said(0) and not "back in the lobby" in said(0), "and so is the friend")
	var team: Team = current_scene.get_node("Team")
	await until(func() -> bool: return team.mates.values()[0].is_here, 20.0)
	check(team.mates.values()[0].is_here and team.mates.values()[0].character.character_id == "erol", "it is Erol")


func _test_start() -> void:
	await _go_in_town(2)
	check(GameSession.character_id() == "harry" and await ask("return GameSession.character_id()") == "erol" and await ask("return GameSession.character_id()", 1) == "kent", "Harry, Erol and Kent")
	check(await ask("return SharedWorld.it.facts") == SharedWorld.it.facts and SharedWorld.it.facts.size() > 30, "both start with the same %d things" % SharedWorld.it.facts.size())
	check(await ask("return SharedHunters.it.hunters.map(func(one: Node) -> String: return str(level.get_path_to(one)))") == SharedHunters.it.hunters.map(func(one: Node) -> String: return str(level.get_path_to(one))) and SharedHunters.it.hunters.size() > 30, "and the same %d who hunt" % SharedHunters.it.hunters.size())
	var there: Vector3 = await ask("return player.global_position")
	check(there.distance_to(player.global_position) > 0.6 and there.distance_to(player.global_position) < 2.5, "side by side at the gate, %.1f m apart" % there.distance_to(player.global_position))
	check(await ask("return player.is_on_floor() and player.has_room(player.global_position)") == true and await ask("return player.has_room(player.global_position)", 1) == true, "and nobody stands in a wall")
	check(Team.others().size() == 2 and Team.others()[0].visible, "they see each other")


## Mission 1: one takes the weapon, one takes the light, and both have both.
func _test_weapon() -> void:
	await _go_in_town()
	town.is_deadly = false
	await ask("level.is_deadly = false\nplayer.wounds.deadly = false")
	player.wounds.deadly = false
	await _put(Vector3(6, 0, -8))
	await _put(Vector3(7, 0, -8), 0)
	level.get_node("Stormglass").interact(player)
	await _same("level.gun != null and player.items.count(\"stormglass\") == 1", true, "one opens the case, and both have a Stormglass")
	await ask("level.get_node(\"Flashlight\").interact(player)")
	await _same("player.has_light and player.items.count(\"flashlight\") == 1", true, "and a light")
	check(player.items == await ask("return player.items"), "the same bag: %s" % [player.items])
	# The friend's shot breaks one that this phone has.
	var one: Infected = town.part("Park").guests[0]
	SharedHunters.hand(one, 1)
	await ask("SharedHunters.hand(level.part(\"Park\").guests[0], 1)")
	one.come(Vector3(6, 0, -12), 0.0)
	await ask("level.part(\"Park\").guests[0].come(Vector3(6, 0, -12), 0.0)")
	await _wait(0.6)
	check(not one.puppet and await ask("return level.part(\"Park\").guests[0].puppet") == true, "the host's phone has it")
	var bolts := town.find_children("*", "StormEffects", true, false)
	check(bolts.size() == 1, "one storm for all")
	await ask("var one = level.part(\"Park\").guests[0]\nlevel.gun._strike(one, 99.0, player.global_position, true)")
	await _same("level.part(\"Park\").guests[0].dead", true, "the friend's big shot breaks it for both")
	await _same("level.part(\"Park\").guests[0].is_glass", true, "and it is glass on both phones")


func _test_down() -> void:
	await _in("Store", Vector3(20, 0, 0), Vector3(21, 0, 0))
	await _fall(0)
	check(await _there("Rescue.it.state == Rescue.State.DOWN and player.is_away()"), "the last wound throws the friend down")
	var mate: Teammate = Team.others()[0]
	await until(func() -> bool: return mate.is_down(), 3.0)
	player.global_position = mate.global_position + Vector3(0.5, 0, 0.3)
	await _wait(0.4)
	Input.action_press("interact")
	await until(func() -> bool: return not mate.is_down(), 9.0)
	Input.action_release("interact")
	check(not mate.is_down(), "a friend helps them up")


## All down: once more from the last place, with what they had there.
func _test_all_down() -> void:
	await _in("School", Vector3(20, 0, 0), Vector3(21, 0, 0))
	town.gun.spare = 20
	await ask("level.gun.spare = 33")
	town.checkpoint("the school")
	await until(func() -> bool: return LevelSave.of_squad.get("lantern", "") == "the school", 6.0)
	await _same("LevelSave.of_squad.get(\"lantern\", \"\")", "the school", "written down for both")
	await _wait(0.5)
	town.gun.spare = 1
	var items: Array = player.items.duplicate()
	items.sort()
	await _fall()
	await _fall(0)
	await until(func() -> bool: return Network.it.world_age == 1, 8.0)
	check(Network.it.world_age == 1, "nobody stands any more")
	await until(func() -> bool: return current_scene and current_scene != level and _at("Bagakay") and current_scene.is_node_ready(), 15.0)
	_look_town()
	await _wait(2.5)
	await _same("not player.frozen and Rescue.it.state == 0 and player.wounds.count == 0", true, "all are on their feet again")
	await _of("School", "has_told", true, "what was done is done")
	check(town.gun and town.gun.spare == 20 and await ask("return level.gun.spare") == 33, "each has their own shots")
	var again: Array = player.items.duplicate()
	again.sort()
	var theirs: Array = await ask("return player.items")
	theirs.sort()
	check(again == items and theirs == items, "and the bag of the squad: %s %s %s" % [items, again, theirs])
	check(player.global_position.distance_to(Vector3(20, 0, 0)) < 2.5, "where they were")
	check(await ask("return SharedWorld.it.facts") == SharedWorld.it.facts, "and both phones agree about everything")


## Another day.
func _test_go_on() -> void:
	SaveGame.erase_squad(Bagakay.MAP_ID)
	await _in("Houses", Vector3(20, 0, 0), Vector3(21, 0, 0))
	await ask("level.gun.spare = 33")
	town.write_down("the south street")
	await until(func() -> bool: return SaveGame.read_squad(Bagakay.MAP_ID).get("own", {}).size() == 2, 5.0)
	check(SaveGame.read_squad(Bagakay.MAP_ID).get("lantern") == "the south street", "the host's phone keeps the place")
	check(not FileAccess.file_exists(SaveGame.path), "his own story is not touched")
	await _over()
	await _go_in_town()
	await _wait(1.0)
	await _of("Houses", "is_open", true, "the next match goes on, for both")
	check(await ask("return level.gun.spare") == 33, "the friend has their shots")
	check(await ask("return SharedWorld.it.facts") == SharedWorld.it.facts, "and both phones agree about everything")
	await _over()
	SaveGame.erase_squad(Bagakay.MAP_ID)


# ---------------------------------------------------------------- missions 2 to 12

func _test_store() -> void:
	await _in("", Vector3(36, 0, 10), Vector3(36, 0, 14))
	await _use_it("Store", "Knock")
	await _of("Store", "is_open", false, "not yet")
	for one: Infected in town.part("Store").guests:
		town.bring(one, one.global_position, 0.0, player)
	await _wait(0.5)
	await ask("for one in level.part(\"Store\").guests:\n\tone.hurt(60.0, player.global_position)")
	await _of("Store", "all_dead()", true, "the friend breaks both")
	await _use_it("Store", "Knock", 0)
	await _of("Store", "is_open", true, "the friend knocks, and it opens")
	await _wait(2.0)
	await _talk_to("Keeper")
	await _of("Store", "has_told", true, "one talks to the storekeeper")
	await _same("player.items.count(\"key_hardware\")", 1, "the squad has the key")
	await _same("player.items.count(\"bandage\")", 1, "and one bandage")


func _test_hardware() -> void:
	await _in("Store", Vector3(-37, 0, 9), Vector3(-38, 0, 9))
	await _use_it("Hardware", "StockLock")
	await _wait(0.5)
	check(await ask("return not player.frozen") == true, "only one is at the lock")
	town.part("Hardware")._on_code(Hardware.CODE)
	await _of("Hardware", "is_open", true, "it opens for both")
	await ask("level.get_node(\"BoltCutters\").interact(player)")
	await _same("player.items.count(\"bolt_cutters\")", 1, "the squad has the cutters")


func _test_school() -> void:
	await _in("Hardware", Vector3(47, 0, -20), Vector3(48, 0, -20))
	await _use_it("School", "Knock", 0)
	await _of("School", "is_open", true, "it opens")
	await _wait(2.2)
	await _talk_to("Teacher", 0)
	await _of("School", "has_told", true, "the friend talks to the teacher, and all know it")


func _test_generator() -> void:
	await _in("School", Vector3(-9, 0, -20), Vector3(-10, 0, -20))
	await _use_it("Generator", "Panel")
	check(await ask("return not player.frozen") == true, "only one looks at the wires")
	level.get_node("WiresScreen").solved.emit()
	await _of("Generator", "is_on", true, "light for both")
	await _wait(5.0)
	check(town.part("Generator").alive().size() > 0, "somebody has heard it")
	await _break_until("Generator", func() -> bool: return town.part("Generator").all_dead(), 14.0)
	await _of("Generator", "all_dead()", true, "and all of them are broken")


func _test_eatery() -> void:
	await _in("Generator", Vector3(9, 0, 5), Vector3(8, 0, 5))
	for i in 20:
		if town.part("Eatery").boards == 0:
			break
		await _use_it("Eatery", "Boards", (i % 2) - 1)
		await _break_until("Eatery", func() -> bool: return false, 1.4)
	await _of("Eatery", "boards", 0, "they pull by turns")
	await _break_until("Eatery", func() -> bool: return town.part("Eatery").is_free, 60.0)
	await _of("Eatery", "is_free", true, "both are free")
	await _wait(2.0)
	await _talk_to("Cook", 0)
	await _talk_to("Driver")
	var arm: CarpenterArm = town.part("Arm")
	await _put(Vector3(-36.0, 0, 13.4), 0)
	await _put(Vector3(-20, 0, 0))
	await _wait(0.4)
	await _talk_to("Carpenter", 0)
	await _look_at_it(arm._arm.global_position, 0)
	# One of those before may have thrown them down: then they look again.
	for i in 24:
		if arm.is_done:
			break
		await _look_at_it(arm._arm.global_position, 0)
		await _wait(0.5)
	await _of("Arm", "save_state()", arm.save_state(), "the friend's light alone finds out what the carpenter has: %s" % arm.save_state())
	check(arm.is_done, "it was seen: %.2f" % arm.lit)


func _test_houses() -> void:
	await _in("Arm", Vector3(14, 0, 28.5), Vector3(13, 0, 28.5))
	await _use_it("Houses", "Knock", 0)
	await _of("Houses", "is_open", true, "Nicole's friend opens")
	await _wait(2.0)
	await _talk_to("Friend")
	await _use_it("Houses", "Mirror", 0)
	await _of("Houses", "has_looked", true, "and one of them has looked into the mirror")


func _test_health() -> void:
	await _in("Houses", Vector3(-3, 0, 25), Vector3(-2, 0, 25))
	town.part("Houses").after_resume()
	await _put(Vector3(-3, 0, 29.6), 0)
	await _of("Health", "has_left", true, "one goes out to see")
	await _use_it("Health", "Pot1", 0)
	await _use_it("Health", "Pot3", 0)
	await _same("player.items.count(\"%s\")" % HealthCenter.KEY, 1, "the friend finds the key for the squad")
	await _use_it("Health", "Page")
	check(await ask("return not player.frozen") == true, "only one sits over the page")
	level.get_node("PageScreen").solved.emit()
	await _of("Health", "is_read", true, "and all know what it says")


# ---------------------------------------------------------------- missions 14 to 24

func _test_nest() -> void:
	await _in("Health", Vector3(1.0, 0, -37.4), Vector3(-1.0, 0, -37.4))
	var nest: Nest = town.part("Nest")
	await _of("Nest", "stage", Nest.Stage.KNOTS, "it begins for both")
	# Each holds a light on one.
	_look_at_it(Nest.AT + Nest.KNOTS[0])
	await _look_at_it(Nest.AT + Nest.KNOTS[1], 0)
	await _break_until("Nest", func() -> bool: return nest.shut[0] >= 1.0 and nest.shut[1] >= 1.0, 20.0)
	await _of("Nest", "shut.slice(0, 2)", [1.0, 1.0] if nest.shut is Array[float] else nest.shut.slice(0, 2), "two knots at once, one by each")
	await _look_at_it(Nest.AT + Nest.KNOTS[2], 0)
	await _break_until("Nest", func() -> bool: return nest.stage == Nest.Stage.HELD, 40.0)
	await _of("Nest", "stage", Nest.Stage.HELD, "all three are shut")
	player.items.append("scissors")
	await ask("SharedWorld.applying = true\nplayer.items.append(\"scissors\")\nSharedWorld.it._bag_was = SharedWorld.it._bag()\nSharedWorld.applying = false")
	SharedWorld.it._bag_was = SharedWorld.it._bag()
	for i in nest.soft.size():
		SharedWorld.order(nest, "cut_one", [i, 1])
	await _of("Nest", "stage", Nest.Stage.BACK, "the strands are cut, and she is free")
	await _wait(1.0)
	await _put(Vector3(-8, 0, -36))
	await _wait(3.0)
	var her: Vector3 = await ask("return level.part(\"Nest\").nurse.global_position")
	check(her.distance_to(nest.nurse.global_position) < 1.3, "she walks in the same place on both, %.2f m off" % her.distance_to(nest.nurse.global_position))


func _test_vaccine() -> void:
	await _in("Nest", Vector3(30, 0, 0), Vector3(31, 0, 0))
	var part: Vaccine = town.part("Vaccine")
	part.stage = Vaccine.Stage.ICE
	await ask("level.part(\"Vaccine\").stage = Vaccine.Stage.ICE")
	level.get_node("IceScreen").solved.emit()
	await _of("Vaccine", "stage", part.stage, "the bottles are out for both")
	check(part.stage != Vaccine.Stage.ICE, "and now they carry them")
	# The large one.
	part.stage = Vaccine.Stage.BLACK
	await ask("level.part(\"Vaccine\").stage = Vaccine.Stage.BLACK")
	await _put(Vector3(40, 0, -21), 0)
	await _of("Vaccine", "stage", Vaccine.Stage.FIGHT, "the friend wakes the large one")
	await _same("not level.part(\"Vaccine\").big.away", true, "it is there on both phones")
	var big := part.big
	await until(func() -> bool: return big._shown == 1 or big.ram == Overgrown.Ram.WARNS, 16.0)
	check(big._shown == 1 or big.ram == Overgrown.Ram.WARNS, "it roars, and both see it")
	await _wait(6.0)
	var there: Vector3 = await ask("return level.part(\"Vaccine\").big.global_position")
	check(there.distance_to(big.global_position) < 2.5, "it runs in the same place, %.1f m off" % there.distance_to(big.global_position))
	var before := big.wounds
	big.zapped(4.0, player.global_position, false)
	await _wait(0.5)
	check(big.wounds > before and big.wounds < before + 4.0, "a shot counts once, and only a little: %.2f" % (big.wounds - before))
	for i in 60:
		if big.dead:
			break
		big.zapped(60.0, player.global_position, true)
		await _wait(0.3)
	await _same("level.part(\"Vaccine\").big.dead", true, "it breaks on both")
	await _wait(1.0)
	await _of("Vaccine", "stage", part.stage, "and it goes on: %d" % part.stage)


func _test_blood() -> void:
	await _in("Nest", Vector3(12.8, 0, 25.4), Vector3(-10, 0, 0))
	var part: Vaccine = town.part("Vaccine")
	var ready := "level.part(\"Vaccine\").stage = Vaccine.Stage.BLOOD\nlevel.part(\"Houses\").after_resume()\nSharedWorld.applying = true\nplayer.items.append_array([\"black_splinter\", \"needle\"])\nSharedWorld.it._bag_was = SharedWorld.it._bag()\nSharedWorld.applying = false\nplayer.switch_light(false)"
	await ask(ready)
	part.stage = Vaccine.Stage.BLOOD
	town.part("Houses").after_resume()
	player.items.append_array(["black_splinter", "needle"])
	SharedWorld.it._bag_was = SharedWorld.it._bag()
	player.switch_light(false)
	await _put(town.someone("Friend").global_position + Vector3(0, 0, 1.0))
	await _wait(0.4)
	await _talk_to("Friend")
	await _of("Vaccine", "is_drawing()", true, "one sits beside them")
	await until(func() -> bool: return part.stage == Vaccine.Stage.BRING, 60.0)
	await _of("Vaccine", "stage", Vaccine.Stage.BRING, "four tubes in the dark: %.1f" % part.taken)


func _test_cure() -> void:
	await _in("Vaccine", Vector3(35.4, 0, 25.6), Vector3(34.6, 0, 26.4))
	var part: Cure = town.part("Cure")
	part.begin()
	await ask("level.part(\"Cure\").begin()\nlevel.door(\"Health\").open(true)\nlevel.door(\"Lab\").open(true)")
	town.door("Health").open(true)
	town.door("Lab").open(true)
	await _wait(0.4)
	await _talk_to("Nurse", 0)
	await _wait(1.0)
	check(not player.frozen and await ask("return level.get_node(\"MixScreen\").is_open()") == true, "only the friend mixes")
	await ask("level.get_node(\"MixScreen\").solved.emit()")
	await _of("Cure", "stage", Cure.Stage.HOLD, "and now all of them hold the door")
	check(await _there("not level.get_node(\"MixScreen\").is_open()"), "the friend is back, too")
	await _wait(6.0)
	var there: float = await ask("return level.part(\"Cure\").boiled")
	check(part.boiled > 0.0 and absf(part.boiled - there) < 0.03, "it boils the same on both: %.3f %.3f" % [part.boiled, there])
	part.boiled = Cure.GOES_OUT[0] + 0.001
	await _of("Cure", "is_lit", false, "the flame goes out for both")
	await _use_it("Cure", "Flame", 0)
	await _of("Cure", "is_lit", true, "and the friend lights it")
	part.outs = Cure.GOES_OUT.size()
	part.boiled = 1.0
	await _break_until("Cure", func() -> bool: return part.stage != Cure.Stage.HOLD, 20.0)
	await _of("Cure", "stage", part.stage, "it is ready for both")
	check(part.stage != Cure.Stage.HOLD, "and quiet")


func _test_taken() -> void:
	await _in("Cure", Vector3(0, 0, -17), Vector3(1, 0, -17))
	var part: Taken = town.part("Taken")
	part.begin()
	await ask("level.part(\"Taken\").begin()")
	town.part("Park").stage = ParkChase.Stage.AWAY
	await ask("level.part(\"Park\").stage = ParkChase.Stage.AWAY")
	await _wait(4.0)
	for i in 2:
		await _put(NavigationServer3D.map_get_closest_point(player.get_world_3d().navigation_map, Taken.DOORS[i][0] * Vector3(1, 0, 1)), 0 if i == 0 else -1)
		await _of("Taken", "found", i + 1, "%s knock at the right door" % ("they" if i == 0 else "he hears a"))
	await _put(Vector3(22, 0, -3), 0)
	await _put(Vector3(20, 0, 3))
	await _of("Taken", "stage", Taken.Stage.FIGHT, "the driver in the hood wakes")
	await _wait(1.0)
	var big := part.big
	var there: bool = await ask("return level.part(\"Taken\").big.puppet")
	check(there != big.puppet, "one phone has him")
	await until(func() -> bool: return big.is_open, 40.0)
	await _same("level.part(\"Taken\").big.is_open", true, "he rears up on both") if big.is_open else check(false, "he never rears up")
	for i in 250:
		if big.dead:
			break
		if big.is_open:
			big.zapped(6.0, player.global_position, true)
		await _break_until("Taken", func() -> bool: return false, 0.3)
	await _same("level.part(\"Taken\").big.dead", true, "he breaks for both")
	await _break_until("Taken", func() -> bool: return part.stage != Taken.Stage.FIGHT, 20.0)
	for i in 14:
		if part.stage == Taken.Stage.DONE:
			break
		await _use_it("Taken", "PullOut", (i % 2) - 1)
		await _wait(0.9)
	await _of("Taken", "stage", part.stage, "together they pull: %d" % part.stage)
	check(part.stage > Taken.Stage.FIGHT, "after the fight")


## Missions 13 and 24: she is after them.
func _test_her() -> void:
	await _in("Taken", Vector3(33, 0, 1.5), Vector3(34, 0, 1.5))
	var part: ParkChase = town.part("Park")
	await ask("level.part(\"Park\").stage = ParkChase.Stage.AWAY")
	part.stage = ParkChase.Stage.AWAY
	await until(func() -> bool: return part.stage == ParkChase.Stage.LAST, 9.0)
	await _of("Park", "stage", ParkChase.Stage.LAST, "she is back")
	await _same("level.nicole.away", false, "on both phones")
	var her := town.nicole
	await until(func() -> bool: return her.state == Hunter.State.HUNT, 8.0)
	await _wait(1.0)
	var there: Vector3 = await ask("return level.nicole.global_position")
	check(there.distance_to(her.global_position) < 2.0 and her.puppet != await ask("return level.nicole.puppet"), "in one place, and one phone has her: %.1f m" % there.distance_to(her.global_position))
	var door := town.door("Church")
	door.open(true)
	await ask("level.door(\"Church\").open(true)")
	her.go_away()
	await ask("level.nicole.go_away()")
	await _put(Vector3(-34, 0, -23))
	await _put(Vector3(-24, 0, -23), 0)
	await _wait(0.4)
	door.interact(player)
	await _wait(1.6)
	await _of("Church", "stage", Church.Stage.BEFORE, "not without the friend")
	await _put(Vector3(-36, 0, -22), 0)
	door.open(true)
	await ask("level.door(\"Church\").open(true)")
	await _wait(0.5)
	door.interact(player)
	await _of("Church", "stage", Church.Stage.SHUT_IN, "with both inside the doors hold")
	await _use_it("Church", "SideBar", 0)
	await _of("Church", "stage", Church.Stage.READY, "and the friend bars the side door")


# ---------------------------------------------------------------- the church

func _test_bell() -> void:
	var church := await _in_church(Church.Stage.READY, false)
	for i in Church.NEEDS:
		await _use_it("Church", "Rope", (i % 2) - 1)
		await _wait(1.8)
	await _of("Church", "stage", Church.Stage.HOLD, "they ring, and the doors open")
	church._since = 58.0
	await ask("level.part(\"Church\")._since = 58.0")
	await _break_until("Church", func() -> bool: return church.stage == Church.Stage.SHUTS, 50.0)
	await _of("Church", "stage", Church.Stage.SHUTS, "all have come")
	await _break_until("Church", func() -> bool: return church.alive().is_empty(), 6.0)
	await _use_it("Church", "FrontBar")
	check(church.stage == Church.Stage.SHUTS, "not from the tower room" if not Church.is_inside(player.global_position) else "")  if not Church.is_inside(player.global_position) else null
	for i in 20:
		if church.stage != Church.Stage.SHUTS:
			break
		await _break_until("Church", func() -> bool: return church.alive().is_empty(), 3.0)
		await _use_it("Church", "FrontBar", 0)
	check(church.stage >= Church.Stage.BARRED, "the friend bars the doors")
	await _break_until("Church", func() -> bool: return church.stage == Church.Stage.SICK, 12.0)
	await _of("Church", "stage", Church.Stage.SICK, "and it is quiet")


func _test_sick() -> void:
	var church := await _in_church(Church.Stage.BARRED)
	player.items.append(Cure.DOSES)
	await ask("SharedWorld.applying = true\nplayer.items.append(Cure.DOSES)\nSharedWorld.it._bag_was = SharedWorld.it._bag()\nSharedWorld.applying = false")
	SharedWorld.it._bag_was = SharedWorld.it._bag()
	SharedWorld.order(church, "begin_sick")
	var sick: Sick = town.part("Sick")
	await until(func() -> bool: return sick.is_on, 5.0)
	await _wait(0.5)
	await _of("Sick", "cases.map(func(one) -> bool: return one.is_sick)", sick.cases.map(func(one: Sick.Case) -> bool: return one.is_sick), "the same four are sick on both")
	var n := 0
	for one in sick.cases:
		if not one.is_sick:
			continue
		var at := one.who.global_position + Vector3(0.9, 0, 0)
		await _put(at if n % 2 == 0 else Vector3(-40, 0, -23))
		await _put(at if n % 2 else Vector3(-40, 0, -23), 0)
		await _look_at_it(one.arm.global_position, (n % 2) - 1)
		await _wait(0.4)
		for i in 6:
			if one.goes >= 0.0:
				break
			await _talk_to(one.title, (n % 2) - 1)
			await _wait(1.6)
		n += 1
		await _of("Sick", "left()", Sick.SICK - n, "%s gives it to %s" % ["he" if n % 2 else "the friend", one.name])
	await until(func() -> bool: return church.stage == Church.Stage.NICOLE, 40.0)
	await _of("Church", "stage", Church.Stage.NICOLE, "and then she comes")


func _test_nicole() -> void:
	var church := await _in_church(Church.Stage.SICK)
	SharedWorld.order(church, "break_in")
	await until(func() -> bool: return not town.nicole.away, 12.0)
	await _same("level.nicole.away", false, "she is in the church, on both phones")
	var her := town.nicole
	for i in Church.NEEDS:
		await until(func() -> bool: return Church.is_inside(her.global_position) and church._until_pull <= 0.0, 12.0)
		await _use_it("Church", "Rope")
		if i % 2:
			await ask("level.nicole.zapped(3.0, player.global_position, true)")
		else:
			her.zapped(3.0, player.global_position, true)
		await _of("Church", "cracks", i + 1, "the bell, the shot of %s, a crack" % ("the friend" if i % 2 else "the host"))
		await _wait(5.0)
	await _of("Church", "stage", Church.Stage.DOSE, "she kneels")
	player.items.append(Cure.DOSES)
	# One of them lies on the floor, and is there all the same.
	await _wait(0.5)
	await _fall(0)
	await _wait(1.0)
	await _use_it("Church", "LastDose")
	await _of("Church", "stage", Church.Stage.QUIET, "he gives her the last dose, and all see it")
	await until(func() -> bool: return church.stage == Church.Stage.OVER, 60.0)
	await _of("Church", "stage", Church.Stage.OVER, "Nicole is healed")
	await _same("not player.frozen and Rescue.it.state == 0 and level.people.has(\"Nicole\")", true, "and everybody stands")
	await _of("Ride", "stage", Ride.Stage.WAITS, "the driver runs")


func _test_ride() -> void:
	Progress.path = "user://coop_bagakay_progress_%d.cfg" % OS.get_process_id()
	var church := await _in_church(Church.Stage.OVER)
	church._make_her(Vector3(-38, 0.02, -23), 0.0)
	await ask("level.part(\"Church\")._make_her(Vector3(-38, 0.02, -23), 0.0)\nlevel.part(\"Ride\").begin()")
	var ride: Ride = town.part("Ride")
	ride.begin()
	await until(func() -> bool: return ride.stage == Ride.Stage.BOARD, 40.0)
	await _of("Ride", "stage", Ride.Stage.BOARD, "the jeepney stands before the church")
	await until(func() -> bool: return ride.aboard.size() == 7, 22.0)
	await _of("Ride", "aboard.size()", 7, "seven get in")
	await _put(Vector3(-24.5, 0, -22))
	await _use_it("Ride", "GetIn")
	check(ride.stage == Ride.Stage.BOARD and player.hud._message.text == TownPart.NOT_ALL, "not without the friend: " + player.hud._message.text)
	await _put(Vector3(-24.5, 0, -20), 0)
	await _wait(0.4)
	await _use_it("Ride", "GetIn", 0)
	await _of("Ride", "stage", Ride.Stage.RIDES, "both ride")
	await _wait(3.0)
	var mate: Teammate = Team.others()[0]
	check(mate.global_position.distance_to(ride._eye.global_position) < 2.2, "side by side: %.1f m" % mate.global_position.distance_to(ride._eye.global_position))
	ride.driven = ride._curve.get_baked_length() * 0.9
	await ask("var ride = level.part(\"Ride\")\nride.driven = ride._curve.get_baked_length() * 0.75")
	await until(func() -> bool: return level.has_node("Closing"), 40.0)
	check(level.has_node("Closing") and Progress.has_finished(Bagakay.MAP_ID), "the end")
	await until(func() -> bool: return not Network.in_match(), 6.0)
	check(not Network.in_match() and _at("Bagakay"), "the match is over, and the host sees the end")
	check(await _there("level.has_node(\"Closing\") or level.part(\"Ride\").stage == Ride.Stage.RIDES"), "the friend goes on alone")
	await until(func() -> bool: return "has seen the end" in said(0) or "never came" in said(0), 60.0)
	check("has seen the end" in said(0), "and sees the end, too")
	Progress.erase()


# ---------------------------------------------------------------- the tower

func _test_tower() -> void:
	await _in("", Tower.AT + Vector3(0, Tower.HIGH + 0.03, 1.0), Tower.AT + Vector3(1.0, Tower.HIGH + 0.03, 1.0))
	(town.part("Streets") as Streets).has_heard = true
	await ask("level.part(\"Streets\").has_heard = true")
	var tower: Tower = town.part("Tower")
	await _use_it("Tower", "Siren", 0)
	await _of("Tower", "stage", Tower.Stage.WAVES, "the friend sounds the siren")
	var had := town.gun.spare
	var theirs: int = await ask("return level.gun.spare")
	await _use_it("Tower", "TowerLocker", 0)
	check(town.gun.spare == had + Tower.GIVES and await ask("return level.gun.spare") == theirs + Tower.GIVES, "one opens the locker, and both have more shots")
	await _use_it("Tower", "FirstAid")
	await _same("player.items.count(\"bandage\")", 1, "and one bandage for the squad")
	await until(func() -> bool: return tower.alive().size() == 3, 40.0)
	check(tower.alive().size() == 3, "three come")
	var after := tower.alive().map(func(one: Infected) -> bool: return one.puppet)
	check(after.has(true) and after.has(false), "some after him, some after the friend: %s" % [after])
	await _break_until("Tower", func() -> bool: return tower.broken >= 4, 30.0)
	await _of("Tower", "broken >= 4", true, "they break %d of them" % tower.broken)
	tower.clock = 179.0
	await _break_until("Tower", func() -> bool: return tower.stage == Tower.Stage.BREATH, 40.0)
	await _of("Tower", "stage", Tower.Stage.BREATH, "after three minutes they stop for a moment")
	await _same("LevelSave.of_squad.get(\"lantern\", \"\")", "the tower", "and it is written down")
	await _of("Tower", "kept", 3, "with the minutes")
	await until(func() -> bool: return tower.stage == Tower.Stage.WAVES, 14.0)
	await _of("Tower", "stage", Tower.Stage.WAVES, "and it goes on")
	await _put(Vector3(50, 0, 0))
	await _wait(1.0)
	await _of("Tower", "stage", Tower.Stage.WAVES, "one alone may go")
	await _put(Vector3(51, 0, 0), 0)
	await _of("Tower", "stage", Tower.Stage.IDLE, "when nobody is there it is over")


func _test_giant() -> void:
	await _in("", Tower.AT + Vector3(0, Tower.HIGH + 0.03, 1.0), Tower.AT + Vector3(1.0, Tower.HIGH + 0.03, 1.0))
	(town.part("Streets") as Streets).has_heard = true
	await ask("level.part(\"Streets\").has_heard = true\nlevel.part(\"Tower\").kept = 10")
	var tower: Tower = town.part("Tower")
	tower.kept = 10
	await _use_it("Tower", "Siren")
	await _of("Tower", "stage", Tower.Stage.GIANT, "it comes at once")
	var giant := tower.giant
	check(not giant.puppet and await ask("return level.part(\"Tower\").giant.puppet") == true, "the host's phone has it")
	await until(func() -> bool: return giant.blows.any(func(one: Object) -> bool: return one.age >= 0.0), 40.0)
	check(await _there("level.part(\"Tower\").giant.blows.any(func(one) -> bool: return one.age >= 0.0)"), "both see its arms come down")
	var there: Vector3 = await ask("return level.part(\"Tower\").giant.global_position")
	check(there.distance_to(giant.global_position) < 1.0, "it stands in one place: %.2f m" % there.distance_to(giant.global_position))
	await until(func() -> bool: return giant.is_open, 60.0)
	await _of("Tower", "giant.is_open", true, "it opens its ribs on both")
	var was := giant.wounds
	await ask("level.part(\"Tower\").giant.zapped(3.0, player.global_position, false)")
	await _wait(0.4)
	check(giant.wounds > was, "the friend hits it: %.1f" % (giant.wounds - was))
	for i in 200:
		if giant.dead:
			break
		await ask("level.part(\"Tower\").giant.zapped(40.0, player.global_position, true)") if i % 2 else giant.zapped(40.0, player.global_position, true)
		await _wait(0.3)
	await _of("Tower", "giant.dead", true, "it falls for both")
	await _of("Tower", "won", true, "and both have won")
	await _same("level.gun.has_core", true, "with a core for each gun")
