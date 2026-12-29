class_name MapCard
extends Button
## A map on the select screen, filled from its MapData. A locked one hides everything it knows.

## Two of them fit on the narrowest phone, 16:9.
const OPEN_WIDTH := 562.0
const LOCKED_WIDTH := 397.0
const NOT_PICKED := Color(0.62, 0.66, 0.72)
const HATCH := Color(1, 1, 1, 0.022)
const DASH := Color("26303b")

var map: MapData


func setup(data: MapData) -> void:
	map = data
	disabled = not map.is_unlocked
	focus_mode = FOCUS_ALL if map.is_unlocked else FOCUS_NONE
	custom_minimum_size.x = OPEN_WIDTH if map.is_unlocked else LOCKED_WIDTH
	%Open.visible = map.is_unlocked
	%Locked.visible = not map.is_unlocked
	if not map.is_unlocked:
		return
	%Banner.texture = map.banner
	%CaseTag.text = map.case_tag
	%Title.text = map.display_name.to_upper()
	%Subtitle.text = map.subtitle
	%Levels.text = map.levels
	%Sectors.text = map.sectors
	%Threat.text = "THREAT: " + map.threat
	%Brief.text = map.brief
	toggled.connect(_show_picked)
	_show_picked(button_pressed)


func _show_picked(picked: bool) -> void:
	%Edge.visible = picked
	%Open.modulate = Color.WHITE if picked else NOT_PICKED


func _draw() -> void:
	if not map or map.is_unlocked:
		return
	for x in range(-int(size.y), int(size.x), 18):
		var from := Vector2(maxf(x, 0.0), maxf(-x, 0.0))
		var to := Vector2(minf(x + size.y, size.x), minf(size.y, size.x - x))
		draw_line(from, to, HATCH, 5.0)
	var corners: Array[Vector2] = [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], DASH, 1.5, 7.0)
