extends "res://tests/coop.gd"
## Craben Hospital with friends: real copies of the game, each its own process, see tests/coop.gd:
##   godot --headless --path . --fixed-fps 60 -s tests/coop_craben.gd -- part
##   (parts: choose, start, first, down, all_down, films, alarm, clara)

const CRABEN := "res://maps/craben_hospital.tres"

var craben: Craben


## Two or three in Craben. Nothing kills anybody unless a test wants it.
func _go_in_craben(friends := 1) -> void:
	GameSession.selected_map = null
	var why := net.host(load(CRABEN), online)
	await until(func() -> bool: return net.phase == Network.Phase.LOBBY)
	check(why == "", "a room for Craben is open %s" % why)
	for i in friends:
		_call_friend("world")
		await until(func() -> bool: return GameSession.players.size() == i + 2 and net.all_ready(), 40.0)
	net.start_match()
	net.report_loaded()
	await until(func() -> bool: return net.phase == Network.Phase.MATCH)
	change_scene_to_file(GameSession.selected_map.entry_scene_path)
	await until(func() -> bool: return _at("Craben"), 60.0)
	for i in friends:
		await until(func() -> bool: return "is inside" in said(i), 60.0)
	_look()


func _look() -> void:
	level = current_scene
	craben = level as Craben
	player = level.get_node("Player")


func _put(at: Vector3, who := -1, facing := 0.0) -> void:
	if who < 0:
		player.wake_at(at, facing, false)
	else:
		await ask("player.wake_at(%s, %f, false)" % [var_to_str(at), facing], who)


## The same here and there, after a moment.
func _same(question: String, want: Variant, text: String, number := 0) -> void:
	var there: Variant
	var here: Variant
	for i in 40:
		here = await _mine(question)
		there = await ask("return " + question, number)
		if here == want and there == want:
			break
		await _wait(0.1)
	check(here == want and there == want, text if here == want and there == want else "%s: here %s, there %s, not %s" % [text, here, there, want])


## As ask(), on this phone.
func _mine(question: String) -> Variant:
	var script := GDScript.new()
	script.source_code = "func run(level: Node, player: Player) -> Variant:\n\treturn %s\n" % question
	script.reload()
	return script.new().run(level, player)


## On both: this one is dead.
func _kill(path: String) -> void:
	var one: Hunter = level.get_node(path)
	for i in 60:
		if one.get("dead"):
			return
		one.hurt(20.0, one.global_position + one.global_basis.z)
		await _wait(0.1)


# ---------------------------------------------------------------- the lobby

func _test_choose() -> void:
	await _host()
	_call_friend("join")
	await until(func() -> bool: return GameSession.players.size() == 2 and net.all_ready(), 30.0)
	net.wants_shift = true
	net.change_map(load(CRABEN))
	await _wait(0.4)
	var them: Array = GameSession.players.values().map(func(one: Dictionary) -> String: return one.character_id)
	check(them == ["harry", "erol"], "in Craben the host is Harry and his friend Erol: %s" % [them])
	check(not net.wants_shift, "there are no shifts in Craben")
	net.pick("lukas")
	await _wait(0.3)
	check(net.me().character_id == "harry", "Lukas was never in Craben")
	net.pick("kent")
	await _wait(0.3)
	check(net.me().character_id == "kent", "but he may be Kent")
	net.change_map(load("res://maps/waipu_hospital.tres"))
	await _wait(0.3)
	check(net.me().character_id == "kent" and GameSession.players.values()[1].character_id == "erol", "and stay it in Waipu")


# ---------------------------------------------------------------- together inside

func _test_start() -> void:
	await _go_in_craben(2)
	check(GameSession.character_id() == "harry" and await ask("return GameSession.character_id()") == "erol" and await ask("return GameSession.character_id()", 1) == "kent", "Harry, Erol and Kent")
	check(await ask("return SharedWorld.it.facts") == SharedWorld.it.facts and SharedWorld.it.facts.size() > 80, "both start with the same %d things" % SharedWorld.it.facts.size())
	check(await ask("return SharedHunters.it.hunters.size()") == SharedHunters.it.hunters.size() and SharedHunters.it.hunters.size() > 20, "and the same %d who hunt" % SharedHunters.it.hunters.size())
	check(await ask("return SharedHunters.it.hunters.map(func(one: Node) -> String: return str(level.get_path_to(one)))") == SharedHunters.it.hunters.map(func(one: Node) -> String: return str(level.get_path_to(one))), "in the same order")
	var there: Vector3 = await ask("return player.global_position")
	check(there.distance_to(player.global_position) > 0.6 and there.distance_to(player.global_position) < 2.5, "side by side at the doors, %.1f m apart" % there.distance_to(player.global_position))
	check(await ask("return player.is_on_floor() and player.has_room(player.global_position)") == true and await ask("return player.has_room(player.global_position)", 1) == true, "and nobody stands in a wall")
	check(Team.others().size() == 2 and Team.others()[0].visible, "they see each other")


## The lamp, the pipe, the first doctor and his key.
func _test_first() -> void:
	await _go_in_craben()
	await _put(Vector3(27.8, 0, -8.2))
	await _put(Vector3(28.6, 0, -8.2), 0)
	level.get_node("Flashlight").interact(player)
	await _same("player.has_light and player.flashlight.visible", true, "one takes the lamp, and all have light")
	await _same("level.hall.opens_by_hand", true, "and the hall is open")
	await ask("level.get_node(\"Bandage\").interact(player)")
	await _same("player.items.count(\"bandage\")", 1, "the squad has one bandage")
	level.get_node("Register").interact(player)
	await _same("level.has_read", true, "one reads the book, and all know it")
	check((await ask("return player.hud._message.text")).begins_with("Sunday"), "the friend hears it, too")
	craben.is_deadly = false
	await ask("level.is_deadly = false")
	await until(func() -> bool: return LevelSave.of_squad.get("lantern", "") == "the waiting room", 5.0)
	check(LevelSave.of_squad.get("lantern") == "the waiting room", "the squad has reached the waiting room")
	check(await _there("LevelSave.of_squad.lantern == \"the waiting room\" and Rescue.it.lantern.name == \"the waiting room\""), "for both")
	print("      written down: %d bytes" % var_to_bytes(LevelSave.of_squad).size())
	check(not FileAccess.file_exists(SaveGame.path), "and nothing is written into the save of his own story")

	await _put(Vector3(25.0, 0, -16.2))
	await _put(Vector3(24.0, 0, -14.0), 0)
	var doctor: Sleepless = craben.doctor
	check(doctor.global_position.distance_to(await ask("return level.doctor.global_position")) < 0.3, "the doctor drinks in the same place")
	await ask("level.doctor.hurt(1.0, player.global_position)")
	await _wait(0.4)
	check(not doctor.drinks and doctor.wounds >= 0.9, "a blow of the friend hurts him here")
	await _same("level.doctor.drinks", false, "he has woken for both")
	await ask("level.doctor.hurt(9.0, player.global_position)")
	await _same("level.doctor.dead", true, "and dies for both")
	await until(func() -> bool: return level.has_node("Key"), 5.0)
	await _same("level.has_node(\"Key\")", true, "his key lies there for both")
	await ask("level.get_node(\"Key\").interact(player)")
	await _same("player.items.has(\"key_emergency\")", true, "the friend takes it for the squad")
	await _same("level.has_node(\"Key\")", false, "and it is gone")
	var way: DoubleDoor = craben.door(Craben.WAYS_OUT[1])
	way.interact(player)
	await _agree(str(level.get_path_to(way)), "is_open", true, "it opens the doors for all")
	await until(func() -> bool: return LevelSave.of_squad.get("lantern", "") == "the Emergency hall", 8.0)
	await _same("player.wounds.deadly", false, "in this test nobody dies")


