extends SceneTree
## Co-op between real copies of the game, each its own process, like phones on the same Wi-Fi:
##   godot --headless --path . --fixed-fps 60 -s tests/coop.gd [-- part]
##   (parts: codes, bodies, lobby, refused, gone, screen, join, sizes, host, guest, three)

const FRIEND := "res://tests/coop_friend.gd"

var failures := 0
var net: Network
var _friends: Array[Dictionary] = []


func _initialize() -> void:
	# Several of these run at once.
	Network.port = 20000 + OS.get_process_id() % 20000 * 2
	RoomFinder.port = Network.port + 1
	RoomFinder.call_to = "127.0.0.1"
	_run()


func _process(_delta: float) -> bool:
	# The network runs by the real clock.
	OS.delay_msec(8)
	return false


func _run() -> void:
	await process_frame
	await process_frame
	net = Network.it
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["codes", "bodies", "lobby", "refused", "gone", "screen", "join", "sizes", "host", "guest", "three"]):
		await call("_test_" + part)
		net.leave()
		await _farewell()
	print("%d failed" % failures)
	quit(1 if failures else 0)


func _test_codes() -> void:
	var seen := {}
	for address: String in ["192.168.0.1", "192.168.43.1", "192.168.255.255", "172.16.0.1", "172.31.255.254", "10.0.0.1", "10.231.7.88", "10.255.255.255"]:
		for salt in 32:
			var code := RoomCode.make(address, salt)
			seen[code] = true
			if RoomCode.address(code) != address or not RoomCode.is_whole(code):
				check(false, "%s became %s became %s" % [address, code, RoomCode.address(code)])
				return
	check(seen.size() == 8 * 32, "every code leads back to its address, and no two are the same")
	var other := RoomCode.make("203.0.113.5", 3)
	check(RoomCode.is_whole(other) and RoomCode.address(other) == "", "an address that is not local is not in the code: %s" % other)
	check(RoomCode.shown("WP884K") == "WP-884K", "the dash is only shown")
	check(not RoomCode.is_whole("WP884O") and not RoomCode.is_whole("WP88") and RoomCode.address("WP88") == "", "no O, and six characters")

	var phone := [
		{"name": "lo", "addresses": ["127.0.0.1", "::1"]}, {"name": "ccmni0", "addresses": ["10.55.1.2"]},
		{"name": "rmnet_data1", "addresses": ["10.7.7.7"]}, {"name": "wlan0", "addresses": ["fe80::1", "192.168.1.23"]}]
	check(Network.pick_address(phone) == "192.168.1.23", "the Wi-Fi, not the phone network")
	check(Network.pick_address(phone + [{"name": "ap0", "addresses": ["192.168.43.1"]}]) == "192.168.43.1", "his own hotspot first")
	check(Network.pick_address(phone.slice(0, 3)) == "", "without Wi-Fi there is no room")
	check(not Network.in_match(), "a game alone is no match")


func _test_lobby() -> void:
	_host()
	check(net.phase == Network.Phase.LOBBY and net.is_host() and RoomCode.is_whole(net.code), "a room is open: %s" % RoomCode.shown(net.code))
	check(net.me().name == "Player_One" and net.me().character_id == "lukas" and net.me().ready, "the host is Player_One, plays Lukas and is ready")
	_call_friend("join")
	await until(func() -> bool: return GameSession.players.size() == 2)
	check(GameSession.players.size() == 2, "a friend found the room in the list and is in")
	await until(func() -> bool: return net.all_ready())
	var friend: Dictionary = GameSession.players.values()[1]
	check(friend.name == "Player_Two" and friend.character_id == "pedro" and friend.slot == 1, "he is Player_Two and plays Pedro, not Lukas, who is taken")
	net.pick("pedro")
	await _wait(0.3)
	check(net.me().character_id == "lukas", "the host cannot take Pedro from him either")
	net.pick("jose")
	await _wait(0.3)
	check(net.me().character_id == "jose", "but Jose is free")
	await until(func() -> bool: return friend_ping() > 0, 4.0)
	check(friend_ping() > 0 and friend_ping() < 200, "his ping is measured: %d ms" % friend_ping())
	_call_friend("late")
	await until(func() -> bool: return GameSession.players.size() == 3)
	var third: Dictionary = GameSession.players.values()[2]
	check(third.name == "Player_Three" and third.character_id == "lukas" and not third.ready and not net.all_ready(), "a third one gets who is left, and is not ready yet")
	net.start_match()
	await _wait(0.2)
	check(net.phase == Network.Phase.LOBBY, "nobody starts before all are ready")
	_call_friend("late")
	await until(func() -> bool: return Network.FULL in said(2))
	check(Network.FULL in said(2) and GameSession.players.size() == 3, "a fourth one is told that the room is full")
	net.leave()
	await until(func() -> bool: return Network.HOST_GONE in said(0) and Network.HOST_GONE in said(1))
	check(Network.HOST_GONE in said(0) and Network.HOST_GONE in said(1), "the host leaves, and both are told at once")
	check("'in': 1" in said(0).replace('"', "'") or "\"in\": 1" in said(0), "the list showed one player inside")


