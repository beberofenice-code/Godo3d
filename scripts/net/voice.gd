class_name Voice
extends Node
## Co-op: the players hear each other, on the Wi-Fi and online, in the lobby and in the hospital.
##
## The microphone is off until the player of this phone taps its button, and never on outside a room or while the game is in
## the background. Then nobody has to hold anything: what it hears goes out in blocks of 60 ms, but only while somebody
## speaks. A block that gets lost is not sent again.

## Of the microphone of this phone.
signal changed
## A block with his voice goes out.
signal spoke
## Something to show the player.
signal told(text: String)
## For the diary of the test builds.
signal noted(what: String)

enum Mic { OFF, ASKING, ON }
## The first byte of every message. After the last two comes a block.
enum Says { OFF, SILENT, BEGINS, GOES_ON }

const ON_NOW := "Your microphone is on. Earphones keep the echo away."
const OFF_NOW := "Your microphone is off."
const REFUSED := "Allow the microphone for this game in the phone's settings."
const DEAD := "The microphone stays silent. Is it blocked, or is another app using it?"

## All in ms. Who has his microphone on says so at least this often, even if he is silent, and counts as off after so long.
const SHOWS := 1000
const HIDES := 2500
## After the last block he still counts as speaking for so long.
const SPEAKS := 300
const NEVER := -1000000
## In s: without a sample, or with nothing but zeros for so long, the microphone is started again: once more the same way, then
## the other way. Without samples it is off after the last try. With zeros it stays on, because some phones hand them out
## whenever nobody speaks.
const SILENT := 1.5
const EMPTY := 4.0
const TRIES := 4

var mic := Mic.OFF
var gate := SpeechGate.new()
var microphone := Microphone.new()

## Samples that do not fill a block yet. They begin with the last slice of the block before.
var _samples := PackedByteArray()
## The last blocks nobody spoke in. They go out first, or every sentence would lack its beginning.
var _before: Array[PackedByteArray] = []
## Takes along what this phone plays, for the gate.
var _output := AudioEffectCapture.new()
var _sent_at := 0
var _silent_for := 0.0
var _empty_for := 0.0
var _has_sound := false
var _tries := 0
var _is_away := false
## peer id -> Friend
var _friends: Dictionary[int, Friend] = {}


func _ready() -> void:
	_output.buffer_length = 0.5
	Network.it.team_changed.connect(_match_up)
	get_tree().on_request_permissions_result.connect(_on_answer)


## The button.
func switch() -> void:
	if mic == Mic.ON:
		close()
		told.emit(OFF_NOW)
	elif Network.it.phase < Network.Phase.LOBBY:
		return
	elif OS.has_feature("android") and not OS.request_permission(Microphone.PERMISSION):
		# Now the phone asks him, on top of the game.
		_turn(Mic.ASKING)
	else:
		_open()


func close() -> void:
	if mic == Mic.ON:
		microphone.stop()
		_listen_to_output(false)
		_send(Says.OFF)
		noted.emit("microphone off")
	_is_away = false
	_turn(Mic.OFF)


## Out of the room.
func hush() -> void:
	close()
	for id: int in _friends.keys():
		_forget(id)


## Is his microphone on? His own or a friend's.
func is_open(id: int) -> bool:
	if id == Network.it.my_id():
		return mic == Mic.ON
	return _friends.has(id) and Time.get_ticks_msec() - _friends[id].open_at < HIDES


func speaks(id: int) -> bool:
	if id == Network.it.my_id():
		return mic == Mic.ON and gate.is_open
	return _friends.has(id) and Time.get_ticks_msec() - _friends[id].spoke_at < SPEAKS


func a_friend_speaks() -> bool:
	return _friends.keys().any(speaks)


## What a friend's microphone has heard, or that it hears nothing, or that he has switched it off.
func hear(id: int, message: PackedByteArray) -> void:
	if message.is_empty():
		return
	if not _friends.has(id):
		_friends[id] = Friend.new()
		add_child(_friends[id])
	_friends[id].open_at = NEVER if message[0] == Says.OFF else Time.get_ticks_msec()
	if message.size() == 1 + VoiceCode.PACKED:
		_friends[id].hear(message.slice(1), message[0] == Says.BEGINS)


func _process(delta: float) -> void:
	if mic != Mic.ON or _is_away:
		return
	var samples := microphone.read()
	# A moment in which the game was busy is no silence.
	_silent_for = 0.0 if samples else _silent_for + minf(delta, 0.1)
	_samples.append_array(samples)
	while _samples.size() >= VoiceCode.LONG * 2:
		_on_block(_samples.slice(0, VoiceCode.LONG * 2))
		_samples = _samples.slice(VoiceCode.BLOCK * 2)
	if _silent_for > SILENT or _empty_for > EMPTY and _tries < TRIES:
		_try_again()


func _notification(what: int) -> void:
	if mic != Mic.ON:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_is_away = true
		microphone.stop()
	elif what == NOTIFICATION_APPLICATION_RESUMED and _is_away:
		_is_away = false
		_start()


func _turn(to: Mic) -> void:
	if mic != to:
		mic = to
		changed.emit()


func _on_answer(permission: String, granted: bool) -> void:
	if permission != Microphone.PERMISSION or mic != Mic.ASKING:
		return
	noted.emit("microphone allowed" if granted else "microphone not allowed")
	if granted:
		_open()
	else:
		_turn(Mic.OFF)
		told.emit(REFUSED)


