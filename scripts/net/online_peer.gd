class_name OnlinePeer
extends MultiplayerPeerExtension
## The line between phones that are not on the same Wi-Fi: each calls a small server on the internet, which passes on what
## they say to each other. The server is in relay/src/index.js, where it also says how the two talk.
##
## For the rest of the game this is a line like any other. When it is cut it calls again by itself, and sends once more what
## has to arrive. So a gap in the network, or a look into another app, does not end the match.

## The room is there, and we are in it.
signal opened
## Cut, or there again.
signal line_changed(is_up: bool)
## He has gone silent but may come back, or he is back.
signal away_changed(id: int, is_away: bool)

## Why a line has ended for good, as the server numbers it.
enum End { UNREACHABLE = 0, LEFT = 4000, NO_ROOM, FULL, TAKEN, KICKED, HOST_GONE, BAD, OLD }
enum Says { CAME = 1, LEFT = 2, AWAY = 3, BACK = 4, KICK = 9 }

const VERSION := 1
## All in ms. What may get lost waits so long for company, because the server counts every frame.
const EVERY := 45
## Says something at least so often, and confirms what it has heard after so long.
const BEAT := 2000
const CONFIRMS := 200
## Without an answer for so long it calls again.
const SILENT := 6000
const PAUSES: Array[int] = [0, 500, 1000, 2000]
const ONE_CALL := 10000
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
var is_up := false
## Who is in the room besides us: peer id -> since when he is silent, or 0.
var peers: Dictionary[int, int] = {}
## Frames and bytes, for tests: [out, in]
var frames := [0, 0]
var bytes := [0, 0]

var _url := ""
var _key := Crypto.new().generate_random_bytes(16).hex_encode()
var _hosts := false
var _id := 0
var _status := MultiplayerPeer.CONNECTION_CONNECTING
var _socket: WebSocketPeer

var _cut_at := 0
var _called_at := 0
var _call_at := 0
var _calls := 0
var _polled_at := 0
var _said_at := 0
## Since when an answer is missing, and since when we owe one. 0: neither.
var _asked_at := 0
var _owes_at := 0

## Heard and not yet handed on: [from, how, bytes]. From 0 is the server.
var _letters: Array[Array] = []
## So many of them come before the next word of the server.
var _free := 0
var _got := 0
## Said and not yet confirmed, the oldest first: [number, at, frame]. An empty frame is not worth saying again.
var _flying: Array[Array] = []
var _kept := 0
var _number := 0
var _out := PackedByteArray()
var _must_arrive := false
var _is_flushing := false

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


func _poll() -> void:
	if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	var now := Time.get_ticks_msec()
	if now - _polled_at > BEAT:
		# The game was asleep, or loading. Nobody can have answered it in time.
		_said_at = 0
		_asked_at = 0
	_polled_at = now
	_look_at_line(now)
	_count()
	while _free == 0 and _letters:
		var word: PackedByteArray = _letters.pop_front()[2]
		if word.size() == 2:
			_on_word(word[0], word[1])
		_count()
	_flush()


func _look_at_line(now: int) -> void:
	if _socket == null:
		if now - _cut_at > patience:
			_end(End.UNREACHABLE)
		elif now >= _call_at:
			_call(now)
		return
	_socket.poll()
	while _socket.get_available_packet_count() > 0:
		var packet := _socket.get_packet()
		frames[1] += 1
		bytes[1] += packet.size()
		if _socket.was_string_packet():
			_on_welcome(packet.get_string_from_utf8(), now)
		elif is_up:
			_hear(packet, now)
	if _socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_on_cut(_socket.get_close_code(), now)
	elif is_up and _asked_at and now - _asked_at > SILENT or not is_up and now - _called_at > ONE_CALL:
		_on_cut(-1, now)


func _call(now: int) -> void:
	_calls += 1
	_called_at = now
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 1 << 19
	_socket.outbound_buffer_size = KEEPS * 2
	_socket.handshake_headers = PackedStringArray([
		"X-Version: %d" % VERSION, "X-As: %s" % ("host" if _hosts else "guest"), "X-Key: %s" % _key,
		"X-Got: %d" % _got, "X-Back: %d" % int(is_in())])
	if _socket.connect_to_url(_url, trusted) != OK:
		_on_cut(-1, now)


func _on_cut(code: int, now: int) -> void:
	_socket = null
	if code >= End.LEFT:
		_end(code)
		return
	if is_up:
		is_up = false
		_calls = 0
		_cut_at = now
		line_changed.emit(false)
	_call_at = now + PAUSES[mini(_calls, PAUSES.size() - 1)]


