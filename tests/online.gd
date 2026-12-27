extends "res://tests/coop.gd"
## Co-op over the internet, with the real room server on this computer and a bad line to it. tests/online.sh starts both:
##   tests/online.sh [part ...]
##   (parts: line, refused, order, dead, cut, slow, asleep, forgotten, jam, room, touch, typed, moves, away, takes_over,
##   too_long, host_dies, traffic)

## The server itself, and the bad line to it. That one takes orders one port higher, see relay/bad_line.py.
var good := OS.get_environment("GOOD_ROOMS")
var bad := OS.get_environment("ROOMS")

var _peers: Array[OnlinePeer] = []
var _orders: StreamPeerTCP


func _process(delta: float) -> bool:
	for peer in _peers:
		peer.poll()
		while peer.get_available_packet_count() > 0:
			var from := peer.get_packet_peer()
			var channel := peer.get_packet_channel()
			var mode := peer.get_packet_mode()
			(peer.get_meta("heard") as Array).append([from, channel, mode, peer.get_packet()])
	return super(delta)


func _farewell() -> void:
	for peer in _peers:
		peer.close()
	_peers.clear()
	await super()


## Three phones in one room, without a game around them.
func _test_line() -> void:
	var code := RoomCode.make_online()
	check(RoomCode.is_whole(code) and RoomCode.address(code) == "", "a room on the internet has a code without an address: %s" % RoomCode.shown(code))
	var host := _call(good, code, true)
	await until(func() -> bool: return host.is_in())
	check(host.get_unique_id() == 1 and _is_connected(host), "the host is in his room, as number 1")
	var guest := _call(good, code, false)
	await until(func() -> bool: return host.peers.size() == 1 and guest.peers.size() == 1)
	check(guest.get_unique_id() == 2 and 1 in guest.peers and 2 in host.peers, "a guest is number 2, and both know of each other")
	var third := _call(good, code, false)
	await until(func() -> bool: return third.peers.size() == 2 and guest.peers.size() == 2 and host.peers.size() == 2)
	check(third.get_unique_id() == 3 and third.peers.keys() == [1, 2] and 3 in guest.peers, "with a third one everybody knows both others")

	_say(host, 2, "hello", 0)
	_say(guest, 3, "psst", 2)
	_say(third, 0, "all", 0)
	_say(third, -1, "not the host", 0)
	await until(func() -> bool: return _heard(guest).size() == 3 and _heard(host).size() == 1 and _heard(third).size() == 1)
	check(_heard(guest) == ["1/0 hello", "3/0 all", "3/0 not the host"], "to one, to all, to all but one: %s" % [_heard(guest)])
	check(_heard(host) == ["3/0 all"] and _heard(third) == ["2/2 psst"], "guests talk to each other without the host, on the channel they want")
	var long := PackedByteArray()
	long.resize(60000)
	long.fill(77)
	host.set_target_peer(3)
	host.put_packet(long)
	await until(func() -> bool: return third.get_meta("heard").size() == 2)
	check(third.get_meta("heard")[1][3] == long, "60 KB arrive in one piece")
	guest.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	_say(guest, 1, "step", 1)
	await until(func() -> bool: return _heard(host).size() == 2)
	check(host.get_meta("heard")[1][1] == 1 and host.get_meta("heard")[1][2] == MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED, "and what may get lost keeps its channel and its kind")

	host.disconnect_peer(2)
	await until(func() -> bool: return not _is_connected(guest) and host.peers.size() == 1 and third.peers.size() == 1)
	check(guest.why == OnlinePeer.End.KICKED and third.peers.keys() == [1] and host.peers.keys() == [3], "the host can send one away, and the others hear it")
	third.close()
	await until(func() -> bool: return host.peers.is_empty())
	check(host.peers.is_empty() and _signs(host) == ["+2", "+3", "-2", "-3"], "who leaves is gone at once: %s" % [_signs(host)])
	var fourth := _call(good, code, false)
	await until(func() -> bool: return fourth.is_in() and host.peers.size() == 1)
	check(fourth.get_unique_id() == 4, "a number is never given twice")
	host.close()
	await until(func() -> bool: return not _is_connected(fourth))
	check(fourth.why == OnlinePeer.End.HOST_GONE, "without the host the room closes")
	var late := _call(good, code, false)
	await until(func() -> bool: return not _is_connecting(late))
	check(late.why == OnlinePeer.End.NO_ROOM and not late.is_in(), "and then nobody gets in")


