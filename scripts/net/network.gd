class_name Network
extends Node
## Autoload NetworkManager: the phones of a co-op match, over local Wi-Fi or a hotspot, or over the internet if the host
## wants that. Sheet docs/sketches/ui/05.
##
## The host is peer 1 and decides who is in and who plays whom. All calls between the phones go through this node,
## because it is there from the start on every phone, however long the hospital takes to load.
## `GameSession.players` holds the team: peer id -> {name, character_id, slot, ready, ping}. Online, `away` is added while
## his line is cut.

## Somebody came, left, picked someone else, got ready, or has another ping.
signal team_changed
## We are in the room of a host.
signal joined
## Not in a room any more, or never got into one. why: one of the texts below.
signal closed(why: String)
## Online: how far he has come on his way into a room.
signal knocked(text: String)
## Online: the line of a phone was cut, this one's own or another one's, or is there again.
signal line_changed(id: int, is_up: bool)
## The host has started: time for the loading screen.
signal called
## Somebody has loaded the hospital, see `loaded`.
signal loaded_changed
## Everybody has.
signal entered
signal teammate_moved(id: int, place: Vector3, turn: Vector2, flags: int, at_ms: int)
## How something moves that hunts, see scripts/net/shared_hunters.gd.
signal hunter_moved(from: int, hunter: int, turn: int, says: Array, at_ms: int)
## Something in the hospital is different now, or happens. See scripts/net/shared_world.gd.
signal world_told(from: int, what: Array)

enum Phase { OFF, JOINING, LOBBY, LOADING, MATCH }

const MOST := 3
const NUMBERS: Array[String] = ["One", "Two", "Three"]
const CHARACTERS: Array[String] = ["lukas", "pedro", "jose", "erol", "kent"]
## Until a host must have answered, and until a guest must have said who he is, in ms.
const PATIENCE := 6000
## Without a sign of life for so long, in ms, a phone counts as gone.
const GONE := 10000
const PING_EVERY := 1000
## The same online, where the host may be in another app to send the code to his friend.
const HOST_PATIENCE := 180000
const STRANGE := 15000

const NO_WIFI := "No Wi-Fi. Turn on Wi-Fi or your hotspot and try again."
const PORT_TAKEN := "Another game on this phone is using the connection."
const NO_ANSWER := "No room answers to this code. Both phones must be on the same Wi-Fi."
const WRONG_CODE := "There is no room with this code any more."
const OTHER_VERSION := "The host has another version of the game."
const FULL := "This room is full."
const PLAYING := "This squad is already inside."
const HOST_GONE := "The host has left. The match is over."
const NO_SERVER := "The online server does not answer. Check your internet, or try again tomorrow: it has a daily limit."
const NO_ROOM := "No room has this code. Is the room of your friend still open?"
const NO_HOST := "The host does not answer. Is the game open on their phone?"
const FOUND := "Room found. Waiting for the host..."
const LINE_LOST := "The connection was gone for too long."
const TOO_OLD := "This version is too old to play online."

## Online a phone whose line is cut keeps its place for so long, in ms. In the lobby he may be looking for his friend in
## another app. JOINING: how long he calls the server before he gives up.
static var comes_back: Dictionary[Phase, int] = {Phase.JOINING: 12000, Phase.LOBBY: 280000, Phase.LOADING: 60000, Phase.MATCH: 30000}
static var it: Network
## Tests change it, so that several can run at once.
static var port := 8841
## Where the rooms on the internet are, see relay/. Empty: this version has none.
static var server: String = ProjectSettings.get_setting("application/config/online_server", "")
## Why the last match ended, for the lobby to show once.
static var notice := ""

