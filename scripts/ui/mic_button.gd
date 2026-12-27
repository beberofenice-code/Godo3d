class_name MicButton
extends TallTouchButton
## Switches the microphone of this phone in the lobby, and shows whether it hears him.

const PLATE := Color("0e1319d9")
const EDGE := Color("3a4754")
const SMALL := preload("res://assets/menu/fonts/barlow_condensed_600.woff2")

var _shown := []


func _ready() -> void:
	pressed.connect(func() -> void: Network.it.voice.switch())


func _process(_delta: float) -> void:
	var shows := [_is_on(), _hears()]
	if shows != _shown:
		_shown = shows
		queue_redraw()


func _is_on() -> bool:
	return Network.it.voice.mic == Voice.Mic.ON


func _hears() -> bool:
	return Network.it.voice.speaks(Network.it.my_id())


func _draw() -> void:
	var is_on := _is_on()
	var ink := MicSign.GREEN if is_on else MicSign.INK
	draw_rect(Rect2(Vector2.ZERO, size), PLATE)
	draw_rect(Rect2(Vector2.ZERO, size), MicSign.GREEN if is_on else EDGE, false, 2.0 if is_on else 1.0)
	MicSign.draw(self, Vector2(size.x / 2.0, size.y * 0.38), 34.0, is_on, _hears())
	draw_string(SMALL, Vector2(0.0, size.y - 7.0), "MIC ON" if is_on else "MIC OFF", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(ink, 0.9))