func _test_refused() -> void:
	var code := RoomCode.make_online()
	var host := _call(good, code, true)
	await until(func() -> bool: return host.is_in())
	var second := _call(good, code, true)
	await until(func() -> bool: return not _is_connecting(second))
	check(second.why == OnlinePeer.End.TAKEN and _is_connected(host), "a room has one host")
	for i in 5:
		_call(good, code, false)
	await until(func() -> bool: return host.peers.size() == 5)
	var sixth := _call(good, code, false)
	await until(func() -> bool: return not _is_connecting(sixth))
	check(sixth.why == OnlinePeer.End.FULL and host.peers.size() == 5, "five can knock, a sixth cannot")
	var nowhere := _call("ws://127.0.0.1:9", code, false)
	nowhere.patience = 1500
	var start := Time.get_ticks_msec()
	await until(func() -> bool: return not _is_connecting(nowhere))
	var took := Time.get_ticks_msec() - start
	check(nowhere.why == OnlinePeer.End.UNREACHABLE and took > 1400 and took < 3500, "without a server it gives up after %.1f s" % (took / 1000.0))


## Many small things over a slow line that loses some of them.
func _test_order() -> void:
	await _order("lag 80 60")
	await _order("lose 4")
	var code := RoomCode.make_online()
	var host := _call(bad, code, true)
	await until(func() -> bool: return host.is_in())
	var guest := _call(bad, code, false)
	await until(func() -> bool: return host.peers.size() == 1 and guest.peers.size() == 1)
	for i in 300:
		_say(host, 2, "h%d" % i, 0)
		_say(guest, 1, "g%d" % i, 2)
		await process_frame
	await until(func() -> bool: return _heard(host).size() >= 300 and _heard(guest).size() >= 300)
	check(_heard(host) == range(300).map(func(i: int) -> String: return "2/2 g%d" % i), "300 words arrive, each once and in order")
	check(_heard(guest) == range(300).map(func(i: int) -> String: return "1/0 h%d" % i), "on both sides")
	await until(func() -> bool: return host._flying.is_empty() and guest._flying.is_empty(), 5.0)
	check(host._flying.size() < 3 and guest._flying.size() < 3, "and nothing is kept that has arrived: %d, %d" % [host._flying.size(), guest._flying.size()])
	await _order("lag 0 0")
	await _order("lose 0")


## The line of the host is dead and neither end is told, as when his phone goes from Wi-Fi to mobile data. Or it only hangs.
func _test_dead() -> void:
	await _order("lag 40 20")
	var both := await _two()
	check(both[0]._trip < 400, "from the first call on he knows how fast the line is: %d ms" % both[0]._trip)
	var gaps := await _talk(both, 4.0, "lost 0")
	check(gaps.max() < 1500 and both[0].renewals == 1, "the line is dead: after %d ms he talks on a new one" % gaps.max())
	gaps = await _talk(both, 5.0, "lost 1")
	check(gaps.max() < 3000 and both[0].renewals == 2, "without any network for 1 s: %d ms" % gaps.max())
	gaps = await _talk(both, 3.0, "hold 0.6")
	check(gaps.max() < 1000 and both[0].renewals == 2, "a short hang is none of its business: %d ms" % gaps.max())
	gaps = await _talk(both, 4.0, "hold 1.6")
	check(gaps.max() < 2300, "a longer one ends when the network is back, on whichever line: %d ms" % gaps.max())
	check(_signs(both[0]) == ["+2"] and _signs(both[1]) == ["+1"], "nobody is told of any of it: %s, %s" % [_signs(both[0]), _signs(both[1])])
	await _all_arrived(both)


## The line of the host breaks, and he knows it at once.
func _test_cut() -> void:
	await _order("lag 40 20")
	var both := await _two()
	var gaps := await _talk(both, 3.0, "cut 0.1")
	check(gaps.max() < 900 and both[0].renewals == 1, "the line breaks: %d ms" % gaps.max())
	gaps = await _talk(both, 3.0, "cut 0.7")
	check(gaps.max() < 1400 and both[0].renewals == 2, "without any network for 0.7 s: %d ms" % gaps.max())
	check(_signs(both[0]) == ["+2"] and _signs(both[1]) == ["+1"], "nobody is told of it: %s, %s" % [_signs(both[0]), _signs(both[1])])
	gaps = await _talk(both, 8.0, "cut 5")
	check(gaps.max() < 6000 and _signs(both[0]) == ["+2", "cut", "up"], "a cut of 5 s is one he should know of, and ends soon after: %s, %d ms" % [_signs(both[0]), gaps.max()])
	check(_signs(both[1]) == ["+1", "away 1", "back 1"] and both[1].silent_for(1) == 0, "and so should the other one: %s" % [_signs(both[1])])
	await _all_arrived(both)

	# Longer than he has patience for.
	both[0].patience = 1000
	var start := Time.get_ticks_msec()
	await _order("cut 9")
	await until(func() -> bool: return not _is_connected(both[0]))
	var took := Time.get_ticks_msec() - start
	check(both[0].why == OnlinePeer.End.UNREACHABLE and both[0].is_in() and took > OnlinePeer.TELLS + 700 and took < OnlinePeer.TELLS + 1500, "at some point he gives up: after %d ms" % took)
	check(both[1].silent_for(1) > 1000 and _is_connected(both[1]), "the other one decides by himself how long he waits: %d ms" % both[1].silent_for(1))
	await _order("cut 0")


