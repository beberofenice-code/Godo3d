class_name ClockFace
extends Control
## The time lock of mission 01 from the front. A finger on it turns the chosen hand to where it points.

signal pointed(step: int)

const FONT := preload("res://assets/menu/fonts/barlow_condensed_700.woff2")
const PAPER := Color("e6e0c4")
const DARK := Color("14181c")
const RED := Color("d93829")

var hour := 12
var minute := 0
var hour_is_chosen := true

var _grabbed := false


func _ready() -> void:
	resized.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_grabbed = event.pressed
		if _grabbed:
			_point(event.position)
		accept_event()
	elif event is InputEventMouseMotion and _grabbed:
		_point(event.position)
		accept_event()


func _point(at: Vector2) -> void:
	var from := at - size / 2.0
	# Too near the middle a finger points nowhere.
	if from.length() > 16.0:
		pointed.emit(posmod(roundi((from.angle() + PI / 2.0) / TAU * 12.0), 12))


func _draw() -> void:
	var middle := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - 4.0
	draw_circle(middle, radius, Color("3a454f"))
	draw_circle(middle, radius - 8.0, PAPER)
	for i in 60:
		var way := Vector2.from_angle(TAU * i / 60.0)
		draw_line(middle + way * (radius - (22.0 if i % 5 == 0 else 15.0)), middle + way * (radius - 11.0), DARK, 3.0 if i % 5 == 0 else 1.0, true)
	var big := int(radius * 0.2)
	for i in 12:
		var at := middle + Vector2.from_angle(TAU * i / 12.0 - PI / 2.0) * radius * 0.74
		draw_string(FONT, at + Vector2(-30, big * 0.36), str(12 if i == 0 else i), HORIZONTAL_ALIGNMENT_CENTER, 60, big, DARK)
	_draw_hand(middle, TAU * (hour % 12 + minute / 60.0) / 12.0, radius * 0.46, 11.0, hour_is_chosen)
	_draw_hand(middle, TAU * minute / 60.0, radius * 0.7, 6.0, not hour_is_chosen)
	draw_circle(middle, 9.0, DARK)


func _draw_hand(middle: Vector2, angle: float, length: float, width: float, chosen: bool) -> void:
	var way := Vector2.from_angle(angle - PI / 2.0)
	draw_line(middle - way * 14.0, middle + way * length, RED if chosen else DARK, width, true)
