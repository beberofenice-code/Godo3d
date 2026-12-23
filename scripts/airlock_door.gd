class_name AirlockDoor
extends SwingDoor
## One of the two sealed doors of the airlock. Its Airlock says when it may open.

@onready var _airlock: Airlock = get_parent()
@onready var _wheels: Array[Node3D] = [$WheelFront, $WheelBack]


func _refusal() -> String:
	return "" if _airlock.may_open(self) else "Sealed. The doors take turns. Wait for the green light."


func _swing(to: float, seconds: float) -> void:
	super(to, seconds)
	for wheel in _wheels:
		_tween.tween_property(wheel, "rotation:z", TAU * 0.75 if to else 0.0, seconds)
