class_name VoiceCode
extends RefCounted
## Makes voices small enough to send: 60 ms become 296 bytes, with the sound code the engine has anyway (QOA).

const RATE := 12000
## Samples of a block, 60 ms. All samples here are 16 bit, and one channel.
const BLOCK := 720
## QOA packs 20 samples into 8 bytes. What stands before them is the same for every block of ours, so it is not sent.
const SLICE := 20
const SLICE_BYTES := 8
const HEAD := 32
## A packed sound begins rough. So each block begins with the last slice of the one before, and nobody hears that one.
const LONG := SLICE + BLOCK
const PACKED := LONG / SLICE * SLICE_BYTES
## With so many empty ones the engine begins every sound.
const EMPTY := 2
## The engine's sound is made smaller in pieces that overlap, because a filter needs what comes before and after. An edge is
## 1/300 s: 40 samples of ours, and 147 frames at 44100 Hz. A block has 18 of them.
const EDGES := 300
const EDGE := 40
## How a sound file numbers what is in it.
const WHOLE := 1
const BROKEN := 3

static var _head := PackedByteArray()


## LONG samples.
static func pack(samples: PackedByteArray) -> PackedByteArray:
	return _stream(samples, WHOLE, true).data.slice(HEAD)


## A block to play, RATE frames a second.
static func unpack(packed: PackedByteArray) -> PackedVector2Array:
	if _head.is_empty():
		# A slice longer than what comes, because the engine never plays the last few samples of a sound.
		var silence := PackedByteArray()
		silence.resize((LONG + SLICE) * 2)
		_head = _stream(silence, WHOLE, true).data.slice(0, HEAD)
	var whole := _head + packed
	whole.resize(whole.size() + SLICE_BYTES)
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_QOA
	# As fast as the engine mixes, so that it hands out every sample as it is.
	sound.mix_rate = roundi(AudioServer.get_mix_rate())
	sound.data = whole
	var playback := sound.instantiate_playback()
	playback.start()
	return playback.mix_audio(1.0, EMPTY + LONG).slice(EMPTY + SLICE)


## Frames of the engine, a block and an edge on both sides, become the samples of that block. As a picture one pixel high,
## because the engine makes pictures smaller fast and well.
static func shrink(frames: PackedVector2Array) -> PackedByteArray:
	var picture := Image.create_from_data(frames.size(), 1, false, Image.FORMAT_RGF, frames.to_byte_array())
	picture.resize(BLOCK + 2 * EDGE, 1, Image.INTERPOLATE_LANCZOS)
	return _stream(picture.get_data().slice(EDGE * 8, (EDGE + BLOCK) * 8), BROKEN, false).data


## How loud they are, by the changes from one sample to the next, so that voices count for more than bumps and rumbling.
## 0 to 1.
static func loudness(samples: PackedByteArray) -> float:
	var sum := 0.0
	var count := 0
	for i in range(2, samples.size() - 1, 6):
		var change := samples.decode_s16(i) - samples.decode_s16(i - 2)
		sum += change * change
		count += 1
	return sqrt(sum / maxi(count, 1)) / 32768.0


## The same of the engine's frames. Four of them count as one sample: near enough, and much faster than to shrink them well.
static func loudness_of(frames: PackedVector2Array) -> float:
	if frames.size() < 16:
		return 0.0
	var picture := Image.create_from_data(frames.size(), 1, false, Image.FORMAT_RGF, frames.to_byte_array())
	picture.generate_mipmaps()
	var from := picture.get_mipmap_offset(2)
	var rough := picture.get_data().slice(from, from + frames.size() / 4 * 8).to_vector2_array()
	var sum := 0.0
	var count := 0
	for i in range(1, rough.size(), 3):
		var change := rough[i] - rough[i - 1]
		sum += (change.x + change.y) ** 2 / 4.0
		count += 1
	return sqrt(sum / count)


## The engine only packs sounds that come as a file: whole numbers of one channel, or broken ones of two.
static func _stream(sound: PackedByteArray, holds: int, packed: bool) -> AudioStreamWAV:
	var channels := 1 if holds == WHOLE else 2
	var frame := 2 if holds == WHOLE else 8
	var file := "RIFF....WAVEfmt ....................data....".to_ascii_buffer()
	file.encode_u32(4, sound.size() + 36)
	file.encode_u32(16, 16)
	file.encode_u16(20, holds)
	file.encode_u16(22, channels)
	file.encode_u32(24, RATE)
	file.encode_u32(28, RATE * frame)
	file.encode_u16(32, frame)
	file.encode_u16(34, frame / channels * 8)
	file.encode_u32(40, sound.size())
	file.append_array(sound)
	return AudioStreamWAV.load_from_buffer(file, {"force/mono": true, "compress/mode": 2 if packed else 0})
