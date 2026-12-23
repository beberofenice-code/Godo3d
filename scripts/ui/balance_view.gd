class_name BalanceView
extends Control
## The scale of mission 03 from the front: weights left, powder right.

const METAL := Color("aab6bf")
const BRASS := Color("d9b23a")
const GREEN := Color("52d18c")
const DARK := Color("0b0f13")
const MOST_TILT := 0.24
const FONT := preload("res://assets/menu/fonts/jetbrains_mono_700.ttf")

var tilt := 0.0
var level := false
## In mg.
var powder := 0
## What stands on the left pan, in mg.
var weights: Array[int] = []

var _angle := 0.0


func _ready() -> void:
	resized.connect(queue_redraw)


func show_scale(of: Compound) -> void:
	tilt = of.tilt()
	level = of.is_level()
	powder = of.powder
	weights.clear()
	for i in Compound.WEIGHTS.size():
		if of.on_pan & (1 << i):
			weights.append(Compound.WEIGHTS[i])
	queue_redraw()


func _process(delta: float) -> void:
	var to := tilt * MOST_TILT
	if not is_equal_approx(_angle, to):
		_angle = lerpf(_angle, to, 1.0 - exp(-9.0 * delta))
		if absf(_angle - to) < 0.0005:
			_angle = to
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DARK)
	draw_rect(Rect2(Vector2.ZERO, size), Color("2c3642"), false, 1.0)
	var floor_y := size.y - 14.0
	var middle := Vector2(size.x / 2.0, 34.0)
	var arm := minf(size.x * 0.28, 150.0)
	var hang := floor_y - middle.y - arm * MOST_TILT - 16.0
	draw_rect(Rect2(middle.x - 60, floor_y - 8, 120, 8), Color("4a5762"))
	draw_line(middle, Vector2(middle.x, floor_y - 6), Color("4a5762"), 8.0)
	var way := Vector2.from_angle(_angle)
	draw_line(middle - way * arm, middle + way * arm, METAL, 5.0, true)
	draw_circle(middle, 9.0, GREEN if level else Color("5b6a78"))
	# The pointer against its mark.
	draw_line(Vector2(middle.x, middle.y + 44), Vector2(middle.x, middle.y + 56), GREEN, 3.0)
	draw_line(middle, middle + way.orthogonal() * -42.0, Color("eef3f8"), 2.0, true)
	for side: float in [-1.0, 1.0]:
		var top := middle + way * arm * side
		var pan := top + Vector2(0, hang)
		var half := minf(size.x / 2.0 - arm - 8.0, 78.0)
		draw_line(top, pan + Vector2(-half, 0), Color("5b6a78"), 1.5, true)
		draw_line(top, pan + Vector2(half, 0), Color("5b6a78"), 1.5, true)
		if side < 0.0:
			_draw_weights(pan, half)
		elif powder > 0:
			var full := sqrt(float(powder) / Compound.MOST_POWDER)
			var wide := half * (0.25 + 0.65 * full)
			draw_colored_polygon(PackedVector2Array([pan + Vector2(-wide, 0), pan + Vector2(-wide * 0.3, -44.0 * full), pan + Vector2(wide * 0.2, -48.0 * full), pan + Vector2(wide, 0)]), Color("e8edf0"))
		draw_rect(Rect2(pan.x - half, pan.y, half * 2.0, 6), METAL)


## Two rows, big ones below.
func _draw_weights(pan: Vector2, half: float) -> void:
	var wide := half / 2.0
	for i in weights.size():
		var high := 14.0 + 8.0 * weights[i] / 500.0
		var row := i / 4
		var in_row := mini(weights.size() - row * 4, 4)
		var place := Vector2(pan.x + (i % 4 - in_row / 2.0) * wide, pan.y - row * 23.0 - high)
		draw_rect(Rect2(place.x + 1, place.y, wide - 2, high), BRASS)
		draw_string(FONT, Vector2(place.x, place.y + high - 3), str(weights[i]), HORIZONTAL_ALIGNMENT_CENTER, wide, 13, DARK)
