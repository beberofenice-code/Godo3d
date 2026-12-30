extends SceneTree
## Co-op between real copies of the game, each its own process, like phones on the same Wi-Fi:
##   godot --headless --path . --fixed-fps 60 -s tests/coop.gd [-- part]
## With ROOMS=ws://127.0.0.1:8787 the parts from "host" on go over the room server on this computer instead, as if the phones
## were far apart, see tests/online.sh. FRIEND_ROOMS gives the friends another line to it. It can be the real server too:
## ROOMS=wss://its.address.
##   (parts: codes, bodies, lobby, refused, gone, screen, join, sizes, host, guest, three, doors, puzzles, machines, exit, evacuate, hunters, visits, stalker, rescue, lantern, overlay, descent, morgue, trio, voice, shift, ambulance, drain, radio, fight)

const FRIEND := "res://tests/coop_friend.gd"

var failures := 0
var net: Network
var level: Node
var player: Player
## Rooms on the server of tests/online.sh, instead of on this Wi-Fi.
var online := OS.has_environment("ROOMS")
## How much longer than on the Wi-Fi a message needs, in seconds. The short waits are for that.
var slow := OS.get_environment("SLOW").to_float()
var _friends: Array[Dictionary] = []
var _asked := 0


func _initialize() -> void:
	# Several of these run at once.
	Network.port = 20000 + OS.get_process_id() % 20000 * 2
	RoomFinder.port = Network.port + 1
	RoomFinder.call_to = "127.0.0.1"
	# Never the real one by accident.
	Network.server = OS.get_environment("ROOMS")
	load(FRIEND).trust_the_way_out()
	_run()


func _process(_delta: float) -> bool:
	# The network runs by the real clock.
	OS.delay_msec(8)
	return false


func _run() -> void:
	await process_frame
	await process_frame
	net = Network.it
	net.wants_online = online
	var args := OS.get_cmdline_user_args()
	for part: String in args if args else PackedStringArray(["codes", "bodies", "lobby", "refused", "gone", "screen", "join", "sizes", "host", "guest", "three", "doors", "puzzles", "machines", "exit", "hunters", "visits", "stalker", "rescue", "lantern", "overlay", "descent", "morgue", "trio", "voice", "shift", "ambulance", "drain", "radio"]):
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
	await _host()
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
	await _host()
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
	await _host()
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
	var chooser: MapPanel = current_scene.get_node("%MapPanel")
	await _tap("ChangeMap")
	check(chooser.visible and chooser.cards.size() == 3, "CHANGE MAP shows all three maps")
	var screen: Node = (load("res://scenes/ui/map_select.tscn") as PackedScene).instantiate()
	check(screen.maps == current_scene.maps, "the same as on the map screen")
	screen.free()
	await _tap_node(chooser.get_node("%CloseMaps"))
	check(not chooser.visible and GameSession.selected_map.map_id == "waipu_hospital", "CLOSE changes nothing")
	await _choose_map(2)
	check(GameSession.selected_map.map_id == "bagakay" and net.me().character_id == "harry" and "BAGAKAY" in _text("MapName") and not chooser.visible, "a tap on Bagakay takes it")
	await _choose_map(1)
	check(GameSession.selected_map.map_id == "craben_hospital" and net.me().character_id == "harry" and current_scene.get_node("%Shift").disabled, "then Craben, with Harry and without shifts")
	await _choose_map(0)
	check(GameSession.selected_map.map_id == "waipu_hospital" and not current_scene.get_node("%Shift").disabled, "and back to Waipu")
	await _tap_node(current_scene.get_node("%Picks").get_child(2))
	check(current_scene.get_node("%OnWifi").button_pressed and not current_scene.get_node("%Online").button_pressed and not net.wants_online, "and the room is on this Wi-Fi, not on the internet")
	check(current_scene.get_node("%Story").button_pressed and not net.wants_shift, "it is the story, unless he wants a shift")
	await _tap("Shift")
	check(net.wants_shift and current_scene.get_node("%Shift").button_pressed and not current_scene.get_node("%Story").button_pressed and "other locks" in _text("Say"), "QUARANTINE SHIFT: %s" % _text("Say"))
	await _tap("Story")
	check(not net.wants_shift and current_scene.get_node("%Story").button_pressed, "and back to the story")

	_call_friend("join")
	await until(func() -> bool: return net.all_ready() and GameSession.players.size() == 2)
	await _wait(0.1)
	check(not bays[1].is_open and bays[1].get_node("%Who").text == "PEDRO" and bays[1].get_node("%State").text == "READY" and _text("Count") == "(2/2 READY)", "a friend shows up in the second bay")
	var picks := current_scene.get_node("%Picks").get_children()
	check(picks[1].disabled and picks[1].text == "PEDRO\nTAKEN" and not picks[0].disabled, "and PEDRO is taken")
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
		# The longest words it can say, and a second map.
		var second: MapData = current_scene.maps[0].duplicate()
		second.map_id = "second"
		current_scene.maps.append(second)
		net.multiplayer.multiplayer_peer = OnlinePeer.new("ws://127.0.0.1:9", RoomCode.make_online(), false)
		current_scene._show_team()
		await _wait(0.1)
		check(_text("Mode") == "ONLINE HOST" or _text("Mode") == "ONLINE GUEST", _text("Mode"))
		current_scene.get_node("%Mode").text = "ONLINE GUEST"
		await _wait(0.1)
		check(current_scene.get_node("%ChangeMap").is_visible_in_tree(), "with two maps he can change")
		_check_sizes(shape, "the lobby online, with two maps", current_scene.get_node("SafeArea64"))
		current_scene.get_node("%MapPanel").open(current_scene._open_maps().slice(0, 3), current_scene._map())
		await _wait(0.1)
		_check_sizes(shape, "the chooser with three maps", current_scene.get_node("%MapPanel"))
		for card: Button in current_scene.get_node("%MapPanel").cards:
			var last: Control = card.get_child(1).get_child(-1)
			check(card.get_global_rect().encloses(last.get_global_rect()), "all the words are on the card")
		current_scene.get_node("%MapPanel").hide()
		current_scene._invite()
		await _wait(0.1)
		_check_sizes(shape, "the code to send", current_scene.get_node("%InvitePanel"))
		current_scene.get_node("%InvitePanel").hide()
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
	# He walks off a moment later.
	await until(func() -> bool: return "starts at" in said(0) and mate.is_here)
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
	check(SharedHunters.it.hunters.all(func(one: Hunter) -> bool: return not one.puppet and one.can_process()), "Dr. Jose, the nurse and the stalker are there, on the host's phone")
	check(not (current_scene.get_node("Landing/Pedro") as Node3D).visible, "and nobody sits at Pedro's desk")
	var lantern: Lantern = current_scene.find_children("*", "Lantern", true, false).filter(func(one: Lantern) -> bool: return one.save_name != "" and one.lit)[0]
	player.global_position = lantern.global_position + Vector3(0.6, 0.1, 0)
	await _wait(0.6)
	check(not SaveGame.exists(), "a lantern does not save a match")
	check(Rescue.it.lantern.get("name") == lantern.save_name, "but the squad has reached it")
	current_scene._on_player_caught("", "Caught.")
	check(player.is_down() and player.is_away() and not (player.hud.get_node("Black") as Control).visible, "caught, he goes down where he is")
	Rescue.it.come_back()
	check(not player.is_down() and not player.frozen and player.global_position.distance_to(lantern.global_position) < 2.5, "and can come back at that lantern")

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
	await until(func() -> bool: return team.mates.size() == 1, 40.0 if online else 15.0)
	check(team.mates.size() == 1 and _at("Greybox"), "when the phone of one dies, the other two go on")
	check("Jose has left" in (current_scene.get_node("Player") as Player).hud._message.text, "and hear about it")


## He is a guest. The host leaves in the middle of it.
func _test_guest() -> void:
	SaveGame.erase()
	_call_friend("host")
	if online:
		await until(func() -> bool: return "code " in said(0))
		net.join(said(0).get_slice("code ", 1).left(RoomCode.LENGTH))
	else:
		net.look_for_rooms()
		await until(func() -> bool: return not net.finder.rooms.is_empty())
		net.join(net.finder.rooms.keys()[0])
	await net.joined
	await _open("res://scenes/ui/squad_lobby.tscn")
	check(_text("Mode") == ("ONLINE GUEST" if online else "LAN GUEST"), "coming back to the lobby keeps him in the room")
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
	await until(func() -> bool: return net.is_host(), 3.0)
	check(_at("SquadLobby") and _text("Say") == Network.HOST_GONE and net.is_host(), "the host leaves, and he is back in the lobby and knows why")


## Two in the hospital, without the screens before it. Nothing hunts.
## of_shift: a quarantine shift with this number, or -1 for one that is rolled.
func _go_in(friends := 1, of_shift := 0) -> void:
	await _host()
	net.choose_shift(of_shift != 0)
	for i in friends:
		_call_friend("world")
		await until(func() -> bool: return GameSession.players.size() == i + 2 and net.all_ready(), 40.0)
	if of_shift > 0:
		net._call_in.rpc(GameSession.selected_map.map_id, 5, of_shift, "normal")
	else:
		net.start_match()
	net.report_loaded()
	await until(func() -> bool: return net.phase == Network.Phase.MATCH)
	change_scene_to_file("res://scenes/greybox.tscn")
	await until(func() -> bool: return _at("Greybox"), 60.0)
	for i in friends:
		await until(func() -> bool: return "is inside" in said(i), 60.0)
	level = current_scene
	player = level.get_node("Player")


## Runs this on the phone of the friend and brings back what it returns. `level` and `player` are his.
func ask(body: String, number := 0) -> Variant:
	_asked += 1
	var file := FileAccess.open(_friends[number].out + ".ask", FileAccess.WRITE)
	file.store_string("# %d\nfunc run(tree: SceneTree, level: Node) -> Variant:\n\tvar player: Player = level.get_node(\"Player\")\n\t%s\n\treturn null\n#" % [_asked, body.replace("\n", "\n\t")])
	file.close()
	var mark := "ANSWER %d: " % _asked
	await until(func() -> bool: return mark in said(number), 15.0)
	var answer := said(number).get_slice(mark, 1)
	return str_to_var(answer) if mark in said(number) else "NO ANSWER"


