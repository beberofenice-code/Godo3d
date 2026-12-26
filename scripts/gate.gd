class_name Gate
extends AnimatableBody3D
## A barred gate on one hinge, at its own origin. Opens with an item the first time. After that he can shut it behind him,
## and it opens again without the item.

signal opened

const RED := Color(1, 0.3529, 0.2824)
const GREEN := Color(0.435, 0.89, 0.604)
## Where it sounds from, seen from the hinge.
const LOCK := Vector3(0.6, 1.1, 0)
const ORDERS := ["shut_by_hand"]
## How long he takes to shut it, in s.
const SHUTS := 0.8
## His shoulders. Nearer to the leaf than this, on its way back, he is in the way.
const SHOULDERS := 0.38
## Nearer than this something that hunts holds it open.
const TOO_NEAR := 2.0
## While it is open the doorway can be reached for, this deep into its swing, so that he need not aim at the thin leaf.
## Only his hand finds what is on this layer.
const HANDLE_LAYER := 8
const HANDLE_DEEP := 0.9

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

var is_open := false:
	set(value):
		is_open = value
		_show_handle()
## Open now, or shut again since. No lock holds it any more.
var was_opened := false
## Off: he cannot shut it.
var may_shut := true

var _tween: Tween
## Opening or shutting. A rattle does not count.
var _swings := false
var _handle: CollisionShape3D

@onready var _shut := rotation.y
@onready var _reader_red: Material = reader.material if reader else null


func _ready() -> void:
	_make_handle()
	_show_reader()


func _make_handle() -> void:
	var body := StaticBody3D.new()
	body.top_level = true
	body.collision_layer = HANDLE_LAYER
	body.collision_mask = 0
	var leaf := ($Collision as Node3D).position
	var flat := leaf * Vector3(1, 0, 1)
	var box := BoxShape3D.new()
	box.size = Vector3(flat.length() * 2.0, leaf.y * 2.0, HANDLE_DEEP)
	_handle = CollisionShape3D.new()
	_handle.shape = box
	body.add_child(_handle)
	add_child(body)
	var into := flat.normalized().rotated(Vector3.UP, signf(open_degrees) * PI / 2)
	var closed := global_transform
	body.global_transform = Transform3D(closed.basis * Basis(flat.normalized(), Vector3.UP, flat.normalized().cross(Vector3.UP)), \
			closed * (leaf + into * HANDLE_DEEP / 2.0))
	_show_handle()


func _show_handle() -> void:
	if _handle:
		_handle.set_deferred("disabled", not is_open or not _is_free())


func get_prompt(player: Player) -> String:
	if _is_moving():
		return ""
	if is_open:
		return shut_prompt() if shuts_by_hand() else ""
	if _is_free():
		return open_prompt()
	if _is_behind(player):
		return "Push the gate"
	if _is_dead():
		return prompt
	return item_prompt if player.items.has(required_item) else prompt


## For the HUD: what it takes to open this. A dead reader takes nothing.
func needed_item(player: Player) -> String:
	return "" if is_open or _is_free() or _is_dead() or _is_behind(player) else required_item


func interact(player: Player) -> void:
	if _is_moving():
		return
	if is_open:
		if shuts_by_hand():
			_shut_by(player)
		return
	if _is_free():
		open()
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
	unlock()
	if at_once:
		rotation.y = _shut + deg_to_rad(open_degrees)
		return
	Sounds.at(self, "gate_squeal", LOCK, -4.0)
	_new_tween().tween_property(self, "rotation:y", _shut + deg_to_rad(open_degrees), 1.4)
	_swings = true
	opened.emit()


## No lock any more, but shut: for a loaded save.
func unlock() -> void:
	was_opened = true
	_show_handle()
	_show_reader()


func open_prompt() -> String:
	return "Open the gate"


func shut_prompt() -> String:
	return "Shut the gate"


func shuts_by_hand() -> bool:
	return may_shut


## It was unlocked before, and opens for everybody.
func opens_for_all() -> bool:
	return not is_open and _is_free() and not _is_moving()


func _shut_by(player: Player) -> void:
	for threat: Node3D in get_tree().get_nodes_in_group("threats"):
		if threat.global_position.distance_to(global_position) < TOO_NEAR:
			player.hud.show_message("Too late to shut it.")
			return
	if stands_in_it(player):
		player.hud.show_message("You are in the way. Step out of its swing.")
	elif Team.others().any(stands_in_it):
		player.hud.show_message("Somebody is in the way.")
	else:
		SharedWorld.order(self, "shut_by_hand")


func shut_by_hand() -> void:
	if not is_open:
		return
	is_open = false
	Sounds.at(self, "gate_squeal", LOCK, -8.0)
	var tween := _new_tween()
	tween.tween_property(self, "rotation:y", _shut, SHUTS)
	tween.tween_callback(_falls_shut)
	_swings = true


func _falls_shut() -> void:
	Sounds.at(self, "gate_lock", LOCK, -4.0)


## In the quarter circle between open and shut.
func stands_in_it(who: Node3D) -> bool:
	var closed := get_parent_node_3d().global_transform * Transform3D(Basis(Vector3.UP, _shut), position)
	var at := closed.affine_inverse() * who.global_position
	var leaf := ($Collision as Node3D).position * Vector3(1, 0, 1)
	var along := leaf.normalized()
	var opens_to := along.rotated(Vector3.UP, signf(open_degrees) * PI / 2)
	return absf(at.y) < 1.5 and Vector2(at.x, at.z).length() < leaf.length() * 2.0 + SHOULDERS \
			and at.dot(opens_to) > -SHOULDERS and at.dot(along) > -SHOULDERS \
			and atan2(at.dot(opens_to), at.dot(along)) <= absf(angle_difference(_shut, rotation.y))


## In co-op somebody else has opened it, or shut it.
func take_open(now: bool) -> void:
	if now:
		open()
	else:
		shut_by_hand()


func _is_free() -> bool:
	return was_opened


func _is_moving() -> bool:
	return _swings and _tween != null and _tween.is_running()


func _is_dead() -> bool:
	return needs_power and not powered


func _is_behind(player: Player) -> bool:
	return push_from_behind and to_local(player.global_position).z < 0.0


## Dark without power, red while it is shut, green once it is open.
func _show_reader() -> void:
	if not is_node_ready():
		return
	if reader:
		reader.material = reader_dead_material if _is_dead() else reader_open_material if was_opened else _reader_red
	if reader_light:
		reader_light.visible = not _is_dead()
		reader_light.light_color = GREEN if was_opened else RED


func _rattle() -> void:
	Sounds.at(self, "gate_locked", LOCK, -3.0)
	var tween := _new_tween()
	for angle: float in [1.2, -0.8, 0.8, 0.0]:
		tween.tween_property(self, "rotation:y", _shut + deg_to_rad(angle), 0.06)


func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_swings = false
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	return _tween