## A line on which an answer takes a second is slow, not dead.
func _test_slow() -> void:
	await _order("lag 350 150")
	var both := await _two()
	var gaps := await _talk(both, 14.0, "lose 1")
	check(both[0].renewals < 3 and _signs(both[0]) == ["+2"] and _signs(both[1]) == ["+1"], "it does not call all the time: %d new lines, %d ms at most between two words" % [both[0].renewals, gaps.max()])
	await _all_arrived(both)
	await _order("lag 40 20")
	await _order("lose 0")


## A host over the bad line and a guest over the good one.
func _two() -> Array[OnlinePeer]:
	var code := RoomCode.make_online()
	var host := _call(bad, code, true)
	host.patience = 20000
	await until(func() -> bool: return host.is_in())
	var guest := _call(good, code, false)
	await until(func() -> bool: return host.peers.size() == 1 and guest.peers.size() == 1)
	for peer: OnlinePeer in [host, guest]:
		peer.set_meta("words", 0)
	return [host, guest]


## Both talk 20 times a second, as in a match, and twice a second say what must arrive. After a second the line gets this
## order. Returns for how long at most each has heard nothing, in ms.
func _talk(both: Array[OnlinePeer], seconds: float, order: String) -> Array[int]:
	var start := Time.get_ticks_msec()
	var heard_at: Array[int] = [start, start]
	var longest: Array[int] = [0, 0]
	var counts: Array[int] = [_heard(both[0]).size(), _heard(both[1]).size()]
	var rounds := 0
	while Time.get_ticks_msec() - start < seconds * 1000.0:
		var now := Time.get_ticks_msec()
		if order and now - start > 1000:
			_order(order)
			order = ""
		if now - start >= rounds * 50:
			rounds += 1
			for i in 2:
				var must := rounds % 10 == 0
				both[i].transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if must else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
				if must:
					both[i].set_meta("words", both[i].get_meta("words") + 1)
				_say(both[i], 2 - i, "word %d" % both[i].get_meta("words") if must else "step", 0 if must else 1)
		await process_frame
		for i in 2:
			longest[i] = maxi(longest[i], Time.get_ticks_msec() - heard_at[i])
			if both[i].get_meta("heard").size() > counts[i]:
				counts[i] = both[i].get_meta("heard").size()
				heard_at[i] = Time.get_ticks_msec()
	return longest


func _all_arrived(both: Array[OnlinePeer]) -> void:
	var words := func(peer: OnlinePeer) -> Array: return _heard(peer).filter(func(what: String) -> bool: return " word " in what).map(func(what: String) -> int: return what.get_slice(" word ", 1).to_int())
	await until(func() -> bool: return words.call(both[0]).size() >= both[1].get_meta("words") and words.call(both[1]).size() >= both[0].get_meta("words"), 5.0)
	check(words.call(both[0]) == range(1, both[1].get_meta("words") + 1) and words.call(both[1]) == range(1, both[0].get_meta("words") + 1), "every word has arrived, once and in order: %d and %d" % [words.call(both[0]).size(), words.call(both[1]).size()])


## The host sends the code in another app. Nobody polls his line, and the phone may close it.
func _test_asleep() -> void:
	for closes: bool in [false, true]:
		var code := RoomCode.make_online()
		var host := _call(bad, code, true)
		await until(func() -> bool: return host.is_in())
		_peers.erase(host)
		var guest := _call(good, code, false)
		await until(func() -> bool: return guest.is_in())
		_say(guest, 1, "hello", 0)
		await _wait(8.0)
		check(guest.silent_for(1) > 500, "a host who sleeps is away: %d ms" % guest.silent_for(1))
		if closes:
			await _order("cut 0.1")
			await _wait(0.3)
		_peers.append(host)
		await until(func() -> bool: return _heard(host).size() == 1 and guest.silent_for(1) == 0)
		check(_heard(host) == ["2/0 hello"] and guest.silent_for(1) == 0 and host.peers.keys() == [2], "awake again he hears who has come%s" % (", although the phone had closed the line" if closes else ""))
		check(_signs(host) == ["+2"] and host.renewals == int(closes), "without a word of a cut: %s" % [_signs(host)])
		guest.close()
		host.close()