func _end(code: int) -> void:
	why = code
	is_up = false
	_socket = null
	_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	_letters.clear()
	_free = 0


func _on_welcome(text: String, now: int) -> void:
	var says: Variant = JSON.parse_string(text)
	if says is not Dictionary or is_up:
		return
	_socket.set_no_delay(true)
	is_up = true
	_asked_at = 0
	_owes_at = 0
	_said_at = 0
	if not is_in():
		_id = int(says.id)
		_status = MultiplayerPeer.CONNECTION_CONNECTED
		for one: Array in says.peers:
			_letters.append([0, 0, PackedByteArray([Says.CAME, int(one[0])])])
			if one[1]:
				_letters.append([0, 0, PackedByteArray([Says.AWAY, int(one[0])])])
		opened.emit()
		return
	if says.new:
		# The server has forgotten the room, and everybody who was in it. Ours stays open under the same code.
		_got = 0
		_flying.clear()
		_kept = 0
		for id in peers:
			_letters.append([0, 0, PackedByteArray([Says.LEFT, id])])
	_confirm(int(says.got))
	_flying = _flying.filter(func(one: Array) -> bool: return not one[2].is_empty())
	for one in _flying:
		one[1] = now
		_send(one[2], now)
	line_changed.emit(true)


func _hear(frame: PackedByteArray, now: int) -> void:
	if frame.size() < HEAD:
		return
	_asked_at = 0
	_confirm(frame.decode_u32(4))
	var number := frame.decode_u32(0)
	# A sign of life, or heard before the line was cut.
	if number <= _got:
		return
	_got = number
	if not _owes_at:
		_owes_at = now
	var at := HEAD
	while at + LABEL <= frame.size():
		var size := frame.decode_u32(at + 2)
		_letters.append([frame[at], frame[at + 1], frame.slice(at + LABEL, at + LABEL + size)])
		at += LABEL + size


func _on_word(what: int, id: int) -> void:
	match what:
		Says.CAME when not peers.has(id):
			peers[id] = 0
			peer_connected.emit(id)
		Says.LEFT when peers.has(id):
			peers.erase(id)
			peer_disconnected.emit(id)
		Says.AWAY when peers.has(id):
			peers[id] = Time.get_ticks_msec()
			away_changed.emit(id, true)
		Says.BACK when peers.has(id):
			peers[id] = 0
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
	if not must and (not is_up or _flying and Time.get_ticks_msec() - _flying[0][1] > LATE):
		return
	var at := _out.size()
	_out.resize(at + LABEL)
	_out[at] = to
	_out[at + 1] = how
	_out.encode_u32(at + 2, what.size())
	_out.append_array(what)
	_must_arrive = _must_arrive or must
	if _out.size() + _kept > KEEPS:
		_end.call_deferred(End.BAD)
	elif not _is_flushing:
		# With whatever else is said in this frame.
		_is_flushing = true
		_flush.call_deferred()


func _flush() -> void:
	_is_flushing = false
	if not is_up:
		return
	var now := Time.get_ticks_msec()
	if _out and (_must_arrive or now - _said_at >= EVERY):
		_number += 1
		var frame := _frame(_number)
		frame.append_array(_out)
		_flying.append([_number, now, frame if _must_arrive else PackedByteArray()])
		_kept += _flying.back()[2].size()
		_out.clear()
		_must_arrive = false
		_send(frame, now)
	elif now - _said_at >= BEAT or _owes_at and now - _owes_at >= CONFIRMS:
		_send(_frame(0), now)


func _frame(number: int) -> PackedByteArray:
	var frame := PackedByteArray()
	frame.resize(HEAD)
	frame.encode_u32(0, number)
	return frame


func _send(frame: PackedByteArray, now: int) -> void:
	frame.encode_u32(4, _got)
	_said_at = now
	_owes_at = 0
	if not _asked_at:
		_asked_at = now
	frames[0] += 1
	bytes[0] += frame.size()
	_socket.send(frame)


func _close() -> void:
	if is_up:
		_must_arrive = true
		_flush()
		_socket.close(End.LEFT)
	_end(End.LEFT)


func _disconnect_peer(id: int, force: bool) -> void:
	if not _hosts or not peers.has(id):
		return
	_put(0, MultiplayerPeer.TRANSFER_MODE_RELIABLE, PackedByteArray([Says.KICK, id]))
	if force:
		peers.erase(id)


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