var phase := Phase.OFF
## Of the room we are in.
var code := ""
## Peer ids of those who are ready to enter the hospital.
var loaded: Array[int] = []
var finder := RoomFinder.new()
var voice := Voice.new()
## The night's number of this match. The host rolls it, so that all have the same answers to the puzzles.
var night := 0
## The one the host has set, for all.
var difficulty := "normal"
## The number of the quarantine shift, sheet SYS 07, or 0 for the story.
var shift := 0
## What the host has chosen in the lobby.
var wants_shift := false
## The place from which the squad goes on, "" for a new game. The host chooses, see choose_to_go_on().
var goes_on_from := ""
## Everything the host has written down there, on every phone. Empty in a new game.
var squad := {}
## His rooms are on the internet, until the game is closed. Never without having chosen it.
var wants_online := false
## Told before this phone had its hospital: [from, what]
var mail: Array[Array] = []
## How often the squad of this match has started the hospital again, see start_again(). What was told before does not count
## after it.
var world_age := 0

## Times of the real clock, in ms. A phone that stutters must not give up early.
var _asked_at := 0
var _pinged_at := 0
## Guests who have not said who they are: peer id -> since when.
var _strangers := {}
## Online: peer id -> how long his last answers have taken, in ms. The middle one is shown, because a phone that loads the
## hospital answers late once or twice, and that says nothing about the line.
var _pings := {}


func _init() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	# After everybody else, so that whatever is said in a frame goes out at its end.
	process_priority = 1000


func _enter_tree() -> void:
	it = self


func _ready() -> void:
	add_child(finder)
	add_child(voice)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_lost.bind(NO_ANSWER))
	multiplayer.server_disconnected.connect(_on_lost.bind(HOST_GONE))


## In the hospital together. False in every solo game.
static func in_match() -> bool:
	return it != null and it.phase == Phase.MATCH


static func version() -> String:
	return "%s/%d" % [ProjectSettings.get_setting("application/config/version"),
			ProjectSettings.get_setting("application/config/test_build", 0)]


func is_host() -> bool:
	return phase != Phase.OFF and phase != Phase.JOINING and multiplayer.is_server()


func my_id() -> int:
	return multiplayer.get_unique_id()


func me() -> Dictionary:
	return GameSession.players.get(my_id(), {})


## How long an answer takes, in ms: for a guest from the host, for the host from the slowest of his guests. 0: not known.
func slowest() -> int:
	var ms := 0
	for id: int in GameSession.players:
		if is_host() or id == my_id():
			ms = maxi(ms, GameSession.players[id].ping)
	return ms


## Over the internet. Null in a room on the Wi-Fi.
func line() -> OnlinePeer:
	return multiplayer.multiplayer_peer as OnlinePeer


## Opens a room. Empty, or why it did not work. On the internet only the server knows that: `joined` or `closed` follows.
func host(map: MapData, online := false) -> String:
	leave()
	if online:
		GameSession.selected_map = map
		return _call_server(RoomCode.make_online(), true)
	var address := own_address()
	if not address:
		return NO_WIFI
	var peer := ENetMultiplayerPeer.new()
	# More than fit in, so that whoever is too many can be told so.
	if peer.create_server(port, MOST + 3) != OK:
		return PORT_TAKEN
	multiplayer.multiplayer_peer = peer
	GameSession.selected_map = map
	code = RoomCode.make(address, randi())
	phase = Phase.LOBBY
	goes_on_from = saved_place()
	_add(1, "lukas", [])
	return ""


func join(room_code: String) -> void:
	var address: String = finder.rooms[room_code].address if finder.rooms.has(room_code) else RoomCode.address(room_code)
	leave()
	if RoomCode.is_whole(room_code) and not address:
		var why := _call_server(room_code, false)
		if why:
			closed.emit(why)
		return
	if not address:
		closed.emit(WRONG_CODE)
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		closed.emit(NO_ANSWER)
		return
	code = room_code
	multiplayer.multiplayer_peer = peer
	phase = Phase.JOINING
	_asked_at = Time.get_ticks_msec()


func _call_server(room_code: String, as_host: bool) -> String:
	if not server:
		return NO_SERVER
	var peer := OnlinePeer.new(server, room_code, as_host)
	# Deferred: whoever hears it may leave the room at once.
	peer.opened.connect(_on_opened, CONNECT_DEFERRED)
	peer.line_changed.connect(_on_own_line, CONNECT_DEFERRED)
	peer.away_changed.connect(_on_away, CONNECT_DEFERRED)
	code = room_code
	multiplayer.multiplayer_peer = peer
	phase = Phase.JOINING
	_asked_at = Time.get_ticks_msec()
	return ""


