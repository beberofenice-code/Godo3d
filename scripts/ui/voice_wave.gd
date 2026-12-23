class_name VoiceWave
extends Control
## A recording drawn as bars, red up to where it has played. The newest bars jump with the voice.

const STEP := 5.4
const BAR := 2.8
const LOW := 3.0
const AHEAD := Color("2c3642")
const PLAYED := Color("d93829")
const HEAD := Color("eef3f8")
## Readings of the volume for each bar.
const READINGS := 200

var _levels := PackedFloat32Array()
var _length := 1.0
var _at := 0.0


## Only works on 16 bit PCM, so import recordings with Compress Mode set to PCM.
func read(recording: AudioStreamWAV) -> void:
	_length = recording.get_length()
	_levels.resize(int(size.x / STEP))
	if recording.format != AudioStreamWAV.FORMAT_16_BITS:
		return
	var data := recording.data
	var frame := 4 if recording.stereo else 2
	var frames := data.size() / frame
	var loudest := 0.001
	for i in _levels.size():
		var sum := 0.0
		for n in READINGS:
			var at := int((i + n / float(READINGS)) / _levels.size() * frames)
			sum += absf(data.decode_s16(at * frame))
		_levels[i] = sum
		loudest = maxf(loudest, sum)
	for i in _levels.size():
		_levels[i] /= loudest


func move_to(seconds: float) -> void:
	_at = seconds
	queue_redraw()


func _draw() -> void:
	var played := clampf(_at / _length, 0.0, 1.0) * _levels.size()
	for i in _levels.size():
		var height := maxf(LOW, _levels[i] * size.y * 0.85)
		var age := played - i
		if age > 0.0 and age < 6.0 and played < _levels.size():
			height *= 1.0 + 0.3 * sin(_at * 31.0 + i * 2.1) * (1.0 - age / 6.0)
		draw_rect(Rect2(i * STEP, (size.y - height) / 2.0, BAR, height), PLAYED if age > 0.0 else AHEAD)
	if played < _levels.size():
		draw_rect(Rect2(played * STEP - 1.0, 0.0, 1.7, size.y), HEAD)