func _fall(who := -1) -> void:
	if who < 0:
		player.wounds.deadly = true
		player.wounds.count = player.wounds.most() - 1
		player.throw_down(player.global_position + Vector3.BACK)
	else:
		await ask("player.wounds.deadly = true\nplayer.wounds.count = player.wounds.most() - 1\nplayer.throw_down(player.global_position + Vector3.BACK)", who)


func _test_down() -> void:
	await _go_in_craben()
	await _put(Vector3(27.8, 0, -7.0))
	await _put(Vector3(28.6, 0, -7.0), 0)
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
	await _wait(0.8)
	check(await ask("return not player.frozen and not player.is_floored() and player.head.position.y > 1.5 and is_zero_approx(player._eyes.rotation.z)"), "they stand straight and can walk")
	check(await ask("return player.wounds.count == player.wounds.most() - 2 and not player.wounds.is_dead()"), "and not one blow from death")


## Everybody down: all start again at the last place, on both phones.
func _test_all_down() -> void:
	await _go_in_craben()
	await _put(Vector3(27.8, 0, -8.2))
	await _put(Vector3(28.6, 0, -8.2), 0)
	level.get_node("Flashlight").interact(player)
	await until(func() -> bool: return LevelSave.of_squad.get("lantern", "") == "the waiting room", 6.0)
	await ask("player.fight.take(\"knife\", 3)")
	await _wait(0.3)
	level.get_node("Bandage").interact(player)
	craben.hall.interact(player)
	await _same("level.hall.is_open", true, "after it the hall is opened, and the bandage taken")
	await _fall()
	await _fall(0)
	await until(func() -> bool: return Network.it.world_age == 1, 8.0)
	check(Network.it.world_age == 1, "nobody stands any more")
	await until(func() -> bool: return current_scene and current_scene != level and _at("Craben") and current_scene.is_node_ready(), 15.0)
	_look()
	await _wait(2.5)
	await _same("not player.frozen and Rescue.it.state == 0 and player.wounds.count == 0", true, "all are on their feet again")
	await _same("player.has_light and level.has_node(\"Bandage\") and not level.has_node(\"Flashlight\") and not level.hall.is_open", true, "where they were last, with what they had then")
	check(await ask("return player.fight.count(\"knife\")") == 0 and player.fight.count("knife") == 0, "what came after it is lost")
	check(player.global_position.distance_to(Vector3(27.8, 0, -8.2)) < 1.6 and (await ask("return player.global_position")).distance_to(player.global_position) > 0.4, "beside each other")
	# And they still hear each other.
	level.get_node("Bandage").interact(player)
	await _same("player.items.count(\"bandage\")", 1, "and the bandage is taken again, for both")
	await ask("level.hall.interact(player)")
	await _same("level.hall.is_open", true, "and the doors opened")
	check(await ask("return SharedHunters.it.turns[0]") >= 100000, "the monsters listen to the new count")


## Mission 3.
func _test_films() -> void:
	await _go_in_craben()
	await ask("level.is_deadly = false")
	craben.is_deadly = false
	await _put(Vector3(25.4, 0, -29.0))
	await _put(Vector3(27.6, 0, -28.6), 0)
	# At the same moment.
	level.get_node("Film1").interact(player)
	await ask("level.get_node(\"Film2\").interact(player)\nlevel.get_node(\"Film3\").interact(player)")
	await _same("player.items.count(\"film_craben\")", 3, "together they have all three")
	await _put(Vector3(21.2, 0, -32.3))
	level.get_node("Films").use_box()
	await ask("level.get_node(\"Films\").use_box()")
	check(player.puzzle != null and await ask("return player.puzzle != null"), "both stand at the light box")
	await ask("var box: LightBoxScreen = level.get_node(\"LightBoxScreen\")\nbox.order.assign([0, 1, 2])\nbox._on_switch()")
	await _same("level.get_node(\"Films\").stage == CrabenFilms.Stage.HUNG", true, "the friend hangs them, and it counts for both")
	check(player.puzzle == null, "nobody is left at it")
	await _same("player.items.has(\"key_plaster\") and player.items.count(\"film_craben\") == 0", true, "and the squad has the key")
	await _wait(0.5)
	await _put(Vector3(28.0, 0, -35.0), 0)
	await _put(Vector3(26.0, 0, -35.4))
	await ask("level.get_node(\"Films/PlasterDoctor\").interact(player)")
	await _same("level.get_node(\"Films\").spills.size()", 4, "four climb out of the sink for both")
	check(await ask("return SharedHunters.it.hunters.filter(func(one: Hunter) -> bool: return one is Spill and SharedHunters.it.is_mine(one)).size()") >= 2, "after the friend whose hand was in the coat")
	await _same("player.items.has(\"key_craben_pharmacy\")", true, "with the key in the bag")
	await _wait(6.5)
	await _same("level.get_node(\"Films\").spills.all(func(one: Spill) -> bool: return not one.away)", true, "all are out")
	# Swinging a pipe at a small one in co-op must not hang in _sweep().
	player.fight.take("pipe", 8)
	await ask("player.fight.take(\"pipe\", 8)")
	var first: Spill = level.get_node("Films/Spill1")
	var off := (Vector3(25.0, 0.0, -37.0) - first.global_position) * Vector3(1, 0, 1)
	await _put(first.global_position + off.normalized() * 0.5, -1, atan2(off.x, off.z))
	player.fight._with = player.fight.in_hand()
	player.fight._land()
	await _same("level.get_node(\"Films/Spill1\").dead", true, "a swing of the pipe kills a puppet spill")
	await ask("var alive: Array = level.get_node(\"Films\").spills.filter(func(one: Spill) -> bool: return not one.dead)\nif alive:\n\tvar one: Spill = alive[0]\n\tvar off := (Vector3(25.0, 0.0, -37.0) - one.global_position) * Vector3(1, 0, 1)\n\tplayer.wake_at(one.global_position + off.normalized() * 0.5, atan2(off.x, off.z), false)\n\tplayer.fight._with = player.fight.in_hand()\n\tplayer.fight._land()")
	for i in 4:
		await _kill("Films/Spill%d" % (i + 1))
	await _same("level.get_node(\"Films\").stage == CrabenFilms.Stage.DONE", true, "and all four puddles count for both")


## Mission 4.
func _test_alarm() -> void:
	await _go_in_craben()
	await ask("level.is_deadly = false")
	craben.is_deadly = false
	await _put(Vector3(9.0, 0, -4.0))
	await _put(Vector3(12.0, 0, -1.8), 0)
	var room: GuardRoom = level.get_node("GuardRoom")
	room._screen.open(player, GuardRoom.LOCK)
	for key in KeypadScreen.CODE.split(""):
		room._screen.press(key)
	await _same("level.get_node(\"GuardRoom\").stage == GuardRoom.Stage.OPEN", true, "the code opens it for both")
	await ask("level.get_node(\"Bullets\").interact(player)")
	await _wait(0.4)
	await ask("level.get_node(\"Revolver\").interact(player)")
	await _same("level.get_node(\"GuardRoom\").stage == GuardRoom.Stage.ALARM", true, "the alarm rings for both")
	await _same("player.gun != null and player.gun.loaded == 6 and player.gun.spare == 6", true, "and everybody has a gun and bullets")
	await until(func() -> bool: return not room.woken[0].away, 6.0)
	await _same("level.get_node(\"GuardRoom\").woken.filter(func(one: Sleepless) -> bool: return not one.away).size()", 2, "two of them come")
	await _wait(1.0)
	var here := room.woken[0].global_position
	check(here.distance_to(await ask("return level.get_node(\"GuardRoom\").woken[0].global_position")) < 1.2, "from the same place")
	for i in 2:
		await _kill("GuardRoom/Woken%d" % (i + 1))
	await until(func() -> bool: return not room.woken[2].away, 6.0)
	await _same("level.get_node(\"GuardRoom\").woken.filter(func(one: Sleepless) -> bool: return not one.away).size()", 4, "then the other two")
	for i in 2:
		await _kill("GuardRoom/Woken%d" % (i + 3))
	await _same("level.get_node(\"GuardRoom\").stage == GuardRoom.Stage.CLEAR and level.get_node(\"DutyRoom\").stage == DutyRoom.Stage.READY", true, "it is quiet, and she lets them in")