## A phone that sleeps does not answer when its line is closed. An empty room must not stay open because of that: Cloudflare
## would count its time all day.
func _test_forgotten() -> void:
	var code := RoomCode.make_online()
	var key := "%032x" % randi()
	var old := _sleeper(code, "host", key)
	var turned_away := _sleeper(RoomCode.make_online(), "guest", "%032x" % randi())
	await until(func() -> bool: return _reads(old, "\"id\":1") and _reads(turned_away, String.chr(0x88)))
	check(_reads(old, "\"id\":1") and _reads(turned_away, String.chr(0x88)), "one sleeps after he has opened a room, one after he was turned away")

	# The host is on a new line, say with mobile data instead of Wi-Fi. The old one stays.
	var host := _call(good, code, true)
	host._key = key
	var guest := _call(good, code, false)
	await until(func() -> bool: return host.peers.size() == 1 and guest.peers.size() == 1)
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 27000:
		_say(host, 2, "still here", 0)
		await _wait(1.0)
	check(_is_connected(host) and _is_connected(guest) and _signs(guest) == ["+1"] and _heard(guest).size() > 20,
			"nobody ends a room in which somebody plays: %s, %d words" % [_signs(guest), _heard(guest).size()])
	check(not _is_open(turned_away), "whoever was turned away is cut off, if he does not hang up")
	check(_is_open(old), "the old line does no harm meanwhile")

	host.close()
	start = Time.get_ticks_msec()
	await until(func() -> bool: return not _is_open(old), 40.0)
	var took := (Time.get_ticks_msec() - start) / 1000.0
	check(not _is_open(old) and took > 15.0 and took < 30.0, "%.0f s after the last one has gone the old line is cut, and the room is over" % took)
	var next := _call(good, code, true)
	await until(func() -> bool: return next.is_in())
	check(next.is_in() and next.peers.is_empty(), "somebody else can have a room with the same code")


## Only a line, and nobody who answers on it.
func _sleeper(code: String, who: String, key: String) -> StreamPeerTCP:
	var line := StreamPeerTCP.new()
	line.connect_to_host("127.0.0.1", good.get_slice(":", 2).to_int())
	while line.get_status() == StreamPeerTCP.STATUS_CONNECTING:
		line.poll()
		OS.delay_msec(5)
	line.put_data(("GET /room/%s HTTP/1.1\r\nHost: localhost\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Version: 13\r\nSec-WebSocket-Key: %s\r\nX-Version: %d\r\nX-As: %s\r\nX-Key: %s\r\n\r\n"
			% [code, Marshalls.raw_to_base64(key.left(16).to_ascii_buffer()), OnlinePeer.VERSION, who, key]).to_ascii_buffer())
	line.set_meta("read", "")
	return line


func _is_open(line: StreamPeerTCP) -> bool:
	if line.get_status() == StreamPeerTCP.STATUS_CONNECTED and line.get_available_bytes() > 0:
		var bytes: PackedByteArray = line.get_partial_data(line.get_available_bytes())[1]
		line.set_meta("read", line.get_meta("read") + bytes.get_string_from_ascii())
	line.poll()
	return line.get_status() == StreamPeerTCP.STATUS_CONNECTED


func _reads(line: StreamPeerTCP, what: String) -> bool:
	_is_open(line)
	return what in line.get_meta("read")


## A line that lets nothing through for a while must not fill up with old steps.
func _test_jam() -> void:
	var code := RoomCode.make_online()
	var host := _call(bad, code, true)
	await until(func() -> bool: return host.is_in())
	var guest := _call(good, code, false)
	await until(func() -> bool: return host.peers.size() == 1 and guest.peers.size() == 1)
	for peer: OnlinePeer in [host, guest]:
		peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	await _order("hold 4")
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 5000:
		_say(host, 2, "h%d" % (Time.get_ticks_msec() - start), 1)
		_say(guest, 1, "g%d" % (Time.get_ticks_msec() - start), 1)
		await _wait(0.05)
	await _wait(0.3)
	for peer: OnlinePeer in [host, guest]:
		var times := _heard(peer).map(func(what: String) -> int: return what.get_slice(" ", 1).substr(1).to_int())
		var old := times.filter(func(ms: int) -> bool: return ms > 1300 and ms < 3700).size()
		check(times.filter(func(ms: int) -> bool: return ms > 4200).size() > 8 and old == 0, "after 4 s of nothing the %s hears where the other one is now, not where he was (%d old steps)" % ["host" if peer == host else "guest", old])
	check(_is_connected(host) and _signs(host) == ["+2", "cut", "up"] and _signs(guest) == ["+1"], "and nobody had to leave: %s" % [_signs(host)])


func _call(server: String, code: String, hosts: bool) -> OnlinePeer:
	var peer := OnlinePeer.new(server, code, hosts)
	var signs := []
	peer.set_meta("heard", [])
	peer.set_meta("signs", signs)
	peer.peer_connected.connect(func(id: int) -> void: signs.append("+%d" % id))
	peer.peer_disconnected.connect(func(id: int) -> void: signs.append("-%d" % id))
	peer.line_changed.connect(func(is_up: bool) -> void: signs.append("up" if is_up else "cut"))
	peer.away_changed.connect(func(id: int, is_away: bool) -> void: signs.append(("away %d" if is_away else "back %d") % id))
	_peers.append(peer)
	return peer


