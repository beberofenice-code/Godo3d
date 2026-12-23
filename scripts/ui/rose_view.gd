class_name RoseView
extends ColorRect
## The rose in the puzzle frame. Drag a ring round, from one stop to the next. A tap turns it one stop clockwise.

signal turned(ring: int, by: int)
signal chosen(ring: int)

const STOP := TAU / RoseWindow.STOPS
## The glass without the rim, as in assets/shaders/rose_view.gdshader.
const RIM := 0.9
const TAP := 10.0

var _ring := -1
var _from := Vector2.ZERO
var _angle := 0.0
var _rest := 0.0
var _dragged := false


## 0 outer, 1 middle, 2 inner, or -1 beside the glass.
func ring_at(point: Vector2) -> int:
	var r := (point - size / 2.0).length() / (minf(size.x, size.y) / 2.0 * RIM)
	return -1 if r > 1.1 else 0 if r > 2.0 / 3.0 else 1 if r > 1.0 / 3.0 else 2


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_ring = ring_at(event.position)
			_from = event.position
			_angle = (event.position - size / 2.0).angle()
			_rest = 0.0
			_dragged = false
			if _ring >= 0:
				chosen.emit(_ring)
		else:
			if _ring >= 0 and not _dragged:
				turned.emit(_ring, 1)
			_ring = -1
		accept_event()
	elif event is InputEventMouseMotion and _ring >= 0:
		_dragged = _dragged or event.position.distance_to(_from) > TAP
		var now: float = (event.position - size / 2.0).angle()
		# Too near the middle a finger has no angle.
		if event.position.distance_to(size / 2.0) > 12.0:
			_rest += angle_difference(_angle, now)
		_angle = now
		var by := roundi(_rest / STOP)
		if by:
			_rest -= by * STOP
			turned.emit(_ring, by)
		accept_event()
