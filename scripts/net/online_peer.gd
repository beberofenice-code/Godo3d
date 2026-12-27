class_name OnlinePeer
extends MultiplayerPeerExtension
## The line between phones that are not on the same Wi-Fi: each calls a small server on the internet, which passes on what
## they say to each other. The server is in relay/src/index.js, where it also says how the two talk.
##
## For the rest of the game this is a line like any other. When it goes silent it calls once more while the old line stays
## open, and goes on with the one that answers. What has to arrive is sent again. So a gap in the network, a change from Wi-Fi
## to mobile data, or a look into another app does not end the match, and most of the time nobody notices.

## The room is there, and we are in it.
signal opened
## Gone for so long that he should know, or there again.
signal line_changed(is_up: bool)
## A new line has taken the place of the old one, so many ms after its last answer.
signal renewed(after: int)
## He has gone silent but may come back, or he is back.
signal away_changed(id: int, is_away: bool)

## Why a line has ended for good, as the server numbers it.
enum End { UNREACHABLE = 0, LEFT = 4000, NO_ROOM, FULL, TAKEN, KICKED, HOST_GONE, BAD, OLD }
enum Says { CAME = 1, LEFT = 2, AWAY = 3, BACK = 4, KICK = 9 }

const VERSION := 1
## The server closes an old line with it when the new one is there.
const MOVED := 4008
## All in ms. It gives a sign of life at least so often, and so long after anything was said or heard, if nothing follows. The
## server answers those at once.
const BEAT := 2000
const QUIET := 200
## Without an answer for so long it calls once more, on a slow line after so many of the usual trips.
const DOUBTS := 800
const DOUBT_TRIPS := 3.0
## Without one for so long he is told. If the line of a friend is cut, he is told so long after the last word from there.
const TELLS := 3000
const MISSES := 1500
## A game that was asleep or busy for so long has not given anybody the time to answer.
const NAP := 500
## From one call to the next at least, and how long each may take. The first ones are short, because what gets lost on the way
## is not heard of again, but on a slow line none is shorter than so many trips.
const PAUSES: Array[int] = [250, 250, 500, 500, 500, 1000, 1000, 1000, 2000]
const ONE_CALL: Array[int] = [1500, 2000, 3000, 5000]
const CALL_TRIPS := 5.0
## A call that fails sooner has reached nobody, because there is no network at all. It costs nothing, so the next one soon
## follows.
const NOBODY := 150
## Not confirmed after so long: the line is jammed. Then only what must arrive goes out.
const LATE := 1000
## In bytes: before each frame, before each packet, and what it keeps at most for a line that is cut.
const HEAD := 8
const LABEL := 6
const KEEPS := 1 << 20

## Set by tests only, see tests/coop_friend.gd. Null: the authorities every phone knows.
static var trusted: TLSOptions = null

## How long it goes on calling before it gives up, in ms.
var patience := 12000
var why := End.UNREACHABLE
## As far as he is told.
var is_up := false
## Who is in the room besides us: peer id -> since when he is silent, or 0.
var peers: Dictionary[int, int] = {}
## How often a new line has taken over.
var renewals := 0
## Frames and bytes, for tests: [out, in]
var frames := [0, 0]
var bytes := [0, 0]

var _url := ""
var _key := Crypto.new().generate_random_bytes(16).hex_encode()
var _hosts := false
var _id := 0
var _status := MultiplayerPeer.CONNECTION_CONNECTING
## The line, and the next one while it is being called. Either can be missing.
var _socket: WebSocketPeer
var _next: WebSocketPeer

## Since when he is told that there is no line, or since the beginning.
var _cut_at := 0
var _called_at := 0
var _call_at := 0
## Since the last line that worked.
var _calls := 0
var _polled_at := 0
## When the next sign of life is due.
var _sign_at := 0
## Since when nothing has been heard, although something was said. 0: all is well.
var _asked_at := 0
## How long it usually takes until something is confirmed. Before the first line this is a guess.
var _trip := 800.0
## When the last word came from a friend, and those he knows to be silent: peer id -> ms, peer id -> true
var _heard_at := {}
var _missed := {}