## Mission 5: nobody is shut out.
func _test_clara() -> void:
	await _go_in_craben()
	await ask("level.is_deadly = false")
	craben.is_deadly = false
	level.get_node("GuardRoom").stage = GuardRoom.Stage.CLEAR
	level.get_node("DutyRoom").make_ready()
	await ask("level.get_node(\"GuardRoom\").stage = GuardRoom.Stage.CLEAR\nlevel.get_node(\"DutyRoom\").make_ready()")
	await _put(Vector3(11.8, 0, -33.4))
	await _put(Vector3(12.8, 0, -33.4), 0)
	var duty: DutyRoom = level.get_node("DutyRoom")
	duty.clara.interact(player)
	await ask("level.get_node(\"DutyRoom\").clara.interact(player)")
	await _wait(4.2)
	await _same("level.get_node(\"DutyRoom\")._line", 0, "two at once hear the same line")
	for i in DutyRoom.TALK.size():
		if i % 2:
			duty.clara.interact(player)
		else:
			await ask("level.get_node(\"DutyRoom\").clara.interact(player)")
		await _wait(0.3)
	await _same("player.items.count(\"key_stairs_c\") == 1 and level.get_node(\"DutyRoom\").stage >= DutyRoom.Stage.KEY", true, "the squad has the key of the stairs")
	await until(func() -> bool: return duty.stage == DutyRoom.Stage.CHASE, 6.0)
	await _same("level.get_node(\"DutyRoom\").stage == DutyRoom.Stage.CHASE", true, "and the lights go out for both")
	await until(func() -> bool: return not duty.brian.away, 4.0)
	await _put(Vector3(18, 0, -3.5))
	await _put(Vector3(18, 0, -9.5), 0)
	var stairs: DoubleDoor = craben.door(DutyRoom.STAIRS)
	stairs.open()
	await _wait(1.5)
	await stairs.shut(0.8)
	stairs.closed.emit()
	await _wait(0.5)
	check(duty.stage == DutyRoom.Stage.CHASE and player.hud._message.text == DutyRoom.NOT_ALL, "with a friend outside it does not count")
	stairs.open()
	await _wait(1.5)
	await _put(Vector3(17.4, 0, -3.0), 0)
	await _wait(0.4)
	await stairs.shut(0.8)
	stairs.closed.emit()
	await _same("level.get_node(\"DutyRoom\").stage == DutyRoom.Stage.DONE", true, "all inside, he is shut out")
	await until(func() -> bool: return duty.brian.away, 26.0)
	await _same("level.get_node(\"DutyRoom\").brian.away", true, "and goes for both")


# ---------------------------------------------------------------- missions 6 to 20

const UNTIL := preload("res://tests/craben_until.gd")


## Both stand before this mission, side by side at these places.
func _begin(mission: int, here: Vector3, there: Vector3) -> void:
	await _go_in_craben()
	await ask("load(\"res://tests/craben_until.gd\").done(level, player, %d)" % mission)
	UNTIL.done(craben, player, mission)
	await _put(here)
	await _put(there, 0)
	await _wait(0.8)


func _stage(part: String, want: int, text: String) -> void:
	if level.get_node(part).stage != want and level.get_node(part).get("guests"):
		await _wait(0.5)
		if level.get_node(part).stage != want:
			for one: Hunter in level.get_node(part).guests:
				print("      %s: dead %s, away %s, puppet %s, wounds %.1f of %.1f, at %s, %s" % [one.name, one.dead, one.away, one.puppet, one.wounds, one.enough, one.global_position, Hunter.State.keys()[one.state]])
	await _same("level.get_node(\"%s\").stage" % part, want, text)


## The host uses something, or the friend.
func _use(path: String, friend := false) -> void:
	if friend:
		await ask("level.get_node(\"%s\").interact(player)" % path)
	else:
		level.get_node(path).interact(player)
	await _wait(0.35)


## Whoever of them is there falls.
func _kill_all(part: String) -> void:
	for one: Hunter in level.get_node(part).guests:
		if not one.away and not one.dead:
			await _kill(str(level.get_path_to(one)))


## So near to each other are the same ones on the two phones.
func _near(path: String, most: float, text: String) -> void:
	var there: Variant = await ask("return level.get_node(\"%s\").global_position" % path)
	var here: Vector3 = level.get_node(path).global_position
	check(there is Vector3 and here.distance_to(there) < most, "%s: %.2f m apart" % [text, here.distance_to(there) if there is Vector3 else INF])


func _test_m6() -> void:
	await _begin(6, Vector3(15.3, -4, -8.0), Vector3(14.6, -4, -8.6))
	var room: Archive = level.get_node("Archive")
	var box := "level.get_node(\"Archive\")"
	SharedWorld.order(room, "use_box", [false, Craben.id_of(player)])
	await _same(box + ".broken", true, "the host breaks the glass")
	await ask("SharedWorld.order(%s, \"use_box\", [true, Craben.id_of(player)])" % box)
	await _stage("Archive", Archive.Stage.SEARCH, "the friend takes the axe out")
	check(player.fight.count("axe") == 0 and await ask("return player.fight.count(\"axe\")") == 1, "there is one axe, and the friend has it")
	await _put(Vector3(10.0, -4, -8.6))
	await _put(Vector3(10.6, -4, -8.6), 0)
	await ask("SharedWorld.order(%s, \"look_under\", [0, Craben.id_of(player)])" % box)
	await _stage("Archive", Archive.Stage.FIGHT, "the file is found")
	await until(func() -> bool: return room.draggers.all(func(one: Dragger) -> bool: return not one.is_lurking()), 25.0)
	await _same(box + ".draggers.filter(func(one: Dragger) -> bool: return one.is_lurking()).size()", 0, "all three crawl out for both")
	await _wait(1.5)
	for i in 3:
		await _near("Archive/Dragger%d" % (i + 1), 1.5, "dragger %d" % (i + 1))
		await _kill("Archive/Dragger%d" % (i + 1))
	await _stage("Archive", Archive.Stage.CLEAR, "and all are dead for both")


func _test_m7() -> void:
	await _begin(7, Vector3(-2.0, -4, -32.4), Vector3(-1.2, -4, -32.4))
	var room: GeneratorRoom = level.get_node("GeneratorRoom")
	await ask("player.items.append(GeneratorRoom.FUSE)")
	await _same("player.items.has(GeneratorRoom.FUSE)", true, "the friend finds the fuse")
	SharedWorld.order(room, "put_fuse")
	await _same("level.get_node(\"GeneratorRoom\").fused and not player.items.has(GeneratorRoom.FUSE)", true, "the host puts it in")
	await ask("level.get_node(\"GeneratorRoom\")._on_tap()")
	await _same("level.get_node(\"GeneratorRoom\").tap.done", true, "the friend opens the tap")
	room._on_crank()
	await _stage("GeneratorRoom", GeneratorRoom.Stage.HOLD, "it runs for both")
	var most := 0
	var worst := 0.0
	for i in 26:
		await _wait(3.0)
		if room.stage == GeneratorRoom.Stage.ON:
			break
		var up := room.alive()
		most = maxi(most, up.size())
		if up:
			var path := str(level.get_path_to(up[0]))
			var there: Variant = await ask("return level.get_node(\"%s\").global_position" % path)
			worst = maxf(worst, up[0].global_position.distance_to(there))
			await _kill(path)
	check(most > 0 and most <= 5, "they come, %d at once" % most)
	check(worst < 2.5, "from the same place for both, %.1f m apart" % worst)
	await until(func() -> bool: return room.stage == GeneratorRoom.Stage.ON, 30.0)
	await _stage("GeneratorRoom", GeneratorRoom.Stage.ON, "and the light comes for both")


