class_name Reticle
extends Control
## A dot in the middle of the screen. Over something he can use it opens into a ring with brackets.

const RING := 9.7
const CORNER := 26.0
const ARM := 10.0
const SPEED := 9.0

var open := false

var _shown := 0.0


func _process(delta: float) -> void:
	var to := move_toward(_shown, 1.0 if open else 0.0, SPEED * delta)
	if to != _shown:
		_shown = to
		queue_redraw()


func _draw() -> void:
	var middle := size / 2.0
	draw_circle(middle, 2.0, Color(1, 1, 1, 0.65), true, -1.0, true)
	if _shown == 0.0:
		return
	var ink := Color(1, 1, 1, _shown)
	draw_arc(middle, RING * _shown, 0.0, TAU, 32, ink, 1.6, true)
	var out := lerpf(RING, CORNER, _shown)
	for side: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var corner := middle + side * out
		draw_polyline([corner - Vector2(side.x * ARM, 0), corner, corner - Vector2(0, side.y * ARM)], ink, 2.0, true)