## Heard and not yet handed on: [from, how, bytes]. From 0 is the server.
var _letters: Array[Array] = []
## So many of them come before the next word of the server.
var _free := 0
var _got := 0
## Said and not yet confirmed, the oldest first: [number, at, frame]. An empty frame is not worth saying again.
var _flying: Array[Array] = []
var _kept := 0
var _number := 0
## Said and not sent yet: all of it, what of it must arrive, and in which frame of the game that began.
var _out := PackedByteArray()
var _must := PackedByteArray()
var _out_since := 0

var _target := 0
var _channel := 0
var _mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _refuses := false


func _init(server: String, code: String, hosts: bool) -> void:
	_url = "%s/room/%s" % [server, code]
	_hosts = hosts
	_cut_at = Time.get_ticks_msec()
	_polled_at = _cut_at


## For how long nothing has been heard of him, in ms.
func silent_for(id: int) -> int:
	return Time.get_ticks_msec() - peers[id] if peers.get(id, 0) else 0


## In the room, even if the line is cut right now.
func is_in() -> bool:
	return _id != 0


## At the end of every frame of the game: all that was said in it goes out as one message, because the server counts them.
func say() -> void:
	if _socket == null:
		return
	var now := Time.get_ticks_msec()
	if _out:
		_number += 1
		var again := _frame(_number, _must) if _must else PackedByteArray()
		_flying.append([_number, now, again])
		_kept += again.size()
		_send(_frame(_number, _out), now)
		_out.clear()
		_must.clear()
	elif now >= _sign_at:
		_send(_frame(0), now)


func _poll() -> void:
	if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	var now := Time.get_ticks_msec()
	if now - _polled_at > NAP:
		_sign_at = 0
		_called_at = now
		_asked_at = 0 if _socket else now
		for one in _flying:
			one[1] = now
	_polled_at = now
	_look_at_line(now)
	if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	_count()
	while _free == 0 and _letters:
		var word: PackedByteArray = _letters.pop_front()[2]
		if word.size() == 2:
			_on_word(word[0], word[1])
		_count()
	for id in peers:
		if peers[id] and now - _heard_at.get(id, peers[id]) > MISSES and not _missed.has(id):
			_missed[id] = true
			away_changed.emit(id, true)
	# For whoever does not call it himself.
	if _out_since != Engine.get_process_frames():
		say()


func _look_at_line(now: int) -> void:
	if _socket:
		_listen(now)
	if _next:
		_wait_for_next(now)
	if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	if _next == null and now >= _call_at and (_socket == null or _waits(now) > maxf(DOUBTS, _trip * DOUBT_TRIPS)):
		_call(now)
	if is_up and _waits(now) > TELLS:
		is_up = false
		_cut_at = now
		line_changed.emit(false)
	elif not is_up and now - _cut_at > patience:
		_end(End.UNREACHABLE)


## For how long an answer is missing, in ms.
func _waits(now: int) -> int:
	return now - mini(_asked_at if _asked_at else now, _flying[0][1] if _flying else now)


func _listen(now: int) -> void:
	_socket.poll()
	while _socket.get_available_packet_count() > 0:
		var packet := _socket.get_packet()
		frames[1] += 1
		bytes[1] += packet.size()
		_hear(packet, now)
	if _socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		return
	var code := _socket.get_close_code()
	_socket = null
	_out = _must.duplicate()
	if _is_final(code):
		_end(code)
		return
	if not _asked_at:
		_asked_at = now
	if _next == null:
		_calls = 0
		_call_at = now


func _call(now: int) -> void:
	_calls += 1
	_called_at = now
	_next = WebSocketPeer.new()
	_next.inbound_buffer_size = 1 << 19
	_next.outbound_buffer_size = KEEPS * 2
	_next.handshake_headers = PackedStringArray([
		"X-Version: %d" % VERSION, "X-As: %s" % ("host" if _hosts else "guest"), "X-Key: %s" % _key,
		"X-Got: %d" % _got, "X-Back: %d" % int(is_in())])
	_next.connect_to_url(_url, trusted)