func _test_m8() -> void:
	await _begin(8, Vector3(-9.0, -4, -32.0), Vector3(-10.0, -4, -31.5))
	await until(func() -> bool: return level.get_node("SteamRoom").stage == SteamRoom.Stage.FIGHT, 1.0)
	await ask("level.get_node(\"Valve1\").interact(player)")
	await _stage("SteamRoom", SteamRoom.Stage.FIGHT, "a wrong valve of the friend begins it for both")
	var room: SteamRoom = level.get_node("SteamRoom")
	for i in 45:
		await _wait(1.5)
		await _kill_all("SteamRoom")
		if room.stage == SteamRoom.Stage.CLEAR:
			break
	await _stage("SteamRoom", SteamRoom.Stage.CLEAR, "all of them are dead")
	await _same("level.get_node(\"SteamRoom\").guests.all(func(one: Hunter) -> bool: return one.dead)", true, "on both phones")
	await ask("level.get_node(\"SteamRoom\").right.turned.emit()")
	await _stage("SteamRoom", SteamRoom.Stage.DONE, "the friend opens the right one")
	await _same("level.door_below(\"z -20 -28\").opens_by_hand", true, "and the hair goes")


func _test_m9() -> void:
	await _begin(9, Vector3(-21.4, -4, -33.0), Vector3(-21.4, -4, -32.0))
	var fight: BrianFight = level.get_node("BrianFight")
	var boss := fight.brian
	var his := "level.get_node(\"BrianFight\").brian"
	await until(func() -> bool: return not boss.away, 4.0)
	await _same("not %s.away" % his, true, "he is there for both")
	await ask("level.get_node(\"BottleCrate\").interact(player)")
	await _wait(0.3)
	check(player.fight.count("bottle") == 0 and await ask("return player.fight.count(\"bottle\")") == 1, "who takes a bottle has it for himself")
	await ask("%s.hurt(5.0, player.global_position)" % his)
	await _stage("BrianFight", BrianFight.Stage.FIGHT, "a shot of the friend wakes him")
	check(boss.lost == 0.0, "warm he dodges the friend, too")
	player.set_physics_process(false)
	for round in 3:
		await _put(Vector3(-21.4, -4, -33.0))
		await _put(Vector3(-21.4, -4, -32.0), 0)
		var mine := not boss.puppet
		var lure := "LooseThings.it.heard(Vector3(-23.4, -3.9, -38.4), Arms.KINDS.bottle.loud)"
		var went := false
		for i in 12:
			LooseThings.it.heard(Vector3(-23.4, -3.9, -38.4), Arms.KINDS.bottle.loud)
			await ask(lure)
			if await until_ok(func() -> bool: return Freezer.holds(boss.global_position), 3.0):
				went = true
				break
		check(went, "round %d: he goes into the freezer, kept by the %s" % [round + 1, "host" if mine else "friend"])
		await _wait(0.5)
		if round % 2:
			fight.freezer.use(player)
		else:
			await ask("level.get_node(\"BrianFight\").freezer.use(player)")
		await _same(his + ".is_shut_in()", true, "shut in for both")
		await until(func() -> bool: return boss.cold > 0.0, 9.0)
		await _same(his + ".cold > 0.0 and level.get_node(\"BrianFight\").freezer.is_open", true, "he comes out stiff for both")
		for i in 14:
			if boss.dead or boss.cold <= 0.0:
				break
			if i % 2:
				boss.hurt(3.0, player.global_position)
			else:
				await ask("%s.hurt(3.0, player.global_position)" % his)
			await _wait(0.25)
	player.set_physics_process(true)
	await _same(his + ".dead", true, "he is dead for both")
	await until(func() -> bool: return level.has_node("NameTag"), 5.0)
	await _same("level.has_node(\"NameTag\")", true, "and his name tag lies there")
	await _near("NameTag", 0.05, "in the same place")
	await _use("NameTag", true)
	await _same("player.items.has(BrianFight.BADGE)", true, "one takes it for all")


func until_ok(what: Callable, seconds: float) -> bool:
	await until(what, seconds)
	return what.call()


func _test_m10() -> void:
	await _begin(10, Vector3(-21.6, -4, -27.4), Vector3(-22.6, -4, -27.4))
	var chase: DocChase = level.get_node("DocChase")
	craben.door_below("z -20 -28").open(true)
	await _put(Vector3(-18, -4, -26.0), 0)
	await _stage("DocChase", DocChase.Stage.CHASE, "the friend steps out, and he breaks through for both")
	await until(func() -> bool: return not chase.doc.is_coming_through(), 6.0)
	await _put(Vector3(-13.0, -4, -12.8), 0)
	await _put(Vector3(-14.0, -4, -12.4))
	await _wait(1.5)
	await _near("DocChase/Doc", 1.6, "he runs in the same place")
	await _put(Vector3(-13, 4, -11.6))
	var up := craben.door_up(DocChase.STAIRS)
	up.unlock()
	up.open()
	await _wait(1.2)
	await up.shut(0.6)
	up.closed.emit()
	await _wait(0.4)
	check(chase.stage == DocChase.Stage.CHASE and player.hud._message.text == DutyRoom.NOT_ALL, "a friend is still down there: " + player.hud._message.text)
	up.open()
	await _put(Vector3(-13.6, 4, -11.2), 0)
	await _wait(1.0)
	await up.shut(0.6)
	up.closed.emit()
	await until(func() -> bool: return chase.stage == DocChase.Stage.DONE, 14.0)
	await _stage("DocChase", DocChase.Stage.DONE, "all up there, and the doors hold him")
	await _same("level.get_node(\"DocChase\").doc.away", true, "he goes for both")


func _test_m11() -> void:
	await _begin(11, Vector3(-18, 4, -32), Vector3(-17, 4, -32))
	var room: Lounge = level.get_node("Lounge")
	for i in 5:
		if not room.knows_name:
			await _use("Cup%d" % (i + 1), i % 2 == 1)
	await _same("level.get_node(\"Lounge\").knows_name", true, "one sees the full cup, and all know it")
	await _use("LockerList", true)
	await _same("level.get_node(\"Lounge\").knows_list", true, "the list")
	await _use("Locker7", true)
	await _same("level.get_node(\"Lounge\").opened and player.items.count(Lounge.KEY) == 1", true, "the friend opens the locker, and there is one key")
	await _use("Locker7")
	await _stage("Lounge", Lounge.Stage.FIGHT, "they wake for both")
	await _put(Vector3(-13.6, 4, -38.6))
	await _put(Vector3(-13.6, 4, -37.6), 0)
	for i in 30:
		await _wait(1.0)
		await _kill_all("Lounge")
		if room.stage == Lounge.Stage.DONE:
			break
	await _stage("Lounge", Lounge.Stage.DONE, "and it ends for both")
	# Fire: who stands in it is burnt on his own phone, and a monster only once.
	await _put(Vector3(-18, 4, -8.0), 0)
	await ask("player.wounds.count = 0\nFlames.light(LooseThings.it, player, player.global_position)")
	await _wait(1.0)
	check(await ask("return player.wounds.count") > 0 and player.wounds.count == 0, "fire burns only who stands in it")


func _test_m12() -> void:
	await _begin(12, Vector3(0.2, 4, -7.3), Vector3(1.2, 4, -7.0))
	var room: Nursery = level.get_node("Nursery")
	await _use("EmptyCot", true)
	await _same("level.get_node(\"Nursery\").seen_cot", true, "the empty cot")
	var i := 0
	for title: String in ["star", "moon", "star", "star", "bird"]:
		await _use("Key" + title.capitalize(), i % 2 == 0)
		i += 1
	await _stage("Nursery", Nursery.Stage.PLAYED, "they play it together")
	await until(func() -> bool: return craben.door_up(Nursery.DOOR).is_open, 6.0)
	for line in Nursery.TALK.size() + 1:
		if room.stage == Nursery.Stage.DONE:
			break
		var nurse := "level.get_node(\"Nursery\")._nurse.interact(player)"
		if line % 2:
			await ask(nurse)
		else:
			room._nurse.interact(player)
		await _wait(0.4)
	await _stage("Nursery", Nursery.Stage.DONE, "and she tells it to both")
	await _same("player.items.count(Nursery.KEY)", 1, "with one key")
	# Under the beds.
	await _put(Vector3(0, 0, -5))
	await _put(Vector3(-11.8, 4, -3.9), 0)
	await _same("level.get_node(\"Nursery\").guests[0].is_lurking()", false, "the friend wakes who lies under the bed")
	check(await ask("return SharedHunters.it.is_mine(level.get_node(\"Nursery\").guests[0])") == true, "and is the one he is after")
	await _wait(2.0)
	await _near(str(level.get_path_to(room.guests[0])), 1.5, "he crawls in the same place")


