class_name Power
## The electricity of Craben. The light of its lamps is painted into the building, so the shaders have a switch for it,
## see assets/craben/lamplight.gdshaderinc.

const SWITCH := &"craben_power"
## So it dies: how much is left, and for how long, in s.
const DIES: Array[Vector2] = [Vector2(0.25, 0.09), Vector2(0.9, 0.16), Vector2(0.1, 0.12), Vector2(0.65, 0.10), Vector2(0.0, 0.22), Vector2(0.3, 0.07), Vector2(0.0, 0.0)]

static var is_on := true


## At once. what: the lamps with a light of their own.
static func set_on(on: bool, floor: Node) -> void:
	is_on = on
	_dim(1.0 if on else 0.0)
	for tube in floor.find_children("FailingTube*", "MeshInstance3D", true, false):
		tube.get_node("Fails").set_process(on)
		(tube.get_node("Light") as Light3D).visible = on
		(tube as MeshInstance3D).material_override = null if on else (tube.get_node("Fails") as FailingTube).dark_glass


static func go_out(floor: Node) -> void:
	for part in DIES:
		_dim(part.x)
		if part.y > 0.0:
			await floor.get_tree().create_timer(part.y, false).timeout
	set_on(false, floor)


## So bright for a moment, without the lamps that have a light of their own: 0 to 1.
static func glimmer(part: float) -> void:
	_dim(clampf(part, 0.0, 1.0))


static func _dim(to: float) -> void:
	RenderingServer.global_shader_parameter_set(SWITCH, to)
