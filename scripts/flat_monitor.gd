class_name FlatMonitor
extends Notice
## The monitor over bed A, sheet 08: dark, and a flat line once the ward has power.

const SPEED := 5.0
const WIDE := 13.0

var powered := false

var _sweep := 0.0

@onready var _screen: MeshInstance3D = $Screen
@onready var _trace: ShaderMaterial = _screen.material_override


func power(on: bool) -> void:
	powered = on
	_screen.visible = on
	message = "A flat line. Nobody has lain here for a long time." if on else "Dark. The ward has no power."


func _process(delta: float) -> void:
	if powered:
		_sweep = fmod(_sweep + SPEED * delta, WIDE)
		_trace.set_shader_parameter("sweep", _sweep)