func _test_m13() -> void:
	await _begin(13, Vector3(7.0, 4, -34.4), Vector3(6.2, 4, -34.4))
	var room: IntensiveCare = level.get_node("IntensiveCare")
	await _stage("IntensiveCare", IntensiveCare.Stage.SEARCH, "they do not know yet")
	await _use("Paddles1", true)
	await _same("level.get_node(\"IntensiveCare\")._loads[0] > 0.0", true, "the friend uses the paddles")
	await ask("LooseThings.it.heard(player.global_position, 60.0)")
	await _stage("IntensiveCare", IntensiveCare.Stage.FIGHT, "a sound of the friend wakes them for both")
	for i in 40:
		await _wait(1.0)
		if room._sent == 2 or i > 6:
			await _kill_all("IntensiveCare")
		if level.has_node("SurgeryKey"):
			break
	await _same("level.has_node(\"SurgeryKey\")", true, "the key falls for both")
	await _near("SurgeryKey", 0.05, "in the same place")
	await _use("SurgeryKey", true)
	await _stage("IntensiveCare", IntensiveCare.Stage.DONE, "and it is done")
	await _same("player.items.count(IntensiveCare.KEY)", 1, "one key")
	await _use("StairsBar", true)
	await _wait(1.5)
	await _same("level.door_up(IntensiveCare.STAIRS).opens_by_hand", true, "the friend lifts the bar")


func _test_m14() -> void:
	await _begin(14, Vector3(23.4, 4, -30.4), Vector3(23.4, 4, -29.4))
	var room: Recovery = level.get_node("Recovery")
	var she := "level.get_node(\"Recovery\").bella"
	await _use("Curtain1")
	await _wait(1.0)
	await _kill_all("Recovery")
	await _wait(2.0)
	await _use("Curtain2", true)
	await _stage("Recovery", Recovery.Stage.FIGHT, "Bella, for both")
	var each := Bella.EACH * Difficulty.of("tough")
	for i in 14:
		if room.bella.dead:
			break
		if await until_ok(func() -> bool: return room.bella.is_open, 14.0):
			var had := room.bella.left()
			if i % 2:
				room.bella.hurt(each, player.global_position)
			else:
				await ask("%s.hurt(%f, player.global_position)" % [she, each])
			await _wait(0.4)
			if had > 1:
				check(room.bella.left() == had - 1 and await ask("return %s.left()" % she) == had - 1, "a mouth closes for both, %d left: %s" % [had - 1, room.bella.left()])
			await _wait(3.0)
	await _same(she + ".dead", true, "she is dead for both")
	for i in 10:
		await _kill_all("Recovery")
		await _wait(0.5)
		if level.has_node("BellasBell"):
			break
	await _same("level.has_node(\"BellasBell\")", true, "her bell")
	await _near("BellasBell", 0.05, "in the same place")
	await _use("BellasBell", true)
	await _same("[player.items.count(\"bell\"), player.items.count(Recovery.KEY_UP), player.items.count(Recovery.KEY_LAB), player.items.count(Recovery.VIRUS)]", [1, 1, 1, 1], "one of each for the squad")


func _test_m15() -> void:
	await _begin(15, Vector3(2.0, 0, -33.8), Vector3(1.0, 0, -33.8))
	var lab: Laboratory = level.get_node("Laboratory")
	await _use("Silver", true)
	await _use("Blood0")
	await _same("player.items.count(Laboratory.SILVER) == 1 and player.items.count(Laboratory.BLOOD) == 1", true, "each brings something")
	await _use("Machine", true)
	await _stage("Laboratory", Laboratory.Stage.MIX, "the friend puts all of it on the table")
	for title: String in ["FillBlood", "FillSilver", "FillVirus"]:
		await _use(title, title == "FillSilver")
	await _stage("Laboratory", Laboratory.Stage.READY, "filled together")
	await _use("Machine", true)
	await _stage("Laboratory", Laboratory.Stage.SPIN, "it spins for both")
	await _put(Vector3(8.0, 0, -37.4))
	await _put(Vector3(8.0, 0, -36.4), 0)
	SharedWorld.agree(lab, "doc_comes", [1])
	await _same("level.get_node(\"DocChase\").doc.away", false, "Doc is there for both")
	var most := 0
	for i in 24:
		await _wait(1.5)
		most = maxi(most, lab.alive().size())
		await _kill_all("Laboratory")
	check(most > 0 and most <= 5, "they come, %d at once" % most)
	SharedWorld.agree(lab, "stop_it")
	await _stage("Laboratory", Laboratory.Stage.STOPPED, "it stops for both")
	for i in 12:
		await _kill_all("Laboratory")
		await _wait(0.5)
	await _use("Syringes", true)
	await _same("player.items.count(Laboratory.SERUM)", 3, "three syringes, for the whole squad")
	await _stage("Laboratory", Laboratory.Stage.DONE, "done")


func _test_m16() -> void:
	await _begin(16, Vector3(-11.5, 4, -16.0), Vector3(-12.5, 4, -16.0))
	var ward: FreeWard = level.get_node("FreeWard")
	await ask("level.get_node(\"FreeWard\")._uses[\"GateStairsA\"].interact(player)")
	await _stage("FreeWard", FreeWard.Stage.SEARCH, "the friend opens the gates for both")
	await _put(Vector3(-13, 8, -34.5), 0)
	await _put(Vector3(-13, 8, -28))
	await _stage("FreeWard", FreeWard.Stage.FIGHT, "the friend goes in, and it begins for both")
	ward.beds[0].interact(player)
	await _same("level.get_node(\"FreeWard\").beds[0].blocks or level.get_node(\"FreeWard\").beds[0].moves", true, "a bed is pushed for both")
	await _put(Vector3(-13, 8, -34.5))
	var most := 0
	for i in 45:
		await _wait(1.0)
		most = maxi(most, ward.alive().size())
		await _kill_all("FreeWard")
		if ward.stage == FreeWard.Stage.WALK:
			break
	check(most <= 5, "never more than five: %d" % most)
	await _stage("FreeWard", FreeWard.Stage.WALK, "three waves, and it is quiet for both")
	# The people walk behind whom they trust.
	await _put(Vector3(-13.6, 8, -37.1))
	await _put(Vector3(-4.0, 8, -37.1), 0)
	ward.people[0].interact(player)
	await ask("level.get_node(\"FreeWard\").people[1].interact(player)")
	await _same("level.get_node(\"FreeWard\").people.map(func(one: WardPatient) -> int: return one.leads_him if one.state == WardPatient.State.FOLLOWS else 0).slice(0, 2)", [1, (Team.others()[0] as Teammate).peer], "one follows the host, one the friend")
	for one: String in ["x 2 -30", "z 20 -29"]:
		craben.door_top(one).open(true)
	await _wait(0.6)
	await _put(Vector3(-2.6, 8, -35.4), 0)
	await _wait(3.0)
	await _near(str(level.get_path_to(ward.people[1])), 1.5, "and walks there for both")
	var had := player.items.count("bandage")
	ward._on_arrived(1)
	ward._on_arrived(0)
	await _same("level.get_node(\"FreeWard\").safe.count(true)", 2, "both arrive")
	await _same("level.get_node(\"FreeWard\").people[1].state == WardPatient.State.SAFE", true, "and sit")
	await _wait(0.5)
	check(player.items.count("bandage") - had <= 2 and await ask("return player.items.count(\"bandage\")") == player.items.count("bandage"), "their thanks count once: %d more" % (player.items.count("bandage") - had))


