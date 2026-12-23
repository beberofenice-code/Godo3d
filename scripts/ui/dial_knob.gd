class_name DialKnob
extends Control
## A dial to turn with a thumb: drag round it. It clicks from one step to the next.

signal stepped(by: int)

## Steps in a full turn.
const STEPS := 40
const GREEN := Color("52d18c")

## How far it stands turned, in steps.
var at := 0

var _grabbed := false
var _finger_angle := 0.0
var _rest := 0.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_grabbed = event.pressed
		_finger_angle = _angle_of(event.position)
		_rest = 0.0
		accept_event()
	elif event is InputEventMouseMotion and _grabbed:
		var now := _angle_of(event.position)
		# Too near the middle a finger has no angle.
		if event.position.distance_to(size / 2.0) > 12.0:
			_rest += angle_difference(_finger_angle, now) / TAU * STEPS
		_finger_angle = now
		var by := int(_rest)
		if by:
			_rest -= by
			stepped.emit(by)
		accept_event()


func turn_to(step: int) -> void:
	if step != at:
		at = step
		queue_redraw()


func _angle_of(point: Vector2) -> float:
	return (point - size / 2.0).angle()


func _draw() -> void:
	var middle := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - 6.0
	for i in 20:
		var way := Vector2.from_angle(i * TAU / 20.0)
		draw_line(middle + way * radius, middle + way * (radius + 5.0), Color("5b6a78"), 2.0, true)
	draw_circle(middle, radius - 4.0, Color("0b0f13"))
	draw_circle(middle, radius - 8.0, Color("2a333c"))
	draw_circle(middle - Vector2(0, 3), radius - 14.0, Color("3a454f"))
	draw_circle(middle, radius - 22.0, Color("232b33"))
	for i in 24:
		var way := Vector2.from_angle((at + i * STEPS / 24.0) * TAU / STEPS)
		draw_line(middle + way * (radius - 13.0), middle + way * (radius - 8.0), Color("0b0f13"), 2.0, true)
	var mark := Vector2.from_angle(at * TAU / STEPS - PI / 2.0)
	draw_line(middle + mark * (radius * 0.38), middle + mark * (radius - 24.0), GREEN, 6.0, true)
