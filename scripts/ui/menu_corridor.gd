extends Node3D
## The live picture behind the main menu: the quarantine doors from sheet 04, and Dr. Jose behind the glass.

## Where the corridor vanishes, as a share of the screen's width. Right of the logo.
const VANISH_X := 0.6875
## Height of the picture at 1 m, from sheet 00.
const VIEW_HEIGHT := 665.0 / 763.0
## His lamp, from the head bone.
const LAMP_AT := Vector3(0.0, 0.168, 0.135)

var _time := 0.0

@onready var _camera: Camera3D = $Camera
@onready var _exit_light: OmniLight3D = $Exit/Light
@onready var _lamp: Node3D = $Lamp
@onready var _skeleton: Skeleton3D = $Jose/Skeleton3D
@onready var _bone_head := _skeleton.find_bone("Head")
@onready var _light_energy := _exit_light.light_energy
@onready var _glow: ShaderMaterial = $Exit/Glare.mesh.material
@onready var _glow_strength: float = _glow.get_shader_parameter("strength")
@onready var _floor: ShaderMaterial = $Shell/Floor.material
@onready var _face: StandardMaterial3D = $Exit/Board/Face.mesh.material
@onready var _face_energy := _face.emission_energy_multiplier


func _ready() -> void:
	for part: MeshInstance3D in _skeleton.find_children("*", "MeshInstance3D"):
		part.material_override = preload("res://assets/menu/corridor/silhouette.tres")
	var animations: AnimationPlayer = $Jose/AnimationPlayer
	animations.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
	animations.play("Idle")
	add_to_group("settings")
	apply_settings()
	get_viewport().size_changed.connect(_aim)
	_aim()


## Moves the vanishing point sideways without turning the camera, so upright lines stay upright.
func _aim() -> void:
	var view := get_viewport().get_visible_rect().size
	_camera.size = VIEW_HEIGHT * _camera.near
	_camera.frustum_offset.x = (0.5 - VANISH_X) * _camera.size * view.x / view.y


func _process(delta: float) -> void:
	_time += delta
	var bright := _flicker(fmod(_time, 7.0))
	_exit_light.light_energy = _light_energy * bright
	_glow.set_shader_parameter("strength", _glow_strength * bright)
	_face.emission_energy_multiplier = _face_energy * bright
	_floor.set_shader_parameter("glint_strength", 0.5 * bright)
	_lamp.global_position = _skeleton.global_transform * (_skeleton.get_bone_global_pose(_bone_head) * LAMP_AT)


func apply_settings() -> void:
	get_viewport().scaling_3d_scale = Settings.value("scale")
	get_viewport().msaa_3d = Viewport.MSAA_2X if Settings.shadows() else Viewport.MSAA_DISABLED
	_exit_light.shadow_enabled = Settings.shadows()


## The sign dips twice every seven seconds.
func _flicker(at: float) -> float:
	if at > 3.1 and at < 3.3:
		return 0.35
	if at > 3.75 and at < 3.85:
		return 0.6
	return 0.97 + 0.03 * sin(_time * 47.0)