## True as soon as it is so on the phone of the friend. What happens here needs a moment to get there.
func _there(question: String, number := 0) -> bool:
	for i in 30:
		if await ask("return " + question, number) == true:
			return true
		await _wait(0.1)
	return false


## The same there as here, after a moment.
func _agree(path: String, what: String, want: Variant, text: String, number := 0) -> void:
	var here: Variant = level.get_node(path).get(what)
	var there: Variant
	for i in 20:
		await _wait(0.1)
		there = await ask("return level.get_node(\"%s\").%s" % [path, what], number)
		here = level.get_node(path).get(what)
		if there == here and here == want:
			break
	check(here == want and there == want, text if here == want and there == want else "%s: here %s, there %s, not %s" % [text, here, there, want])


func _test_doors() -> void:
	await _go_in()
	check(await ask("return SharedWorld.it.facts.size()") == SharedWorld.it.facts.size() and SharedWorld.it.facts.size() > 60, "both share the same %d things" % SharedWorld.it.facts.size())
	check(await ask("return SharedWorld.it.facts") == SharedWorld.it.facts, "and start with the same in all of them")

	var doors: DoubleDoor = level.get_node("Lobby/Doors/ToHallway")
	doors.interact(player)
	await _agree("Lobby/Doors/ToHallway", "is_open", true, "a door opened here is open there")
	await _wait(1.3)
	check(absf(await ask("return level.get_node(\"Lobby/Doors/ToHallway/LeafLeft\").rotation.y") - doors.get_node("LeafLeft").rotation.y) < 0.05, "it has swung all the way there too")
	await ask("level.get_node(\"RearCorridor/FireDoors\").open()")
	await _agree("RearCorridor/FireDoors", "is_open", true, "a door opened there is open here")
	level.get_node("RearCorridor/FireDoors").shut(0.3)
	await _agree("RearCorridor/FireDoors", "is_open", false, "and shut again for both")

	for path: String in ["Pharmacy/Cage/Gate", "BoilerRoom/BulkheadDoor", "Emergency/AmbulanceDoors/GlassWest"]:
		level.get_node(path).open()
		await _agree(path, "is_open", true, path + " opens for both")
		await _wait(3.2)
		SharedWorld.order(level.get_node(path), "shut_by_hand")
		await _agree(path, "is_open", false, "and shuts for both")
		await _wait(1.8)
		await ask("level.get_node(\"%s\").interact(player)" % path)
		await _agree(path, "is_open", true, "and the friend can open it")
	check(not await ask("return level.get_node(\"BoilerRoom/BulkheadDoor\").held"), "nothing holds the steel door")

	(level.get_node("Pharmacy/Cage/Keycard") as Pickup).interact(player)
	await _wait(0.4)
	check(await ask("return player.items.has(\"keycard\") and not level.has_node(\"Pharmacy/Cage/Keycard\")"), "a key taken here is gone there, and the friend can use it")
	check(await ask("return player.hud._message.text") == "Lukas has the upper floors keycard. The squad shares it.", "he is told who has it")
	await ask("level.get_node(\"Batteries/Lobby\").interact(player)")
	await _wait(0.4)
	check(not player.items.has("battery") and not level.has_node("Batteries/Lobby"), "a battery belongs to whoever takes it, but it is gone for both")
	player.items.erase("keycard")
	await _wait(0.4)
	check(not await ask("return player.items.has(\"keycard\")"), "what is used up is used up for both")

	var room: SwingDoor = level.get_node("Radiology/AirlockDoor")
	room.locked = false
	player.global_position = room.to_global(Vector3(0.6, 0, 2.6))
	room.interact(player)
	await _agree("Radiology/AirlockDoor", "is_open", true, "a door that shuts by itself opens for both")

	# Both at the same moment. Once so that his turn comes in before the host has told of its own.
	var lock: TimeLock = level.get_node("Emergency/TriageBooth/Cabinet")
	var friend: int = Team.it.mates.keys()[0]
	lock.set_hour(5)
	SharedWorld.it._on_told(friend, ["fact", "Emergency/TriageBooth/Cabinet", {"hour": 9.0}])
	check(lock.hour == 5, "what the host turned last counts for the host too, at %d" % lock.hour)
	await _agree("Emergency/TriageBooth/Cabinet", "hour", 5, "and for the friend")
	check(await ask("return level.get_node(\"Emergency/TriageBooth/Cabinet\").hours") == lock.hours, "the night has the same answers on both")
	for i in 6:
		lock.set_hour(2 + i)
		await ask("level.get_node(\"Emergency/TriageBooth/Cabinet\").set_hour(%d)" % (12 - i))
	# On a busy computer the last turn may still be on its way.
	var his := -1
	for i in 10:
		await _wait(0.8)
		his = await ask("return level.get_node(\"Emergency/TriageBooth/Cabinet\").hour")
		if his == lock.hour:
			break
	check(his == lock.hour, "two hands on one dial: it ends the same on both, at %d" % lock.hour)
	lock.log_note.read.emit()
	await ask("level.get_node(\"Emergency/TriageBooth/Cabinet\").ward_clock.read.emit()")
	await _wait(0.5)
	check(lock.knows_log and lock.knows_minute and await ask("var lock = level.get_node(\"Emergency/TriageBooth/Cabinet\")\nreturn lock.knows_log and lock.knows_minute"), "what one has read, both know")


const WORLD_PUZZLES := {
	"Emergency/TriageBooth/Cabinet": "p.set_hour(p.hours[p.right_color])\np.set_minute(p.right_minute)\np.try_time()",
	"WaitingRoom/Television/Set": "p.insert(p.right_tape)\np.tune(p.right_channel)\np.play()",
	"Pharmacy/Counter/Compound": "p.on_pan = 1\np.powder = 500\np.right_weight = 500\np.use_drawer()",
	"Radiology/Lightboxes/Puzzle": "for d in str(p.right_number):\n\tp.type_digit(int(d))\np.call_number()",
	"BoilerRoom/Valves": "for i in 3:\n\tfor n in p.answer[i]:\n\t\tp.turn(i)",
	"Room204/Bedside/MonitorB": "p.pulse = p.right_pulse()\np.drip = p.right_drip()\np.end_alarm()",
	"ChildrensRoom/Tray/Cassette": "p.speed = p.right_speed\nfor n in p.song:\n\tp.press(n)",
	"Chapel/Window/Rose": "p.turns = p.right.duplicate()\np.shine()",
	"Morgue/Report": "p.filled = p.right.duplicate()\np.file()",
}


func _test_puzzles() -> void:
	await _go_in()
	(level.get_node("Emergency/FuseBox") as FuseBox).switch_on()
	await _agree("Emergency/FuseBox", "on", true, "the fuse is in for both")
	await ask("level.get_node(\"Yard/Generator\").run()")
	await _agree("Yard/Generator", "running", true, "the yard generator runs for both")
	check(level.get_node("Room204/Bedside/MonitorB").powered, "and the ward here has its power")
	await ask("level.get_node(\"BoilerRoom/Generator\").run()")
	await _agree("BoilerRoom/Generator", "running", true, "so does the one in the boiler room")
	var here := true
	for path: String in WORLD_PUZZLES:
		var work := "var p = level.get_node(\"%s\")\n%s" % [path, WORLD_PUZZLES[path]]
		if here:
			var script := GDScript.new()
			script.source_code = "func run(level: Node) -> void:\n\t" + work.replace("\n", "\n\t")
			script.reload()
			script.new().run(level)
		else:
			await ask(work)
		await _agree(path, "solved", true, "%s, solved %s" % [level.get_node(path).title(), "here" if here else "there"])
		here = not here
	await _wait(1.0)
	const OPENED := "return [level.get_node(\"Emergency/TriageBooth/Cabinet/Door\").rotation.y < -1.7, level.get_node(\"WaitingRoom/CoinReturnKey\").visible, level.get_node(\"Pharmacy/Counter/Compound/Drawer/Key\").visible, level.get_node(\"Radiology/AirlockDoor\").locked, level.get_node(\"Ward/KeyCase\").is_open, level.get_node(\"Chapel/Window/Rose\").shadow.visible]"
	check(await ask(OPENED) == [true, true, true, false, true, true], "all that the puzzles open is open there")
	check(level.get_node("Emergency/TriageBooth/Cabinet/Door").rotation.y < -1.7 and level.get_node("WaitingRoom/CoinReturnKey").visible and level.get_node("Ward/KeyCase").is_open and not level.get_node("Radiology/AirlockDoor").locked, "and here")
	await _wait(0.5)
	var facts: Dictionary = await ask("return SharedWorld.it.facts")
	for path: String in facts:
		if facts[path] != SharedWorld.it.facts[path]:
			check(false, "%s: here %s, there %s" % [path, SharedWorld.it.facts[path], facts[path]])
	check(facts.size() == SharedWorld.it.facts.size(), "both still agree on everything")


