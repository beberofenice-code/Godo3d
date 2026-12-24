extends Control
## The steel housing round the security console, with a screw in each corner.


func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("0d1218")
	box.border_color = Color("2a343f")
	box.set_border_width_all(3)
	box.set_corner_radius_all(34)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	for at: Vector2 in [Vector2(26, 26), Vector2(size.x - 26, 26), Vector2(26, size.y - 26), size - Vector2(26, 26)]:
		draw_circle(at, 7.0, Color("2a333c"), true, -1.0, true)
		draw_line(at + Vector2(-4, -3), at + Vector2(4, 3), Color("0b0f13"), 2.0, true)
