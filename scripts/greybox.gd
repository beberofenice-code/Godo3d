extends Node3D
## Joins the rooms. All rooms share the origin of sheet 00, so each sits at 0,0,0.

@export var dark_ambient := 0.12
@export var work_ambient := 1.3

var work_light := false

@onready var _environment: Environment = $WorldEnvironment.environment


func _ready() -> void:
	_environment.ambient_light_energy = dark_ambient


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("work_light"):
		toggle_work_light()


## Flat, even light for checking sizes.
func toggle_work_light() -> void:
	work_light = not work_light
	_environment.ambient_light_energy = work_ambient if work_light else dark_ambient