func _test_machines() -> void:
	await _go_in()
	var third: ThirdFloor = level.get_node("ThirdFloor")
	await ask("level.get_node(\"ThirdFloor/Lever\").interact(player)")
	await _agree("ThirdFloor/Gate", "is_open", true, "the lever on the third floor opens the gate for both")
	check(third.released and third.is_holding(), "and something pushes at the doors here too")
	level.get_node("ThirdFloor/Gate").close()
	await _agree("ThirdFloor/Gate", "is_open", false, "shut again, for both")
	await _agree("ThirdFloor/Lever", "is_down", false, "with the lever up")

	(level.get_node("ChildrensRoom/Tray") as RollingTray).interact(player)
	await _agree("ChildrensRoom/Tray", "is_aside", true, "the tray is aside for both")
	await ask("level.get_node(\"SurgerySuite\").wake()")
	await _agree("SurgerySuite", "holds", true, "the growth in surgery wakes for both")
	await _wait(1.6)
	check(not level.get_node("SurgerySuite/AlcoveDoor").is_open, "and slams the door here")
	level.get_node("SurgerySuite").release()
	await _agree("SurgerySuite", "holds", false, "one got away: it lets go for both")
	check(await ask("return level.get_node(\"SurgerySuite/AlcoveDoor\").is_open"), "the door there is open again")
	level.get_node("LaundryRoom")._take_sheets_away()
	await _agree("LaundryRoom", "clear", true, "the chute is clear for both")
	await ask("level.get_node(\"LaundryRoom/LooseCart\").interact(player)")
	await _agree("LaundryRoom/LooseCart", "blocks", true, "the cart stands at the door for both")
	player.global_position = Vector3(-14, -4, -8)
	(level.get_node("Radiology/Key") as Pickup).interact(player)
	await _agree("Radiology", "spent", true, "the clang is heard on both")
	await _agree("LaundryRoom", "loose", true, "and shakes the hatch loose for both")
	await _agree("Landing", "dark", false, "Pedro's lantern burns")
	(level.get_node("Ward/ThirdFloorKey") as Pickup).interact(player)
	await _agree("Landing", "dark", true, "with the third floor key taken it is out for both")

	# The boiler room, up to the run. Both stand in it.
	player.items.append(BoneSaw.EMPTY)
	await ask("player.global_position = Vector3(-14, -4, -8.5)\nlevel.get_node(\"BoilerRoom/Generator\").start()")
	await _agree("BoilerRoom/Generator", "running", true, "the generator runs for both")
	var valves: BoilerValves = level.get_node("BoilerRoom/Valves")
	valves.solved = true
	await _agree("BoilerRoom/Valves", "solved", true, "with 200 PSI")
	(level.get_node("BoilerRoom/Board/Charger") as SawCharger).interact(player)
	await _agree("BoilerRoom/Board/Charger", "plugged", true, "the saw charges for both")
	await _wait(0.4)
	check(not await ask("return player.items.has(\"bone_saw_empty\")"), "and nobody carries it meanwhile")
	for title: String in ["LeverB1", "Lever2F"]:
		await ask("level.get_node(\"BoilerRoom/Board/Levers/%s\").interact(player)" % title)
	await _wait(0.5)
	check((level.get_node("BoilerRoom/Grid") as PowerGrid).active == ["B1", "2F"], "the levers there switch the board here")
	check(level.get_node("BoilerRoom").grown, "and the growth shuts the way back")

	# Up in the elevator, one inside and one below.
	var elevator: Elevator = level.get_node("BoilerRoom/Elevator")
	elevator.call_button.interact(player)
	await _car_is(Elevator.At.BASEMENT, "the car comes down on both")
	await ask("player.global_position = Vector3(-1.07, -3.95, -11.0)")
	await _wait(0.3)
	await ask("level.get_node(\"BoilerRoom/Elevator/Car/Button\").interact(player)")
	var mate: Teammate = level.get_node("Team").mates.values()[0]
	var off := 0.0
	var rode := 0.0
	await until(func() -> bool: return elevator.moving, 3.0)
	while elevator.moving:
		rode = maxf(rode, mate.global_position.y)
		off = maxf(off, absf(mate.global_position.y - elevator.car.position.y))
		await process_frame
	check(rode > 3.0 and off < 0.06, "the friend stands on the floor of the car all the way up here too: off by %.2f m" % off)
	await _car_is(Elevator.At.UPSTAIRS, "the friend rides up, and the car here goes with him")
	check((await ask("return player.global_position.y")) > 3.8, "he is upstairs")
	await _wait(1.0)
	check(not elevator.moving, "it waits while he is in it")
	await ask("player.global_position = Vector3(0, 4.05, -5)")
	await until(func() -> bool: return elevator.spent, 5.0)
	check(elevator.spent, "he walks off, and it sinks back here too")
	await _car_is(Elevator.At.BASEMENT, "down for both")

	# The run: only with everybody down there.
	for lever: BreakerLever in level.get_node("BoilerRoom").levers:
		if lever.sawing:
			lever.cut_to(1.0)
	await _wait(0.4)
	var grid: PowerGrid = level.get_node("BoilerRoom/Grid")
	var crawl: VeinCrawl = level.get_node("BoilerRoom/Crawl")
	grid.turn_off("2F")
	grid.turn_on("B1")
	await _wait(0.3)
	level.get_node("BoilerRoom/Board/Levers/Lever1F").interact(player)
	await _wait(0.3)
	check(crawl.state == VeinCrawl.State.ASLEEP and not grid.is_on("1F"), "the last lever waits until all are down there")
	await ask("player.global_position = Vector3(-15, -3.95, -8.5)")
	await _wait(0.4)
	level.get_node("BoilerRoom/Board/Levers/Lever1F").interact(player)
	await _agree("BoilerRoom/Crawl", "state", VeinCrawl.State.CRAWLING, "then the veins come for both")
	player.global_position = Vector3(-7, -3.95, -8.5)
	await _wait(0.6)
	check(crawl.state == VeinCrawl.State.CRAWLING and not level.get_node("BoilerRoom/BulkheadDoor").held, "one is through: the door waits for the other")
	await ask("player.global_position = Vector3(-6.5, -3.95, -8.5)")
	await _agree("BoilerRoom/Crawl", "state", VeinCrawl.State.SEALED, "both are through")
	await _agree("BoilerRoom/BulkheadDoor", "held", true, "and it slams for both")


## The clocks of the two copies do not run alike.
func _car_is(place: Elevator.At, text: String) -> void:
	var car: Elevator = level.get_node("BoilerRoom/Elevator")
	await until(func() -> bool: return car.place == place and not car.moving, 30.0)
	for i in 30:
		if await ask("var e = level.get_node(\"BoilerRoom/Elevator\")\nreturn e.place == %d and not e.moving" % place):
			break
		await _wait(0.4)
	check(car.place == place and absf(await ask("return level.get_node(\"BoilerRoom/Elevator/Car\").position.y") - car.car.position.y) < 0.1, text)


## Mission 10 up in the lobby, and the walk to the gate.
func _test_exit() -> void:
	await _go_in()
	var doors: FrontDoors = level.get_node("Lobby/Doors/MainDoors")
	level.get_node("BoilerRoom/Generator").run()
	(level.get_node("BoilerRoom/Grid") as PowerGrid).turn_on("1F")
	level.get_node("BoilerRoom").crawl.escaped.emit()
	await ask("level.get_node(\"BoilerRoom\").crawl.escaped.emit()")
	await _wait(0.4)
	var tuner: MriTuner = level.get_node("Radiology/Console/Tuner")
	check(await ask("return level.get_node(\"Radiology/Console/Tuner\").powered"), "the MRI has power there")
	await ask("var t = level.get_node(\"Radiology/Console/Tuner\")\nt.frequency = t.right_frequency\nt.strength = t.right_strength\nt.send()")
	await _wait(0.4)
	check(tuner.sounding > 40.0 and doors.soothed, "the tone sent there holds here")
	await _wait(3.4)
	player.items.append(BoneSaw.FULL)
	player.global_position = Vector3(0, 0.05, -1.0)
	doors.interact(player)
	check(not doors.is_sawing() and "patients" in _message(), "no saw without the patients: " + _message())
	var patients: Patients = level.get_node("Patients")
	for id: String in ["santos", "cruz"]:
		SharedWorld.order(patients, "freed", [id, 1])
	await ask("SharedWorld.order(level.get_node(\"Patients\"), \"freed\", [\"vidal\", Network.it.my_id()])")
	await _wait(0.4)
	check(patients.safe() == 3 and await ask("return level.get_node(\"Patients\").safe() == 3"), "three are free on both phones, whoever has freed them")
	doors.interact(player)
	check(not doors.is_sawing(), "no saw while the friend is not in the lobby")
	await ask("player.global_position = Vector3(1.5, 0.05, -5)")
	await _wait(0.4)
	Input.action_press("interact")
	doors.interact(player)
	await _wait(1.2)
	check(doors.is_sawing() and await ask("var d = level.get_node(\"Lobby/Doors/MainDoors\")\nreturn d.other_saws and d.used > 0.0 and d.saw.visible"), "the friend sees the saw at work")
	check(await ask("return level.get_node(\"Lobby/Doors/ToHallway\").slammed"), "the side doors slam there too")
	await until(func() -> bool: return doors.down >= 1, 15.0)
	await _agree("Lobby/Doors/MainDoors", "down", 1, "one board is down for both")
	doors.used = 0.5
	doors.down = 4
	doors.cut = 0.9
	await until(func() -> bool: return doors.is_open, 10.0)
	Input.action_release("interact")
	await _agree("Lobby/Doors/MainDoors", "is_open", true, "and with the last one the way out is open for both")
	await _wait(0.5)
	var exterior: Exterior = level.get_node("Exterior")
	for id: String in ["santos", "cruz", "vidal"]:
		await _bring(id, id == "cruz")
	check(patients.all_aboard() and await ask("return level.get_node(\"Patients\").all_aboard()"), "everybody is in, for both")
	player.global_position = Vector3(0, 0.05, 6)
	await ask("player.global_position = Vector3(1, 0.05, -4)")
	await _wait(0.5)
	exterior.ambulance.interact(player)
	await _wait(0.4)
	check(not exterior.ended and "Wait for the others" in _message(), "he waits for the other: " + _message())
	await ask("player.global_position = Vector3(1, 0.05, 6)")
	await _wait(0.6)
	await ask("level.get_node(\"Exterior\").ambulance.interact(player)")
	await until(func() -> bool: return exterior.ended, 3.0)
	check(exterior.ended and await _there("level.get_node(\"Exterior\").ended"), "then they drive off together")
	await _wait(1.0)
	var mate: Teammate = level.get_node("Team").mates.values()[0]
	var apart := mate.global_position.distance_to(player.global_position)
	check(apart > 0.2 and apart < 1.0 and exterior.ambulance.driving, "side by side in the back: %.2f m" % apart)
	await until(func() -> bool: return level.get_node("Ending").visible, 14.0)
	check(level.get_node("Ending").visible, "and it ends")
	var ending: EndingScreen = level.get_node("Ending")
	await until(func() -> bool: return ending.clip != null and ending.clip.running, 20.0)
	check(ending.clip.teller == "cruz", "the clip plays, and Cruz tells it")
	for i in 100:
		if await ask("var c = level.get_node(\"Ending\").clip\nreturn c != null and c.running and c.time > 1.0"):
			break
		await _wait(0.1)
	check(await ask("var c = level.get_node(\"Ending\").clip\nreturn c.running and c.teller == \"cruz\" and not Network.in_match()"), "on the other phone too, and that one is out of the match")
	await until(func() -> bool: return not Network.in_match(), 6.0)
	check(not Network.in_match() and not _at("CoopLobby") and ending.clip.running, "so is this one, and nothing stops the clip")
	ending.clip.skip()
	await _wait(0.4)
	check(ending.clip.time >= OctoberClip.MORNING and await ask("return level.get_node(\"Ending\").clip.time < 40.0"), "whoever skips it skips it for himself")
	await ask("level.get_node(\"Ending\").clip.skip()")
	await until(func() -> bool: return _at("MainMenu"), 55.0)
	check(_at("MainMenu"), "and leads back to the menu")
	await until(func() -> bool: return "the menu" in said(0), 40.0)
	check("has seen the end" in said(0), "and so does the other phone")
	check(Network.notice == "" and not "back in the lobby" in said(0), "nobody reads that the other has left")