## The old line may answer again meanwhile. The new one takes over all the same, because the server has already moved to it.
func _wait_for_next(now: int) -> void:
	_next.poll()
	if _next.get_available_packet_count() > 0:
		_on_welcome(_next.get_packet().get_string_from_utf8(), now)
	elif _next.get_ready_state() == WebSocketPeer.STATE_CLOSED or now - _called_at > maxf(ONE_CALL[mini(_calls, ONE_CALL.size()) - 1], _trip * CALL_TRIPS):
		var code := _next.get_close_code()
		_next = null
		_call_at = _called_at + PAUSES[mini(_calls, PAUSES.size()) - 1]
		if now - _called_at < NOBODY:
			_call_at = _called_at + PAUSES[0]
			_calls -= 1
		if _is_final(code):
			_end(code)


func _is_final(code: int) -> bool:
	return code >= End.LEFT and code != MOVED


func _end(code: int) -> void:
	why = code
	is_up = false
	_socket = null
	_next = null
	_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	_letters.clear()
	_free = 0


func _on_welcome(text: String, now: int) -> void:
	var says: Variant = JSON.parse_string(text)
	if says is not Dictionary:
		return
	var silent := _waits(now)
	_socket = _next
	_next = null
	_calls = 0
	_call_at = 0
	# TCP, TLS and the WebSocket have taken one each. Whatever it knows from the line before still counts, because it learns
	# quickly when this one is better.
	_trip = maxf(_trip if is_in() else 0.0, (now - _called_at) / 3.0)
	_socket.set_no_delay(true)
	_asked_at = 0
	_sign_at = 0
	if is_in():
		_go_on(says, now)
		_on_answer(now)
		renewals += 1
		renewed.emit(silent)
	else:
		is_up = true
		_id = int(says.id)
		_status = MultiplayerPeer.CONNECTION_CONNECTED
		for one: Array in says.peers:
			_letters.append([0, 0, PackedByteArray([Says.CAME, int(one[0])])])
			if one[1]:
				_letters.append([0, 0, PackedByteArray([Says.AWAY, int(one[0])])])
		opened.emit()
	_listen(now)


## On a new line, where the old one has ended.
func _go_on(says: Dictionary, now: int) -> void:
	if says.new:
		# The server has forgotten the room, and everybody who was in it. Ours stays open under the same code.
		_got = 0
		_flying.clear()
		_kept = 0
		for id in peers:
			_letters.append([0, 0, PackedByteArray([Says.LEFT, id])])
	_confirm(int(says.got))
	# What was lost and is not worth saying again.
	_flying = _flying.filter(func(one: Array) -> bool: return not one[2].is_empty())
	for one in _flying:
		one[1] = now
		_send(one[2], now)


func _on_answer(now: int) -> void:
	if _next == null:
		_calls = 0
	if not is_up and _waits(now) < DOUBTS:
		is_up = true
		line_changed.emit(true)


func _hear(frame: PackedByteArray, now: int) -> void:
	if frame.size() < HEAD:
		return
	_asked_at = 0
	var confirmed := frame.decode_u32(4)
	if _flying and _flying[0][0] <= confirmed:
		_trip = lerpf(_trip, now - _flying[0][1], 0.1)
	_confirm(confirmed)
	_on_answer(now)
	var number := frame.decode_u32(0)
	# A sign of life, or heard before the line was cut.
	if number <= _got:
		return
	_got = number
	_sign_at = mini(_sign_at, now + QUIET)
	var at := HEAD
	while at + LABEL <= frame.size():
		var size := frame.decode_u32(at + 2)
		_letters.append([frame[at], frame[at + 1], frame.slice(at + LABEL, at + LABEL + size)])
		_heard_at[frame[at]] = now
		at += LABEL + size


