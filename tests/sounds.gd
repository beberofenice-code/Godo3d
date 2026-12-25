extends SceneTree
## Checks that doors, locks, steps, things and menus are heard, see scripts/sounds.gd. Exits with 1 if anything fails.
##
##     godot --headless --path . --fixed-fps 60 -s tests/sounds.gd [-- steps|doors|locks|gates|hands|silent|mate|menus]

var failures := 0

var player: Player
var level: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	Settings.path = "user://sounds_test_%d.cfg" % OS.get_process_id()
	SaveGame.path = "user://sounds_test_%d.json" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["steps", "doors", "locks", "gates", "hands", "silent", "mate", "menus"]):
		Settings.load_file()
		await call("_test_" + part)
	SaveGame.erase()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_steps() -> void:
	await _enter()
	player.global_position = Vector3(10, 0.02, -8)
	player.rotation.y = -PI / 2.0
	await _wait(30)
	check(_boots() == 0, "standing still he is quiet")
	var heard: Array[float] = []
	var loud: Array[float] = []
	for way: Array in [["crouch", 1.8], ["", 3.4], ["run", 5.4]]:
		player.global_position = Vector3(10, 0.02, -8)
		_hush(player)
		if way[0]:
			Input.action_press(way[0])
			await _wait(2)
			if way[0] == "crouch":
				Input.action_release("crouch")
		player.touch_move = Vector2(0, -1)
		var count := 0
		var last := ""
		var twice := false
		loud.append(0.0)
		var ticks := int(8.5 / way[1] * 60.0)
		for i in ticks:
			await physics_frame
			for n in range(1, Sounds.BOOTS + 1):
				var one: AudioStreamPlayer = player.get_node_or_null("Sound_boot_%d" % n)
				if one and one.playing and not one.has_meta("counted"):
					twice = twice or last == one.name
					last = one.name
					count += 1
					loud[-1] = one.volume_db
					one.set_meta("counted", true)
			# Heard once each: his next step takes longer than this.
			if i % 14 == 13:
				_hush(player)
		heard.append(count / (ticks / 60.0))
		var ran := player.global_position.x - 10.0
		check(absf(ran - 8.5) < 0.8, "%.1f m, nothing in his way" % ran)
		player.touch_move = Vector2.ZERO
		if way[0] == "run":
			Input.action_release("run")
		elif way[0] == "crouch":
			await _tap("crouch")
		await _wait(20)
		check(count > 0 and not twice, "%s: %.1f steps a second at %.0f dB, no boot twice in a row" % [way[0] if way[0] else "walk", heard[-1], loud[-1]])
	check(heard[0] < heard[1] and heard[1] < heard[2] and heard[2] < 3.6, "the faster he is, the quicker they come")
	check(loud[0] < loud[1] and loud[1] < loud[2], "and the louder")


func _test_doors() -> void:
	await _enter()
	for path: String in ["Hallway/Doors/FireDoors", "Lobby/Doors/ToHallway"]:
		var door: DoubleDoor = level.get_node(path)
		player.global_position = door.to_global(Vector3(0, 0.02, 2.2))
		await _wait(5)
		door.interact(player)
		await _wait(2)
		check(door.is_open and _plays(door, "door_open"), "%s: heard as they open" % door.name)
		await _wait(110)
		door.interact(player)
		await _wait(40)
		check(not door.is_open and _plays(door, "door_shut"), "and as they shut")
		await _wait(60)
	var door: DoubleDoor = level.get_node("Hallway/Doors/FireDoors")
	door.open()
	await _wait(80)
	door.slam_shut("Shut.")
	await _wait(12)
	check(not _plays(door, "door_slam"), "a slam is not heard before the leaves meet")
	await _wait(20)
	check(_plays(door, "door_slam"), "but then")


func _test_locks() -> void:
	await _enter()
	var chained: DoubleDoor = level.get_node("Emergency/Quarantine/Doors")
	chained.interact(player)
	await _wait(2)
	check(not chained.is_open and _plays(chained, "door_locked"), "a locked door rattles")
	player.items.append("bolt_cutters")
	chained.interact(player)
	await _wait(2)
	check(chained.is_open and _plays(player, "chain_cut"), "the chain is heard as it falls")
	var corridor: DoubleDoor = level.get_node("Pharmacy/CorridorDoor")
	player.items.append(corridor.required_item)
	corridor.interact(player)
	await _wait(2)
	check(corridor.is_open and _plays(player, "key_turn"), "a key turns")
	var lead: SwingDoor = level.get_node("Radiology/AirlockDoor")
	lead.interact(player)
	await _wait(2)
	check(not lead.is_open and _plays(lead, "door_locked"), "the lead door rattles while it is locked")


func _test_gates() -> void:
	await _enter()
	var gates := level.find_children("CardGate", "Gate", true, false)
	check(gates.size() == 2, "two gates with card readers")
	var gate: Gate = gates[0]
	gate.interact(player)
	await _wait(2)
	check(_plays(gate, "gate_locked") and not _plays(gate, "reader_no"), "a dead reader says nothing, but the gate rattles")
	gate.powered = true
	gate.interact(player)
	await _wait(2)
	check(_plays(gate, "reader_no"), "with power it growls without a card")
	player.items.append("keycard")
	gate.interact(player)
	await _wait(2)
	check(gate.is_open and _plays(gate, "reader_yes") and _plays(gate, "gate_squeal"), "with the card it beeps, and the gate swings")
	var lever: BreakerLever = level.find_children("*", "BreakerLever", true, false)[0]
	lever.show_on(true, true)
	check(_plays(lever, "lever"), "a breaker lever clunks")