func _say(peer: OnlinePeer, to: int, what: String, channel: int) -> void:
	peer.set_target_peer(to)
	peer.transfer_channel = channel
	peer.put_packet(what.to_utf8_buffer())


## "from/channel what" of everything it has heard.
func _heard(peer: OnlinePeer) -> Array:
	return (peer.get_meta("heard") as Array).map(func(one: Array) -> String: return "%d/%d %s" % [one[0], one[1], one[3].get_string_from_utf8()])


func _signs(peer: OnlinePeer) -> Array:
	return peer.get_meta("signs")


func _is_connected(peer: OnlinePeer) -> bool:
	return peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _is_connecting(peer: OnlinePeer) -> bool:
	return peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING


## To the bad line.
func _order(what: String) -> void:
	if not _orders:
		_orders = StreamPeerTCP.new()
		_orders.connect_to_host("127.0.0.1", bad.get_slice(":", 2).to_int() + 1)
		while _orders.get_status() == StreamPeerTCP.STATUS_CONNECTING:
			_orders.poll()
			OS.delay_msec(5)
	_orders.put_data((what + "\n").to_utf8_buffer())
	await _wait(0.05)


# ---------------------------------------------------------------- with the whole game around it

## By the codes alone, without the screens.
func _test_room() -> void:
	await _order("lag 40 10")
	var start := Time.get_ticks_msec()
	await _host()
	check(net.line() != null and RoomCode.address(net.code) == "" and net.me().name == "Player_One" and net.me().ready, "a room is open on the internet after %d ms: %s" % [Time.get_ticks_msec() - start, RoomCode.shown(net.code)])
	check(net.finder._socket == null, "and nobody calls it out on the Wi-Fi")
	_call_friend("join")
	await until(func() -> bool: return GameSession.players.size() == 2 and net.all_ready())
	check(GameSession.players.keys() == [1, 2] and GameSession.players[2].name == "Player_Two" and GameSession.players[2].character_id == "pedro", "a friend is in with the code alone, and plays Pedro")
	await until(func() -> bool: return friend_ping() > 0, 4.0)
	await _wait(3.0)
	check(friend_ping() >= 80 and friend_ping() < 260, "an answer from him takes %d ms" % friend_ping())
	_call_friend("other_version")
	await until(func() -> bool: return Network.OTHER_VERSION in said(1))
	check(Network.OTHER_VERSION in said(1), "somebody with another version is told so")
	_call_friend("wrong_code")
	await until(func() -> bool: return Network.NO_ROOM in said(2))
	check(Network.NO_ROOM in said(2), "a wrong code leads nowhere")
	_call_friend("late")
	await until(func() -> bool: return GameSession.players.size() == 3)
	check(GameSession.players.size() == 3, "there is room for a third one")
	_call_friend("late")
	await until(func() -> bool: return Network.FULL in said(4))
	check(Network.FULL in said(4) and GameSession.players.size() == 3, "but not for a fourth one")
	await until(func() -> bool: return multiplayer_peers() == 2, 3.0)
	check(multiplayer_peers() == 2, "and nobody else is still on the line")
	OS.kill(_friends[3].pid)
	_friends[3].dead = true
	var third: int = GameSession.players.keys()[2]
	var died := Time.get_ticks_msec()
	await until(func() -> bool: return GameSession.players[third].get("away", false), 10.0)
	check(GameSession.players[third].get("away", false), "when a phone dies, the others see that he is away, after %d ms" % (Time.get_ticks_msec() - died))
	net.leave()
	await until(func() -> bool: return Network.HOST_GONE in said(0))
	check(Network.HOST_GONE in said(0), "the host leaves, and everybody is told at once")


