class_name BreakerRow
extends Button
## One circuit on the security console. The whole row is the switch.

const NAMES: Dictionary[String, String] = {"1F": "1F ACUTE & ED", "2F": "2F PATIENT WARDS", "3F": "3F PSYCH & SURGERY", "B1": "B1 MORGUE & ELEVATOR"}
## What each one does, on and off.
const DOES: Dictionary[String, Array] = {
	"1F": ["Lobby Lights ON · MRI Ready", "BLACKOUT · MRI Offline"],
	"2F": ["Elevator Stops At 2F · Ward Camera Live", "BLACKOUT · Elevator Skips 2F"],
	"3F": ["Wall Circuits LIVE · OR Camera Live", "BLACKOUT · Wall Circuits DEAD"],
	"B1": ["Elevator Ready · Morgue Camera Live", "BLACKOUT · Elevator Offline · Cold Drawers UNLATCHED"],
}

@export var circuit := "1F"

## Does anything feed the board, is this one on, and will it be the one that trips?
var fed := false
var on := false
var oldest := false


func show_state(is_fed: bool, is_on: bool, is_oldest: bool) -> void:
	fed = is_fed
	on = is_on
	oldest = is_oldest
	queue_redraw()


## B1 off is a danger: the elevator hangs, and the drawers of the morgue are loose.
func is_hazard() -> bool:
	return fed and not on and circuit == "B1"


func state_text() -> String:
	return "NO FEED" if not fed else "ON / OLDEST: TRIPS FIRST" if on and oldest else "ON" if on else "HAZARD" if is_hazard() else "OFF"


func status_text() -> String:
	return "Dark until the boiler room generator runs" if not fed else DOES[circuit][0 if on else 1]


func _draw() -> void:
	var hazard := is_hazard()
	var edge := ConsoleInk.PHOSPHOR if on else ConsoleInk.OVERLOAD if hazard else ConsoleInk.EDGE
	ConsoleInk.plate(self, Rect2(Vector2.ZERO, size), Color("10241a") if on else Color("231417") if hazard else ConsoleInk.HOUSING, edge, 2 if on or hazard else 1)
	if hazard:
		for i in 5:
			var top := 6.0 + i * (size.y - 12.0) / 5.0
			var step := (size.y - 12.0) / 10.0
			draw_colored_polygon(PackedVector2Array([Vector2(5, top + step), Vector2(13, top), Vector2(13, top + step), Vector2(5, top + 2.0 * step)]), ConsoleInk.WARNING)
	var slot := Rect2(22, size.y / 2.0 - 27.0, 108, 54)
	ConsoleInk.plate(self, slot, ConsoleInk.FRAME, Color("4a5866"))
	var handle := Rect2(slot.end.x - 53 if on else slot.position.x + 5, slot.position.y + 5, 48, 44)
	ConsoleInk.plate(self, handle, Color("4d5a67") if fed else Color("2a333c"), Color("7a8896") if fed else Color("3a454f"))
	for i in 3:
		draw_line(handle.position + Vector2(13 + i * 11, 9), handle.position + Vector2(13 + i * 11, 35), Color("1c232b"), 2.0)
	ConsoleInk.write(self, "ON" if on else "OFF", Vector2(slot.position.x + (6 if on else 56), size.y / 2.0 + 6.0), ConsoleInk.TYPED, 17, ConsoleInk.PHOSPHOR if on else ConsoleInk.QUIET, 48, HORIZONTAL_ALIGNMENT_CENTER)
	var left := 148.0
	var amps := 76.0
	var room := size.x - left - 14.0
	var top := size.y / 2.0
	var color := ConsoleInk.PHOSPHOR if on else ConsoleInk.ALARM if hazard else ConsoleInk.QUIET
	var width := ConsoleInk.write(self, "CIRCUIT " + circuit, Vector2(left, top - 17), ConsoleInk.PLAIN, 18, ConsoleInk.QUIET)
	ConsoleInk.lamp(self, Vector2(left + width + 18, top - 23), color if fed else Color("3a454f"), fed and (on or hazard))
	ConsoleInk.write(self, state_text(), Vector2(left + width + 34, top - 17), ConsoleInk.BOLD, 18, color, room - width - 34.0 - (0.0 if oldest else amps))
	ConsoleInk.write(self, NAMES[circuit], Vector2(left, top + 9), ConsoleInk.BOLD, 28, ConsoleInk.INK if on else Color("aeb9c4") if fed else ConsoleInk.QUIET, room - amps)
	ConsoleInk.write(self, "100A" if on else "0A", Vector2(size.x - 14.0 - amps, top + 9), ConsoleInk.TYPED, 25, ConsoleInk.PHOSPHOR if on else Color("54616e"), amps, HORIZONTAL_ALIGNMENT_RIGHT)
	ConsoleInk.write(self, status_text(), Vector2(left, top + 32), ConsoleInk.PLAIN, 20, ConsoleInk.LIT if on else ConsoleInk.ALARM if hazard else ConsoleInk.QUIET, room)
