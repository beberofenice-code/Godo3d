class_name BreakerLever
extends StaticBody3D
## One circuit of the breaker board: a lever, and a bulb that is red while it is off and green while it is on.

signal pulled(player: Player)

const OFF := deg_to_rad(55.0)
const ON := deg_to_rad(-55.0)

@export var circuit := ""
@export var dark: Material
@export var red: Material
@export var green: Material
## The growth holds it down.
@export var overgrown := false

@onready var _handle: Node3D = $Handle
@onready var _bulb: MeshInstance3D = $Bulb


func get_prompt(_player: Player) -> String:
	return "Breaker %s" % circuit


func interact(player: Player) -> void:
	pulled.emit(player)


func show_on(on: bool, powered: bool, at_once := false) -> void:
	_bulb.material_override = (green if on else red) if powered else dark
	var turn := ON if on else OFF
	if at_once:
		_handle.rotation.x = turn
	elif _handle.rotation.x != turn:
		create_tween().set_trans(Tween.TRANS_BACK).tween_property(_handle, "rotation:x", turn, 0.25)


## It goes up and falls back.
func fall_back() -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_handle, "rotation:x", 0.0, 0.18)
	tween.tween_property(_handle, "rotation:x", OFF, 0.12)
