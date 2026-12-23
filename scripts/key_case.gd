class_name KeyCase
extends StaticBody3D
## The glass case over the third floor key in the nurses' station. A magnet holds it shut while a patient alarm is on:
## mission 06 in room 204 lets go of it.

@export var key: Pickup
@export_multiline var message := ""

@export_multiline var dead_message := "Locked. Its lamp is out: the ward has no power."

var is_open := false
## The lamps on it.
var powered := false:
	set(on):
		powered = on
		_show()

@onready var _door: Node3D = $Door
@onready var _shape: CollisionShape3D = $Collision
@onready var _red: Node3D = $Red
@onready var _green: Node3D = $Green
@onready var _latch: AudioStreamPlayer3D = $Latch


func _ready() -> void:
	_show()


func get_prompt(_player: Player) -> String:
	return "Open the key case"


func interact(player: Player) -> void:
	player.hud.show_message(message if powered else dead_message)


func open(at_once := false) -> void:
	if is_open:
		return
	is_open = true
	_show()
	if at_once:
		_door.rotation.y = deg_to_rad(110.0)
		return
	_latch.play()
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE) \
			.tween_property(_door, "rotation:y", deg_to_rad(110.0), 0.9)


func _show() -> void:
	_red.visible = powered and not is_open
	_green.visible = powered and is_open
	_shape.set_deferred("disabled", is_open)
	if is_instance_valid(key):
		(key.get_node("Collision") as CollisionShape3D).set_deferred("disabled", not is_open)