## Out of the room. If it is the host's, it closes for everybody.
func leave() -> void:
	finder.stop()
	voice.hush()
	if phase == Phase.LOADING:
		# He never got in. What he plays next is another game.
		SaveGame.resuming = false
	phase = Phase.OFF
	code = ""
	wants_shift = false
	goes_on_from = ""
	squad = {}
	GameSession.players = {}
	loaded.clear()
	mail.clear()
	_strangers.clear()
	_pings.clear()
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


## Looks for rooms on this network. Only while not in one.
func look_for_rooms() -> bool:
	return finder.listen()


## Again with the same one, once he has dressed him otherwise.
func pick(character_id: String) -> void:
	_pick.rpc_id(1, character_id, Looks.of(character_id))


func set_ready(on: bool) -> void:
	_set_ready.rpc_id(1, on)


func all_ready() -> bool:
	return not GameSession.players.is_empty() and GameSession.players.values().all(func(one: Dictionary) -> bool: return one.ready)


## The host only: into the hospital with everyone who is here.
func start_match() -> void:
	if is_host() and phase == Phase.LOBBY and all_ready():
		var so_far := SaveGame.read_squad(GameSession.selected_map.map_id) if goes_on_from else {}
		_call_in.rpc(GameSession.selected_map.map_id, randi_range(1, 99999), randi_range(100000, 999999) if wants_shift else 0, Settings.value("difficulty"), so_far)


## The host only: another hospital. Whoever is not in its story plays somebody who is.
func change_map(map: MapData) -> void:
	if not is_host() or phase != Phase.LOBBY:
		return
	GameSession.selected_map = map
	wants_shift = wants_shift and map.has_shifts()
	goes_on_from = saved_place()
	for id: int in GameSession.players:
		var one: Dictionary = GameSession.players[id]
		if one.character_id not in cast():
			one.character_id = cast().filter(func(who: String) -> bool: return not _is_taken(who))[0]
			one.look = Looks.clean(one.character_id, [])
	_share()


## Who can be played in the hospital that is chosen.
static func cast() -> Array[String]:
	var map := GameSession.selected_map
	return map.squad if map and map.squad else CHARACTERS


## The host only.
func choose_shift(on: bool) -> void:
	if is_host() and phase == Phase.LOBBY:
		wants_shift = on
		_share()


## How far the squad of this phone has come on the map that is chosen. "" if there is nothing to go on with.
static func saved_place() -> String:
	var map := GameSession.selected_map
	if map == null or not map.keeps_squad:
		return ""
	var data := SaveGame.read_squad(map.map_id)
	return "%s, %s" % [data.lantern, data.floor] if data else ""


## The host only.
func choose_to_go_on(on: bool) -> void:
	if is_host() and phase == Phase.LOBBY:
		goes_on_from = saved_place() if on else ""
		_share()


## This phone has the hospital ready and its player wants to enter.
func report_loaded() -> void:
	_on_loaded.rpc_id(1)


## Where we are, for the others. Lost packets do not matter, the next one comes at once.
func send_move(place: Vector3, turn: Vector2, flags: int) -> void:
	if phase == Phase.MATCH and GameSession.players.size() > 1:
		_moved.rpc(place, turn, flags, Time.get_ticks_msec())


func send_hunter(hunter: int, turn: int, says: Array) -> void:
	if phase == Phase.MATCH:
		_hunter_moved.rpc(hunter, turn, says, Time.get_ticks_msec())


## To everybody, this phone too. The host puts it in line, so all phones hear everything in the same order.
func tell_world(what: Array) -> void:
	if phase == Phase.MATCH:
		_to_host.rpc_id(1, what, world_age)


## Called in the order of the host on every phone: the hospital starts again, from the last place the squad has reached.
## Whatever somebody has told before it is about the one that is gone.
func start_again() -> void:
	world_age += 1
	mail.clear()