func _on_word(what: int, id: int) -> void:
	match what:
		Says.CAME when not peers.has(id):
			peers[id] = 0
			peer_connected.emit(id)
		Says.LEFT when peers.has(id):
			peers.erase(id)
			_missed.erase(id)
			peer_disconnected.emit(id)
		Says.AWAY when peers.has(id):
			peers[id] = Time.get_ticks_msec()
		Says.BACK when peers.has(id):
			peers[id] = 0
			if _missed.erase(id):
				away_changed.emit(id, false)


func _count() -> void:
	_free = 0
	while _free < _letters.size() and _letters[_free][0] != 0:
		_free += 1


func _confirm(number: int) -> void:
	while _flying and _flying[0][0] <= number:
		_kept -= _flying.pop_front()[2].size()


func _put(to: int, how: int, what: PackedByteArray) -> void:
	var must := how & 3 == MultiplayerPeer.TRANSFER_MODE_RELIABLE
	if not must and (_socket == null or _flying and Time.get_ticks_msec() - _flying[0][1] > LATE):
		return
	if _out.is_empty():
		_out_since = Engine.get_process_frames()
	var label := PackedByteArray([to, how, 0, 0, 0, 0])
	label.encode_u32(2, what.size())
	_out.append_array(label)
	_out.append_array(what)
	if must:
		_must.append_array(label)
		_must.append_array(what)
	if _must.size() + _kept > KEEPS:
		_end.call_deferred(End.BAD)


func _frame(number: int, what := PackedByteArray()) -> PackedByteArray:
	var frame := PackedByteArray()
	frame.resize(HEAD)
	frame.encode_u32(0, number)
	frame.append_array(what)
	return frame


func _send(frame: PackedByteArray, now: int) -> void:
	frame.encode_u32(4, _got)
	_sign_at = now + (QUIET if frame.decode_u32(0) else BEAT)
	if not _asked_at:
		_asked_at = now
	frames[0] += 1
	bytes[0] += frame.size()
	if _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.send(frame)


func _close() -> void:
	say()
	for one: WebSocketPeer in [_socket, _next]:
		if one:
			one.close(End.LEFT)
	_end(End.LEFT)


func _disconnect_peer(id: int, force: bool) -> void:
	if not _hosts or not peers.has(id):
		return
	_put(0, MultiplayerPeer.TRANSFER_MODE_RELIABLE, PackedByteArray([Says.KICK, id]))
	if force:
		peers.erase(id)
		_missed.erase(id)


func _put_packet_script(what: PackedByteArray) -> Error:
	if _status != MultiplayerPeer.CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	for id in peers:
		if id == _target or _target <= 0 and id != -_target:
			_put(id, _mode | _channel << 2, what)
	return OK


func _get_packet_script() -> PackedByteArray:
	if _free == 0:
		return PackedByteArray()
	_free -= 1
	return _letters.pop_front()[2]


func _get_available_packet_count() -> int:
	return _free


func _get_packet_peer() -> int:
	return _letters[0][0] if _free else 0


func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return (_letters[0][1] & 3 if _free else 0) as MultiplayerPeer.TransferMode


func _get_packet_channel() -> int:
	return _letters[0][1] >> 2 if _free else 0


func _get_max_packet_size() -> int:
	return 1 << 16


func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return _status


func _get_unique_id() -> int:
	return _id


func _is_server() -> bool:
	return _hosts


## Guests talk to each other through the server, not through the phone of the host.
func _is_server_relay_supported() -> bool:
	return false


func _set_target_peer(id: int) -> void:
	_target = id


func _set_transfer_channel(channel: int) -> void:
	_channel = channel


func _get_transfer_channel() -> int:
	return _channel


func _set_transfer_mode(mode: MultiplayerPeer.TransferMode) -> void:
	_mode = mode


func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return _mode


func _set_refuse_new_connections(on: bool) -> void:
	_refuses = on


func _is_refusing_new_connections() -> bool:
	return _refuses
