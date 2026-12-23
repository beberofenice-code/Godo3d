extends Control
## A red dot with a ring that spreads and fades.

const RED := Color("d93829")

@export var dot := 4.3
@export var ring := 10.8
@export var period := 1.6

var _time := 0.0


func _process(delta: float) -> void:
	_time = fmod(_time + delta, period)
	queue_redraw()


func _draw() -> void:
	var share := _time / period
	draw_circle(size / 2.0, dot, RED, true, -1.0, true)
	draw_circle(size / 2.0, lerpf(dot, ring, share), Color(RED, 0.9 * (1.0 - share)), false, 1.2, true)
