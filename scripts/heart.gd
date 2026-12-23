class_name Heart
extends Node
## Lukas's heart shows danger, not health: calm when he is alone, faster when something is near or looking for him, and
## racing when it hunts him. Whatever is dangerous is in the group "threats" and has threat(), from 0 to 1.

const CALM_RATE := 62.0
const HUNTED_RATE := 148.0
## How fast fear comes and goes, per second.
const RISE := 1.6
const FALL := 0.14
## From here on the heart can be heard.
const HEARD := 0.12
const QUIET_DB := -26.0
const LOUD_DB := -5.0
## Seconds of beats that are kept, for the line on the HUD.
const KEEPS := 3.5

## 0 is calm, 1 is hunted. Follows the danger with a delay.
var fear := 0.0
var hunted := false
## Seconds since each of the last beats, the newest last.
var beats: Array[float] = []

var _phase := 0.0

@onready var _player: Player = owner
@onready var _sound: AudioStreamPlayer = $Beat


func _physics_process(delta: float) -> void:
	var danger := 0.0
	if not _player.is_away():
		for threat in get_tree().get_nodes_in_group("threats"):
			danger = maxf(danger, threat.threat())
	hunted = danger >= 1.0
	fear = move_toward(fear, danger, (RISE if danger > fear else FALL) * delta)
	for i in beats.size():
		beats[i] += delta
	while beats and beats[0] > KEEPS:
		beats.remove_at(0)
	_phase += rate() / 60.0 * delta
	if _phase >= 1.0:
		_phase -= 1.0
		beats.append(0.0)
		if fear > HEARD and not _player.is_away():
			_sound.volume_db = lerpf(QUIET_DB, LOUD_DB, inverse_lerp(HEARD, 1.0, fear))
			_sound.pitch_scale = lerpf(0.94, 1.12, fear)
			_sound.play()


## Beats per minute.
func rate() -> float:
	return lerpf(CALM_RATE, HUNTED_RATE, fear)


func calm() -> void:
	fear = 0.0
	hunted = false
	_sound.stop()
