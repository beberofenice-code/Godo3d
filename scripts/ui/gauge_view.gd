class_name GaugeView
extends Control
## The gauge of the boiler, with the same dial and needle as in the room.

const DIAL := preload("res://assets/textures/pressure_gauge.png")
const FONT := preload("res://assets/menu/fonts/jetbrains_mono_700.ttf")
const DARK := Color("14181c")
const RED := Color("b32a24")

var valves: BoilerValves

var _drawn := INF


func _process(_delta: float) -> void:
	if valves and valves.needle_angle() != _drawn:
		queue_redraw()


func _draw() -> void:
	if valves == null:
		return
	_drawn = valves.needle_angle()
	var middle := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - 8.0
	# Before it is laid out.
	if radius < 10.0:
		return
	draw_circle(middle, radius + 7.0, Color("3a454f"))
	draw_texture_rect(DIAL, Rect2(middle - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false)
	var way := Vector2.UP.rotated(-_drawn)
	draw_line(middle - way * radius * 0.14, middle + way * radius * 0.74, DARK, 7.0, true)
	draw_circle(middle, radius * 0.08, DARK)
	var now := valves.pressure()
	var big := int(radius * 0.24)
	draw_string(FONT, middle + Vector2(-radius, radius * 0.76), str(now), HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, big, DARK)
