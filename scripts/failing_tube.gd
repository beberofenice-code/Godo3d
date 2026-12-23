class_name FailingTube
extends Node
## A ceiling tube at the end of its life: it burns, and now and then stutters for a moment.

@export var tube: GeometryInstance3D
@export var light: Light3D
@export var dark_glass: Material

var _time := 0.0
var _next := 3.0


func _process(delta: float) -> void:
	_time += delta
	if _time > _next + 0.7:
		_time = 0.0
		_next = randf_range(2.5, 8.0)
	var burns := _time < _next or sin(_time * 41.0) + sin(_time * 17.0) > 0.1
	light.visible = burns
	tube.material_override = null if burns else dark_glass
