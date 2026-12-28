class_name WallHole
## What is left of a wall where Doc came through: broken bricks round the dark.

static func make(to: Node, at: Vector3, facing: float) -> void:
	var one := MeshInstance3D.new()
	one.mesh = preload("res://assets/craben/wall_hole.res")
	one.material_override = preload("res://assets/craben/loose.tres")
	one.layers = LooseThings.LAYER
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(one)
	one.global_position = at
	one.rotation.y = facing
