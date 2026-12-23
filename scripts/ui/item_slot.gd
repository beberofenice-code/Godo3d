class_name ItemSlot
extends Button
## A square in the pause menu for one thing Lukas carries. Empty ones are dashed.

const DASH := Color("2c3642")
const FONT := preload("res://assets/menu/fonts/jetbrains_mono_400.ttf")

var item := ""
var count := 1


func setup(carried: String, how_many := 1) -> void:
	item = carried
	count = how_many
	disabled = item.is_empty()
	focus_mode = FOCUS_NONE if disabled else FOCUS_ALL
	$Icon.texture = null if disabled else Items.info(item).icon
	queue_redraw()


func _draw() -> void:
	if not disabled:
		if count > 1:
			draw_string(FONT, Vector2(0, size.y - 10), "x%d" % count, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 18)
		return
	var corners: Array[Vector2] = [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], DASH, 1.5, 5.0)
