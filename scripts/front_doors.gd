class_name FrontDoors
extends Notice
## The boarded front doors of the lobby. When he has got out of the boiler room, the growth has come up here and holds the
## boards. The tone of the MRI makes it let go, and it comes back when the tone ends.

const LETS_GO_IN := 3.0
const COMES_BACK_IN := 6.0
## What stays on the floor under the doors.
const LEAST := 0.2

@export var skin: ShaderMaterial
@export var mesh: MeshInstance3D

## The growth has come up here.
var grown := false
## The tone holds it.
var soothed := false

var _there := 1.0


func _ready() -> void:
	_show()


func _physics_process(delta: float) -> void:
	var to := LEAST if soothed else 1.0
	if grown and _there != to:
		_there = move_toward(_there, to, delta / (LETS_GO_IN if soothed else COMES_BACK_IN))
		_show()


func grow() -> void:
	grown = true
	_show()


func soothe(on: bool) -> void:
	soothed = on
	_show()


## The saw would reach the boards.
func is_free() -> bool:
	return not grown or _there <= LEAST


func interact(player: Player) -> void:
	player.hud.show_message(message if not grown
		else "It has let go of the boards. Five of them, long screws." if soothed
		else "The veins have come up here. They hold the boards, too many of them for a saw.")


func _show() -> void:
	mesh.visible = grown
	skin.set_shader_parameter("grown", 1.05 * _there)
	skin.set_shader_parameter("awake", 0.0 if soothed else 0.8)