func _message() -> String:
	return (player.get_node("Hud/Message") as Label).text


## One of the patients, from the lobby to the ambulance, behind this player or behind the friend.
func _bring(id: String, friend: bool) -> void:
	var patients: Patients = level.get_node("Patients")
	var one := patients.of(id)
	if friend:
		await ask("player.global_position = Vector3(-5.8, 0.05, %f)\nlevel.get_node(\"Patients\").of(\"%s\").interact(player)" % [one.lobby_at.z, id])
	else:
		player.global_position = Vector3(-5.8, 0.05, one.lobby_at.z)
		one.interact(player)
	await _wait(0.4)
	check(one.state == Patient.State.FOLLOWING and (patients.led_by(player) == one) != friend and await ask("return level.get_node(\"Patients\").of(\"%s\").state == Patient.State.FOLLOWING" % id), "%s follows %s on both phones" % [id, "the friend" if friend else "him"])
	if friend:
		await ask("player.global_position = Vector3(1, 0.05, 5.2)")
	else:
		player.global_position = Vector3(0, 0.05, 5.2)
	await until(func() -> bool: return one.state == Patient.State.ABOARD, 10.0)
	for i in 25:
		if await ask("return level.get_node(\"Patients\").of(\"%s\").state == Patient.State.ABOARD" % id):
			break
		await _wait(0.2)
	check(one.state == Patient.State.ABOARD and await ask("return level.get_node(\"Patients\").of(\"%s\").state == Patient.State.ABOARD" % id), "and sits in the ambulance, for both")


## The evacuation for two: Dr. Jose comes in for both, and when both lie there, both wake outside the doors.
func _test_evacuate() -> void:
	await _go_in()
	var exterior: Exterior = level.get_node("Exterior")
	var jose: Jose = level.get_node("Jose")
	var patients: Patients = level.get_node("Patients")
	for id: String in ["santos", "cruz", "vidal"]:
		SharedWorld.order(patients, "freed", [id, 1])
	await ask("player.global_position = Vector3(1, 0.05, -1)")
	player.global_position = Vector3(0, 0.05, -1)
	level.get_node("Lobby/Doors/MainDoors")._open()
	await ask("level.get_node(\"Lobby/Doors/MainDoors\")._open()")
	await _wait(2.5)
	await _bring("santos", true)
	check(not exterior.hunted, "not yet")
	await ask("player.global_position = Vector3(-5.0, 0.05, -5)")
	await until(func() -> bool: return exterior.hunted, 4.0)
	check(exterior.hunted and await _there("level.get_node(\"Exterior\").hunted and level.get_node(\"Jose\").loose"), "the friend goes in, and he breaks in for both")
	await _wait(0.5)
	var there: Vector3 = await ask("return level.get_node(\"Jose\").global_position")
	check(not jose.away and there.distance_to(jose.global_position) < 3.0 and there.x > 3.0, "he is at the same place there: %s" % there)
	var one := patients.of("cruz")
	player.global_position = Vector3(-5.8, 0.05, one.lobby_at.z)
	one.interact(player)
	await _wait(0.5)
	check(one.state == Patient.State.FOLLOWING, "he leads the next one")
	Rescue.it.fall("down")
	await _wait(0.6)
	check(await ask("return \"Take\" in level.get_node(\"Patients\").of(\"cruz\").get_prompt(player)"), "he is struck down, and the friend can take over")
	await ask("Rescue.it.fall(\"down\")")
	await until(func() -> bool: return not exterior.hunted, 45.0)
	await _wait(1.0)
	check(not exterior.hunted and Rescue.it.state == Rescue.State.UP, "with both down it begins again")
	check(player.global_position.z > 2.0 and player.global_position.z < 6.0 and not player.frozen, "he stands outside the doors: %s" % player.global_position)
	for i in 30:
		if not await ask("return level.get_node(\"Exterior\").hunted or player.frozen"):
			break
		await _wait(0.2)
	await _wait(0.5)
	var mate: Vector3 = await ask("return player.global_position")
	check(mate.z > 2.0 and mate.z < 6.0 and mate.distance_to(player.global_position) > 0.5, "the friend beside him: %s" % mate)
	check(jose.away and await ask("return level.get_node(\"Jose\").away"), "and he is gone")
	check(patients.of("santos").state == Patient.State.ABOARD and one.state == Patient.State.WAITING and await ask("var p = level.get_node(\"Patients\")\nreturn p.of(\"santos\").state == Patient.State.ABOARD and p.of(\"cruz\").state == Patient.State.WAITING"), "one is in, the other waits in the lobby again")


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


## In the chooser: 0 Waipu, 1 Craben, 2 Bagakay.
func _choose_map(which: int) -> void:
	await _tap("ChangeMap")
	await _wait(0.2)
	await _tap_node(current_scene.get_node("%MapPanel").cards[which])
	await _wait(0.2)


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
	var why := net.host(load("res://maps/waipu_hospital.tres"), online)
	await until(func() -> bool: return net.phase == Network.Phase.LOBBY)
	check(why == "" and net.phase == Network.Phase.LOBBY, "hosting works %s" % why)


func _call_friend(task: String) -> void:
	var out := OS.get_user_data_dir().path_join("friend_%d_%d.txt" % [OS.get_process_id(), _friends.size()])
	var line := "'%s' --headless --path '%s' -s %s -- %s %d %s '%s' > '%s' 2>&1" % [
			OS.get_executable_path(), ProjectSettings.globalize_path("res://"), FRIEND, task, Network.port, net.code if net.code else "-", out, out]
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
		if FileAccess.file_exists(_friends[number].out + ".ask"):
			DirAccess.remove_absolute(_friends[number].out + ".ask")
	_friends.clear()


func until(done: Callable, seconds := 20.0) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while not done.call() and Time.get_ticks_msec() < end:
		await process_frame


func _wait(seconds: float) -> void:
	if seconds > 0.15 and seconds < 1.3:
		seconds += slow
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		await process_frame


func check(passed: bool, what: String) -> void:
	print("ok    " if passed else "FAIL  ", what)
	if not passed:
		failures += 1


# ---------------------------------------------------------------- what hunts, and going down

const KEEPS := "return SharedHunters.it.is_mine(level.get_node(\"%s\"))"


## Is it kept over there now, and only there?
func _kept_there(path: String, there: bool, text: String) -> void:
	var hunter: Hunter = level.get_node(path)
	var theirs: Variant = null
	for i in 40:
		theirs = await ask(KEEPS % path)
		if theirs == there and SharedHunters.it.is_mine(hunter) != there:
			break
		await _wait(0.1)
	check(theirs == there and SharedHunters.it.is_mine(hunter) != there and hunter.puppet == there, text)


## In m, between what is here and what is there.
func _apart(path: String) -> float:
	return (await ask("return level.get_node(\"%s\").global_position" % path)).distance_to((level.get_node(path) as Node3D).global_position)


func _test_hunters() -> void:
	Settings.change("difficulty", "hard")
	await _go_in()
	check(await ask("return Difficulty.now()") == "hard" and Difficulty.now() == "hard", "the host's difficulty counts for everybody")
	Settings.change("difficulty", "easy")
	check(Difficulty.now() == "hard", "and it stays until the match is over")
	Settings.change("difficulty", "normal")
	net.difficulty = "normal"
	await ask("Network.it.difficulty = \"normal\"")
	var jose: Jose = level.get_node("Jose")
	await _all_day(1)
	check(SharedHunters.it.is_mine(jose) and not jose.puppet and jose.visible, "Dr. Jose is in the hospital, and the host keeps him")
	await _kept_there("Jose", false, "the friend only shows him")
	await _wait(1.0)
	check(await _apart("Jose") < 1.2, "in the same place")

	# Heard there, he looks here.
	jose.reset()
	player.global_position = Vector3(-30, 0.05, -14)
	var at := jose.global_position
	await ask("player.global_position = Vector3(%.2f, 0.05, %.2f)\nlevel.get_node(\"Jose\").hear(player.global_position, 30.0)" % [at.x - 1.0, at.z])
	await until(func() -> bool: return jose.state != Hunter.State.PATROL or jose.puppet, 4.0)
	check(jose.state != Hunter.State.PATROL or jose.puppet, "a sound that only the friend's phone knows of reaches him")

	# Seen there, he hunts there.
	jose.reset()
	jose.global_position = Vector3(20, 0.0, -9)
	jose.rotation.y = PI / 2.0
	await ask("player.global_position = Vector3(14.5, 0.05, -9)\nplayer.flashlight.visible = true")
	await _kept_there("Jose", true, "he sees the friend, and moves over to his phone")
	await until(func() -> bool: return jose.state in [Hunter.State.HUNT, Hunter.State.SWING], 6.0)
	check(jose.state in [Hunter.State.HUNT, Hunter.State.SWING], "this phone shows him hunt")
	check(jose.threat() < 1.0, "which is less to fear here")
	var mate: Teammate = level.get_node("Team").mates.values()[0]
	await until(func() -> bool: return mate.is_down(), 20.0)
	check(mate.is_down() and await ask("return Rescue.it.state") == Rescue.State.DOWN, "he catches the friend, who goes down")
	check(await ask("return Rescue.it.left") > 30.0, "and bleeds for 45 s")
	check("Dr. Jose has cut you down" in await ask("return player.hud._message.text"), "and reads who did it")

	# The nurse.
	var nurse: NightNurse = level.get_node("Nurse")
	player.global_position = Vector3(30, 4.05, -14.8)
	player.flashlight.visible = false
	await _wait(0.6)
	check(nurse.awake and await ask("return level.get_node(\"Nurse\").awake"), "one of them in the ward wakes the nurse for both")
	player.global_position = Vector3(0, 0.05, -20)
	await _wait(2.0)
	check(await _apart("Nurse") < 0.8, "the friend sees the nurse where she is")
	nurse.sleep(true)
	await _agree("Nurse", "asleep", true, "asleep for both")
	nurse.sleep(false)
	await _agree("Nurse", "asleep", false, "awake for both")


