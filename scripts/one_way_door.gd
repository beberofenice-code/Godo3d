class_name OneWayDoor
extends SwingDoor
## Opens from its +Z side only. From the other side it is bolted.

signal opened

@export var bolted_message := "Bolted from the other side."


func open() -> void:
	super()
	opened.emit()


func _refusal() -> String:
	return bolted_message if _from_hinge(_opener).z < 0.0 else ""
