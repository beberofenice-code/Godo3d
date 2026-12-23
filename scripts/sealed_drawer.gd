class_name SealedDrawer
extends AnimatableBody3D
## Drawer 10 in the morgue. The report of mission 09 opens it: it slides out, and its front folds down. What lies in it can only be reached then.

const OUT := 0.85
const FOLDED := deg_to_rad(172.0)

@export var lamp: CSGBox3D
@export var lamp_open: Material
@export var note: CaseNote

var is_open := false

@onready var _shut := position.z
@onready var _flap: Node3D = $Flap
@onready var _roll: AudioStreamPlayer3D = $Roll


func _ready() -> void:
	_let_reach(false)


func get_prompt(_player: Player) -> String:
	return "" if is_open else "Try drawer 10"


func interact(player: Player) -> void:
	if not is_open:
		player.hud.show_message("Sealed. A wire runs from the lock to the report on the wall.")


func open(at_once := false) -> void:
	if is_open:
		return
	is_open = true
	lamp.material = lamp_open
	_let_reach(true)
	if at_once:
		position.z = _shut + OUT
		_flap.rotation.x = FOLDED
		return
	_roll.play()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position:z", _shut + OUT, 0.9)
	tween.tween_property(_flap, "rotation:x", FOLDED, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _let_reach(there: bool) -> void:
	note.visible = there
	($Collision as CollisionShape3D).set_deferred("disabled", there)
	(note.get_node("Collision") as CollisionShape3D).set_deferred("disabled", not there)
