class_name LoadMeter
extends Control
## What the generator gives, at the top right of the security console.

const EACH := 100
const BLOCKS := 20

var fed := false
var circuits := 0


func show_state(is_fed: bool, how_many: int) -> void:
	fed = is_fed
	circuits = how_many
	queue_redraw()


func text() -> String:
	return "GENERATOR OUTPUT: %dA / %dA MAX (%d OF 4 ON)" % [circuits * EACH, PowerGrid.MOST * EACH, circuits] if fed else "GENERATOR OUTPUT: NONE"


func _draw() -> void:
	var full := circuits == PowerGrid.MOST
	ConsoleInk.plate(self, Rect2(Vector2.ZERO, size), Color("1b1216") if full else ConsoleInk.HOUSING, ConsoleInk.OVERLOAD if full else ConsoleInk.EDGE)
	ConsoleInk.write(self, text(), Vector2(12, 26), ConsoleInk.BOLD, 21, ConsoleInk.INK if fed else ConsoleInk.QUIET, size.x - 24, HORIZONTAL_ALIGNMENT_CENTER)
	var tag := 176.0 if full else 0.0
	ConsoleInk.blocks(self, Rect2(14, size.y - 28, size.x - 28 - tag, 16), BLOCKS, BLOCKS * circuits / PowerGrid.MOST, func(i: int) -> Color: return ConsoleInk.PHOSPHOR if i < 10 else ConsoleInk.WARNING if i < 17 else ConsoleInk.OVERLOAD)
	if full:
		draw_rect(Rect2(size.x - tag - 6, size.y - 31, tag - 4, 22), ConsoleInk.OVERLOAD)
		ConsoleInk.write(self, "OVERLOAD LIMIT REACHED", Vector2(size.x - tag - 2, size.y - 14), ConsoleInk.BOLD, 18, Color.WHITE, tag - 12, HORIZONTAL_ALIGNMENT_CENTER)