func _test_m17() -> void:
	await _begin(17, Vector3(-27.7, 8, -10.8), Vector3(-26.7, 8, -11.6))
	var office: Director = level.get_node("Director")
	for i in 4:
		var path: String = "Portrait" + Director.PORTRAITS[i][0]
		await _use(path if level.has_node(path) else "Director/" + path, i % 2 == 0)
	await _same("level.get_node(\"Director\").seen.has(false)", false, "each looks at two, and all four count")
	await _use("Director/Safe")
	check(player.puzzle != null and await ask("return player.puzzle == null"), "who opens the lock stands before it, the other does not")
	await ask("level.get_node(\"Director/Safe\").interact(player)")
	await _wait(0.7)
	await ask("level.get_node(\"KeypadScreen\").solved.emit(Director.CODE)")
	await _stage("Director", Director.Stage.OPEN, "the friend opens the safe for both")
	await _wait(0.8)
	check(player.puzzle == null, "and nobody is left at the lock")
	await ask("level.get_node(\"KeypadScreen\").step_back() if player.puzzle else null")
	await _use("Loot", true)
	await _same("level.get_node(\"GuardRoom\").gun.has_shotgun and player.items.count(Director.CHAPEL_KEY) == 1", true, "everybody has a shotgun, and the squad one key")
	await until(func() -> bool: return office.alive().size() == 1, 20.0)
	await _same("level.get_node(\"Director\").alive().size()", 1, "somebody comes for both")
	await _wait(2.0)
	await _near(str(level.get_path_to(office.guests[0])), 1.5, "in the same place")
	await _kill(str(level.get_path_to(office.guests[0])))
	await _stage("Director", Director.Stage.DONE, "and it is done")


func _test_m18() -> void:
	await _begin(18, Vector3(-25, 8, -37.9), Vector3(-24.0, 8, -37.6))
	var room: SevenNames = level.get_node("Chapel")
	await _use("Newspaper", true)
	await _same("level.get_node(\"Chapel\").has_read", true, "one reads the paper, and all know it")
	for who: String in ["Rosa", "Ben", "Toto"]:
		await _use("Candle" + who, who == "Ben")
	await _wait(1.5)
	await _same("level.get_node(\"Chapel\").lit", [], "in the wrong order they go out for both")
	var i := 0
	for who: String in SevenNames.NAMES:
		await _use("Candle" + who, i % 2 == 1)
		i += 1
	await _stage("Chapel", SevenNames.Stage.CLARA, "all seven together")
	await until(func() -> bool: return room.clara != null, 5.0)
	await _same("level.get_node(\"Chapel\").clara != null", true, "she is there for both")
	await ask("level.get_node(\"Chapel\").clara.interact(player)")
	await until(func() -> bool: return room.stage == SevenNames.Stage.KEY, 22.0)
	await _stage("Chapel", SevenNames.Stage.KEY, "she says it to both")
	await _wait(1.0)
	await _use("LockerKey", true)
	await _same("player.items.count(SevenNames.LOCKER_KEY)", 1, "her key")
	await _stage("Chapel", SevenNames.Stage.DONE, "done")


func _test_m19() -> void:
	await _begin(19, Vector3(26.9, -4, -15.6), Vector3(26.0, -4, -14.6))
	var room: SealedRoom = level.get_node("SealedRoom")
	await _use("SealedRoom/Drawer9", true)
	await _stage("SealedRoom", SealedRoom.Stage.BAND, "the friend opens number 9")
	await _wait(1.5)
	await _use("Wristband")
	await _same("player.items.count(SealedRoom.WRISTBAND)", 1, "the host takes the wristband")
	await _wait(2.0)
	await _same("level.get_node(\"SealedRoom\").alive().size()", 4, "four of them for both")
	for i in 5:
		await _kill_all("SealedRoom")
		await _wait(0.4)
	await _same("level.get_node(\"SealedRoom\").all_dead()", true, "dead for both")
	await _use("SealedRoom/LastLocker", true)
	await _stage("SealedRoom", SealedRoom.Stage.OPEN, "the friend opens her locker")
	await _put(Vector3(-26.5, -4, -8.0))
	await _wait(0.6)
	check(room.stage == SealedRoom.Stage.OPEN and player.hud._message.text == CrabenPart.NOT_ALL, "alone he does not begin: " + player.hud._message.text)
	await _put(Vector3(-25.5, -4, -7.4), 0)
	await _stage("SealedRoom", SealedRoom.Stage.BRAIDS, "with both in there she comes")


func _in_sealed(stage: SealedRoom.Stage) -> SealedRoom:
	await _begin(19, Vector3(-25, -4, -7.4), Vector3(-24, -4, -7.0))
	var ready := "load(\"res://tests/craben_until.gd\").bury(level, \"SealedRoom\")\nlevel.get_node(\"SealedRoom\").load_state({\"stage\": %d, \"lit\": [false, false, false, false], \"sent\": true, \"tray\": true})\nlevel.get_node(\"SealedRoom\").after_resume()" % stage
	player.items.append(SealedRoom.WRISTBAND)
	await ask(ready)
	UNTIL.bury(craben, "SealedRoom")
	var room: SealedRoom = level.get_node("SealedRoom")
	room.load_state({"stage": stage, "lit": [false, false, false, false], "sent": true, "tray": true})
	room.after_resume()
	return room


func _test_mother() -> void:
	var room := await _in_sealed(SealedRoom.Stage.BRAIDS)
	var she := room.mother
	await until(func() -> bool: return she.part == Mother.Part.BRAIDS, 6.0)
	var hers := "level.get_node(\"SealedRoom\").mother"
	for i in 4:
		var left := she.braids_left
		# Who crouches is not hit.
		player._set_crouched(true)
		await ask("player._set_crouched(true)")
		if not await until_ok(func() -> bool: return she._sticks >= 0, 16.0):
			check(false, "no braid sticks: %s" % she._does)
			break
		await _wait(0.15)
		check(await ask("return %s._sticks" % hers) == she._sticks, "braid %d sticks for both" % she._sticks)
		check(she.middle().distance_to(await ask("return %s.middle()" % hers)) < 0.3, "in the same place")
		for blow in 5:
			if i % 2:
				she.hurt(6.0, player.global_position)
			else:
				await ask("%s.hurt(6.0, player.global_position)" % hers)
			await _wait(0.12)
			if she.braids_left < left:
				break
		await _same(hers + ".braids_left", left - 1, "cut off for both")
	await _stage("SealedRoom", SealedRoom.Stage.DARK, "the lights go out")
	await until(func() -> bool: return she.part == Mother.Part.CEILING, 6.0)
	await _same(hers + ".part == Mother.Part.CEILING", true, "she hangs up there for both")
	if await until_ok(func() -> bool: return she.is_dropping, 14.0):
		await _wait(0.15)
		check(she.target.distance_to(await ask("return %s.target" % hers)) < 0.05, "the ring shows the same place")
	for i in 4:
		await _use("BigCandle%d" % (i + 1), i % 2 == 0)
	await _stage("SealedRoom", SealedRoom.Stage.BLANKET, "each lights two candles")
	await until(func() -> bool: return she.is_offering, 25.0)
	await _same(hers + ".is_offering", true, "she holds the blanket out to both")
	await ask("level.get_node(\"SealedRoom\")._uses[\"Blanket\"].interact(player)")
	await _stage("SealedRoom", SealedRoom.Stage.DONE, "the friend gives her the wristband")
	await _same("player.items.has(SealedRoom.WRISTBAND)", false, "it is gone from the bag")
	await until(func() -> bool: return level.get_node("LastRun").stage == LastRun.Stage.CHASE, 28.0)
	await _stage("LastRun", LastRun.Stage.CHASE, "and then Doc, for both")