## The lobby itself, with real touches.
func _test_touch() -> void:
	net.wants_online = false
	await _order("lag 40 10")
	await _open("res://scenes/ui/squad_lobby.tscn")
	check(_text("Mode") == "LAN HOST" and net.line() == null, "the lobby opens a room on the Wi-Fi, as ever")
	await _tap("Online")
	check(_text("Mode") == "OPENING" and "internet" in _text("Say") and current_scene.get_node("%Start").disabled, "ONLINE: %s" % _text("Say"))
	await until(func() -> bool: return net.phase == Network.Phase.LOBBY)
	await _wait(0.1)
	check(_text("Mode") == "ONLINE HOST" and _text("Code") == RoomCode.shown(net.code) and net.line() != null and current_scene.get_node("%Online").button_pressed and not current_scene.get_node("%OnWifi").button_pressed, "then the room is there: %s, %s" % [_text("Code"), _text("Say")])
	var bays := current_scene.get_node("%Bays").get_children()
	await _tap_node(bays[1].get_node("%Invite"))
	check(_text("BigCode") == RoomCode.shown(net.code) and "Send this code" in _text("Steps"), "the invitation says what to do")
	await _tap("CopyInvite")
	check(current_scene.get_node("%CopyInvite").text == "COPIED", "COPY says that it has worked")
	await _tap("CloseInvite")
	_call_friend("play")
	await until(func() -> bool: return net.all_ready() and GameSession.players.size() == 2)
	await _wait(0.1)
	check(not bays[1].is_open and bays[1].get_node("%State").text == "READY", "the friend stands in the second bay")

	# He looks at another app. His phone stops the game.
	await _sleep(0, true)
	await until(func() -> bool: return bays[1].get_node("%State").text == "AWAY", 9.0)
	check(bays[1].get_node("%State").text == "AWAY" and "Player_Two is away" in _text("Say"), "he looks at another app: %s" % _text("Say"))
	await _sleep(0, false)
	await until(func() -> bool: return bays[1].get_node("%State").text == "READY", 4.0)
	check(bays[1].get_node("%State").text == "READY" and _text("Say") == "", "and is back")
	var closes: Array[String] = []
	net.closed.connect(func(why: String) -> void: closes.append(why))
	await _order("cut 5")
	await until(func() -> bool: return "gone" in _text("Say"), 4.5)
	check("Trying again" in _text("Say"), "his own line is cut: %s" % _text("Say"))
	await until(func() -> bool: return net.line().is_up, 8.0)
	await _wait(0.1)
	check(net.line().is_up and _text("Say") == "" and closes.is_empty() and GameSession.players.size() == 2, "it comes back, and nobody had to leave")

	await _tap("OnWifi")
	await until(func() -> bool: return Network.HOST_GONE in said(0))
	check(_text("Mode") == "LAN HOST" and net.line() == null and Network.HOST_GONE in said(0), "SAME WI-FI closes that room and opens one here")
	Network.server = "ws://127.0.0.1:9"
	Network.comes_back[Network.Phase.JOINING] = 2000
	await _tap("Online")
	await until(func() -> bool: return _text("Mode") == "OFFLINE", 6.0)
	check(_text("Mode") == "OFFLINE" and _text("Say") == Network.NO_SERVER and _text("Count") == "NO ROOM IS OPEN", "without the internet it says so: %s" % _text("Say"))
	Network.server = bad
	await _tap("Online")
	await until(func() -> bool: return _text("Mode") == "ONLINE HOST", 6.0)
	check(_text("Mode") == "ONLINE HOST", "and he can try again")


## He types the code of a friend whose phone is just showing another app.
func _test_typed() -> void:
	await _order("lag 40 10")
	_call_friend("host")
	await until(func() -> bool: return "code " in said(0))
	var code := said(0).get_slice("code ", 1).left(RoomCode.LENGTH)
	await _open("res://scenes/ui/squad_lobby.tscn")
	await _tap("Join")
	var panel: JoinPanel = current_scene.join_panel
	check("Online rooms are not in this list" in panel.get_node("%Empty").text, "the keypad says how to get into an online room")
	await _type_in(panel, RoomCode.make_online())
	await until(func() -> bool: return panel.get_node("%Say").text == Network.NO_ROOM)
	check(panel.get_node("%Say").text == Network.NO_ROOM and not panel.get_node("%Keys/KeyA").disabled, "a wrong code: %s" % panel.get_node("%Say").text)
	for i in RoomCode.LENGTH:
		await _tap_node(panel.get_node("%Delete"))
	await _sleep(0, true)
	await _wait(7.0)
	await _type_in(panel, code)
	await until(func() -> bool: return panel.get_node("%Say").text == Network.FOUND)
	check(panel.get_node("%Say").text == Network.FOUND, "the room is there, but the host is not: %s" % panel.get_node("%Say").text)
	await _wait(2.0)
	check(net.phase == Network.Phase.JOINING, "so he waits")
	await _sleep(0, false)
	await until(func() -> bool: return net.phase == Network.Phase.LOBBY)
	await _wait(0.1)
	check(not panel.visible and _text("Mode") == "ONLINE GUEST" and net.me().name == "Player_Two" and _text("EnterCode") == RoomCode.shown(code), "when the host is back, he is in")
	await _tap("OnWifi")
	check(_text("Mode") == "ONLINE GUEST" and "room of a friend" in _text("Say") and current_scene.get_node("%Online").button_pressed, "a guest cannot move the room: %s" % _text("Say"))
	await _tap("Back")
	await until(func() -> bool: return _at("MainMenu"))
	check(_at("MainMenu") and net.phase == Network.Phase.OFF, "LEAVE leads to the main menu")


