class_name DeskRadio
extends StaticBody3D
## Pedro's radio, left on his desk. Its red light blinks.

const PERIOD := 1.6
const LIT := 0.5

@export_multiline var message := ""

var _time := 0.0

@onready var _blink: Node3D = $Blink


func get_prompt(_player: Player) -> String:
	return "Pedro's radio"


func interact(player: Player) -> void:
	player.hud.show_message(message)


func set_present(present: bool) -> void:
	visible = present
	process_mode = Node.PROCESS_MODE_INHERIT if present else Node.PROCESS_MODE_DISABLED
	_time = 0.0


func is_lit() -> bool:
	return visible and _blink.visible


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, PERIOD)
	_blink.visible = _time < LIT
