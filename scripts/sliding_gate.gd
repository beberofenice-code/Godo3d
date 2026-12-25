class_name SlidingGate
extends AnimatableBody3D
## The barred gate in the bar wall of the third floor. The lever opens it. Pulled shut from the far side, it locks.

signal shut

## Opens toward -Z, by its own width.
const WIDTH := 1.3
const TIME := 1.1

var is_open := false

var _tween: Tween

@onready var _closed_z := position.z
@onready var _sound: AudioStreamPlayer3D = $Sound


func get_prompt(player: Player) -> String:
	if not is_open:
		return "Sliding gate"
	return "Pull the gate shut" if _is_beyond(player) else ""


func interact(player: Player) -> void:
	if is_open:
		if _is_beyond(player):
			close()
	else:
		player.hud.show_message("Locked." if _is_beyond(player) else "Locked. Its lamp is red. There must be a release.")
		Sounds.on(player, "gate_locked", -5.0)


func open(at_once := false) -> void:
	is_open = true
	_slide(_closed_z - WIDTH, at_once)


func close() -> void:
	is_open = false
	_slide(_closed_z, false)
	shut.emit()


## West of the bars.
func _is_beyond(player: Player) -> bool:
	return player.global_position.x < global_position.x


func _slide(to: float, at_once: bool) -> void:
	if _tween:
		_tween.kill()
	if at_once:
		position.z = to
		return
	_sound.play()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "position:z", to, TIME)