## What this microphone hears, see scripts/net/voice.gd. Only to those who are in the room, not to somebody who knocks.
func send_voice(message: PackedByteArray) -> void:
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	for id in multiplayer.get_peers():
		if GameSession.players.has(id):
			_spoke.rpc_id(id, message)


## The address of this phone on the local network. Empty without one.
static func own_address() -> String:
	return pick_address(IP.get_local_interfaces())


static func pick_address(interfaces: Array) -> String:
	var best := ""
	var best_rank := 9
	for one: Dictionary in interfaces:
		var title: String = one.name
		# The phone network, tunnels and the like. Nobody next to him is on those.
		if title.begins_with("lo") or ["rmnet", "ccmni", "pdp", "tun", "ppp", "clat", "v4-", "dummy", "p2p", "docker", "veth", "br-"].any(func(other: String) -> bool: return title.begins_with(other)):
			continue
		# His own hotspot first: the friends are on that one.
		var rank := 1 if title.begins_with("wlan") else 2 if title.begins_with("e") else 3
		if ["ap", "swlan", "softap"].any(func(spot: String) -> bool: return title.begins_with(spot)):
			rank = 0
		for address: String in one.addresses:
			if address.count(".") == 3 and not address.begins_with("127.") and not address.begins_with("169.254.") and rank < best_rank:
				best = address
				best_rank = rank
	return best


func _process(_delta: float) -> void:
	_look_after()
	if line():
		line().say()


func _look_after() -> void:
	var now := Time.get_ticks_msec()
	if line():
		_look_at_line()
	if phase == Phase.JOINING:
		if not line() and now - _asked_at > PATIENCE:
			_close(NO_ANSWER)
		elif line() and line().is_in() and now - _asked_at > HOST_PATIENCE:
			_close(NO_HOST)
		return
	if not is_host():
		return
	for id: int in _strangers.keys():
		if now - _strangers[id] > (STRANGE if line() else PATIENCE):
			_strangers.erase(id)
			multiplayer.multiplayer_peer.disconnect_peer(id)
	if now - _pinged_at > PING_EVERY:
		_pinged_at = now
		_measure()


## Online: whoever is away for too long is out. If that is the host, everybody is.
func _look_at_line() -> void:
	line().patience = comes_back.get(phase, comes_back[Phase.JOINING])
	if phase == Phase.JOINING:
		return
	for id: int in line().peers:
		if line().silent_for(id) > line().patience:
			if is_host():
				multiplayer.multiplayer_peer.disconnect_peer(id)
			elif id == 1:
				_close(HOST_GONE)
				return