## What lies there is there once, what one throws the others see, and a stab of the friend's lands on whichever phone has it.
func _test_fight() -> void:
	await _go_in()
	var things: LooseThings = level.get_node("Things")
	var jose: Jose = level.get_node("Jose")
	await _all_day(1)
	jose.set_physics_process(false)
	var all := things.lying.size()
	check(await ask("return LooseThings.it.lying.size()") == all, "the same %d things lie there for both" % all)
	await ask("var things = LooseThings.it\nthings.lying[\"p4\"].interact(player)")
	await until(func() -> bool: return not things.lying.has("p4"), 4.0)
	check(not things.lying.has("p4") and player.fight.belt.is_empty(), "what the friend takes is gone here")
	check(await _there("player.fight.count(\"bottle\") == 1"), "and hangs on his belt")

	things.lying["p2"].interact(player)
	await _wait(0.5)
	check(player.fight.count("pipe") == 1 and await ask("return LooseThings.it.lying.has(\"p2\")") == false, "and the other way round")
	player.global_position = Vector3(12, 0.05, -9)
	player.rotation.y = PI / 2.0
	things.throw("pipe", 7, Vector3(12, 1.6, -9), Vector3(-5, 1, 0))
	await until(func() -> bool: return things.lying.has("1_1"), 6.0)
	check(things.lying.has("1_1"), "a thrown pipe lies here")
	await until(func() -> bool: return true, 1.0)
	await _wait(1.0)
	var here: Vector3 = things.lying["1_1"].global_position
	check(here.distance_to(await ask("return LooseThings.it.lying[\"1_1\"].global_position")) < 0.01, "and at the same place there")

	# It is on this phone, and the friend stabs it.
	jose.set_physics_process(true)
	player.global_position = Vector3(-30, 0.05, -14)
	jose.reset()
	jose.global_position = Vector3(12, 0.0, -9)
	jose._enter(Hunter.State.LISTEN)
	await _wait(0.6)
	await ask("var jose = level.get_node(\"Jose\")\njose.hurt(2.0, player.global_position)")
	await until(func() -> bool: return jose.state == Hunter.State.HURT or jose.puppet, 4.0)
	check(jose.state == Hunter.State.HURT and jose.wounds > 1.0 or jose.puppet, "the friend's stab staggers it on this phone")
	await _agree("Jose", "state", Hunter.State.HURT, "and he sees it stagger")
	await ask("var jose = level.get_node(\"Jose\")\njose.hurt(9.0, player.global_position)")
	await until(func() -> bool: return jose.state == Hunter.State.FLEE, 4.0)
	check(jose.state == Hunter.State.FLEE, "and enough of them drive it off")

	# A pair of doors.
	var doors: DoubleDoor = level.get_node("Hallway/Doors/FireDoors")
	jose.sleep(true) if jose.has_method("sleep") else null
	doors.interact(player)
	await _agree("Hallway/Doors/FireDoors", "is_open", true, "open for both")
	await _wait(1.6)
	await ask("var doors = level.get_node(\"Hallway/Doors/FireDoors\")\nplayer.global_position = doors.to_global(Vector3(0, 0.05, 2.2))\ndoors.interact(player)")
	await until(func() -> bool: return not doors.is_open, 4.0)
	check(not doors.is_open, "the friend shuts them")
	await _wait(1.2)
	check((doors.get_node("Occluder") as Node3D).visible and doors.was_opened, "for both, and not locked")


func _test_stalker() -> void:
	await _go_in()
	var stalker: Stalker = level.get_node("Stalker")
	var menace: MenaceDirector = level.get_node("Stalker/Director")
	menace.lies = 0.0
	await ask("level.get_node(\"Stalker/Director\").lies = 0.0\nplayer.global_position = Vector3(-14, 8.05, -9)")
	await _kept_there("Stalker", true, "it goes to the phone of whoever is on the third floor")
	await ask("level.get_node(\"Stalker\").put(level.get_node(\"Stalker\").patrol[0], 1)")
	await _agree("Stalker", "on", Stalker.On.FLOOR, "it comes out for both")
	await _wait(1.0)
	check(await _apart("Stalker") < 1.5, "in the same place")
	var there: Transform3D = await ask("return level.get_node(\"Stalker/Model\").global_transform")
	var here: Transform3D = level.get_node("Stalker/Model").global_transform
	check(here.origin.distance_to(there.origin) < 1.5 and here.basis.y.dot(there.basis.y) > 0.8, "the same way up")
	# In the chapel, where it does not come.
	player.global_position = Vector3(-26, 8.05, -7)
	await ask("var s = level.get_node(\"Stalker\")\ns.put(s.patrol[0], 1, true)\ns.stays_up = true")
	await _agree("Stalker", "on", Stalker.On.CEILING, "and hangs from the ceiling for both")
	await _wait(0.4)
	check((level.get_node("Stalker/Model") as Node3D).global_basis.y.y < -0.5, "head down here too")
	await _agree("Stalker/Director", "part", MenaceDirector.Part.RETREAT, "both know what it is up to")
	await ask("var s = level.get_node(\"Stalker\")\ns.lie_in_wait(level.get_node(\"Stalker/Director\").walls[0])")
	await _agree("Stalker", "on", Stalker.On.FLAT, "it lies on a wall for both")
	await _wait(0.4)
	check((level.get_node("Stalker/Patch") as Node3D).visible and (level.get_node("Stalker/Patch") as Node3D).global_position.distance_to(await ask("return level.get_node(\"Stalker/Patch\").global_position")) < 0.05, "the same patch")
	# This one walks up to it.
	player.global_position = stalker._foot + stalker._normal * 2.5
	await ask("player.global_position = Vector3(0, 8.05, -9)")
	await _kept_there("Stalker", false, "it turns to whoever stands before it")
	check(stalker.on != Stalker.On.GONE, "still there")
	var pews: PewBarricade = level.get_node("Chapel").find_children("*", "PewBarricade", true, false)[0]
	for i in 3:
		pews.hit()
	await _agree(str(level.get_path_to(pews)), "blows", 3, "the pews splinter for both")


func _friend_falls() -> void:
	await ask("player.global_position = Vector3(0, 0.05, -6)\nRescue.it.fall(\"Test\")")
	await until(func() -> bool: return level.get_node("Team").mates.values()[0].is_down(), 4.0)


func _test_rescue() -> void:
	await _go_in()
	_no_hunters()
	var mate: Teammate = level.get_node("Team").mates.values()[0]
	await _friend_falls()
	check(mate.is_down() and not mate.is_out(), "the friend lies there")
	await _wait(0.8)
	check(await ask("return player.is_down() and player.is_away() and player.head.position.y < 1.0"), "he sees it from the floor, and nothing hunts him")
	player.global_position = Vector3(0, 0.05, -2)
	await _wait(0.2)
	check(Rescue.it.somebody_down() == null, "too far off to help")
	player.global_position = Vector3(0.6, 0.05, -5)
	await _wait(0.3)
	check(Rescue.it.somebody_down() == mate and level.get_node("Player/Hud")._prompt_text.text == "HOLD: HELP PEDRO UP", "beside him he can")

	Input.action_press("interact")
	await until(func() -> bool: return Rescue.it.patient != null, 2.0)
	await _wait(0.5)
	check(player.frozen and not player.is_away(), "he kneels, and can be caught meanwhile")
	var left: float = await ask("return Rescue.it.left")
	await _wait(0.6)
	check(is_equal_approx(left, await ask("return Rescue.it.left")), "the clock stands still")
	Input.action_release("interact")
	await until(func() -> bool: return Rescue.it.patient == null, 2.0)
	check(not player.frozen and Rescue.it.held == 0.0, "letting go starts over")
	await _wait(0.6)
	check(await ask("return Rescue.it.left") < left, "and it runs again")
	Input.action_press("interact")
	await until(func() -> bool: return not mate.is_down(), 9.0)
	Input.action_release("interact")
	check(not mate.is_down() and not player.frozen, "up again")
	await _wait(0.8)
	check(await ask("return not player.frozen and player.head.position.y > 1.5"), "he stands and can walk")
	check(await ask("return player.hud._message.text") == "Lukas helped you up.", "and knows who it was")

	# Both.
	await _friend_falls()
	Rescue.it.fall("Test")
	await until(func() -> bool: return (player.hud.get_node("Black") as Control).visible, 4.0)
	check((player.hud.get_node("Black") as Control).visible, "with nobody left standing it goes black")
	await until(func() -> bool: return Rescue.it.state == Rescue.State.UP, 8.0)
	await _wait(2.5)
	var start: Vector3 = level.get("_start").origin
	check(player.global_position.distance_to(start) < 2.0 and (await ask("return player.global_position")).distance_to(start) < 2.5, "and both wake at the ambulance doors")
	check(not player.frozen and await ask("return not player.frozen and Rescue.it.state == 0"), "on their feet")


