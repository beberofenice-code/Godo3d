class_name PagerButton
extends Button
## Rings the bell in the cafeteria, and shows how far its battery has charged again.

const BLOCKS := 16

## 0 to 1.
var charge := 1.0:
	set(value):
		if roundi(value * BLOCKS) != roundi(charge * BLOCKS) or (value >= 1.0) != (charge >= 1.0):
			queue_redraw()
		charge = value


func _draw() -> void:
	var ready_now := charge >= 1.0
	var color := ConsoleInk.WARNING if ready_now else Color("7d6232")
	ConsoleInk.plate(self, Rect2(Vector2.ZERO, size), Color("1f1a10"), color, 2)
	var middle := size.y / 2.0
	draw_colored_polygon(PackedVector2Array([Vector2(20, middle - 6), Vector2(27, middle - 6), Vector2(36, middle - 14), Vector2(36, middle + 14), Vector2(27, middle + 6), Vector2(20, middle + 6)]), color)
	for i in 2:
		draw_arc(Vector2(37, middle), 8.0 + 7.0 * i, -0.9, 0.9, 10, color, 3.0, true)
	var bar := clampf(size.x * 0.27, 120.0, 210.0)
	ConsoleInk.write(self, "RING CAFETERIA / FLOOR PAGER (15 s COOLDOWN)", Vector2(66, middle + 9), ConsoleInk.BOLD, 26, Color("ffe0a8") if ready_now else color, size.x - bar - 66 - 32)
	ConsoleInk.blocks(self, Rect2(size.x - bar - 16, middle - 10, bar, 20), BLOCKS, floori(charge * BLOCKS), func(_i: int) -> Color: return color)