func _measure() -> void:
	var pings := {}
	if line():
		_ask_time.rpc(Time.get_ticks_msec())
		for id: int in _pings:
			var last: Array = _pings[id].duplicate()
			last.sort()
			pings[id] = last[(last.size() - 1) >> 1]
	else:
		for id: int in multiplayer.get_peers():
			var link := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id)
			pings[id] = roundi(link.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	if pings:
		_show_pings.rpc(pings)


func _add(id: int, wish: String, look: Array) -> void:
	var slots := GameSession.players.values().map(func(one: Dictionary) -> int: return one.slot)
	var slot := range(MOST).filter(func(i: int) -> bool: return i not in slots)[0] as int
	var free := cast().filter(func(one: String) -> bool: return not _is_taken(one))
	var who: String = wish if wish in free else free[0]
	GameSession.players[id] = {
		"name": "Player_" + NUMBERS[slot],
		"character_id": who,
		"look": Looks.clean(who, look),
		"slot": slot,
		# There is nobody the host would have to wait for with it.
		"ready": id == 1,
		"ping": 0,
	}
	_share()


func _is_taken(character_id: String) -> bool:
	return GameSession.players.values().any(func(one: Dictionary) -> bool: return one.character_id == character_id)


## The host tells everybody who is in, and the network that there is room.
func _share() -> void:
	_show_team.rpc(GameSession.players, GameSession.selected_map.map_id, wants_shift, goes_on_from)
	if phase == Phase.LOBBY and not line():
		finder.call_out({
			"game": RoomFinder.GAME, "version": version(), "code": code, "name": GameSession.players[1].name,
			"map": GameSession.selected_map.display_name.get_slice(" ", 0).to_upper(),
			"in": GameSession.players.size(), "most": MOST}, own_address())
	else:
		finder.stop()


func _close(why: String) -> void:
	if phase == Phase.OFF:
		return
	leave()
	closed.emit(why)


## The line has ended for good.
func _on_lost(on_wifi: String) -> void:
	if not line():
		_close(on_wifi)
		return
	match line().why:
		OnlinePeer.End.UNREACHABLE when not line().is_in():
			_close(NO_SERVER)
		OnlinePeer.End.NO_ROOM when not line().is_in():
			_close(NO_ROOM)
		OnlinePeer.End.HOST_GONE:
			_close(HOST_GONE)
		OnlinePeer.End.FULL:
			_close(FULL)
		OnlinePeer.End.OLD:
			_close(TOO_OLD)
		_:
			_close(LINE_LOST)


## The server has the room.
func _on_opened() -> void:
	if phase != Phase.JOINING:
		return
	_asked_at = Time.get_ticks_msec()
	if not multiplayer.is_server():
		knocked.emit(FOUND)
		return
	phase = Phase.LOBBY
	goes_on_from = saved_place()
	_add(1, "lukas", [])
	joined.emit()


func _on_own_line(is_up: bool) -> void:
	if phase != Phase.OFF:
		line_changed.emit(my_id(), is_up)


func _on_away(id: int, is_away: bool) -> void:
	if not GameSession.players.has(id):
		return
	GameSession.players[id].away = is_away
	team_changed.emit()
	line_changed.emit(id, not is_away)


func _on_peer_connected(id: int) -> void:
	# Guests are only tied to the host. He passes on what they say to each other.
	if not line() and (multiplayer.is_server() or id == 1):
		var peer := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id)
		peer.set_timeout(0, GONE / 2, GONE)
		# The library behind it throws away some of what may get lost whenever answers come unevenly, and between games they
		# always do. Measured: up to 5 of 500 on a perfect line. This tells it not to.
		peer.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)
	if multiplayer.is_server():
		_strangers[id] = Time.get_ticks_msec()


func _on_peer_disconnected(id: int) -> void:
	_strangers.erase(id)
	_pings.erase(id)
	loaded.erase(id)
	if is_host() and GameSession.players.erase(id):
		_share()
		_see_who_is_loaded()


func _on_connected() -> void:
	_hello.rpc_id(1, version(), code, GameSession.character_id(), Looks.of(GameSession.character_id()))


