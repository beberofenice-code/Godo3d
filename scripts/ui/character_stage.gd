class_name CharacterStage
extends Node3D
## The pedestal on the character select screen: whoever is picked stands on it, under a cold light.

## Characters face -Z, the camera looks from +Z.
const START_TURN := deg_to_rad(180.0)
## How far one design pixel of dragging turns him.
const DRAG_TURN := deg_to_rad(0.45)

var model: SurvivorBody

@onready var turntable: Node3D = $Turntable
@onready var _beam: Node3D = $Turntable/ShoulderBeam


func _ready() -> void:
	add_to_group("settings")
	apply_settings()


func _process(_delta: float) -> void:
	if model:
		_beam.global_position = model.lamp_place()


func show_character(character: CharacterData) -> void:
	if model:
		model.queue_free()
	model = character.model_scene.instantiate()
	turntable.add_child(model)
	turntable.rotation.y = START_TURN
	model.set_layer(1)
	_beam.visible = model.has_shoulder_lamp()


## He has other clothes on now.
func dress() -> void:
	model.dress(Looks.of(model.dressed_as))


func turn(dragged: float) -> void:
	turntable.rotation.y = wrapf(turntable.rotation.y + dragged * DRAG_TURN, -PI, PI)


func apply_settings() -> void:
	get_viewport().scaling_3d_scale = Settings.value("scale")
	($TopLight as SpotLight3D).shadow_enabled = Settings.value("shadows")
