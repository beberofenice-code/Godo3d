class_name Bricks
extends StaticBody3D
## A doorway that somebody walled up long ago. Doc comes through it, see doc.gd. Its long side is along its own X.

const DUST := Color(0.62, 0.55, 0.48, 0.7)

var is_down := false

var _wall := MeshInstance3D.new()
var _shape := CollisionShape3D.new()


func _init() -> void:
	collision_layer = 1
	collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 2.2, 0.2)
	_shape.shape = box
	_shape.position.y = 1.1
	add_child(_shape)
	_wall.mesh = preload("res://assets/craben/bricks.res")
	_wall.layers = LooseThings.LAYER
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wall)
	_paint(0.35)


func _paint(much: float) -> void:
	var paint: ShaderMaterial = preload("res://assets/craben/loose.tres").duplicate()
	paint.set_shader_parameter("shines", much)
	_wall.material_override = paint


## Only what is left of it. seen: with dust and noise.
func break_down(seen: bool) -> void:
	if is_down:
		return
	is_down = true
	_wall.mesh = preload("res://assets/craben/bricks_gone.res")
	_shape.set_deferred("disabled", true)
	if seen:
		Sounds.at(self, "wall_breaks", Vector3.UP, 5.0, 70.0)
		Puffs.burst(get_parent(), global_position + Vector3.UP * 1.2, DUST, 34, 1.9, 2.6, 3.4)
