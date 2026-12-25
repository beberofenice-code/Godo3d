class_name Gate
extends AnimatableBody3D
## A barred gate on one hinge, at its own origin. Opens once, with an item, and stays open.

signal opened

const RED := Color(1, 0.3529, 0.2824)
const GREEN := Color(0.435, 0.89, 0.604)
## Where it sounds from, seen from the hinge.
const LOCK := Vector3(0.6, 1.1, 0)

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
@export var reader_dead_material: Material
## The card reader needs the boiler room's generator. Until then no card opens it.
@export var needs_power := false
@export_multiline var dead_message := ""
## From its -Z side it opens with a push, card or not.
@export var push_from_behind := false
@export var pushed_message := ""

var powered := false:
	set(value):
		powered = value
		_show_reader()

var is_open := false

var _tween: Tween

@onready var _shut := rotation.y
@onready var _reader_red: Material = reader.material if reader else null


func _ready() -> void:
	_show_reader()


func get_prompt(player: Player) -> String:
	if is_open:
		return ""
	if _is_behind(player):
		return "Push the gate"
	if _is_dead():
		return prompt
	return item_prompt if player.items.has(required_item) else prompt


## For the HUD: what it takes to open this. A dead reader takes nothing.
func needed_item(player: Player) -> String:
	return "" if is_open or _is_dead() or _is_behind(player) else required_item


func interact(player: Player) -> void:
	if is_open:
		return
	if _is_behind(player):
		open()
		player.hud.show_message(pushed_message)
		return
	if _is_dead():
		player.hud.show_message(dead_message)
		_rattle()
		return
	if required_item and not player.items.has(required_item):
		player.hud.show_message(locked_message)
		if reader:
			Sounds.at(self, "reader_no", LOCK, -4.0)
		_rattle()
		return
	# The padlock of the pharmacy cage has a click of its own.
	if not has_node("Click"):
		Sounds.at(self, "reader_yes" if reader else "gate_lock", LOCK, -4.0)
	open()
	if opened_message:
		player.hud.show_message(opened_message)


## At once: no swing and no noise, for a loaded save.
func open(at_once := false) -> void:
	is_open = true
	_show_reader()
	if at_once:
		rotation.y = _shut + deg_to_rad(open_degrees)
		return
	Sounds.at(self, "gate_squeal", LOCK, -4.0)
	_new_tween().tween_property(self, "rotation:y", _shut + deg_to_rad(open_degrees), 1.4)
	opened.emit()


## In co-op somebody else has opened it. This one never shuts again.
func take_open(now: bool) -> void:
	if now:
		open()


func _is_dead() -> bool:
	return needs_power and not powered


func _is_behind(player: Player) -> bool:
	return push_from_behind and to_local(player.global_position).z < 0.0


## Dark without power, red while it is shut, green once it is open.
func _show_reader() -> void:
	if not is_node_ready():
		return
	if reader:
		reader.material = reader_dead_material if _is_dead() else reader_open_material if is_open else _reader_red
	if reader_light:
		reader_light.visible = not _is_dead()
		reader_light.light_color = GREEN if is_open else RED


func _rattle() -> void:
	Sounds.at(self, "gate_locked", LOCK, -3.0)
	var tween := _new_tween()
	for angle: float in [1.2, -0.8, 0.8, 0.0]:
		tween.tween_property(self, "rotation:y", _shut + deg_to_rad(angle), 0.06)


func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	return _tween
