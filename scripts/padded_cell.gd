class_name PaddedCell
extends Node3D
## The padded cell, sheet 11. On the first visit its back wall is whole. Once he is out and the door has shut, something
## tears it open in there. From then on the rings behind it turn a little each time he looks away.

const TURN := deg_to_rad(10.0)
const RIP_AFTER := 0.9

@export var player: Player
@export var wall: ShaderMaterial

var torn := false
var turned := 0.0

var _was_inside := false
var _seen := false

@onready var door: CellDoor = $Door
@onready var marks: CellMarks = $Marks
@onready var _flaps: Node3D = $Flaps
@onready var _rings: Node3D = $Rings
@onready var _rip: AudioStreamPlayer3D = $Rip
@onready var _buckle: AudioStreamPlayer3D = $Buckle


func _ready() -> void:
	door.shut.connect(_on_door_shut)
	door.back_turned.connect(_buckle.play)
	_show_wall()


func _process(_delta: float) -> void:
	if not torn:
		return
	var sees := _sees_rings()
	if _seen and not sees:
		turned = fmod(turned + TURN, TAU)
		_show_wall()
	_seen = sees


func save_state() -> Dictionary:
	return {"torn": torn, "turned": turned}


func load_state(state: Dictionary) -> void:
	torn = state.get("torn") == true
	var angle: Variant = state.get("turned")
	turned = angle if angle is float else 0.0
	_show_wall()


## The spirals turn behind each player's own back.
func shared_state() -> Dictionary:
	return {"torn": torn}


func take_state(state: Dictionary) -> void:
	if state.torn and not torn:
		torn = true
		_rip.play()
		_show_wall()


func _on_door_shut() -> void:
	if door.is_inside(player):
		_was_inside = true
	elif _was_inside and not torn:
		await get_tree().create_timer(RIP_AFTER, false, true).timeout
		torn = true
		_rip.play()
		_show_wall()


func _show_wall() -> void:
	_flaps.visible = torn
	marks.uncover(torn)
	wall.set_shader_parameter("torn", torn)
	wall.set_shader_parameter("turn", turned)


## Any part of the rings in his view, from inside the cell or through its open door.
func _sees_rings() -> bool:
	if not door.is_inside(player) and not door.is_open:
		return false
	var camera := get_viewport().get_camera_3d()
	for point: Node3D in _rings.get_children():
		if camera.is_position_in_frustum(point.global_position):
			return true
	return false
