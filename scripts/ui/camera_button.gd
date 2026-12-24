class_name CameraButton
extends Button
## One of the four camera buttons under the tube.

var title := ""
var chosen := false
var live := false


func show_state(is_chosen: bool, is_live: bool) -> void:
	chosen = is_chosen
	live = is_live
	queue_redraw()


func _draw() -> void:
	ConsoleInk.plate(self, Rect2(Vector2.ZERO, size), Color("12291d") if chosen else ConsoleInk.HOUSING, ConsoleInk.PHOSPHOR if chosen else ConsoleInk.EDGE, 2 if chosen else 1)
	if chosen:
		draw_rect(Rect2(6, 4, size.x - 12, 3), ConsoleInk.PHOSPHOR)
	ConsoleInk.lamp(self, Vector2(15, size.y / 2.0), ConsoleInk.PHOSPHOR if live else ConsoleInk.OVERLOAD, live)
	var middle := size.y / 2.0
	ConsoleInk.write(self, title, Vector2(26, middle + (8 if live else -1)), ConsoleInk.BOLD, 22, ConsoleInk.LIT if chosen else ConsoleInk.INK if live else ConsoleInk.QUIET, size.x - 34, HORIZONTAL_ALIGNMENT_CENTER)
	if not live:
		ConsoleInk.write(self, "NO POWER · STATIC", Vector2(26, middle + 19), ConsoleInk.PLAIN, 17, ConsoleInk.ALARM, size.x - 34, HORIZONTAL_ALIGNMENT_CENTER)
