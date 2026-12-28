class_name SurvivorBody
extends Node3D
## The body of a survivor: the player's own, of which he sees only the shadow, a teammate's, or one on a menu stage.
## The model faces +Z in its own file, so Model is turned to face -Z like the player.

## Speeds, in m/s, at which the feet of each animation match the floor. See tools/human.py.
const WALK_SPEED := 3.4
const RUN_SPEED := 5.4
const CROUCH_SPEED := 1.8
const BLEND := 0.2
const DYED := preload("res://assets/characters/dyed.gdshader")
## How far the body turns toward a sideways step.
const MAX_TURN := deg_to_rad(50.0)
## How far his head goes up and down with his look.
const MOST_LOOK := deg_to_rad(50.0)

## The visual layers a body can be on. The flashlight leaves the player's own out of its shadows.
const OWN_LAYER := 2
const OTHERS_LAYER := 8

@export var body_material: Material
@export var metal_material: Material
## The animation he stands still with.
@export var stand := "Idle"
## Where his light sits: the bone, and the place from there.
@export var lamp_bone := "UpperChest"
@export var lamp_at := Vector3.ZERO
## Shines while the lamp is on, for one that is not part of the model.
@export var lamp_glass: Node3D

## Who it is, for those whom the player dresses, see scripts/looks.gd.
@export var dressed_as := ""

## The parts of the model with a lamp in them.
var _lamp: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []
## How far he looks up, or INF to leave his head to the animation.
var _look := INF

@onready var _model: Node3D = $Model
@onready var _facing := _model.rotation.y
@onready var _skeleton: Skeleton3D = $Model/Skeleton3D
@onready var _player: AnimationPlayer = $Model/AnimationPlayer
@onready var _bone_lamp := _skeleton.find_bone(lamp_bone)
@onready var _bone_neck := _skeleton.find_bone("Neck")
@onready var _bone_head := _skeleton.find_bone("Head")


func _ready() -> void:
	_meshes.assign(_skeleton.find_children("*", "MeshInstance3D", true, false))
	for mesh in _meshes:
		for surface in mesh.mesh.get_surface_count():
			var own: StandardMaterial3D = mesh.mesh.surface_get_material(surface)
			match own.resource_name:
				"Body":
					mesh.set_surface_override_material(surface, body_material)
				"Metal":
					mesh.set_surface_override_material(surface, metal_material)
				"Lamp":
					var lamp: StandardMaterial3D = own.duplicate()
					mesh.set_surface_override_material(surface, lamp)
					if lamp_glass:
						# Pedro's is the red one on his radio.
						lamp.emission_enabled = false
						lamp.albedo_color = Color(0.2, 0.2, 0.2)
					else:
						_lamp = lamp
	if dressed_as:
		dress(Looks.of(dressed_as))
	set_layer(OWN_LAYER)
	for title in _player.get_animation_list():
		_player.get_animation(title).loop_mode = Animation.LOOP_LINEAR
	_player.mixer_applied.connect(_turn_head)
	_player.play(stand)


## velocity is relative to the way he faces: -Z is ahead.
func move(velocity: Vector3, crouched: bool, delta: float) -> void:
	var flat := Vector2(velocity.x, -velocity.z)
	var speed := flat.length()
	var turn := 0.0
	var title := "CrouchIdle" if crouched else stand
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


## His head follows this from now on: how far up he looks. Straight ahead is 0.
func look(up: float) -> void:
	_look = clampf(up, -MOST_LOOK, MOST_LOOK)


## Puts these colors on, one for each of Looks.PARTS.
func dress(look: Array) -> void:
	if look.is_empty():
		return
	for mesh in _meshes:
		for surface in mesh.mesh.get_surface_count():
			var title := mesh.mesh.surface_get_material(surface).resource_name
			if not Looks.SURFACES.has(title):
				continue
			var cloth := mesh.get_surface_override_material(surface) as ShaderMaterial
			if cloth == null:
				cloth = ShaderMaterial.new()
				cloth.shader = DYED
				mesh.set_surface_override_material(surface, cloth)
			var color := Looks.color(look, Looks.SURFACES[title])
			cloth.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
			# Under a cap there is no room for the top of his hair.
			cloth.set_shader_parameter("worn", color.a > 0.0 and not (title == "Crown" and Looks.color(look, "cap").a > 0.0))


## Seen from his own eyes only his shadow is drawn.
func set_seen(seen: bool) -> void:
	for part in _parts():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if seen \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func set_layer(layer: int) -> void:
	for part in _parts():
		part.layers = layer


func set_lamp(on: bool) -> void:
	if _lamp:
		_lamp.emission_enabled = on
	if lamp_glass:
		lamp_glass.visible = on


## Like Lukas's. The others hold a flashlight in their hand.
func has_shoulder_lamp() -> bool:
	return lamp_bone == "UpperChest"


## Where his light comes from.
func lamp_place() -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_bone_lamp) * lamp_at)


func current_animation() -> String:
	return _player.current_animation


## The model, and what he holds.
func _parts() -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = []
	parts.assign(find_children("*", "MeshInstance3D", true, false))
	return parts


## The spine and the neck lean in most animations, so take that out first.
func _turn_head() -> void:
	if _look == INF:
		return
	var neck := _skeleton.get_bone_global_pose(_bone_neck).basis
	var face := Basis.from_euler(Vector3(-_look, 0.0, 0.0))
	_skeleton.set_bone_pose_rotation(_bone_head, (neck.inverse() * face).get_rotation_quaternion())
