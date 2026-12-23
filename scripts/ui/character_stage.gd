class_name CharacterStage
extends Node3D
## The pedestal on the character select screen: whoever is picked stands on it, under a cold light.

## Characters face -Z, the camera looks from +Z.
const START_TURN := deg_to_rad(180.0)
## How far one design pixel of dragging turns him.
const DRAG_TURN := deg_to_rad(0.45)
## The shoulder lamp, from the upper chest bone. His model faces +Z.
const LAMP_BONE := "UpperChest"
const LAMP_AT := Vector3(-0.151, 0.142, 0.2)

var model: Node3D

var _skeleton: Skeleton3D
var _bone := -1

@onready var turntable: Node3D = $Turntable
@onready var _beam: Node3D = $Turntable/ShoulderBeam


func _ready() -> void:
	add_to_group("settings")
	apply_settings()


func _process(_delta: float) -> void:
	if _skeleton:
		_beam.global_position = _skeleton.global_transform * (_skeleton.get_bone_global_pose(_bone) * LAMP_AT)


func show_character(character: CharacterData) -> void:
	if model:
		model.queue_free()
	model = character.model_scene.instantiate()
	turntable.add_child(model)
	turntable.rotation.y = START_TURN
	# Only Lukas wears the lamp.
	_skeleton = model.get_node("Model/Skeleton3D") if model is Lukas else null
	_bone = _skeleton.find_bone(LAMP_BONE) if _skeleton else -1
	_beam.visible = _skeleton != null


func turn(dragged: float) -> void:
	turntable.rotation.y = wrapf(turntable.rotation.y + dragged * DRAG_TURN, -PI, PI)


func apply_settings() -> void:
	get_viewport().scaling_3d_scale = Settings.value("scale")
	($TopLight as SpotLight3D).shadow_enabled = Settings.value("shadows")
