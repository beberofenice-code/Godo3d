class_name SettingSlider
extends HSlider
## A slider with marks under its track.

const MARK := Color("46525a")
const INK := Color("64707d")

## Spread evenly from one end to the other.
@export var marks: PackedStringArray = []


func _draw() -> void:
	var font := get_theme_font("font", "Note")
	var inset := get_theme_icon("grabber").get_width() / 2.0
	for i in marks.size():
		var at := Vector2(lerpf(inset, size.x - inset, i / float(marks.size() - 1)), size.y / 2.0)
		draw_line(at + Vector2(0, 12), at + Vector2(0, 18), MARK)
		draw_string(font, at + Vector2(-40, 33), marks[i], HORIZONTAL_ALIGNMENT_CENTER, 80, 11, INK)