func _test_lantern() -> void:
	await _go_in()
	_no_hunters()
	var mate: Teammate = level.get_node("Team").mates.values()[0]
	await _friend_falls()
	await ask("Rescue.it.left = 0.2")
	await until(func() -> bool: return mate.is_out(), 5.0)
	check(mate.is_out(), "after 45 s the friend is out")
	player.global_position = Vector3(3, 0.05, -6)
	await _wait(0.6)
	check((await ask("return player.global_position")).distance_to(player.global_position) < 0.5, "he watches over the shoulder")
	check(not mate.visible, "and nobody sees him")
	check(Rescue.it.somebody_down() == null, "nor can he be helped")
	var lantern: Lantern
	for one: Lantern in level.find_children("*", "Lantern", true, false):
		if one.save_name and one.lit:
			lantern = one
	player.global_position = lantern.global_position + Vector3(0.0, 0.1, 0.9)
	await until(func() -> bool: return Rescue.it.lantern.size() > 0, 3.0)
	check(Rescue.it.lantern.get("name") == lantern.save_name, "this one comes to a lantern: %s" % lantern.save_name)
	await until(func() -> bool: return not mate.is_down(), 4.0)
	await _wait(0.5)
	check(not mate.is_down() and mate.global_position.distance_to(player.global_position) < 2.5, "and the friend is back beside it")
	check(await ask("return not player.frozen and player.body.visible and player.view == 0"), "with his own eyes")
	await _friend_falls()
	Rescue.it.fall("Test")
	await until(func() -> bool: return (player.hud.get_node("Black") as Control).visible, 4.0)
	player.global_position = Vector3(0, 0.05, -6)
	await until(func() -> bool: return Rescue.it.state == Rescue.State.UP, 8.0)
	check(player.global_position.distance_to(lantern.global_position) < 2.5, "all down, they wake at that lantern")


func _no_hunters() -> void:
	for one: Hunter in SharedHunters.it.hunters:
		one.sleep(true)


func _test_overlay() -> void:
	await _go_in()
	_no_hunters()
	var mate: Teammate = level.get_node("Team").mates.values()[0]
	var touch: TouchControls = player.hud.touch
	var squad: SquadHud = player.hud.squad
	touch.switch_on(true)
	await ask("player.global_position = Vector3(14.5, 0.05, -9.2)")
	player.global_position = Vector3(20.5, 0.05, -9)
	player.rotation.y = PI / 2.0
	await _wait(0.6)
	check(SquadHud.says(mate) == "HALLWAY", "his row says where he is: %s" % SquadHud.says(mate))

	# Every finger finds its button, on narrow and wide phones.
	for shape: Vector2i in [Vector2i(960, 720), Vector2i(1280, 720), Vector2i(1600, 720)]:
		root.content_scale_size = shape
		root.size = shape
		await process_frame
		await process_frame
		var taken := [touch.pause_rect(), Rect2(touch.stick_home() - Vector2.ONE * TouchControls.RING, Vector2.ONE * 2.0 * TouchControls.RING)]
		for button: String in touch.buttons:
			taken.append(Rect2(touch.button_position(button) - Vector2.ONE * TouchControls.TOUCH / 2.0, Vector2.ONE * TouchControls.TOUCH))
		taken.append_array([squad.row_rect(0), squad.row_rect(1)])
		var apart := true
		for i in taken.size():
			for k in range(i + 1, taken.size()):
				if taken[i].get_center().distance_to(taken[k].get_center()) < TouchControls.TOUCH and taken[i].intersects(taken[k]) and i < 7 and k < 7:
					apart = false
		check(apart and not taken[-1].intersects(taken[1]) and taken[-1].end.y < shape.y - 144 - 138, "PING is there and nothing overlaps at %d x %d" % [shape.x, shape.y])

	# One tap, and two.
	var at := touch.button_position(TouchControls.PING)
	_tap_at(at)
	await until(func() -> bool: return Pings.it.marks.size() == 1, 3.0)
	var mine: int = net.my_id()
	check(Pings.it.marks.has(mine) and not Pings.it.marks[mine].threat, "PING marks what he looks at: %s" % Pings.it.marks.get(mine, {}))
	await _there("Pings.it.marks.has(%d)" % mine)
	var there: Dictionary = await ask("return Pings.it.marks")
	check(there.has(mine) and there[mine].at.distance_to(Pings.it.marks[mine].at) < 0.01, "and the friend sees it")
	await _wait(0.7)
	_tap_at(at)
	await _wait(0.08)
	_tap_at(at)
	await until(func() -> bool: return Pings.it.marks[mine].threat, 2.0)
	check(Pings.it.marks[mine].threat, "a second tap at once makes it a threat")
	await _wait(0.2)
	check(await ask("return Pings.it.marks[%d].threat" % mine), "for him too")
	await until(func() -> bool: return Pings.it.marks.is_empty(), 7.5)
	check(Pings.it.marks.is_empty(), "after 6 s it is gone")

	await ask("Rescue.it.fall(\"Test\")")
	await until(func() -> bool: return mate.is_down(), 3.0)
	check(SquadHud.says(mate).begins_with("BLEEDING OUT (4"), "down, his row counts: %s" % SquadHud.says(mate))
	touch.switch_on(false)


## The nurse on the stairs is after whoever saws, on his phone.
func _test_descent() -> void:
	await _go_in()
	var nurse: NightNurse = level.get_node("Nurse")
	var doors: FrontDoors = level.get_node("Lobby/Doors/MainDoors")
	level.get_node("Jose").sleep(true)
	level.get_node("Stalker").sleep(true)
	for id: String in ["santos", "cruz", "vidal"]:
		SharedWorld.order(level.get_node("Patients"), "freed", [id, 1])
	player.global_position = Vector3(-5.5, 0.05, -6)
	await ask("player.items.append(BoneSaw.FULL)\nplayer.global_position = Vector3(0, 0.05, -1.0)")
	await _wait(0.5)
	await ask("var d = level.get_node(\"Lobby/Doors/MainDoors\")\nd.grow()\nd.soothe(true)\nlevel.get_node(\"Radiology/Console/Tuner\").sounding = 60.0")
	await _wait(4.0)
	await ask("var d = level.get_node(\"Lobby/Doors/MainDoors\")\nInput.action_press(\"interact\")\nd.interact(player)\nd.used = 17.7")
	await until(func() -> bool: return nurse.coming, 8.0)
	check(nurse.coming and nurse.walks and doors.other_saws, "the friend saws, and here the nurse comes down the stairs")
	await _kept_there("Nurse", true, "his phone has it")
	await _wait(1.5)
	check(await _apart("Nurse") < 0.6, "both see it at the same step")
	await ask("Input.action_release(\"interact\")")
	await _wait(0.8)
	var stood := nurse.global_position
	await _wait(0.6)
	check(not nurse.walks and nurse.global_position.distance_to(stood) < 0.02, "with the saw quiet it stands still here too")
	await ask("var n = level.get_node(\"Nurse\")\nn._come = n._way.get_baked_length()\nn._in_lane = 3.0\nn.global_position = n._lane\nn.walks = true\nInput.action_press(\"interact\")\nlevel.get_node(\"Lobby/Doors/MainDoors\").interact(player)")
	var mate: Teammate = level.get_node("Team").mates.values()[0]
	await until(func() -> bool: return mate.is_down(), 8.0)
	check(mate.is_down(), "it takes the friend")
	await _wait(0.6)
	check(nurse.coming and nurse.global_position.y > 1.5, "and starts again from the top, for whoever saws next")


func _test_morgue() -> void:
	await _go_in()
	_no_hunters()
	var morgue: Morgue = level.get_node("Morgue")
	player.global_position = Vector3(33, -3.95, -4)
	await ask("player.global_position = Vector3(36, -3.95, -8)\nlevel.get_node(\"Morgue/StairKey\").interact(player)")
	await _agree("Morgue", "dark", true, "the tubes die for both when the friend takes the key")
	check(player.items.has("key_stair"), "the key is for both")
	await _wait(2.6)
	check(morgue.visitor.state == MorgueVisitor.State.AWAY and await ask("return level.get_node(\"Morgue/Visitor\").state") != MorgueVisitor.State.AWAY, "somebody comes, but only for whoever took it")
	check(morgue.visitor.global_position.distance_to(MorgueVisitor.COMES_FROM) > 0.4 and morgue.visitor.threat() == 0.0, "this one only hears the feet")
	var mate: Teammate = level.get_node("Team").mates.values()[0]
	await until(func() -> bool: return mate.is_down(), 15.0)
	check(mate.is_down(), "not hidden, the friend goes down")


