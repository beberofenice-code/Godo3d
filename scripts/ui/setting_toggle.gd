class_name SettingToggle
extends TallTouchButton
## An ON / OFF pill.

const RED := Color("d93829")


func _init() -> void:
	toggle_mode = true
	custom_minimum_size = Vector2(110, 44)
	size_flags_vertical = SIZE_SHRINK_CENTER
	theme_type_variation = &"QuietButton"
	reach = 20.5
	toggled.connect(func(_on: bool) -> void: queue_redraw())


func _draw() -> void:
	var on := button_pressed
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color("1d252e") if on else Color("0e1319")
	pill.border_color = RED if on else Color("46525a")
	pill.set_border_width_all(2)
	pill.set_corner_radius_all(22)
	draw_style_box(pill, Rect2(Vector2.ZERO, size))
	var knob := Vector2(size.x - 23 if on else 23.0, size.y / 2)
	draw_circle(knob, 14.0, Color("eef3f8") if on else Color("8e9ba8"), true, -1.0, true)
	draw_circle(knob, 5.0, RED if on else Color("2c3642"), true, -1.0, true)
	var font := get_theme_font("font", "Button")
	draw_string(font, Vector2(20 if on else 46, size.y / 2 + 8), "ON" if on else "OFF",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color.WHITE if on else Color("8e9ba8"))
