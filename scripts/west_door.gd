class_name WestDoor
extends SwingDoor
## The laundry's door to the boilers, sheet 15. It opens until the growth has it.

var grown := false


func _refusal() -> String:
	return "Grown shut. A saw could get through that." if grown else ""