func _test_m20() -> void:
	await _begin(20, Vector3(4.4, -4, -16.2), Vector3(9.4, -4, -18.4))
	var run: LastRun = level.get_node("LastRun")
	await _put(Vector3(7.5, -4, -17.6))
	await ask("level.get_node(\"LastRun\").get_ready()\nlevel.get_node(\"LastRun\").stage = LastRun.Stage.CHASE")
	run.get_ready()
	run.stage = LastRun.Stage.CHASE
	await ask("level.get_node(\"LastRun\")._uses[\"RingHere\"].interact(player)")
	await _stage("LastRun", LastRun.Stage.CHARGE, "the friend rings the bell")
	await until(func() -> bool: return run.stage == LastRun.Stage.POOL, 16.0)
	await _stage("LastRun", LastRun.Stage.POOL, "he runs into the pool for both")
	await _near("DocChase/Doc", 0.4, "he is stuck in the same place")
	await _put(Vector3(4.6, -4, -16.6))
	await _put(Vector3(4.6, -4, -17.4), 0)
	var doc: Doc = level.get_node("DocChase").doc
	var his := "level.get_node(\"DocChase\").doc"
	for i in 3:
		await ask("level.get_node(\"LastRun\")._uses[\"Serum\"].interact(player)") if i % 2 == 0 else run._uses["Serum"].interact(player)
		await _wait(0.4)
		await _same("%s.calms > 0.0 and player.items.count(\"serum\") == %d" % [his, 2 - i], true, "a syringe, for both")
		var had := doc.life
		await ask("%s.hurt(10.0, player.global_position)" % his)
		doc.hurt(10.0, player.global_position)
		await _wait(0.4)
		check(is_equal_approx(doc.life, had - 20.0 / Difficulty.of("tough")) and is_equal_approx(await ask("return %s.life" % his), doc.life), "both shoot, and he feels both: %.1f" % doc.life)
		check(run.alive().size() <= 5, "%d small ones" % run.alive().size())
		await _kill_all("LastRun")
		await until(func() -> bool: return doc.calms <= 0.0, 12.0)
		await _same(his + ".calms <= 0.0", true, "it wears off for both")
	await ask("%s.hurt(2000.0, player.global_position)" % his)
	await _same(his + ".is_dead", true, "dead for both")
	await until(func() -> bool: return run.stage == LastRun.Stage.FALLS, 7.0)
	await _stage("LastRun", LastRun.Stage.FALLS, "the house falls")
	check(absf(run.left - float(await ask("return level.get_node(\"LastRun\").left"))) < 1.5, "the same time is left")


func _test_ride() -> void:
	Progress.path = "user://coop_craben_progress_%d.cfg" % OS.get_process_id()
	await _begin(20, Vector3(26.4, 0, -15.4), Vector3(4.4, -4, -16.4))
	var run: LastRun = level.get_node("LastRun")
	await ask("level.get_node(\"LastRun\").load_state({\"stage\": LastRun.Stage.FALLS})\nlevel.get_node(\"LastRun\").after_resume()")
	run.load_state({"stage": LastRun.Stage.FALLS})
	run.after_resume()
	run._uses["Nameless"].interact(player)
	await _same("level.get_node(\"LastRun\").has_man", true, "one takes the nameless man along")
	await _wait(1.8)
	run._uses["Ambulance"].interact(player)
	await _wait(0.4)
	check(run.stage == LastRun.Stage.FALLS and player.hud._message.text == CrabenPart.NOT_ALL, "nobody drives off without the friend: " + player.hud._message.text)
	await _put(Vector3(26.4, 0, -14.4), 0)
	await _wait(0.6)
	run._uses["Ambulance"].interact(player)
	await until(func() -> bool: return level.has_node("Closing"), 4.0)
	check(SaveGame.read_squad(Craben.MAP_ID).is_empty(), "with the end there is nothing left to go on with")
	check(level.has_node("Closing") and Progress.has_finished(Craben.MAP_ID), "both drive")
	check(await ask("return level.has_node(\"Closing\")") == true, "the friend, too")
	await _wait(1.0)
	check(await ask("return not Network.in_match() and level.get_node(\"Closing\").clip != null") == true, "the match is over, and he sees the end by himself")
	await until(func() -> bool: return not Network.in_match(), 6.0)
	check(not Network.in_match() and _at("Craben") and level.get_node("Closing").clip != null, "and so does the host")
	Progress.erase()


## All of them down late in the story: it goes on where the squad was last, on every phone, with what the squad had then.
func _test_late_down() -> void:
	await _begin(19, Vector3(-25, -4, -7.4), Vector3(-24, -4, -7.0))
	var room: SealedRoom = level.get_node("SealedRoom")
	await ask("load(\"res://tests/craben_until.gd\").bury(level, \"SealedRoom\")\nlevel.get_node(\"SealedRoom\").load_state({\"stage\": SealedRoom.Stage.OPEN, \"lit\": [false, false, false, false], \"sent\": true, \"tray\": true})")
	UNTIL.bury(craben, "SealedRoom")
	player.items.append(SealedRoom.WRISTBAND)
	room.load_state({"stage": SealedRoom.Stage.OPEN, "lit": [false, false, false, false], "sent": true, "tray": true})
	await _stage("SealedRoom", SealedRoom.Stage.BRAIDS, "she begins")
	await until(func() -> bool: return LevelSave.of_squad.get("lantern", "") == "the sealed room", 6.0)
	await _same("LevelSave.of_squad.get(\"lantern\", \"\")", "the sealed room", "the squad is written down before the fight")
	var items: Array = player.items.duplicate()
	items.sort()
	await _wait(2.0)
	await _fall()
	await _fall(0)
	await until(func() -> bool: return Network.it.world_age == 1, 12.0)
	await until(func() -> bool: return current_scene and current_scene != level and _at("Craben") and current_scene.is_node_ready(), 20.0)
	await _wait(1.5)
	_look()
	await _same("not player.frozen and Rescue.it.state == 0", true, "all are on their feet again")
	await _stage("SealedRoom", SealedRoom.Stage.BRAIDS, "where they were")
	var again: Array = player.items.duplicate()
	again.sort()
	check(again == items, "the host has what the squad had")
	again = (await ask("return player.items")) as Array
	again.sort()
	check(again == items, "and so has the friend")
	await _same("level.get_node(\"IntensiveCare\").stage == IntensiveCare.Stage.DONE and level.get_node(\"SteamRoom\").stage == SteamRoom.Stage.DONE", true, "what is done stays done")
	await until(func() -> bool: return level.get_node("SealedRoom").mother.part == Mother.Part.BRAIDS, 8.0)
	await _same("level.get_node(\"SealedRoom\").mother.part == Mother.Part.BRAIDS", true, "and she comes again")


