class_name Lukas
extends Node3D
## Lukas's body. The model faces +Z in its own file, so Model is turned to face -Z like the player.

## Speeds, in m/s, at which the feet of each animation match the floor.
const WALK_SPEED := 3.4
const RUN_SPEED := 5.4
const CROUCH_SPEED := 1.8
const BLEND := 0.2
## How far the body turns toward a sideways step.
const MAX_TURN := deg_to_rad(50.0)

## The visual layer the body is on. The flashlight leaves it out of its shadows.
const LAYER := 2

@export var body_material: Material

var _lamp: StandardMaterial3D

@onready var _model: Node3D = $Model
@onready var _facing := _model.rotation.y
@onready var _mesh: MeshInstance3D = $Model/Skeleton3D/Lukas
@onready var _player: AnimationPlayer = $Model/AnimationPlayer


func _ready() -> void:
	_mesh.layers = LAYER
	_mesh.set_surface_override_material(0, body_material)
	_lamp = _mesh.mesh.surface_get_material(1).duplicate()
	_mesh.set_surface_override_material(1, _lamp)
	for title in _player.get_animation_list():
		_player.get_animation(title).loop_mode = Animation.LOOP_LINEAR
	_player.play("Idle")


## velocity is relative to the way he faces: -Z is ahead.
func move(velocity: Vector3, crouched: bool, delta: float) -> void:
	var flat := Vector2(velocity.x, -velocity.z)
	var speed := flat.length()
	var turn := 0.0
	var title := "CrouchIdle" if crouched else "Idle"
	var pace := 1.0
	if speed > 0.25:
		var backward := flat.y < -0.1
		if crouched:
			title = "CrouchWalk"
			pace = speed / CROUCH_SPEED
		elif speed > (WALK_SPEED + RUN_SPEED) / 2.0:
			title = "Run"
			pace = speed / RUN_SPEED
		else:
			title = "Walk"
			pace = speed / WALK_SPEED
		if backward:
			flat = -flat
			pace = -pace
		turn = clampf(-atan2(flat.x, flat.y), -MAX_TURN, MAX_TURN)
	if _player.current_animation != title:
		_player.play(title, BLEND)
	_player.speed_scale = pace
	_model.rotation.y = lerp_angle(_model.rotation.y, _facing + turn, 1.0 - exp(-10.0 * delta))


## Seen from his own eyes only his shadow is drawn.
func set_seen(seen: bool) -> void:
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if seen \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func set_lamp(on: bool) -> void:
	_lamp.emission_enabled = on


func current_animation() -> String:
	return _player.current_animation