## Three phones: what one guest does reaches the other through the host.
func _test_trio() -> void:
	await _go_in(2)
	level.get_node("Nurse").sleep(true)
	level.get_node("Stalker").sleep(true)
	var jose: Jose = level.get_node("Jose")
	await _all_day(2)
	player.global_position = Vector3(-5.5, 0.05, -6)
	await ask("player.global_position = Vector3(-5.0, 0.05, -4)", 1)
	await ask("player.global_position = Vector3(-6.0, 0.05, -4)", 0)
	# He may have found somebody already.
	await _wait(0.5)
	SharedHunters.it.take(jose)
	await until(func() -> bool: return not jose.puppet, 4.0)
	jose.reset()
	jose.global_position = Vector3(20, 0.0, -9)
	jose.rotation.y = PI / 2.0
	await _wait(0.4)
	await ask("player.global_position = Vector3(14.5, 0.05, -9)\nplayer.flashlight.visible = true", 0)
	SharedHunters.it.wants(0, SharedHunters.it.turns[0], int(await ask("return Network.it.my_id()", 1)), 1.0)
	check(not jose.puppet or await ask(KEEPS % "Jose", 0), "whoever saw him somewhere else a moment ago does not get him")
	await _kept_there("Jose", true, "he is after the first friend")
	check(not await ask(KEEPS % "Jose", 1), "and not on the second friend's phone")
	await _wait(0.6)
	var there: Vector3 = await ask("return level.get_node(\"Jose\").global_position", 1)
	check(there.distance_to(jose.global_position) < 2.0, "which shows him in the same place as this one")
	var mates := func() -> int: return level.get_node("Team").mates.values().filter(func(one: Teammate) -> bool: return one.is_down()).size()
	await until(func() -> bool: return mates.call() == 1, 20.0)
	check(mates.call() == 1, "he catches the first")
	check(await _there("Team.others().filter(func(one): return one.is_down()).size() == 1", 1), "the second friend sees that too")

	# A guest helps a guest.
	jose.sleep(true)
	await ask("var where = Team.others().filter(func(one): return one.is_down())[0].global_position\nplayer.global_position = where + Vector3(0.7, 0.1, 0)", 1)
	await _wait(0.4)
	await ask("Input.action_press(\"interact\")", 1)
	await until(func() -> bool: return mates.call() == 0, 8.0)
	await ask("Input.action_release(\"interact\")", 1)
	check(mates.call() == 0, "and helps him up")

	# One leaves, with something on his phone. The other two are far away from it.
	var third: int = await ask("return Network.it.my_id()", 1)
	await ask("player.global_position = Vector3(-30, 0.05, -14)", 0)
	player.global_position = Vector3(-30, 0.05, -12)
	jose.sleep(false)
	await _wait(3.2)
	for i in 10:
		if SharedHunters.it.keepers[0] != third:
			await ask("SharedHunters.it.take(level.get_node(\"Jose\"))", 1)
			await _wait(0.4)
	check(SharedHunters.it.keepers[0] == third and jose.puppet, "then the second friend has him")
	Network.comes_back[Network.Phase.MATCH] = 5000
	OS.kill(_friends[1].pid)
	_friends[1].dead = true
	# The host has him then, or already the other friend, if he sees that one.
	await until(func() -> bool: return GameSession.players.size() == 2 and SharedHunters.it.keepers[0] != third, 16.0)
	check(GameSession.players.size() == 2 and SharedHunters.it.keepers[0] != third, "whoever leaves gives Dr. Jose back to the host")


# ---------------------------------------------------------------- the microphone

const SPEAK := """var spoken = load("res://tests/spoken.gd").new("res://assets/characters/pedro/sounds/line_%d.wav", %f)
level.set_meta("spoken", spoken)
Microphone.instead = spoken.hears
if Network.it.voice.mic == Voice.Mic.OFF:
	Network.it.voice.switch()
return [Network.it.my_id(), spoken.began, Network.it.voice.mic]"""
## Lets a phone listen to one of the others, without the game around it.
const LISTEN := """var ear = AudioEffectCapture.new()
ear.buffer_length = 12.0
AudioServer.add_bus()
AudioServer.set_bus_name(AudioServer.bus_count - 1, "Ear")
AudioServer.add_bus_effect(AudioServer.bus_count - 1, ear)
Network.it.voice.hear(%d, PackedByteArray([Voice.Says.OFF]))
Network.it.voice._friends[%d].bus = "Ear"
level.set_meta("ear", ear)
level.set_meta("since", Time.get_unix_time_from_system())
ear.clear_buffer()"""
## [how well it goes together with what was said, and how much later it came]
const HEARD := """var ear = level.get_meta("ear")
var Spoken = load("res://tests/spoken.gd")
var frames = ear.get_buffer(ear.get_frames_available())
var said = Spoken.new("res://assets/characters/pedro/sounds/line_%d.wav", %f)
var same = Spoken.same(said.samples, Spoken.as_samples(frames), 6.0)
return [same[0], level.get_meta("since") + same[1] - (%f - %f)]"""


## Runs the same here as `ask()` runs there.
func _do(body: String) -> Variant:
	var script := GDScript.new()
	script.source_code = "func run(level: Node) -> Variant:\n\t%s\n\treturn null" % body.replace("\n", "\n\t")
	script.reload()
	return script.new().run(level)


## A friend speaks. The host hears him, and the third one does too, although two guests never talk directly.
func _test_voice() -> void:
	await _go_in(2)
	_no_hunters()
	var voice := net.voice
	var friend: int = await ask("return Network.it.my_id()")
	check(not voice.is_open(friend) and voice.mic == Voice.Mic.OFF, "every microphone is off")
	_do(LISTEN % [friend, friend])
	await ask(LISTEN % [friend, friend], 1)
	var spoken: Array = await ask(SPEAK % [3, 2.5])
	check(spoken[2] == Voice.Mic.ON, "a friend switches his on")
	await until(func() -> bool: return voice.is_open(friend), 3.0)
	check(voice.is_open(friend) and not voice.speaks(friend), "the host sees that, and that he is silent")
	await until(func() -> bool: return voice.speaks(friend), 5.0)
	check(voice.speaks(friend) and voice.a_friend_speaks(), "and that he speaks")
	check(await _there("Network.it.voice.speaks(%d)" % friend, 1), "the third one sees it too")
	await _wait(5.0)
	check(voice.is_open(friend) and not voice.speaks(friend), "then he is silent again")
	var heard: Array = _do(HEARD % [3, 2.5, spoken[1], 2.5])
	check(heard[0] > 0.9 and heard[1] < 0.6 + slow, "the host has heard what he said: %.0f %% the same, %.2f s later" % [heard[0] * 100, heard[1]])
	heard = await ask(HEARD % [3, 2.5, spoken[1], 2.5], 1)
	check(heard[0] > 0.9 and heard[1] < 0.6 + slow * 2, "and so has the third one: %.0f %%, %.2f s later" % [heard[0] * 100, heard[1]])

	# Both at once, like people do.
	_do(SPEAK % [4, 0.5])
	await ask(SPEAK % [1, 0.0])
	await until(func() -> bool: return voice.speaks(friend) and voice.speaks(net.my_id()), 4.0)
	check(voice.speaks(friend) and voice.speaks(net.my_id()), "the host can talk at the same time")
	check(await _there("Network.it.voice.speaks(1)", 1), "and is heard")

	await ask("Network.it.voice.switch()")
	await until(func() -> bool: return not voice.is_open(friend), 1.5)
	check(not voice.is_open(friend), "off: the host sees it at once")
	check(voice.is_open(net.my_id()), "and his own stays on")

	# Whoever leaves is not heard any more.
	await ask("Network.it.voice.switch()")
	await until(func() -> bool: return voice.is_open(friend), 3.0)
	await ask("Network.it.leave()")
	await until(func() -> bool: return not voice.is_open(friend) and GameSession.players.size() == 2, 12.0)
	check(not voice.is_open(friend) and not voice._friends.has(friend), "he leaves, and nothing of him is left")
	net.leave()
	check(voice.mic == Voice.Mic.OFF, "and outside a room the own one is off")
	Microphone.instead = Callable()


# ---------------------------------------------------------------- the quarantine shift

const HAUL := "var h: Haul = level.get_node(\"Shift/WayOut/%s\")\n"


func _number(way_out: String) -> int:
	for number in range(100000, 101000):
		if ShiftRoll.new(number).way_out == way_out:
			return number
	return 0


func _shift() -> ShiftDirector:
	return level.get_node("Shift")


func _here(body: String) -> Variant:
	return await ask("var s: ShiftDirector = level.get_node(\"Shift\")\n" + body)


func _test_shift() -> void:
	await _go_in(1, -1)
	_no_hunters()
	var shift := _shift()
	check(net.shift >= 100000 and net.shift <= 999999 and await ask("return Network.it.shift") == net.shift, "both have shift %d" % net.shift)
	check(await _here("return [s.roll.chained, s.roll.hidden, s.roll.way_out, s.way.title]") == [shift.roll.chained, shift.roll.hidden, shift.roll.way_out, shift.way.title], "with the same chains, things and way out: %s %s" % [shift.roll.chained, shift.way.title])
	check(await _here("return s.spots.map(func(one: ShiftSpot) -> String: return one.item)") == shift.spots.map(func(one: ShiftSpot) -> String: return one.item), "and the same in every drawer")
	(level.get_node("BoilerRoom/Grid") as PowerGrid).turn_off("B1")
	var full: Array = range(shift.spots.size()).filter(func(i: int) -> bool: return shift.spots[i].item != "")
	await _here("s.spots[%d].interact(player)" % full[0])
	await until(func() -> bool: return player.items.has(shift.spots[full[0]].item), 4.0)
	check(shift.spots[full[0]].searched and player.items.count(shift.spots[full[0]].item) == 1, "what the friend finds, this one has too")
	# Both reach for the same thing.
	await _here("s.spots[%d].interact.call_deferred(player)" % full[1])
	shift.spots[full[1]].interact(player)
	await _wait(0.8)
	var item: String = shift.spots[full[1]].item
	check(player.items.count(item) == 1 and await ask("return player.items.count(\"%s\")" % item) == 1, "two at one drawer: it is there once")
	shift.spots[full[2]].interact(player)
	shift.spots[full[3]].interact(player)
	await _wait(0.6)
	check(await _here("return s.found().size() == 4 and s.next_step().goal.contains(\"lock box\")"), "the friend's goal line knows that all are found")
	# If both put in the same thing at the same moment, one of the two hands stays empty.
	for i in 4:
		if not shift.way.lock.is_full():
			shift.way.lock.interact(player)
			await _here("s.way.lock.interact(player)")
			await _wait(0.5)
	check(shift.way.lock.is_full() and player.items.is_empty() and await _here("return s.way.lock.is_full() and player.items.is_empty()"), "they fill the lock box together")