## In the middle of a walk the phone of the host goes from Wi-Fi to mobile data. Both walk on.
func _test_moves() -> void:
	OS.set_environment("FRIEND_ROOMS", good)
	await _order("lag 40 20")
	await _go_in()
	_no_hunters()
	# How long nothing was heard of the other one, and what was written on the screen.
	const WATCH := """var me = level.get_node("Player")
var seen = [0, Time.get_ticks_msec(), 0, []]
level.set_meta("seen", seen)
Input.action_press("move_forward")
var watch = func():
	while is_instance_valid(level) and level.is_inside_tree():
		me.rotation.y += 0.02
		var told = Team.it.mates.values()[0]._track.told
		if told and told[-1][0] != seen[0]:
			seen[0] = told[-1][0]
			seen[1] = Time.get_ticks_msec()
		seen[2] = maxi(seen[2], Time.get_ticks_msec() - seen[1])
		if me.hud._message.text and not me.hud._message.text in seen[3]:
			seen[3].append(me.hud._message.text)
		await level.get_tree().process_frame
watch.call()"""
	const SEEN := "var seen = level.get_meta(\"seen\")\nvar was = seen.slice(2)\nseen[2] = 0\nseen[1] = Time.get_ticks_msec()\nreturn was"
	await _wait(4.0)
	_do(WATCH)
	await ask(WATCH)
	await _wait(2.0)
	_do(SEEN)
	await ask(SEEN)
	for order: String in ["lost 0", "cut 0.1"]:
		await _order(order)
		await _wait(4.0)
		var here: Array = _do(SEEN)
		var there: Array = await ask(SEEN)
		check(here[0] < 1600 and there[0] < 1600, "%s: he hears nothing of the friend for %d ms, the friend nothing of him for %d ms" % ["the line is dead" if order == "lost 0" else "the line breaks", here[0], there[0]])
		check(not "connect" in str(here[1]) and not "connect" in str(there[1]), "and no word about it on either screen: %s, %s" % [here[1], there[1]])
	check(net.line().renewals == 2 and net.phase == Network.Phase.MATCH, "his phone has called twice, and the match goes on")
	await until(func() -> bool: return friend_ping() < 260, 6.0)
	check(friend_ping() >= 80 and friend_ping() < 260, "ping %d ms" % friend_ping())


## In the hospital the line of the host is cut for a while. What each has done meanwhile is there for both afterwards.
func _test_away() -> void:
	OS.set_environment("FRIEND_ROOMS", good)
	await _order("lag 40 20")
	await _go_in()
	_no_hunters()
	await _order("cut 8")
	await until(func() -> bool: return "Your connection is gone" in _message(), 4.0)
	check("Your connection is gone" in _message(), "he reads: %s" % _message())
	check(await _there("\"Lukas has lost the connection\" in player.hud._message.text"), "and the friend that he waits for him")
	(level.get_node("Lobby/Doors/ToHallway") as DoubleDoor).interact(player)
	await ask("level.get_node(\"RearCorridor/FireDoors\").open()")
	await _wait(1.0)
	check(not await ask("return level.get_node(\"Lobby/Doors/ToHallway\").is_open") and not level.get_node("RearCorridor/FireDoors").is_open, "meanwhile each has a hospital of his own")
	await until(func() -> bool: return "connected again" in _message(), 14.0)
	check("You are connected again" in _message(), "then he reads: %s" % _message())
	check(await _there("\"Lukas is connected again\" in player.hud._message.text"), "and so does the friend")
	await _agree("Lobby/Doors/ToHallway", "is_open", true, "the door he has opened meanwhile is open there")
	await _agree("RearCorridor/FireDoors", "is_open", true, "and the friend's is open here")
	check(await _there("SharedWorld.it.facts == str_to_var(%s)" % var_to_str(var_to_str(SharedWorld.it.facts))), "and all else is the same again")
	player.global_position += Vector3(0, 0, -2)
	await _wait(1.2)
	var mate := "Team.it.mates[1].global_position"
	check((await ask("return " + mate) as Vector3).distance_to(player.global_position) < 0.1, "and the friend sees him walk again")
	await until(func() -> bool: return net.slowest() < 260, 10.0)
	check(net.phase == Network.Phase.MATCH and GameSession.players.size() == 2 and net.slowest() > 40 and net.slowest() < 260, "the match goes on, ping %d ms" % net.slowest())


## A monster hunts the friend on his phone, and that phone goes silent.
func _test_takes_over() -> void:
	OS.set_environment("FRIEND_ROOMS", good)
	await _go_in()
	var jose: Jose = level.get_node("Jose")
	jose.reset()
	await ask("player.global_position = Vector3(-30, 0.05, -14)\nSharedHunters.it.take(level.get_node(\"Jose\"))")
	await _kept_there("Jose", true, "Dr. Jose is on the friend's phone")
	await _sleep(0, true)
	var start := Time.get_ticks_msec()
	await until(func() -> bool: return not jose.puppet, 10.0)
	check(not jose.puppet and SharedHunters.it.is_mine(jose), "%.1f s after it has gone silent the host has him" % ((Time.get_ticks_msec() - start) / 1000.0))
	await _wait(1.0)
	await _sleep(0, false)
	await _kept_there("Jose", false, "and keeps him when the friend is back")
	await _wait(1.5)
	check(await _apart("Jose") < 1.5, "both see him in the same place")


