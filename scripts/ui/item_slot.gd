class_name ItemSlot
extends Button
## A square in the pause menu for one thing Lukas carries. Empty ones are dashed.

const DASH := Color("2c3642")

var item := ""


func setup(carried: String) -> void:
	item = carried
	disabled = item.is_empty()
	focus_mode = FOCUS_NONE if disabled else FOCUS_ALL
	$Icon.texture = null if disabled else Items.info(item).icon
	queue_redraw()


func _draw() -> void:
	if not disabled:
		return
	var corners: Array[Vector2] = [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], DASH, 1.5, 5.0)
