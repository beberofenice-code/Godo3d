class_name ConsoleKnob
extends Button
## BRIGHT and HOLD beside the tube. A tap turns it one notch, and after the last it starts again.

signal turned(notch: int)

const NOTCHES := 5

@export var title := ""

var notch := 2


func _pressed() -> void:
	notch = (notch + 1) % NOTCHES
	queue_redraw()
	turned.emit(notch)


func _draw() -> void:
	var middle := Vector2(size.x / 2.0, (size.y - 20.0) / 2.0)
	var radius := minf(size.x, size.y - 20.0) / 2.0 - 4.0
	draw_circle(middle, radius, Color("0b0f13"), true, -1.0, true)
	draw_circle(middle, radius - 3.0, Color("2a333c"), true, -1.0, true)
	draw_circle(middle, radius - 8.0, Color("3a454f"), true, -1.0, true)
	var way := Vector2.from_angle(-PI / 2.0 + (notch - 2) * 0.65)
	draw_line(middle + way * 4.0, middle + way * (radius - 6.0), ConsoleInk.INK, 4.0, true)
	ConsoleInk.write(self, title, Vector2(0, size.y - 3), ConsoleInk.PLAIN, 17, ConsoleInk.QUIET, size.x, HORIZONTAL_ALIGNMENT_CENTER)
