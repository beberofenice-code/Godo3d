extends Control
## The curved arrow under his boots, and a small one before the words.

const LINE := Color("9fb0bb")
const HALF_WIDTH := 150.0
const DEPTH := 18.0


func _draw() -> void:
	var middle := size.x / 2.0
	var half := minf(HALF_WIDTH, middle - 6.0)
	for side: float in [-1.0, 1.0]:
		var points := PackedVector2Array()
		for i in 13:
			var at := lerpf(1.0, 0.62, i / 12.0)
			points.append(Vector2(middle + side * half * at, 4.0 + DEPTH * (1.0 - at * at)))
		draw_polyline(points, LINE, 1.7, true)
		draw_polyline(PackedVector2Array([points[0] + Vector2(-side * 12.0, -4.0), points[0], points[0] + Vector2(-side * 6.0, 11.0)]), LINE, 1.7, true)
	var y := size.y - 10.0
	var x := middle - 88.0
	draw_line(Vector2(x, y), Vector2(x + 22.0, y), Color.WHITE, 1.8, true)
	for side: float in [0.0, 1.0]:
		var tip := Vector2(x + 22.0 * side, y)
		var back := 5.0 if side == 0.0 else -5.0
		draw_polyline(PackedVector2Array([tip + Vector2(back, -5.0), tip, tip + Vector2(back, 5.0)]), Color.WHITE, 1.8, true)