## Away for longer than the others wait.
func _test_too_long() -> void:
	await _go_in()
	_no_hunters()
	Network.comes_back[Network.Phase.MATCH] = 2500
	await _sleep(0, true)
	await until(func() -> bool: return GameSession.players.size() == 1, 14.0)
	check(GameSession.players.size() == 1 and "Pedro has left" in _message() and net.phase == Network.Phase.MATCH, "the match goes on without him: %s" % _message())
	await _sleep(0, false)
	await until(func() -> bool: return "is back in the lobby" in said(0))
	check("is back in the lobby: " + Network.LINE_LOST in said(0), "he comes back too late, and reads why in the lobby")


## The other way round: he is the guest, and the phone of the host dies.
func _test_host_dies() -> void:
	Network.comes_back[Network.Phase.MATCH] = 3000
	_call_friend("host")
	await until(func() -> bool: return "code " in said(0))
	net.join(said(0).get_slice("code ", 1).left(RoomCode.LENGTH))
	await net.joined
	net.called.connect(net.report_loaded, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	net.set_ready(true)
	await until(func() -> bool: return net.phase == Network.Phase.MATCH, 60.0)
	change_scene_to_file("res://scenes/greybox.tscn")
	await until(func() -> bool: return _at("Greybox"), 60.0)
	OS.kill(_friends[0].pid)
	_friends[0].dead = true
	player = current_scene.get_node("Player")
	await until(func() -> bool: return "Lukas has lost the connection" in _message(), 9.0)
	check("Lukas has lost the connection" in _message(), "he reads: %s" % _message())
	await until(func() -> bool: return _at("SquadLobby"), 12.0)
	await until(func() -> bool: return net.is_host(), 5.0)
	check(_at("SquadLobby") and _text("Say") == Network.HOST_GONE and net.is_host() and net.line() != null, "then he is back in the lobby, in a new online room, and knows why: %s" % _text("Say"))


## What a match costs: both walk about, and a monster hunts. The server is paid by the message.
func _test_traffic() -> void:
	OS.set_environment("FRIEND_ROOMS", good)
	await _order("lag 40 20")
	await _go_in()
	var jose: Jose = level.get_node("Jose")
	jose.sleep(false)
	jose.visits.stay()
	jose.reset()
	var line := net.line()
	var before := [line.frames.duplicate(), line.bytes.duplicate()]
	var start := Time.get_ticks_msec()
	var first := Engine.get_process_frames()
	await ask("Input.action_press(\"move_forward\")")
	Input.action_press("move_forward")
	while Time.get_ticks_msec() - start < 20000:
		player.rotation.y += 0.02
		await process_frame
	Input.action_release("move_forward")
	# This game runs by --fixed-fps, so its seconds are not those of the friend.
	var ours := (Engine.get_process_frames() - first) / 60.0
	var his := (Time.get_ticks_msec() - start) / 1000.0
	var out: float = (line.frames[0] - before[0][0]) / ours
	var in_: float = (line.frames[1] - before[0][1]) / his
	# Each frame also has the envelopes of TLS, TCP and IP, about 90 bytes.
	var each: float = (line.bytes[0] - before[1][0]) / ours + (line.bytes[1] - before[1][1]) / his + 90 * (out + in_)
	check(out > 19 and out < 24 and in_ > 19 and in_ < 24, "%.0f frames a second go out and %.0f come in, %.1f KB/s, %.0f MB an hour" % [out, in_, each / 1000.0, each * 3600.0 / 1e6])

	# While the friend talks, his steps go with his voice.
	await ask(SPEAK % [3, 0.5])
	await until(func() -> bool: return net.voice.speaks(2), 5.0)
	var steps: Track = Team.it.mates[2]._track
	var came := line.frames[1] as int
	var blocks := 0
	var spoke_at := 0
	var walked := {}
	start = Time.get_ticks_msec()
	while net.voice.speaks(2) and Time.get_ticks_msec() - start < 9000:
		await process_frame
		walked[steps.told.back()[0]] = true
		if net.voice._friends[2].spoke_at != spoke_at:
			spoke_at = net.voice._friends[2].spoke_at
			blocks += 1
	his = (Time.get_ticks_msec() - start) / 1000.0
	in_ = (line.frames[1] - came) / his
	check(his > 1.0 and in_ < 21, "while he talks %.0f come in, with %.0f blocks of his voice and %.0f steps" % [in_, blocks / his, walked.size() / his])


## The phone of a friend stops or goes on, as when another app is in front.
func _sleep(number: int, on: bool) -> void:
	OS.execute("kill", ["-STOP" if on else "-CONT", str(_friends[number].pid)])


func _type_in(panel: JoinPanel, code: String) -> void:
	for key in code:
		await _tap_node(panel.get_node("%Keys/Key" + key))
	await _tap_node(panel.get_node("%Join"))