func _test_ambulance() -> void:
	await _go_in(1, _number("ambulance"))
	_no_hunters()
	var shift := _shift()
	var way: ExitAmbulance = shift.way
	var mate: Teammate = level.get_node("Team").mates.values()[0]
	check(await ask(HAUL % "CarBattery" + "return h.global_position") == way.battery.global_position and await ask(HAUL % "FuelCan" + "return h.global_position") == way.fuel.global_position, "battery and fuel stand in the same places")
	await ask("player.global_position = Vector3(1, 0.05, -7)\n" + HAUL % "CarBattery" + "h.interact(player)")
	await _wait(0.8)
	check(way.battery.state == Haul.State.CARRIED and player.hauling == null and way.battery.global_position.distance_to(mate.global_position) < 1.4 and await ask("return player.hauling != null"), "the friend carries the battery, for all to see")
	way.battery.interact(player)
	check(player.hauling == null, "nobody takes it from his arms")
	await ask("Rescue.it.fall(\"Test\")")
	await until(func() -> bool: return way.battery.state == Haul.State.LIES, 3.0)
	check(way.battery.state == Haul.State.LIES and way.battery.global_position.distance_to(Vector3(1, 0, -7)) < 1.6 and await _there("player.hauling == null"), "he goes down, and it lies beside him")
	await ask(HAUL % "FuelCan" + "h.interact.call_deferred(player)")
	Rescue.it.fall("Test")
	await until(func() -> bool: return Rescue.it.state == Rescue.State.UP, 9.0)
	await _wait(2.0)
	# Both lift the can at once: the host says who has it.
	await ask(HAUL % "FuelCan" + "h.interact.call_deferred(player)")
	way.fuel.interact(player)
	await _wait(0.8)
	check(int(player.hauling == way.fuel) + int(await ask("return player.hauling != null")) == 1, "two lift one can: one of them has it")
	if player.hauling:
		SharedWorld.order(way.fuel, "send_down")
	else:
		await ask("SharedWorld.order(player.hauling, \"send_down\")")
	await _wait(2.6)
	check(way.fuel.global_position.y == -4.0 and await ask(HAUL % "FuelCan" + "return h.global_position") == way.fuel.global_position, "down the chute it lands in the same place")
	var car: Node3D = level.get_node("Yard/Ambulance")
	for one: Haul in [way.battery, way.fuel]:
		one.interact(player)
		await until(func() -> bool: return player.hauling == one, 2.0)
		(car.get_node("ShiftHood" if one == way.battery else "ShiftFiller") as ShiftHandle).does.call(player)
		await _wait(0.3)
	check(way.battery.state == Haul.State.FITTED and player.hauling == null and await ask(HAUL % "FuelCan" + "return h.state == Haul.State.FITTED"), "battery and fuel are in, for both")
	for item in ShiftRoll.ITEMS:
		SharedWorld.order(way.lock, "feed", [item, 1])
	await _wait(0.3)
	(level.get_node("Emergency/ShiftGateLever") as ShiftHandle).does.call(player)
	await _wait(0.4)
	check(way.gate_open and await _here("return s.way.gate_open and not level.get_node(\"Yard/Shut/Leaves\").visible"), "the gate is open for both")
	var door: ShiftHandle = car.get_node("ShiftDriver")
	player.global_position = car.to_global(Vector3(-2.1, 0.05, -1.9))
	check(door.refuses.call(player) == "Wait for the others.", "it does not leave without the friend")
	await ask("player.global_position = level.get_node(\"Yard/Ambulance\").to_global(Vector3(-3.5, 0.05, 0))")
	await _wait(0.5)
	check(door.refuses.call(player) == "", "now it does")
	door.does.call(player)
	await _both_out("YOU ARE OUT")


func _test_drain() -> void:
	await _go_in(1, _number("drain"))
	_no_hunters()
	var way: ExitDrain = _shift().way
	var grid: PowerGrid = level.get_node("BoilerRoom/Grid")
	grid.turn_on("B1")
	for item in ShiftRoll.ITEMS:
		SharedWorld.order(way.lock, "feed", [item, 1])
	player.global_position = Vector3(-26.9, -3.95, -11.95)
	await ask("player.global_position = Vector3(-26.6, -3.95, -12.9)")
	await _here("(level.get_node(\"BoilerRoom/ShiftPump\") as ShiftHandle).does.call(player)")
	await _wait(1.0)
	# The friend is far behind. The host tells the time every few seconds.
	await _here("s.way.pumped = -30.0")
	var there: Array = [false, -30.0]
	for i in 60:
		there = await _here("return [s.way.pumping, s.way.pumped]")
		if absf(way.pumped - there[1]) < 1.5:
			break
		await _wait(0.1)
	check(way.pumping and there[0] and absf(way.pumped - there[1]) < 1.5, "the pump runs for both, by the clock of the host: %.1f s and %.1f s" % [way.pumped, there[1]])
	way.pumped = 54.0
	await _here("s.way.pumped = 54.0")
	await _wait(1.0)
	check((level.get_node("BoilerRoom/Crawl") as VeinCrawl).front > 12.0 and Rescue.it.state == Rescue.State.UP and await ask("return Rescue.it.state == Rescue.State.UP and level.get_node(\"BoilerRoom/Crawl\").front > 12.0"), "the veins are there for both, and both stand safe by the tunnel")
	await until(func() -> bool: return way.dry, 9.0)
	await _wait(0.3)
	check(way.dry and await _here("return s.way.dry and not s.way._water.visible"), "the pit is dry for both")
	# One is left behind.
	await ask("Rescue.it.fall(\"Test\")")
	await until(func() -> bool: return level.get_node("Team").mates.values()[0].is_down(), 4.0)
	var wheel: ShiftHandle = level.get_node("BoilerRoom/ShiftTunnel")
	check(wheel.refuses.call(player) == "", "whoever lies there cannot be waited for")
	wheel.does.call(player)
	await _both_out("NOT ALL OF YOU ARE OUT")


func _test_radio() -> void:
	await _go_in(1, _number("radio"))
	_no_hunters()
	var way: ExitRadio = _shift().way
	(level.get_node("BoilerRoom/Grid") as PowerGrid).turn_on("3F")
	for item in ShiftRoll.ITEMS:
		SharedWorld.order(way.lock, "feed", [item, 1])
	await _wait(0.5)
	var drops: Array = await _here("return Array(s.way.drops) if s.way.lock.is_free() else []")
	check(drops.size() == 3 and range(3).all(func(i: int) -> bool: return absf(drops[i] - way.drops[i]) < 0.01), "both know when the signal goes: %s" % [way.drops])
	await _here("(level.get_node(\"SurgerySuite/ShiftRadio\") as ShiftHandle).does.call(player)")
	await until(func() -> bool: return way.calling, 2.0)
	for i in 3:
		way.called = way.drops[i] - 0.2
		await _here("s.way.called = %f" % (way.drops[i] - 0.2))
		await until(func() -> bool: return way.signal_lost, 3.0)
		await _wait(0.4)
		if not way.signal_lost or not await _here("return s.way.signal_lost"):
			check(false, "signal lost %d" % (i + 1))
		await _here("(level.get_node(\"ThirdFloor/ShiftAerial\") as ShiftHandle).does.call(player)")
		await _wait(0.4)
		if way.signal_lost or await _here("return s.way.signal_lost"):
			check(false, "plugged in %d" % (i + 1))
	check(way.calling and way._lost == 3, "three times the signal is lost for both, and the friend plugs it in")
	way.called = 89.5
	await _here("s.way.called = 89.5")
	await _both_out("YOU ARE OUT")


func _both_out(title: String) -> void:
	await until(func() -> bool: return not level.find_children("*", "ShiftReport", true, false).is_empty(), 5.0)
	await _there("not level.find_children(\"*\", \"ShiftReport\", true, false).is_empty()")
	var there: Variant = await ask("var r := level.find_children(\"*\", \"ShiftReport\", true, false)\nreturn r[0].lines.map(func(one: Label) -> String: return one.text) if r else []")
	var reports := level.find_children("*", "ShiftReport", true, false)
	if reports.is_empty() or not there is Array or there.size() < 5:
		check(false, "both are out: %s" % [there])
		return
	var here: Array = (reports[0] as ShiftReport).lines.map(func(one: Label) -> String: return one.text)
	var sorted: Array = here.slice(3, 5)
	var other: Array = there.slice(3, 5)
	sorted.sort()
	other.sort()
	check(here[1] == title and there[1] == title and sorted == other, "both read the same report: %s, %s" % [here[1], sorted])
	await until(func() -> bool: return net.phase == Network.Phase.OFF, 12.0)
	check(net.phase == Network.Phase.OFF, "then the match is over")
	await until(func() -> bool: return _at("MainMenu"), 40.0)
	check(_at("MainMenu") and Network.notice == "" and not "closed" in said(0), "and it leads to the menu, without a word about lost friends")


## Dr. Jose is there all the time, on every phone. When he comes and goes: _test_visits().
func _all_day(friends: int) -> void:
	for i in friends:
		await ask("level.get_node(\"Jose\").visits.stay()", i)
	(level.get_node("Jose") as Jose).visits.stay()


## Gone here is gone there, and whoever is on his floor gets him.
func _test_visits() -> void:
	await _go_in()
	var jose: Jose = level.get_node("Jose")
	const AWAY := "return level.get_node(\"Jose\").away"
	check(jose.away and await ask(AWAY), "he is away on both phones")
	player.global_position = Vector3(0, 4.05, -5)
	await ask("player.global_position = Vector3(12, 0.05, -8.5)\nplayer.rotation.y = -PI / 2\nplayer.flashlight.visible = false")
	await _kept_there("Jose", true, "nobody is on his floor here, so the friend's phone gets him")
	check(jose.away and await ask(AWAY), "and he is still away")
	await ask("var v: VisitDirector = level.get_node(\"Jose\").visits\nv._count = 1\nv._was_fright = true\nv._left = 0.05")
	await until(func() -> bool: return not jose.away, 15.0)
	check(not jose.away and (jose.get_node("Model") as Node3D).visible, "he visits the friend, and this phone shows it")
	check(await _apart("Jose") < 1.5, "in the same place")
	await ask("player.global_position = Vector3(12, 4.05, -8.5)\nlevel.get_node(\"Jose\").go_away()")
	await until(func() -> bool: return jose.away, 5.0)
	check(jose.away and not (jose.get_node("Model") as Node3D).visible and not jose.is_in_group("threats"), "gone there, gone here")
	player.global_position = Vector3(12, 0.05, -8.5)
	await _kept_there("Jose", false, "now it is his turn here")
	jose.visits._left = 30.0
	await ask("level.get_node(\"Jose\").hear(Vector3(9, 0, -9), 24.0)")
	await until(func() -> bool: return not jose.puppet and not jose.away, 8.0)
	check(not jose.away, "a wrong answer on the friend's phone brings him, too")
