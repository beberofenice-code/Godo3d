class_name CassettePlayer
extends Node3D
## A 1980s cassette player with a lullaby in it. The batteries are nearly gone: the tape drags.

@onready var _tape: AudioStreamPlayer3D = $Tape
@onready var _click: AudioStreamPlayer3D = $Click
@onready var _reels: Array[Node3D] = [$ReelLeft, $ReelRight]


func get_prompt(_player: Player) -> String:
	return "Stop the tape" if _tape.playing else "Play the tape"


func interact(_player: Player) -> void:
	_click.play()
	if _tape.playing:
		_tape.stop()
	else:
		_tape.play()


func _process(delta: float) -> void:
	if _tape.playing:
		for reel in _reels:
			reel.rotate_object_local(Vector3.UP, -2.2 * delta)
