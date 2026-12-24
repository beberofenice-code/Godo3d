class_name BusLine
extends Control
## Which circuits are on the bus, the oldest first, and what one more tap would do.

var active: Array[String] = []
var fed := false


func show_state(is_fed: bool, circuits: Array[String]) -> void:
	fed = is_fed
	active = circuits
	queue_redraw()


func next_text() -> String:
	if not fed:
		return "NO FEED"
	if active.size() < PowerGrid.MOST:
		return "NEXT TAP: %s" % ("ROOM FOR %d MORE" % (PowerGrid.MOST - active.size()))
	var rest := PowerGrid.CIRCUITS.filter(func(one: String) -> bool: return not active.has(one))
	return "NEXT TAP: %s or %s on, %s off" % [rest[0], rest[1], active[0]]


func _draw() -> void:
	var middle := size.y / 2.0
	ConsoleInk.write(self, "BUS", Vector2(4, middle + 6), ConsoleInk.TYPED, 16, ConsoleInk.QUIET)
	draw_line(Vector2(42, middle), Vector2(size.x - 10, middle), Color("3a4754"), 3.0)
	var at := 54.0
	for i in PowerGrid.MOST:
		var there := i < active.size()
		ConsoleInk.plate(self, Rect2(at, 2, 82, size.y - 4), Color("12291d") if there else ConsoleInk.FRAME, ConsoleInk.PHOSPHOR if there else ConsoleInk.EDGE)
		ConsoleInk.write(self, "%d: %s" % [i + 1, active[i] if there else "--"], Vector2(at, middle + 6), ConsoleInk.TYPED, 17, ConsoleInk.LIT if there else ConsoleInk.QUIET, 82, HORIZONTAL_ALIGNMENT_CENTER)
		at += 92.0
	ConsoleInk.plate(self, Rect2(at, 2, size.x - at, size.y - 4), ConsoleInk.FRAME, ConsoleInk.EDGE)
	ConsoleInk.write(self, next_text(), Vector2(at + 8, middle + 6), ConsoleInk.PLAIN, 19, ConsoleInk.QUIET, size.x - at - 16, HORIZONTAL_ALIGNMENT_CENTER)