func _open() -> void:
	gate = SpeechGate.new()
	_tries = 0
	_listen_to_output(true)
	_turn(Mic.ON)
	_start()
	told.emit(ON_NOW)


func _start() -> void:
	var works := microphone.start()
	noted.emit("microphone %s, way %s%s%s" % ["on" if works else "does not start", Microphone.Way.keys()[microphone.way],
			", echo canceler" if microphone.cancels_echo else "", ", try %d" % (_tries + 1) if _tries else ""])
	_samples.clear()
	_samples.resize(VoiceCode.SLICE * 2)
	_before.clear()
	_has_sound = false
	_silent_for = 0.0
	_empty_for = 0.0


func _try_again() -> void:
	var gives_nothing := _silent_for > SILENT
	_tries += 1
	microphone.stop()
	if _tries % 2 == 0:
		microphone.other_way()
	if _tries >= TRIES:
		noted.emit("microphone stays silent")
		told.emit(DEAD)
		if gives_nothing:
			close()
			return
	_start()


func _on_block(samples: PackedByteArray) -> void:
	var loudness := VoiceCode.loudness(samples)
	if not _has_sound:
		_empty_for += VoiceCode.BLOCK / float(VoiceCode.RATE)
		if loudness > 0.0:
			_has_sound = true
			_empty_for = 0.0
			_tries = 0
			noted.emit("microphone hears")
	var was_open := gate.is_open
	if not gate.hear(loudness, _what_plays()):
		_before.append(samples)
		if _before.size() > SpeechGate.STARTS:
			_before.pop_front()
		if Time.get_ticks_msec() - _sent_at > SHOWS:
			_send(Says.SILENT)
		return
	var says := Says.GOES_ON if was_open else Says.BEGINS
	for one in _before:
		_send(says, one)
		says = Says.GOES_ON
	_before.clear()
	_send(says, samples)


func _send(says: Says, samples := PackedByteArray()) -> void:
	_sent_at = Time.get_ticks_msec()
	var message := PackedByteArray([says])
	if samples:
		message.append_array(VoiceCode.pack(samples))
	Network.it.send_voice(message)
	if samples:
		spoke.emit()


func _listen_to_output(on: bool) -> void:
	if on:
		_output.clear_buffer()
		AudioServer.add_bus_effect(0, _output)
		return
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) == _output:
			AudioServer.remove_bus_effect(0, i)
			return


## How loud the phone itself has been since the last block, measured like the microphone.
func _what_plays() -> float:
	var frames := _output.get_buffer(_output.get_frames_available())
	if frames.is_empty():
		return gate.last_played()
	return VoiceCode.loudness_of(frames) * db_to_linear(AudioServer.get_bus_volume_db(0))


## Whoever has left is not heard any more.
func _match_up() -> void:
	for id: int in _friends.keys():
		if not GameSession.players.has(id):
			_forget(id)


func _forget(id: int) -> void:
	_friends[id].queue_free()
	_friends.erase(id)


## Plays what one of the others says.
class Friend:
	extends AudioStreamPlayer

	## All in frames. More than this never waits to be played.
	const MOST := VoiceCode.RATE * 7 / 10
	## When the next block comes too late, there is a gap in the middle of a word, and then it waits this long, so that more
	## of them can come in time. From then on every sentence begins a little later, and each one that follows takes a bit of
	## that back.
	const GAP := VoiceCode.RATE / 10
	const LONGER := VoiceCode.RATE * 6 / 100
	const LONGEST := VoiceCode.RATE / 4
	const SHORTER := VoiceCode.RATE / 100
	## Everybody is made this loud, as long as that takes no more than seven times. It changes within so many frames, or it
	## would click.
	const LOUD := 0.5
	const FAINTEST := 0.07
	const RAMP := 60

	var open_at := NEVER
	var spoke_at := NEVER

	var _playback: AudioStreamGeneratorPlayback
	var _room := 0
	var _head_start := LONGER
	var _peak := 0.3
	var _louder := LOUD / 0.3

	func _ready() -> void:
		var generator := AudioStreamGenerator.new()
		generator.mix_rate = VoiceCode.RATE
		generator.buffer_length = 1.0
		stream = generator
		play()
		_playback = get_stream_playback()
		_room = _playback.get_frames_available()

	func hear(packed: PackedByteArray, begins: bool) -> void:
		spoke_at = Time.get_ticks_msec()
		var waits := _room - _playback.get_frames_available()
		if waits > MOST:
			return
		if begins:
			_wait(maxi(0, _head_start - waits))
			_head_start = maxi(0, _head_start - SHORTER)
		elif waits == 0:
			_wait(GAP)
			_head_start = mini(_head_start + LONGER, LONGEST)
		_playback.push_buffer(_as_loud(VoiceCode.unpack(packed)))

	func _wait(frames: int) -> void:
		var nothing := PackedVector2Array()
		nothing.resize(frames)
		_playback.push_buffer(nothing)

	func _as_loud(frames: PackedVector2Array) -> PackedVector2Array:
		var most := 0.0
		for i in range(0, frames.size(), 3):
			most = maxf(most, absf(frames[i].x))
		_peak = maxf(most, maxf(_peak * 0.985, FAINTEST))
		var was := _louder
		_louder = LOUD / _peak
		var loud := Transform2D(Vector2(_louder, 0), Vector2(0, _louder), Vector2.ZERO) * frames
		if absf(was / _louder - 1.0) > 0.03:
			for i in RAMP:
				loud[i] *= lerpf(was / _louder, 1.0, float(i) / RAMP)
		return loud