## Hidden from whom the other phone has, and shots that everybody hears.
func _test_hide() -> void:
	await _begin(12, Vector3(-18, 4, -26.0), Vector3(8.0, 4, -28.0))
	var places := get_nodes_in_group("hiding") if get_nodes_in_group("hiding") else level.find_children("*", "HidingPlace", true, false)
	check(places.size() > 5, "%d places to hide in" % places.size())
	var place: HidingPlace = places[0]
	for one: HidingPlace in places:
		if absf(one.global_position.y - 4.0) < 1.6:
			place = one
			break
	place.interact(player)
	await _wait(1.6)
	check(await ask("return Team.others()[0].is_hidden()") == true, "the friend knows that he is hidden")
	var one: Sleepless = level.get_node("IntensiveCare").guests[2]
	SharedHunters.it.enroll(one)
	craben.bring(one, NavigationServer3D.map_get_closest_point(player.get_world_3d().navigation_map, place.global_position + Vector3(3, 0, 2)), 0.0, Team.others()[0], false)
	await _wait(0.6)
	check(one.puppet, "somebody walks there who is after the friend")
	one.listen_at(place)
	await _wait(0.6)
	check(player.wounds.count == 0, "he may listen, and does not find him")
	await player._come_out() if player.has_method("_come_out") else null
	await _wait(1.0)
	check(await ask("return Team.others()[0].is_hidden()") == false, "he comes out")
	# A shot.
	await ask("level.get_node(\"GuardRoom\").gun.set_physics_process(true)")
	var before := LooseThings.it.get_child_count()
	await ask("SharedWorld.tell(LooseThings.it, \"shot_there\", [\"gunshot\", player.global_position + Vector3.UP * 1.4])")
	await until(func() -> bool: return LooseThings.it.get_child_count() > before, 1.0)
	check(LooseThings.it.get_child_count() > before, "a shot of the friend bangs and flashes here")
	one.hurt(200.0, player.global_position)
	await until(func() -> bool: return one.dead and not player.frozen, 5.0)
	check(one.dead and not player.frozen, "nobody holds him")
	var touch := player.hud.touch
	check(touch.buttons.has("ping") and touch.buttons.has("shoot"), "he can point and shoot")
	# With a real finger, and so quick that it is up again in the same frame.
	touch.switch_on(true)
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
	await _wait(0.3)
	check(player.gun.loaded == had - 1, "one quick tap on the button, one shot: %d of %d left" % [player.gun.loaded, had])


## Another day: the host's phone still knows how far the squad was, and what everybody had.
func _test_go_on() -> void:
	await _begin(12, Vector3(-18, 4, -26.0), Vector3(-17, 4, -26.0))
	await ask("player.fight.take(\"axe\", 0)\nplayer.fight.take(\"knife\", 2)\nlevel.get_node(\"GuardRoom\").gun.spare = 7")
	player.fight.take("bottle", 1)
	craben.write_down("the test corridor")
	await until(func() -> bool: return SaveGame.read_squad(Craben.MAP_ID).get("own", {}).size() == 2, 5.0)
	var data := SaveGame.read_squad(Craben.MAP_ID)
	check(data.get("lantern") == "the test corridor" and data.own.has("harry") and data.own.has("erol"), "the host's phone keeps the place, and what both have")
	check(await ask("return SaveGame.read_squad(Craben.MAP_ID).is_empty()") == true, "the friend's phone keeps nothing")
	check(not FileAccess.file_exists(SaveGame.path), "his own story is not touched")
	print("      %d bytes" % FileAccess.get_file_as_string(SaveGame.squad_path(Craben.MAP_ID)).length())
	var items: Array = player.items.duplicate()
	items.sort()
	await _over()
	# With the friend.
	await _go_in_craben()
	check(not net.squad.is_empty(), "the next match goes on")
	await _wait(1.0)
	await _same("level.get_node(\"Lounge\").stage == Lounge.Stage.DONE and level.get_node(\"Nursery\").stage == Nursery.Stage.SEARCH", true, "what was done is done, for both")
	var again: Array = player.items.duplicate()
	again.sort()
	var his: Array = await ask("return player.items")
	his.sort()
	check(again == items and his == items, "with the bag of the squad")
	check(player.fight.count("bottle") == 1 and player.fight.count("axe") == 0, "the host has his bottle, and no axe")
	check(await ask("return [player.fight.count(\"axe\"), player.fight.count(\"knife\"), player.fight.count(\"bottle\"), level.get_node(\"GuardRoom\").gun.spare]") == [1, 1, 0, 7], "the friend has the axe, the knives and the bullets that were theirs")
	check(player.global_position.distance_to(Vector3(-18, 4, -26)) < 2.5 and (await ask("return player.global_position")).distance_to(player.global_position) < 2.6, "where they were")
	check(await ask("return SharedWorld.it.facts") == SharedWorld.it.facts, "and both phones agree about everything")
	check(not get_nodes_in_group("clip") and not player.frozen, "without the opening clip")
	await ask("level.is_deadly = false")
	# All down before the next place.
	await _fall()
	await _fall(0)
	await until(func() -> bool: return current_scene and current_scene != level and _at("Craben") and current_scene.is_node_ready(), 20.0)
	await _wait(1.5)
	_look()
	await _same("not player.frozen and level.get_node(\"Lounge\").stage == Lounge.Stage.DONE", true, "all down, they wake there again")
	check(await ask("return player.fight.count(\"axe\")") == 1, "with their things")
	await _over()
	# Alone: the axe is not lost with whoever stays away.
	await _go_in_craben(0)
	await _wait(0.5)
	check(player.fight.count("axe") == 1 and player.fight.count("bottle") == 1, "without the friend the host has the axe")
	craben.write_down("the next place")
	await _wait(0.5)
	data = SaveGame.read_squad(Craben.MAP_ID)
	check(data.lantern == "the next place" and data.own.erol.belt.filter(func(one: Dictionary) -> bool: return one.kind == "knife").size() > 0, "and the friend's knives wait for them")
	check(data.own.erol.belt.filter(func(one: Dictionary) -> bool: return one.kind == "axe").is_empty(), "there is still only one axe")
	await _over()
	# A new game, though there is something to go on with.
	GameSession.selected_map = null
	net.host(load(CRABEN), online)
	await until(func() -> bool: return net.phase == Network.Phase.LOBBY)
	check(net.goes_on_from == "the next place, second floor", "the lobby knows the place: " + net.goes_on_from)
	net.choose_to_go_on(false)
	net.start_match()
	net.report_loaded()
	await until(func() -> bool: return net.phase == Network.Phase.MATCH)
	check(net.squad.is_empty() and not SaveGame.resuming, "NEW GAME begins at the doors")
	check(not SaveGame.read_squad(Craben.MAP_ID).is_empty(), "and the old progress is still there until the first safe place")
	net.change_map(load("res://maps/waipu_hospital.tres"))
	net.leave()
	SaveGame.erase_squad(Craben.MAP_ID)


## The match ends, and the friend's copy of the game with it.
func _over() -> void:
	net.leave()
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await until(func() -> bool: return _at("MainMenu"), 20.0)
	await _farewell()


## The two buttons in the lobby.
func _test_go_on_lobby() -> void:
	SaveGame.write_squad(Craben.MAP_ID, {"map": Craben.MAP_ID, "character": "harry", "lantern": "the sealed room", "floor": "basement", "position": [0.0, 0.0, 0.0], "facing": 0.0,
			"crouched": false, "items": [], "open": [], "taken": [], "states": {}, "own": {}})
	await _open("res://scenes/ui/squad_lobby.tscn")
	await _wait(0.5)
	await _tap("ChangeMap")
	check(current_scene.get_node("%MapPanel").cards[1].find_children("*", "Label", true, false).any(func(one: Label) -> bool: return one.text == "YOUR SQUAD: THE SEALED ROOM"), "the chooser says how far the squad was")
	await _tap_node(current_scene.get_node("%MapPanel").cards[1])
	await _wait(0.3)
	var story: Button = current_scene.get_node("%Story")
	var shift: Button = current_scene.get_node("%Shift")
	check(story.text == "NEW GAME" and shift.text == "CONTINUE" and shift.button_pressed and not shift.disabled, "Craben has CONTINUE and NEW GAME")
	check("the sealed room, basement" in _text("Say"), _text("Say"))
	await _tap("Story")
	await _wait(0.2)
	check(story.button_pressed and net.goes_on_from == "" and "first safe place" in _text("Say"), _text("Say"))
	await _tap("Shift")
	await _wait(0.2)
	check(shift.button_pressed and net.goes_on_from != "", "and back")
	_call_friend("join")
	await until(func() -> bool: return GameSession.players.size() == 2, 30.0)
	check(GameSession.players.size() == 2, "a friend comes in")
	await _choose_map(0)
	check(story.text == "STORY" and shift.text == "QUARANTINE SHIFT" and net.goes_on_from == "", "Waipu has its own again")
	SaveGame.erase_squad(Craben.MAP_ID)
	await _choose_map(1)
	check(shift.disabled and story.button_pressed, "with nothing kept there is only NEW GAME")
	net.leave()