## A guest says who he is.
@rpc("any_peer", "reliable")
func _hello(his_version: String, his_code: String, wish: String, look: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not _strangers.erase(id):
		return
	var why := ""
	if his_version != version():
		why = OTHER_VERSION
	elif his_code != code:
		why = WRONG_CODE
	elif phase != Phase.LOBBY:
		why = PLAYING
	elif GameSession.players.size() >= MOST:
		why = FULL
	if not why:
		_add(id, wish, look)
		return
	_refuse.rpc_id(id, why)
	await get_tree().create_timer(1.0).timeout
	if is_host() and id in multiplayer.get_peers():
		multiplayer.multiplayer_peer.disconnect_peer(id)


@rpc("authority", "reliable")
func _refuse(why: String) -> void:
	_close(why)


@rpc("authority", "call_local", "reliable")
func _show_team(players: Dictionary, map_id: String, with_shift: bool, from_place: String) -> void:
	GameSession.players = players
	wants_shift = with_shift
	goes_on_from = from_place
	if not multiplayer.is_server():
		_take_map(map_id)
	if phase == Phase.JOINING:
		phase = Phase.LOBBY
		joined.emit()
	team_changed.emit()


## Never more than a name, whatever the host sends.
func _take_map(map_id: String) -> void:
	if map_id.is_valid_ascii_identifier() and ResourceLoader.exists(SaveGame.map_path(map_id)):
		GameSession.selected_map = load(SaveGame.map_path(map_id))


## Online the phones time each other. The server only knows its own part of the way.
@rpc("authority", "unreliable")
func _ask_time(at_ms: int) -> void:
	_say_time.rpc_id(1, at_ms)


@rpc("any_peer", "unreliable")
func _say_time(at_ms: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	var ms := maxi(1, Time.get_ticks_msec() - at_ms)
	# Held up by a cut line, it says nothing about the line there is now.
	if is_host() and GameSession.players.has(id) and ms < OnlinePeer.TELLS:
		var last: Array = _pings.get_or_add(id, [])
		last.append(ms)
		if last.size() > 5:
			last.pop_front()


@rpc("authority", "call_local", "unreliable")
func _show_pings(pings: Dictionary) -> void:
	for id: int in pings:
		if GameSession.players.has(id):
			GameSession.players[id].ping = pings[id]
	team_changed.emit()


@rpc("any_peer", "call_local", "reliable")
func _pick(character_id: String, look: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if phase == Phase.LOBBY and GameSession.players.has(id) and character_id in cast() and (GameSession.players[id].character_id == character_id or not _is_taken(character_id)):
		GameSession.players[id].character_id = character_id
		GameSession.players[id].look = Looks.clean(character_id, look)
		_share()


@rpc("any_peer", "call_local", "reliable")
func _set_ready(on: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if phase == Phase.LOBBY and GameSession.players.has(id) and id != 1:
		GameSession.players[id].ready = on
		_share()


@rpc("authority", "call_local", "reliable")
func _call_in(map_id: String, of_night: int, of_shift: int, as_hard_as: String, so_far := {}) -> void:
	phase = Phase.LOADING
	loaded.clear()
	mail.clear()
	world_age = 0
	night = of_night
	shift = of_shift
	difficulty = as_hard_as if as_hard_as in Settings.CHOICES.difficulty else "normal"
	finder.stop()
	_take_map(map_id)
	GameSession.selected_character = load(SaveGame.character_path(me().character_id))
	squad = so_far
	SaveGame.resuming = not squad.is_empty()
	called.emit()


@rpc("any_peer", "call_local", "reliable")
func _on_loaded() -> void:
	var id := multiplayer.get_remote_sender_id()
	if phase == Phase.LOADING and GameSession.players.has(id) and id not in loaded:
		loaded.append(id)
		_see_who_is_loaded()


func _see_who_is_loaded() -> void:
	if phase != Phase.LOADING:
		return
	_show_loaded.rpc(loaded)
	if loaded.size() == GameSession.players.size():
		_enter.rpc()


@rpc("authority", "call_local", "reliable")
func _show_loaded(ids: Array[int]) -> void:
	loaded = ids
	loaded_changed.emit()


@rpc("authority", "call_local", "reliable")
func _enter() -> void:
	phase = Phase.MATCH
	entered.emit()


@rpc("any_peer", "unreliable_ordered", "call_remote", 1)
func _moved(place: Vector3, turn: Vector2, flags: int, at_ms: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if phase == Phase.MATCH and GameSession.players.has(id) and place.is_finite() and turn.is_finite():
		teammate_moved.emit(id, place, turn, flags, at_ms)


@rpc("any_peer", "unreliable_ordered", "call_remote", 3)
func _hunter_moved(hunter: int, turn: int, says: Array, at_ms: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if phase == Phase.MATCH and GameSession.players.has(id):
		hunter_moved.emit(id, hunter, turn, says, at_ms)


@rpc("any_peer", "unreliable_ordered", "call_remote", 4)
func _spoke(message: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if phase >= Phase.LOBBY and GameSession.players.has(id):
		voice.hear(id, message)


@rpc("any_peer", "call_local", "reliable", 2)
func _to_host(what: Array, age: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if is_host() and phase == Phase.MATCH and GameSession.players.has(id):
		_from_host.rpc(id, what, age)


@rpc("authority", "call_local", "reliable", 2)
func _from_host(from: int, what: Array, age: int) -> void:
	if phase != Phase.MATCH or age != world_age:
		return
	if world_told.get_connections():
		world_told.emit(from, what)
	else:
		mail.append([from, what])
