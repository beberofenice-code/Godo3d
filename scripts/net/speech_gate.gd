class_name SpeechGate
extends RefCounted
## Says when somebody speaks into the microphone, so that silence is not sent. It also keeps back what only comes out of the
## phone's own speaker, or a friend would hear himself, and every step of the game twice.
##
## It goes by blocks of 60 ms, and by how loud each one is: in the microphone, and in what the phone plays. See VoiceCode.
## Twice a second it looks back at the last ten. The quietest blocks show how much the room hums. What the phone plays comes
## back after a certain time, and weaker by a certain factor; it finds both. A voice is louder than all that.

## So many times louder than the hum, and than what comes back.
const OVER_NOISE := 2.2
const OVER_ECHO := 2.0
## Quieter than this is never a voice.
const LEAST := 0.0006
## So many loud blocks in a row are a voice and not a finger that knocks on the glass.
const STARTS := 2
## Going on takes less than starting. And after the last loud block it goes on for a while, because words have gaps: after a
## cough for a moment, in the middle of a sentence for half a second.
const EASIER := 0.75
const SHORTEST := 2
const LONGEST := 8
## Blocks it looks back at, and how often.
const KEEPS := 160
const EVERY := 8
## One in ten blocks is as quiet as the room.
const QUIET := 0.1
## What the phone plays comes back within so many blocks. It learns from those in which it played louder than this, and not
## before there are enough of them. In three of ten nobody talks over it.
const LATEST := 7
const PLAYS := 0.002
const ENOUGH := 16
const ALONE := 0.3

var is_open := false
## Of the last block.
var level := 0.0
## Until it has listened for half a second, nothing is loud enough.
var noise := 1.0
## Of what the phone plays: so much comes back, after so many blocks. Until it knows better, all of it.
var echo := 1.0
var late := 2

var _heard := PackedFloat32Array()
var _played := PackedFloat32Array()
var _since := 0
var _loud := 0
var _spoken := 0
var _goes_on := 0


## The next block. True: somebody speaks.
func hear(heard: float, played: float) -> bool:
	level = heard
	_heard.append(heard)
	_played.append(played)
	if _heard.size() > KEEPS:
		_heard.remove_at(0)
		_played.remove_at(0)
	_since += 1
	if _since == EVERY:
		_since = 0
		_learn()
	var comes_back := echo * _played_at(_played.size() - 1 - late)
	var least := maxf(LEAST, Vector2(noise * OVER_NOISE, comes_back * OVER_ECHO).length())
	_loud = _loud + 1 if heard > least * (EASIER if is_open else 1.0) else 0
	if _loud >= STARTS or is_open and _loud > 0:
		_spoken += 1
		_goes_on = mini(SHORTEST + _spoken, LONGEST)
	else:
		_goes_on = maxi(0, _goes_on - 1)
	is_open = _goes_on > 0
	if not is_open:
		_spoken = 0
	return is_open


func last_played() -> float:
	return _played[-1] if _played else 0.0


## The two clocks do not go together, so what comes back in one block was played in two.
func _played_at(i: int) -> float:
	return maxf(_played[i] if i >= 0 else 0.0, _played[i - 1] if i >= 1 else 0.0)


func _learn() -> void:
	var sorted := _heard.duplicate()
	sorted.sort()
	noise = sorted[int(sorted.size() * QUIET)]
	var plays := PackedFloat32Array()
	for i in _played.size():
		plays.append(_played_at(i))
	# The right time is the one after which the microphone goes up and down with what was played.
	var best := _follows(plays, late) + 0.05
	for one in LATEST:
		var follows := _follows(plays, one)
		if follows > best:
			best = follows
			late = one
	var back := PackedFloat32Array()
	for i in range(late, _heard.size()):
		if plays[i - late] > PLAYS:
			back.append(sqrt(maxf(_heard[i] ** 2 - noise ** 2, 0.0)) / plays[i - late])
	if back.size() >= ENOUGH:
		back.sort()
		# Down only bit by bit, because the first few blocks he plays have not come back yet.
		echo = maxf(back[int(back.size() * ALONE)], echo * 0.5)


## 1: the microphone hears just what was played so many blocks before. 0: it has nothing to do with it.
func _follows(plays: PackedFloat32Array, after: int) -> float:
	var count := _heard.size() - after
	var x := 0.0
	var y := 0.0
	var xx := 0.0
	var yy := 0.0
	var xy := 0.0
	var loud := 0
	for i in count:
		var played := plays[i]
		var heard := _heard[i + after]
		x += played
		y += heard
		xx += played * played
		yy += heard * heard
		xy += played * heard
		if played > PLAYS:
			loud += 1
	if loud < ENOUGH:
		return -1.0
	return (xy * count - x * y) / sqrt(maxf((xx * count - x * x) * (yy * count - y * y), 1e-20))
