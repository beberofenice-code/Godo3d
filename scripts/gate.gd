class_name Gate
extends AnimatableBody3D
## A barred gate on one hinge, at its own origin. Opens once, with an item, and stays open.

signal opened

@export var prompt := "Gate"
## Item the player must carry. He keeps it.
@export var required_item := ""
@export var item_prompt := "Open the gate"
@export_multiline var locked_message := "Locked."
@export var opened_message := ""
@export_range(-170.0, 170.0) var open_degrees := 88.0
## Card reader parts that turn from red to green.
@export var reader: CSGBox3D
@export var reader_light: OmniLight3D
@export var reader_open_material: Material

var is_open := false

var _tween: Tween

@onready var _shut := rotation.y


func get_prompt(player: Player) -> String:
	if is_open:
		return ""
	return item_prompt if player.items.has(required_item) else prompt


## For the HUD: what it takes to open this.
func needed_item() -> String:
	return "" if is_open else required_item


func interact(player: Player) -> void:
	if is_open:
		return
	if required_item and not player.items.has(required_item):
		player.hud.show_message(locked_message)
		_rattle()
		return
	open()
	if opened_message:
		player.hud.show_message(opened_message)


## At once: no swing and no noise, for a loaded save.
func open(at_once := false) -> void:
	is_open = true
	if reader:
		reader.material = reader_open_material
	if reader_light:
		reader_light.light_color = Color(0.435, 0.89, 0.604)
	if at_once:
		rotation.y = _shut + deg_to_rad(open_degrees)
		return
	_new_tween().tween_property(self, "rotation:y", _shut + deg_to_rad(open_degrees), 1.4)
	opened.emit()


func _rattle() -> void:
	var tween := _new_tween()
	for angle: float in [1.2, -0.8, 0.8, 0.0]:
		tween.tween_property(self, "rotation:y", _shut + deg_to_rad(angle), 0.06)


func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	return _tween
