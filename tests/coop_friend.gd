extends SceneTree
## A friend on another phone, for tests/coop.gd, which starts it:
##   godot --headless --path . -s tests/coop_friend.gd -- task port code
## It prints what it sees, and stays until the host is gone.

var task := ""
var code := ""
var net: Network


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	task = args[0]
	Network.port = args[1].to_int()
	RoomFinder.port = args[1].to_int() + 1
	RoomFinder.call_to = "127.0.0.1"
	Network.server = OS.get_environment("FRIEND_ROOMS" if OS.has_environment("FRIEND_ROOMS") else "ROOMS")
	trust_the_way_out()
	code = args[2]
	await process_frame
	await process_frame
	net = Network.it
	net.wants_online = _is_online()
	net.closed.connect(_on_closed)
	await call("_" + task)


func _process(_delta: float) -> bool:
	OS.delay_msec(8)
	return false


## ROOMS_CA: for the real server, from a computer whose way out to the internet has a certificate of its own.
static func trust_the_way_out() -> void:
	var certificate := X509Certificate.new()
	if OS.has_environment("ROOMS_CA") and certificate.load(OS.get_environment("ROOMS_CA")) == OK:
		OnlinePeer.trusted = TLSOptions.client(certificate)


func _is_online() -> bool:
	return OS.has_environment("ROOMS")


func say(what: String) -> void:
	print("FRIEND ", what)


func _on_closed(why: String) -> void:
	say("closed: " + why)
	if Team.it and Team.it.is_over:
		# In the ambulance already. This phone goes on alone.
		await until(func() -> bool: return at("MainMenu"), 90.0)
		say("has seen the end, and is in the menu" if at("MainMenu") else "never came to the menu")
		quit()
		return
	# From the hospital the lobby takes over.
	if inside():
		await until(func() -> bool: return at("SquadLobby"))
		say("is back in the lobby: " + current_scene.get_node("%Say").text)
	quit()


## Finds the room in the list, joins by its code, takes Pedro and gets ready.
func _join() -> void:
	# Rooms on the internet are in no list.
	if not _is_online():
		net.look_for_rooms()
		await until(func() -> bool: return net.finder.rooms.has(code) and net.finder.rooms[code].ms > 0)
		say("sees the room %s" % str(net.finder.rooms.get(code, {})))
	net.join(code)
	await net.joined
	say("is in as %s, %s" % [net.me().name, net.me().character_id])
	net.pick("lukas")
	net.pick("pedro")
	net.set_ready(true)
	await until(func() -> bool: return net.me().get("ready") == true)
	say("is ready as %s" % net.me().character_id)


## Straight into the hospital, and then does and tells what the test asks, see `ask()` in tests/coop.gd.
func _world() -> void:
	await _in_directly()
	var asked := ""
	while true:
		await process_frame
		var question := FileAccess.get_file_as_string(args(3) + ".ask") if FileAccess.file_exists(args(3) + ".ask") else ""
		if question == asked or not question.ends_with("\n#"):
			continue
		asked = question
		var script := GDScript.new()
		script.source_code = question
		script.reload()
		print("ANSWER %s: %s" % [question.get_slice("\n", 0).trim_prefix("# "), var_to_str(await script.new().run(self, current_scene))])


func _in_directly() -> void:
	# The host may be quicker than this script.
	net.called.connect(net.report_loaded, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	await _join()
	await until(func() -> bool: return net.phase == Network.Phase.MATCH, 60.0)
	change_scene_to_file(GameSession.selected_map.entry_scene_path)
	await until(func() -> bool: return inside(), 60.0)
	say("is inside")


func args(number: int) -> String:
	return OS.get_cmdline_user_args()[number]


func _late() -> void:
	await _go_in()


## Through the screens, like a player: joins from the lobby, gets ready, loads, enters and walks a little.
func _play() -> void:
	await _open_lobby()
	current_scene._look_for_rooms()
	await until(func() -> bool: return net.finder.rooms.has(code) or _is_online())
	current_scene.join_panel.chosen.emit(code)
	await net.joined
	await until(func() -> bool: return at("SquadLobby") and not current_scene.get_node("%Start").disabled)
	current_scene.get_node("%Start").pressed.emit()
	await _enter()
	await _walk()


## The host: opens a room, waits for one friend, goes in with him, and leaves again after a while.
func _host() -> void:
	await _open_lobby()
	await until(func() -> bool: return net.phase == Network.Phase.LOBBY)
	say("code " + net.code)
	await until(func() -> bool: return GameSession.players.size() == 2 and net.all_ready(), 60.0)
	current_scene.get_node("%Start").pressed.emit()
	await _enter()
	await _walk()
	await _wait(2.0)
	(current_scene.find_child("PauseMenu", true, false) as Node)._on_leave()
	await until(func() -> bool: return at("MainMenu"))
	say("left")
	quit()


func _open_lobby() -> void:
	change_scene_to_file("res://scenes/ui/squad_lobby.tscn")
	await until(func() -> bool: return at("SquadLobby"))


func _enter() -> void:
	await until(func() -> bool: return at("LoadingScreen"))
	await until(func() -> bool: return current_scene.state == LoadingScreen.State.READY, 60.0)
	say("has loaded")
	await _wait(1.0)
	net.report_loaded()
	await until(func() -> bool: return inside(), 60.0)
	say("is inside as %s, wearing %s" % [GameSession.character_id(), player().body.scene_file_path.get_file()])


func _walk() -> void:
	await _wait(1.0)
	say("starts at %.2v" % player().global_position)
	player().head.rotation.x = 0.4
	Input.action_press("move_forward")
	await _wait(1.2)
	Input.action_release("move_forward")
	Input.action_press("crouch")
	await _wait(0.2)
	Input.action_release("crouch")
	player().flashlight.visible = not player().flashlight.visible
	await _wait(0.6)
	say("stops at %.2v" % player().global_position)
	await _wait(2.5)
	if inside():
		for mate: Teammate in current_scene.get_node("Team").mates.values():
			say("sees %s at %.2v" % [mate.character.character_id, mate.global_position])


## In the hospital, whichever it is.
func inside() -> bool:
	return at("Greybox") or at("Craben") or at("Bagakay")


func player() -> Player:
	return current_scene.get_node("Player")


func at(screen: String) -> bool:
	return current_scene != null and current_scene.name == screen


## Comes with another version of the game.
func _other_version() -> void:
	ProjectSettings.set_setting("application/config/test_build", 9999)
	await _go_in()


func _wrong_code() -> void:
	await _go_in(RoomCode.make_online() if _is_online() else "222222")


## On the Wi-Fi he knows the address, whatever code he types.
func _go_in(typed := code) -> void:
	if not _is_online():
		net.look_for_rooms()
		await until(func() -> bool: return net.finder.rooms.has(code))
		net.finder.rooms[typed] = net.finder.rooms.get(code, {"address": "127.0.0.1"})
	net.join(typed)
	await net.joined
	say("is in as %s, %s" % [net.me().name, net.me().character_id])


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func until(done: Callable, seconds := 20.0) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while not done.call() and Time.get_ticks_msec() < end:
		await process_frame
