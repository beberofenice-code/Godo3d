class_name DrClara
extends StaticBody3D
## The kind doctor of Craben. She takes care of him, and she turns to whoever talks to her. In the mirror stands who she is:
## the same steps, but another woman, see scripts/craben/mirror.gd.

const TURNS := 2.6
const BLEND := 0.35
## Fiona is smaller.
const HER_SIZE := 0.925
const SKIN := preload("res://assets/characters/clara/body.tres")

signal used

var prompt := ""
## Where she looks. She follows him if it is empty.
var looks_at := Vector3.ZERO
var player: Player

var _moves: AnimationPlayer
var _herself: Node3D


func _init() -> void:
	name = "Clara"
	collision_layer = 1 | LooseThings.REACH_LAYER
	collision_mask = 0


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.78
	shape.shape = capsule
	shape.position.y = 0.89
	add_child(shape)
	_moves = _stand(preload("res://assets/characters/clara/clara.glb"), 4).find_children("*", "AnimationPlayer", true, false)[0]
	_herself = _stand(preload("res://assets/characters/clara/fiona.glb"), CrabenMirror.LAYER)
	_herself.scale = Vector3.ONE * HER_SIZE
	# So that she is seen in there at all.
	var gleam := OmniLight3D.new()
	gleam.light_color = Color(0.78, 0.86, 0.95)
	gleam.light_energy = 0.75
	gleam.omni_range = 2.2
	gleam.light_cull_mask = CrabenMirror.LAYER
	gleam.position = Vector3(0.35, 1.75, -0.9)
	add_child(gleam)
	play("Idle")
	(_herself.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).play("Idle")


func _stand(scene: PackedScene, layer: int) -> Node3D:
	var model: Node3D = scene.instantiate()
	model.rotation.y = PI
	add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = layer
		mesh.set_surface_override_material(0, SKIN)
	var moves: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	for title in moves.get_animation_list():
		moves.get_animation(title).loop_mode = Animation.LOOP_LINEAR
	return model


func play(title: String) -> void:
	if _moves.current_animation != title:
		_moves.play(title, BLEND)


func get_prompt(_player: Player) -> String:
	return prompt


func interact(_player: Player) -> void:
	if prompt:
		used.emit()


func _physics_process(delta: float) -> void:
	var to := (looks_at if looks_at else player.global_position) - global_position
	if Vector2(to.x, to.z).length() > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-TURNS * delta))