func _test_hands() -> void:
	await _enter()
	await _tap("flashlight")
	check(_plays(player, "lamp_click"), "the lamp clicks")
	await _tap("crouch")
	check(player.crouched and _plays(player, "cloth"), "his jacket rustles when he crouches")
	await _tap("crouch")
	await _wait(60)
	await _tap("jump")
	check(_plays(player, "cloth"), "and when he jumps")
	for thing: Array in [["Emergency", "bolt_cutters", "take_metal"], ["Pharmacy", "keycard", "take"], ["Pharmacy", "key_diagnostics", "take_key"]]:
		for one: Pickup in level.get_node(thing[0]).find_children("*", "Pickup", true, false):
			if one.item == thing[1]:
				_hush(player)
				one.interact(player)
				await _wait(1)
				check(_plays(player, thing[2]), "%s: %s" % [thing[1], thing[2]])
				break
	_hush(player)
	(level.get_node("Emergency").find_children("AmbulanceLog", "CaseNote", true, false)[0] as CaseNote).interact(player)
	check(_plays(player, "paper"), "paper rustles when he reads")
	_hush(player)
	(level.get_node("Emergency").find_children("WardClock", "CaseNote", true, false)[0] as CaseNote).interact(player)
	check(not _plays(player, "paper"), "a clock is not paper")
	player.fight.take("pipe", 4)
	check(_plays(player, "take_metal"), "a pipe is iron")


## From a save the doors stand open at once. Nobody opened them.
func _test_silent() -> void:
	await _enter()
	for path: String in ["Hallway/Doors/FireDoors", "Emergency/Quarantine/Doors"]:
		var door: DoubleDoor = level.get_node(path)
		door.open(true)
		await _wait(1)
		check(door.is_open and not _plays(door, "door_open"), "%s: open from a save, without a sound" % door.name)
	player.wake_at(player.global_position, 0.0, true)
	await _wait(60)
	check(_boots() == 0 and not _plays(player, "cloth"), "he wakes up without a sound")


## In co-op the others' boots are heard, but not of one who lies there.
func _test_mate() -> void:
	await _enter()
	var mate: Teammate = (load("res://scenes/characters/teammate.tscn") as PackedScene).instantiate()
	level.add_child(mate)
	mate.setup(7, load("res://characters/lukas.tres"))
	for down: bool in [false, true]:
		var count := 0
		for i in 90:
			mate.hear(Vector3(12 + i * 3.4 / 60.0, 0, -8), Vector2.ZERO, Teammate.Flag.DOWN if down else 0, Time.get_ticks_msec())
			await physics_frame
			OS.delay_msec(16)
			for one in mate.get_children():
				if one.name.begins_with("Sound_boot") and one.playing and not one.has_meta("counted"):
					count += 1
					one.set_meta("counted", true)
			if i % 20 == 19:
				_hush(mate)
		check(count == 0 if down else count in [2, 3, 4], "%s: %d boots heard in 1.5 s" % ["down" if down else "walking", count])
		mate._walked = 0.0
		_hush(mate)


func _test_menus() -> void:
	for path: String in ["main_menu", "map_select", "character_select", "settings_screen", "pause_menu"]:
		var menu: Node = (load("res://scenes/ui/%s.tscn" % path) as PackedScene).instantiate()
		if path == "pause_menu":
			# It belongs to the HUD of a level.
			menu.free()
			await _enter()
			menu = player.hud.get_node("%PauseMenu") if player.hud.has_node("%PauseMenu") else player.get_node("%PauseMenu")
		else:
			root.add_child(menu)
			await process_frame
			await process_frame
		var buttons := menu.find_children("*", "BaseButton", true, false)
		check(buttons.size() > 1 and buttons.all(func(one: BaseButton) -> bool: return one.has_meta("clicks")), "%s: all %d buttons click" % [path, buttons.size()])
		if path != "pause_menu":
			menu.free()
			await process_frame
	var button := Button.new()
	var holder := Node.new()
	holder.add_child(button)
	root.add_child(holder)
	Sounds.wire(holder)
	Sounds.wire(holder)
	check(button.pressed.get_connections().size() == 1, "none of them twice")
	paused = true
	button.pressed.emit()
	await process_frame
	check((root.get_node("Sound_menu_click") as AudioStreamPlayer).playing, "it is heard while the game is paused")
	paused = false
	holder.free()


func _enter() -> void:
	await process_frame
	await process_frame
	change_scene_to_file("res://scenes/greybox.tscn")
	await _wait(5)
	level = current_scene
	player = level.get_node("Player")
	# Nobody comes by.
	(level.get_node("Jose") as Jose).visits._left = 500.0
	await _wait(40)


func _plays(who: Node, sound: String) -> bool:
	var one := who.get_node_or_null("Sound_" + sound)
	return one != null and one.playing


func _boots() -> int:
	return range(1, Sounds.BOOTS + 1).filter(func(n: int) -> bool: return _plays(player, "boot_%d" % n)).size()


func _hush(who: Node) -> void:
	for one in who.get_children():
		if one.name.begins_with("Sound_"):
			one.stop()
			one.remove_meta("counted")


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)
	await _wait(2)


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failures += 1
