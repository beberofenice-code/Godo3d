class_name RoomFinder
extends Node
## Rooms on the same Wi-Fi or hotspot. A host calls out once a second, everyone who looks for a room listens, and asks
## back to measure the way. Sheet docs/sketches/ui/05.

signal changed

const GAME := "BetterToBeOut"
## In ms of the real clock.
const EVERY := 1000
## A room not heard of for so long is gone.
const FORGET := 3000
const MOST_ROOMS := 12
## Nobody sends more than this. Anything longer is not from the game.
const MOST_BYTES := 400
const ASK := "?"

## Tests change it, so that several can run at once.
static var port := 8840
## Everybody on the network. Tests call only their own computer.
static var call_to := "255.255.255.255"

## Heard of: code -> {code, name, map, in, most, address, ms}
var rooms := {}

var _socket: PacketPeerUDP
## What a host calls out, or empty while only listening.
var _news := {}
var _own := ""
var _sent_at := -EVERY
var _heard := {}


## Calls out from now on. own: the host's address, to reach its part of the network too.
func call_out(news: Dictionary, own: String) -> void:
	if not _socket or not _news:
		stop()
		_socket = PacketPeerUDP.new()
		_socket.set_broadcast_enabled(true)
		_sent_at = -EVERY
	_news = news
	_own = own


## False if another app has the port. The code still works then.
func listen() -> bool:
	stop()
	_socket = PacketPeerUDP.new()
	# On Android this also asks the phone not to filter such calls out.
	_socket.set_broadcast_enabled(true)
	if _socket.bind(port) != OK:
		_socket = null
		return false
	return true


func stop() -> void:
	if _socket:
		_socket.close()
	_socket = null
	_news = {}
	rooms.clear()
	_heard.clear()


func _process(_delta: float) -> void:
	if not _socket:
		return
	if _news:
		_answer()
		if Time.get_ticks_msec() - _sent_at >= EVERY:
			_sent_at = Time.get_ticks_msec()
			_send()
	else:
		_hear()


func _send() -> void:
	var packet := JSON.stringify(_news).to_utf8_buffer()
	var to := PackedStringArray([call_to])
	if call_to == "255.255.255.255" and _own.count(".") == 3:
		# Some hotspots pass on only this one.
		to.append(_own.get_slice(".", 0) + "." + _own.get_slice(".", 1) + "." + _own.get_slice(".", 2) + ".255")
	for address in to:
		if _socket.set_dest_address(address, port) == OK:
			_socket.put_packet(packet)


## Sends a question straight back, so that whoever asked can time it.
func _answer() -> void:
	while _socket.get_available_packet_count() > 0:
		var packet := _socket.get_packet()
		if packet.size() < 32 and packet.get_string_from_ascii().begins_with(ASK):
			_socket.set_dest_address(_socket.get_packet_ip(), _socket.get_packet_port())
			_socket.put_packet(packet)


func _hear() -> void:
	var is_new := false
	while _socket.get_available_packet_count() > 0:
		var packet := _socket.get_packet()
		if packet.size() <= MOST_BYTES:
			is_new = _read(packet, _socket.get_packet_ip(), _socket.get_packet_port()) or is_new
	var now := Time.get_ticks_msec()
	for code: String in _heard.keys():
		if now - _heard[code] > FORGET:
			_heard.erase(code)
			rooms.erase(code)
			is_new = true
	if is_new:
		changed.emit()


func _read(packet: PackedByteArray, address: String, from: int) -> bool:
	var text := packet.get_string_from_utf8()
	if text.begins_with(ASK):
		var parts := text.substr(1).split(" ")
		if parts.size() != 2 or not rooms.has(parts[1]) or rooms[parts[1]].address != address:
			return false
		rooms[parts[1]].ms = clampi(Time.get_ticks_msec() - parts[0].to_int(), 1, 999)
		return true
	var json := JSON.new()
	if json.parse(text) != OK or json.data is not Dictionary or json.data.get("game") != GAME:
		return false
	var code := str(json.data.get("code")).left(RoomCode.LENGTH)
	if not RoomCode.is_whole(code) or rooms.size() >= MOST_ROOMS and not rooms.has(code):
		return false
	rooms[code] = {
		"code": code,
		"version": str(json.data.get("version")).left(24),
		"name": str(json.data.get("name")).left(16),
		"map": str(json.data.get("map")).left(16),
		"in": clampi(int(str(json.data.get("in"))), 0, 9),
		"most": clampi(int(str(json.data.get("most"))), 1, 9),
		"address": address,
		"ms": rooms[code].ms if rooms.has(code) else 0,
	}
	_heard[code] = Time.get_ticks_msec()
	_socket.set_dest_address(address, from)
	_socket.put_packet(("%s%d %s" % [ASK, Time.get_ticks_msec(), code]).to_ascii_buffer())
	return true
