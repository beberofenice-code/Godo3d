class_name TallTouchButton
extends Button
## Takes touches a little above and below what is drawn, so a slim button still reaches 48 dp.

@export var reach := 8.0


func touch_rect() -> Rect2:
	return Rect2(Vector2.ZERO, size).grow_individual(0.0, reach, 0.0, reach)


func _has_point(point: Vector2) -> bool:
	return touch_rect().has_point(point)
