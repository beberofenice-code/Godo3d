class_name ScopeView
extends Control
## The scope of the MRI console: his wave in green, and the dashed one that it must lie on. Sheet systems/08.

const FONT := preload("res://assets/menu/fonts/jetbrains_mono_700.ttf")
const TARGET := Color("52d18c")
const MINE := Color("a6ffd0")
const WRONG := Color("d93829")
## How much of a second fits on it.
const SHOWS := 0.15

var tuner: MriTuner:
	set(value):
		tuner = value
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func _wave(frequency: float, strength: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	var steps := int(size.x / 3.0)
	for i in steps + 1:
		var part := float(i) / steps
		line.append(Vector2(8.0 + part * (size.x - 16.0), size.y / 2.0 - sin(TAU * frequency * SHOWS * part) * strength * (size.y / 2.0 - 30.0)))
	return line


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("07140e"))
	for i in range(1, 10):
		draw_line(Vector2(size.x * i / 10.0, 0), Vector2(size.x * i / 10.0, size.y), Color(TARGET, 0.1), 1.0)
	for i in range(1, 6):
		draw_line(Vector2(0, size.y * i / 6.0), Vector2(size.x, size.y * i / 6.0), Color(TARGET, 0.1), 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color("2c3642"), false, 1.0)
	if tuner == null:
		return
	var target := _wave(tuner.right_frequency / 10.0, tuner.right_strength / 100.0)
	for i in range(0, target.size() - 3, 6):
		draw_polyline(target.slice(i, i + 4), Color(TARGET, 0.8), 2.5, true)
	var mine := _wave(tuner.frequency / 10.0, tuner.strength / 100.0)
	var color := WRONG if tuner.is_busy() else MINE
	draw_polyline(mine, Color(color, 0.25), 9.0, true)
	draw_polyline(mine, color, 3.0, true)
	draw_string(FONT, Vector2(12, 22), "DASHED: WHAT IT SLEEPS TO", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TARGET)
	draw_string(FONT, Vector2(0, size.y - 12), "MATCH %d %%" % tuner.match_percent(), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 12, 24, MINE)
