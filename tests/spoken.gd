extends RefCounted
## Speaks into the microphone of a copy of the game, as fast as a real voice, and listens to what a copy plays. For tests:
##   spoken = load("res://tests/spoken.gd").new("res://assets/characters/pedro/sounds/line_3.wav")
##   Microphone.instead = spoken.hears
## Somebody has to keep it, or it is gone after that line.

const RATE := VoiceCode.RATE

## 16 bit, one channel.
var samples: PackedByteArray
## When the first word was spoken, by the clock of the whole computer.
var began := 0.0
var is_over := false
var _started := 0
var _given := 0


## With `waits` seconds of a quiet room before it.
func _init(path: String, waits := 0.0, loud := 0.5) -> void:
	var sound: AudioStream = load(path)
	var playback := sound.instantiate_playback()
	playback.start()
	var frames: PackedVector2Array = playback.mix_audio(1.0, int(sound.get_length() * AudioServer.get_mix_rate()))
	_hum(int(waits * RATE))
	samples.append_array(as_samples(frames, loud))
	_started = Time.get_ticks_usec()
	began = Time.get_unix_time_from_system() + waits


func _hum(count: int) -> void:
	var at := samples.size()
	samples.resize(at + count * 2)
	for i in range(at, samples.size(), 2):
		samples.encode_s16(i, randi_range(-4, 4))


## What the engine plays or records, as samples like those of VoiceCode.
static func as_samples(frames: PackedVector2Array, loud := 1.0) -> PackedByteArray:
	var most := 0.0001
	for i in range(0, frames.size(), 5):
		most = maxf(most, absf(frames[i].x))
	if loud > 0.0:
		frames = Transform2D(Vector2(loud / most, 0), Vector2(0, loud / most), Vector2.ZERO) * frames
	var all := PackedByteArray()
	var edge := roundi(AudioServer.get_mix_rate() / VoiceCode.EDGES)
	for at in range(0, frames.size() - 20 * edge, 18 * edge):
		all.append_array(VoiceCode.shrink(frames.slice(at, at + 20 * edge)))
	return all


## What has come since the last time. After the last word the room again.
func hears() -> PackedByteArray:
	var until := int((Time.get_ticks_usec() - _started) * 0.000001 * RATE)
	if until * 2 > samples.size():
		is_over = true
		_hum(until - samples.size() / 2)
	var part := samples.slice(_given * 2, until * 2)
	_given = until
	return part


## How loud each 20 ms is.
static func hills(of: PackedByteArray) -> PackedFloat32Array:
	var all := PackedFloat32Array()
	for at in range(0, of.size() - 480, 480):
		all.append(VoiceCode.loudness(of.slice(at, at + 480)))
	return all


## How well the second goes together with what was said in the first, 0 to 1, and how much later it is, in s. Half a second at
## a time, because a voice from far away may stop for a moment and go on.
static func same(first: PackedByteArray, second: PackedByteArray, latest := 3.0) -> Array:
	const PART := 25
	var a := hills(first)
	var b := hills(second)
	var all := 0.0
	var lates: Array[float] = []
	for from in range(0, a.size() - PART, PART):
		if Array(a.slice(from, from + PART)).max() < 0.01:
			continue
		var best := 0.0
		var best_late := 0.0
		for late in mini(int(latest * 50), b.size() - from - PART):
			var follows := _follows(a, from, b, from + late, PART)
			if follows > best:
				best = follows
				best_late = late * 0.02
		all += best
		lates.append(best_late)
	lates.sort()
	return [all / maxi(lates.size(), 1), lates[lates.size() / 2] if lates else 0.0]


static func _follows(a: PackedFloat32Array, at: int, b: PackedFloat32Array, to: int, count: int) -> float:
	var x := 0.0
	var y := 0.0
	var xx := 0.0
	var yy := 0.0
	var xy := 0.0
	for i in count:
		x += a[at + i]
		y += b[to + i]
		xx += a[at + i] ** 2
		yy += b[to + i] ** 2
		xy += a[at + i] * b[to + i]
	return (xy * count - x * y) / sqrt(maxf((xx * count - x * x) * (yy * count - y * y), 1e-20))
