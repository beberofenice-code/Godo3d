class_name Pips
extends Control
## A meter of five blocks.

const COUNT := 5
const GAP := 6.0
const FULL := Color("d93829")
const EMPTY := Color("252f3a")

@export_range(0, 5) var value := 0:
	set(new_value):
		value = new_value
		queue_redraw()


func _draw() -> void:
	var width := (size.x - GAP * (COUNT - 1)) / COUNT
	for i in COUNT:
		draw_rect(Rect2(i * (width + GAP), 0.0, width, size.y), FULL if i < value else EMPTY)
