class_name ChildrensRoom
extends Node3D
## The children's room. The chair rocks while he looks elsewhere. Once he has rolled the tray, someone has heard it:
## a pair of shoes stands outside the door, and only shows in the low glass. When he looks again they are gone.
## A wrong song on the cassette player, mission 07, brings them back.

enum Visitor { NONE, COMING, THERE, GONE }

## After the tray, in seconds.
const COMES_AFTER := 2.5
const SEEN := 0.5
## Lower than this he can see out through the glass. Above the floor.
const LOW_EYE := 1.2
const ROCK := deg_to_rad(8.0)
const ROCK_TIME := 2.4
## How long he must not have looked at the chair before it rocks.
const UNWATCHED := 5.0
const FLOOR := 4.0

@export var player: Player

var visitor := Visitor.NONE

var _wait := 0.0
var _seen := 0.0
var _unwatched := 0.0
var _rock := 0.0
var _rock_at := 0.0

@onready var door: SwingDoor = $Door
@onready var tray: RollingTray = $Tray
@onready var _shoes: Node3D = $Shoes
@onready var _steps: AudioStreamPlayer3D = $Shoes/Steps
@onready var _pane: Node3D = $PanePoint
@onready var _chair: Node3D = $Chair
@onready var _chair_rest := _chair.transform
@onready var _creak: AudioStreamPlayer3D = $Chair/Creak


func _ready() -> void:
	tray.rolled.connect(_visit)
	# A wrong song brings the visitor back.
	($Tray/Cassette as CassettePlayer).alarmed.connect(_visit)


func _physics_process(delta: float) -> void:
	_rock_chair(delta)
	match visitor:
		Visitor.COMING:
			_wait -= delta
			if _wait <= 0.0 and is_inside() and not door.is_open and not _looks_at(_pane.global_position):
				visitor = Visitor.THERE
				_seen = 0.0
				_shoes.visible = true
				_steps.play()
		Visitor.THERE:
			if door.is_open:
				_leave()
			elif _looks_at(_pane.global_position) and player.head.global_position.y < FLOOR + LOW_EYE:
				_seen += delta
			elif _seen >= SEEN:
				_leave()


func save_state() -> Dictionary:
	return {"tray": tray.is_aside}


func load_state(state: Dictionary) -> void:
	if state.get("tray") == true:
		tray.put_aside()
		visitor = Visitor.GONE


## In co-op somebody else has rolled the tray aside.
func take_state(state: Dictionary) -> void:
	if state.tray and not tray.is_aside:
		tray.roll_away()


func is_inside() -> bool:
	var at := player.global_position
	return at.y > 3.5 and at.y < 7.0 and at.x < -25.1 and at.x > -32.0 and at.z > -12.0 and at.z < -7.0


func _visit() -> void:
	if visitor == Visitor.THERE:
		return
	visitor = Visitor.COMING
	_wait = COMES_AFTER


func _leave() -> void:
	visitor = Visitor.GONE
	_shoes.visible = false


func _looks_at(point: Vector3) -> bool:
	return get_viewport().get_camera_3d().is_position_in_frustum(point)


func _rock_chair(delta: float) -> void:
	_unwatched = 0.0 if _looks_at(_chair.global_position + Vector3.UP * 0.6) else _unwatched + delta
	var rocks := is_inside() and _unwatched > UNWATCHED
	# It stops as soon as he looks, or he would see that nobody sits in it.
	_rock = move_toward(_rock, 1.0 if rocks else 0.0, delta / (1.5 if rocks else 0.35))
	if _rock == 0.0:
		_rock_at = 0.0
		if _chair.transform != _chair_rest:
			_chair.transform = _chair_rest
		return
	var before := _rock_at
	_rock_at += delta / ROCK_TIME
	if rocks and floorf(before * 2.0) != floorf(_rock_at * 2.0):
		_creak.play()
	_chair.transform = _chair_rest * Transform3D(Basis(Vector3.RIGHT, sin(_rock_at * TAU) * ROCK * _rock), Vector3.ZERO)