func _test_refused() -> void:
	_host()
	# One after the other: on one computer only one of them can hear the rooms.
	_call_friend("other_version")
	await until(func() -> bool: return Network.OTHER_VERSION in said(0))
	_call_friend("wrong_code")
	await until(func() -> bool: return Network.WRONG_CODE in said(1))
	check(Network.OTHER_VERSION in said(0), "somebody with another version is told so")
	check(Network.WRONG_CODE in said(1), "a wrong code opens nothing")
	check(GameSession.players.size() == 1, "neither of them got in")
	await _wait(1.3)
	check(multiplayer_peers() == 0, "and neither is still connected")
	# Nobody lives there. 6 s, then an answer.
	var why := [""]
	net.closed.connect(func(text: String) -> void: why[0] = text, CONNECT_ONE_SHOT)
	net.join(RoomCode.make("10.255.255.1", 1))
	var start := Time.get_ticks_msec()
	await until(func() -> bool: return why[0] != "")
	check(why[0] == Network.NO_ANSWER and Time.get_ticks_msec() - start < 7500, "a code without a room gives up after %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
	check(net.phase == Network.Phase.OFF and GameSession.players.is_empty(), "and leaves nothing behind")


## A friend whose phone dies.
func _test_gone() -> void:
	_host()
	_call_friend("join")
	await until(func() -> bool: return net.all_ready() and GameSession.players.size() == 2)
	OS.kill(_friends[0].pid)
	_friends[0].dead = true
	var start := Time.get_ticks_msec()
	await until(func() -> bool: return GameSession.players.size() == 1, 25.0)
	check(GameSession.players.size() == 1, "a dead phone is out after %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
	_call_friend("join")
	await until(func() -> bool: return GameSession.players.size() == 2)
	check(GameSession.players.size() == 2 and GameSession.players.values()[1].name == "Player_Two", "and his place is free again")


## The three survivors one can be.
func _test_bodies() -> void:
	for id in Network.CHARACTERS:
		var who: CharacterData = load(SaveGame.character_path(id))
		var body: SurvivorBody = who.body_scene.instantiate()
		root.add_child(body)
		var player: AnimationPlayer = body.get_node("Model/AnimationPlayer")
		var has := [body.stand, "Walk", "Run", "CrouchIdle", "CrouchWalk"].all(func(title: String) -> bool: return player.has_animation(title))
		check(has and who.good_at != "", "%s can stand, walk, run and crouch" % who.display_name)
		for move: Array in [[0.0, false, body.stand], [3.4, false, "Walk"], [5.4, false, "Run"], [0.0, true, "CrouchIdle"], [1.8, true, "CrouchWalk"]]:
			body.move(Vector3(0, 0, -move[0]), move[1], 0.1)
			await _wait(0.45)
			var skeleton: Skeleton3D = body.get_node("Model/Skeleton3D")
			var head := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head"))).origin.y
			var lamp := body.lamp_place().y
			var fits: bool = (head > 0.75 and head < 1.35 and lamp > 0.4) if move[1] else (head > 1.35 and head < 1.75 and lamp > 0.9 and lamp < 1.75)
			if body.current_animation() != move[2] or not fits:
				check(false, "%s: %s, head at %.2f, light at %.2f" % [id, body.current_animation(), head, lamp])
		body.queue_free()


## The lobby itself, with real touches.
func _test_screen() -> void:
	await _open("res://scenes/ui/main_menu.tscn")
	await _tap("CoOp")
	await until(func() -> bool: return _at("SquadLobby"))
	await _wait(0.5)
	check(_at("SquadLobby") and net.phase == Network.Phase.LOBBY, "CO-OP opens the lobby, and with it a room")
	check(_text("Code") == RoomCode.shown(net.code) and _text("Mode") == "LAN HOST" and _text("Count") == "(1/1 READY)", "with its code on top: %s" % _text("Code"))
	var bays := current_scene.get_node("%Bays").get_children()
	check(not bays[0].is_open and bays[1].is_open and bays[2].is_open and bays[0].get_node("%Name").text == "Player_One" and bays[0].get_node("%Slot").text == "YOU · SLOT 01", "he stands in the first bay, two are open")
	await _tap_node(current_scene.get_node("%Picks").get_child(2))
	await _wait(0.2)
	check(net.me().character_id == "jose" and bays[0].get_node("%Who").text == "JOSE" and bays[1].get_node("%Who").text == "FREE: LUKAS", "a tap on JOSE makes him Jose")
	await _tap_node(bays[1].get_node("%Invite"))
	check(current_scene.get_node("%InvitePanel").visible and _text("BigCode") == RoomCode.shown(net.code), "TAP TO INVITE shows the code in large")
	await _tap("CloseInvite")
	check(not current_scene.get_node("%InvitePanel").visible, "and CLOSE closes it")
	check(current_scene.get_node("%ChangeMap").disabled, "with one map there is nothing to change")

	_call_friend("join")
	await until(func() -> bool: return net.all_ready() and GameSession.players.size() == 2)
	await _wait(0.1)
	check(not bays[1].is_open and bays[1].get_node("%Who").text == "PEDRO" and bays[1].get_node("%State").text == "READY" and _text("Count") == "(2/2 READY)", "a friend shows up in the second bay")
	var picks := current_scene.get_node("%Picks").get_children()
	check(picks[1].disabled and picks[1].text == "PEDRO (TAKEN)" and not picks[0].disabled, "and PEDRO is taken")
	await until(func() -> bool: return _text("Ping") != "--", 4.0)
	check(_text("Ping").ends_with(" ms") and current_scene.get_node("%PingBars").bars() == 4, "with his ping: %s" % _text("Ping"))

	# He leaves the room by tapping JOIN, and types the code of nobody.
	await _tap("Join")
	await until(func() -> bool: return Network.HOST_GONE in said(0))
	check(current_scene.join_panel.visible and net.phase == Network.Phase.OFF and Network.HOST_GONE in said(0), "JOIN closes his own room and opens the keypad")
	var panel: JoinPanel = current_scene.join_panel
	var nobody := RoomCode.make("10.255.255.1", 1)
	for key in nobody:
		await _tap_node(panel.get_node("%Keys/Key" + key))
	check(panel.typed == nobody and not panel.get_node("%Join").disabled, "six keys are a code")
	await _tap_node(panel.get_node("%Delete"))
	check(panel.typed == nobody.left(5) and panel.get_node("%Join").disabled, "DELETE takes one away")
	await _tap_node(panel.get_node("%Keys/Key" + nobody[5]))
	await _tap_node(panel.get_node("%Join"))
	check("Knocking" in panel.get_node("%Say").text and panel.get_node("%Keys/KeyA").disabled, "it knocks")
	await until(func() -> bool: return panel.get_node("%Say").text == Network.NO_ANSWER)
	check(panel.get_node("%Say").text == Network.NO_ANSWER and not panel.get_node("%Keys/KeyA").disabled, "nobody answers, and he can type again")
	await _tap_node(panel.get_node("%Cancel"))
	check(not panel.visible and net.phase == Network.Phase.LOBBY and net.is_host(), "BACK opens his own room again")


## The room of a friend is in the list. He joins it, and the friend's phone dies.
func _test_join() -> void:
	_call_friend("host")
	await until(func() -> bool: return "code " in said(0))
	await _open("res://scenes/ui/squad_lobby.tscn")
	check(_text("Say") == Network.PORT_TAKEN and _text("Mode") == "OFFLINE" and current_scene.get_node("%Start").disabled, "when no room can be opened the lobby says why")
	await _tap("Join")
	var bays := current_scene.get_node("%Bays").get_children()
	var panel: JoinPanel = current_scene.join_panel
	await until(func() -> bool: return panel.get_node("%Rooms/Room1").visible)
	check(panel.get_node("%Rooms/Room1/Line/In").text == "1/3" and not panel.get_node("%Empty").visible, "the room of a friend is in the list")
	await _tap_node(panel.get_node("%Rooms/Room1"))
	await _tap_node(panel.get_node("%Join"))
	await until(func() -> bool: return net.phase == Network.Phase.LOBBY)
	await _wait(0.1)
	check(not panel.visible and _text("Mode") == "LAN GUEST" and net.me().name == "Player_Two" and _text("StartText") == "GET READY", "two taps, and he is in it as Player_Two")
	check(bays[0].get_node("%Host").visible and bays[1].get_node("%Name").text == "Player_Two" and bays[1].get_node("%Slot").text == "YOU · SLOT 02" and not bays[2].get_node("%Invite").visible, "the host is in the first bay, he in the second")
	OS.kill(_friends[0].pid)
	_friends[0].dead = true
	await until(func() -> bool: return net.is_host())
	check(net.is_host() and _text("Say") == Network.HOST_GONE, "when the host is gone he hears it, and has a room of his own")
	await _tap("Back")
	await until(func() -> bool: return _at("MainMenu"))
	check(_at("MainMenu") and net.phase == Network.Phase.OFF, "LEAVE leads to the main menu and closes the room")



func _test_sizes() -> void:
	for shape: Vector2i in [Vector2i(960, 720), Vector2i(1280, 720), Vector2i(1600, 720)]:
		root.size = shape
		await _open("res://scenes/ui/squad_lobby.tscn")
		_check_sizes(shape, "the lobby", current_scene.get_node("SafeArea64"))
		await _tap("Join")
		var panel: JoinPanel = current_scene.join_panel
		var room := {"code": "", "map": "Waipu Hospital", "in": 1, "most": 3, "ms": 20}
		var rooms := {}
		for i in 5:
			rooms[i] = room.merged({"code": "WP884" + RoomCode.KEYS[i]}, true)
		panel.show_rooms(rooms)
		await _wait(0.1)
		_check_sizes(shape, "the keypad", panel)


## Every button is big enough for a finger, on the screen, and not on top of another.
func _check_sizes(shape: Vector2i, what: String, part: Control) -> void:
	var screen := root.get_visible_rect()
	var areas := {}
	var good := true
	for button: Button in part.find_children("*", "Button", true, false):
		if button.is_visible_in_tree():
			var area := (button as TallTouchButton).touch_rect() if button is TallTouchButton else Rect2(Vector2.ZERO, button.size)
			areas[button] = button.get_global_transform() * area
	for button: Button in areas:
		if areas[button].size.y < 84.0 or areas[button].size.x < 60.0 or not screen.encloses(areas[button]):
			good = false
			print("  %s is %s" % [button.name, areas[button]])
		for other: Button in areas:
			if other != button and areas[other].grow(-0.1).intersects(areas[button]):
				good = false
				print("  %s overlaps %s" % [button.name, other.name])
	for label: Label in part.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and (not screen.encloses(label.get_global_rect()) or label.clip_text and label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x > label.size.x + 0.5):
			good = false
			print("  %s \"%s\" is cut off: %s" % [label.name, label.text, label.get_global_rect()])
	check(good, "%d buttons of %s fit %d x %d" % [areas.size(), what, shape.x, shape.y])


## He is the host. Both load the hospital and walk through it.
func _test_host() -> void:
	SaveGame.erase()
	await _open("res://scenes/ui/squad_lobby.tscn")
	_call_friend("play")
	await until(func() -> bool: return net.all_ready() and GameSession.players.size() == 2)
	await _tap("Start")
	await until(func() -> bool: return _at("LoadingScreen"))
	check(_at("LoadingScreen") and net.phase == Network.Phase.LOADING, "START takes both to the loading screen")
	await until(func() -> bool: return current_scene.state == LoadingScreen.State.READY, 60.0)
	await _tap_at(Vector2(640, 200))
	await _wait(0.1)
	check(_at("LoadingScreen") and (_text("Tap") == "WAITING FOR PLAYER_TWO" or "has loaded" in said(0)), "whoever is ready first waits for the other")
	await until(func() -> bool: return _at("Greybox"), 60.0)
	check(_at("Greybox") and Network.in_match(), "then both go in together")
	var player: Player = current_scene.get_node("Player")
	var start := player.global_position
	var team: Team = current_scene.get_node("Team")
	check(team.mates.size() == 1, "there is one teammate")
	var mate: Teammate = team.mates.values()[0]
	await until(func() -> bool: return "starts at" in said(0))
	await _wait(0.5)
	check(mate.is_here and mate.character.character_id == "pedro" and mate.body.scene_file_path.ends_with("pedro_body.tscn"), "it is Pedro")
	check(mate.global_position.distance_to(_place("starts at")) < 2.5 and mate.global_position.distance_to(start) < 1.6, "who starts right beside him")
	var walked := false
	var crouched := false
	var lamp_was := mate.has_lamp_on()
	var end := Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < end and not "stops at" in said(0):
		await process_frame
		walked = walked or mate.body.current_animation() in ["Walk", "Run"]
		crouched = crouched or mate.body.current_animation() in ["CrouchIdle", "CrouchWalk"]
	await _wait(0.5)
	check(walked and crouched, "he is seen walking, and crouching")
	check(mate.global_position.distance_to(_place("stops at")) < 0.05, "and ends up exactly where he is on his own phone, %.1f m away" % _place("starts at").distance_to(_place("stops at")))
	check(mate.is_crouched() and mate.has_lamp_on() != lamp_was and (mate.get_node("Light") as Light3D).visible == mate.has_lamp_on(), "his flashlight follows as well")
	check(not _is_seen("Jose") and not _is_seen("Stalker") and not _is_seen("Nurse") and get_nodes_in_group("threats").all(func(one: Node) -> bool: return one is not Hunter and one.threat() == 0.0), "nothing hunts them yet")
	check(not (current_scene.get_node("Landing/Pedro") as Node3D).visible, "and nobody sits at Pedro's desk")
	var lantern: Lantern = current_scene.find_children("*", "Lantern", true, false).filter(func(one: Lantern) -> bool: return one.save_name != "" and one.lit)[0]
	player.global_position = lantern.global_position + Vector3(0.6, 0.1, 0)
	await _wait(0.6)
	check(not SaveGame.exists(), "a lantern does not save a match")
	current_scene._on_player_caught("")
	await until(func() -> bool: return player.frozen)
	await until(func() -> bool: return not player.frozen)
	check(player.global_position.distance_to(start) < 1.6 and not _is_seen("Jose"), "caught in one of the rooms, he wakes up at the ambulance doors")

	var menu: Node = current_scene.find_child("PauseMenu", true, false)
	menu.pause()
	await _wait(0.2)
	check(not paused and not player.can_process() and menu.get_node("%Title").text == "MENU", "his menu does not stop the game for the others")
	menu.resume()
	await _wait(0.6)
	check(player.can_process(), "and he goes on after it")
	menu.pause()
	menu._on_leave()
	await until(func() -> bool: return _at("MainMenu"))
	check(_at("MainMenu") and net.phase == Network.Phase.OFF, "he leaves for the main menu")
	await until(func() -> bool: return "back in the lobby" in said(0))
	check("is back in the lobby: " + Network.HOST_GONE in said(0), "and his friend is back in the lobby and knows why")


## Three phones. What the guests tell each other goes through the host.
func _test_three() -> void:
	await _open("res://scenes/ui/squad_lobby.tscn")
	for number in 2:
		_call_friend("play")
		await until(func() -> bool: return net.all_ready() and GameSession.players.size() == number + 2, 30.0)
	check(GameSession.players.size() == 3, "all three are ready")
	await _tap("Start")
	await until(func() -> bool: return _at("LoadingScreen"))
	await until(func() -> bool: return current_scene.state == LoadingScreen.State.READY, 60.0)
	await _tap_at(Vector2(640, 200))
	await until(func() -> bool: return _at("Greybox"), 60.0)
	var team: Team = current_scene.get_node("Team")
	check(team.mates.size() == 2, "the host has two teammates")
	await until(func() -> bool: return "sees jose" in said(0) and "sees pedro" in said(1), 30.0)
	check(_place("stops at", 0).distance_to(_place("sees pedro at", 1)) < 0.05, "Pedro is on Jose's phone where he is on his own")
	check(_place("stops at", 1).distance_to(_place("sees jose at", 0)) < 0.05, "and Jose is on Pedro's")
	check(_place("sees lukas at", 0).distance_to(current_scene.get_node("Player").global_position) < 0.05, "and both see the host")
	OS.kill(_friends[1].pid)
	_friends[1].dead = true
	await until(func() -> bool: return team.mates.size() == 1, 15.0)
	check(team.mates.size() == 1 and _at("Greybox"), "when the phone of one dies, the other two go on")
	check("Jose has left" in (current_scene.get_node("Player") as Player).hud._message.text, "and hear about it")


## He is a guest. The host leaves in the middle of it.
func _test_guest() -> void:
	SaveGame.erase()
	_call_friend("host")
	net.look_for_rooms()
	await until(func() -> bool: return not net.finder.rooms.is_empty())
	net.join(net.finder.rooms.keys()[0])
	await net.joined
	await _open("res://scenes/ui/squad_lobby.tscn")
	check(_text("Mode") == "LAN GUEST", "coming back to the lobby keeps him in the room")
	await _tap("Start")
	await until(func() -> bool: return _at("LoadingScreen"))
	await until(func() -> bool: return current_scene.state == LoadingScreen.State.READY, 60.0)
	await _tap_at(Vector2(640, 200))
	await until(func() -> bool: return _at("Greybox"), 60.0)
	check(_at("Greybox") and GameSession.character_id() == "pedro", "in as Pedro, with the host")
	var player: Player = current_scene.get_node("Player")
	check(player.body.scene_file_path.ends_with("pedro_body.tscn") and player.is_inside_tree(), "he has Pedro's body")
	var team: Team = current_scene.get_node("Team")
	var mate: Teammate = team.mates[1]
	await until(func() -> bool: return "stops at" in said(0))
	await _wait(0.5)
	check(mate.character.character_id == "lukas" and mate.global_position.distance_to(_place("stops at")) < 0.05, "Lukas, the host, is seen where he is")
	check(player.is_on_floor(), "he stands on the floor")
	await until(func() -> bool: return _at("SquadLobby"))
	await _wait(0.4)
	check(_at("SquadLobby") and _text("Say") == Network.HOST_GONE and net.is_host(), "the host leaves, and he is back in the lobby and knows why")


func _is_seen(enemy: String) -> bool:
	return current_scene.get_node(enemy).find_children("*", "VisualInstance3D", true, false).any(func(part: VisualInstance3D) -> bool: return part.is_visible_in_tree())


## Where the friend said he was.
func _place(word: String, friend := 0) -> Vector3:
	var numbers := said(friend).get_slice(word + " (", 1).get_slice(")", 0).split_floats(", ")
	return Vector3(numbers[0], numbers[1], numbers[2]) if numbers.size() == 3 else Vector3.INF


func _open(path: String) -> void:
	change_scene_to_file(path)
	await _wait(0.6)


func _at(screen: String) -> bool:
	return current_scene != null and current_scene.name == screen


func _text(title: String) -> String:
	return current_scene.get_node("%" + title).text


func _tap(title: String) -> void:
	await _tap_node(current_scene.get_node("%" + title))


func _tap_node(control: Control) -> void:
	await _tap_at(control.get_global_rect().get_center())


func _tap_at(at: Vector2) -> void:
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = root.get_final_transform() * at
		touch.pressed = down
		Input.parse_input_event(touch)
		for i in 3:
			await process_frame


func friend_ping() -> int:
	return GameSession.players.values()[1].ping if GameSession.players.size() > 1 else 0


func multiplayer_peers() -> int:
	return net.multiplayer.get_peers().size()


func _host() -> void:
	var why := net.host(load("res://maps/waipu_hospital.tres"))
	check(why == "", "hosting works %s" % why)


func _call_friend(task: String) -> void:
	var out := OS.get_user_data_dir().path_join("friend_%d_%d.txt" % [OS.get_process_id(), _friends.size()])
	var line := "'%s' --headless --path '%s' -s %s -- %s %d %s > '%s' 2>&1" % [
			OS.get_executable_path(), ProjectSettings.globalize_path("res://"), FRIEND, task, Network.port, net.code if net.code else "-", out]
	_friends.append({"pid": OS.create_process("/bin/sh", ["-c", "exec " + line]), "out": out, "dead": false})


## What friend number so and so has printed until now.
func said(number: int) -> String:
	return FileAccess.get_file_as_string(_friends[number].out)


func _farewell() -> void:
	await _wait(0.3)
	for number in _friends.size():
		if failures or "ERROR" in said(number):
			print("--- friend ", number, "\n", said(number))
		check(not "SCRIPT ERROR" in said(number), "friend %d had no errors" % number)
		if not _friends[number].dead and OS.is_process_running(_friends[number].pid):
			OS.kill(_friends[number].pid)
		DirAccess.remove_absolute(_friends[number].out)
	_friends.clear()


func until(done: Callable, seconds := 20.0) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while not done.call() and Time.get_ticks_msec() < end:
		await process_frame


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		await process_frame


func check(passed: bool, what: String) -> void:
	print("ok    " if passed else "FAIL  ", what)
	if not passed:
		failures += 1
