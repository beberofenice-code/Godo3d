class_name BagakaySteps
extends FirstSteps
## The first minute in Bagakay: look, walk, the lamp, and get low.


func _ready() -> void:
	order = [Tip.LOOK, Tip.WALK, Tip.LIGHT, Tip.CROUCH]
	super()
