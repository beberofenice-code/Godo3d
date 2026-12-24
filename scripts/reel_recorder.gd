class_name ReelRecorder
extends StaticBody3D
## The reel-to-reel recorder in the viewing gallery. Its red lamp is on until the tape has played, once.

const LINES: Array[String] = [
	"Theatre one, ten past four. The drain is moving again.",
	"It sleeps while nobody is near. Stand at the table, and it wakes.",
	"It wakes when something falls, too. Do not step on the instruments.",
	"It took the door first. We got out through the laundry chute.",
]
## Seconds for each line. tools/build_sounds.py puts the lines of the recording that far apart.
const EACH := 5.2

var played := false
var line := -1

var _left := 0.0
var _listener: Player

@onready var _lamp: Node3D = $Lamp
@onready var _voice: AudioStreamPlayer3D = $Voice
@onready var _click: AudioStreamPlayer3D = $Click
@onready var _reels: Array[Node3D] = [$ReelLeft, $ReelRight]


func get_prompt(_player: Player) -> String:
	return "" if played else "Play the tape"


func interact(player: Player) -> void:
	if played:
		return
	set_played()
	_listener = player
	_click.play()
	_voice.play()
	_next_line()


func set_played() -> void:
	played = true
	_lamp.visible = false


func is_playing() -> bool:
	return line >= 0


func _process(delta: float) -> void:
	if line < 0:
		return
	for reel in _reels:
		reel.rotate_object_local(Vector3.UP, 2.4 * delta)
	_left -= delta
	if _left <= 0.0:
		_next_line()


func _next_line() -> void:
	line += 1
	if line == LINES.size():
		line = -1
		_voice.stop()
		_click.play()
		return
	_left = EACH
	_listener.hud.show_subtitle("TAPE: " + LINES[line])
