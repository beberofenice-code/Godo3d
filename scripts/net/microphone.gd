class_name Microphone
extends RefCounted
## The microphone of this phone, as samples like those of VoiceCode.
##
## On Android the game asks the phone itself, because a phone that knows it is a talk takes out what its own speaker plays.
## The engine's own way cannot do that. It is there for phones where the first one does not work, and for all other systems.

enum Way { ANDROID, ENGINE }

const PERMISSION := "android.permission.RECORD_AUDIO"
## Exists only while Android is asked. Still there at the next start: this phone has closed the game over it, so it is not
## asked again.
const ASKING := "user://asking_microphone"
## How android.media numbers them: the source for talks, one channel, 16 bits, a read that does not wait, and that the
## recorder is there and runs.
const FOR_TALKS := 7
const ONE_CHANNEL := 16
const BITS_16 := 2
const NO_WAIT := 1
const IS_THERE := 1
const RUNS := 3
## Bytes that wait in Android for a game that is busy: half a second.
const ROOM := VoiceCode.RATE

## Tests speak here: () -> PackedByteArray, what has come since the last time.
static var instead := Callable()

var way := Way.ENGINE
var is_on := false
## The phone says that it takes out its own sounds.
var cancels_echo := false

var _is_asking := false
var _may_ask := Engine.has_singleton("AndroidRuntime") and not FileAccess.file_exists(ASKING)
## Of Java: an AudioRecord, its AcousticEchoCanceler, the ByteBuffer it writes to, and what makes bytes out of that.
var _recorder: Variant = null
var _canceler: Variant = null
var _buffer: Variant = null
var _pipe: Variant = null
var _bytes: Variant = null
## Of the engine, not shrunk yet.
var _frames := PackedVector2Array()


func _init() -> void:
	if _may_ask:
		way = Way.ANDROID


## For the next start.
func other_way() -> void:
	way = Way.ANDROID if way == Way.ENGINE and _may_ask else Way.ENGINE


func start() -> bool:
	stop()
	if instead.is_valid():
		is_on = true
	elif way == Way.ANDROID:
		_is_asking = true
		FileAccess.open(ASKING, FileAccess.WRITE).close()
		is_on = _start_android()
		if not is_on:
			_stop_android()
	else:
		is_on = AudioServer.set_input_device_active(true) == OK
	return is_on


func stop() -> void:
	if is_on and not instead.is_valid():
		if way == Way.ANDROID:
			_stop_android()
		else:
			AudioServer.set_input_device_active(false)
	is_on = false
	_frames.clear()


## What it has heard since the last time.
func read() -> PackedByteArray:
	if not is_on:
		return PackedByteArray()
	if instead.is_valid():
		return instead.call()
	return _read_android() if way == Way.ANDROID else _read_engine()


func _start_android() -> bool:
	var java := Engine.get_singleton("JavaClassWrapper")
	var recorders: Variant = java.wrap("android.media.AudioRecord")
	var least: Variant = recorders.getMinBufferSize(VoiceCode.RATE, ONE_CHANNEL, BITS_16)
	if java.get_exception() or least == null or least <= 0:
		return false
	_recorder = recorders.AudioRecord(FOR_TALKS, VoiceCode.RATE, ONE_CHANNEL, BITS_16, maxi(least, ROOM))
	if java.get_exception() or _recorder == null or _recorder.getState() != IS_THERE:
		return false
	_buffer = java.wrap("java.nio.ByteBuffer").allocateDirect(ROOM)
	_bytes = java.wrap("java.io.ByteArrayOutputStream").ByteArrayOutputStream()
	_pipe = java.wrap("java.nio.channels.Channels").newChannel(_bytes)
	if java.get_exception() or _buffer == null or _bytes == null or _pipe == null:
		return false
	# Most phones do it anyway for a talk, some want to be told.
	var cancelers: Variant = java.wrap("android.media.audiofx.AcousticEchoCanceler")
	cancels_echo = false
	if cancelers.isAvailable():
		_canceler = cancelers.create(_recorder.getAudioSessionId())
		if java.get_exception() == null and _canceler != null:
			_canceler.setEnabled(true)
			cancels_echo = java.get_exception() == null
	_recorder.startRecording()
	return java.get_exception() == null and _recorder.getRecordingState() == RUNS


func _stop_android() -> void:
	if _canceler != null:
		_canceler.release()
	if _recorder != null:
		if _recorder.getState() == IS_THERE:
			_recorder.stop()
		_recorder.release()
	_recorder = null
	_canceler = null
	_buffer = null
	_pipe = null
	_bytes = null
	_has_answered()


func _read_android() -> PackedByteArray:
	var got: Variant = _recorder.read(_buffer, ROOM, NO_WAIT)
	if got == null or got <= 0:
		return PackedByteArray()
	# Java hands out a buffer only as an object. This way it becomes bytes.
	_buffer.clear()
	_buffer.limit(got)
	_pipe.write(_buffer)
	var heard: Variant = _bytes.toByteArray()
	_bytes.reset()
	_has_answered()
	return heard if heard is PackedByteArray else PackedByteArray()


func _has_answered() -> void:
	if _is_asking:
		_is_asking = false
		DirAccess.remove_absolute(ASKING)


func _read_engine() -> PackedByteArray:
	var there := AudioServer.get_input_frames_available()
	if there > 0:
		_frames.append_array(AudioServer.get_input_frames(there))
	var samples := PackedByteArray()
	var edge := roundi(AudioServer.get_input_mix_rate() / VoiceCode.EDGES)
	while _frames.size() >= 20 * edge:
		samples.append_array(VoiceCode.shrink(_frames.slice(0, 20 * edge)))
		_frames = _frames.slice(18 * edge)
	return samples
