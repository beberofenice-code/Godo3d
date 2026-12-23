class_name TunerBand
extends Control
## The scale of the tuner, from 88 to 108 MHz, with its needle.

const FONT := preload("res://assets/menu/fonts/jetbrains_mono_400.ttf")
const FROM := 880
const TO := 1080

## In tenths of a MHz.
var at := 900:
	set(value):
		at = value
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func _x(tenths: int) -> float:
	return remap(tenths, FROM, TO, 24.0, size.x - 24.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0f13"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("2c3642"), false, 1.0)
	for tenths in range(FROM, TO + 1, 5):
		var whole := tenths % 10 == 0
		draw_line(Vector2(_x(tenths), 4), Vector2(_x(tenths), 16 if whole else 10), Color("5b6a78"), 1.0)
		if tenths % 40 == 0:
			draw_string(FONT, Vector2(_x(tenths) - 20, size.y - 8), str(tenths / 10), HORIZONTAL_ALIGNMENT_CENTER, 40, 16, Color("9fb0bf"))
	draw_rect(Rect2(_x(at) - 1.5, 2, 3, size.y - 4), Color("d93829"))
