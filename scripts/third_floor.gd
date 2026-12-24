class_name ThirdFloor
extends Node3D
## The third floor arrival, sheet 01c. The lever frees the gate and the surgery doors. Then something pushes at the
## doors from the other side: the chair under the handles holds for a while, and gives.

## How long the chair holds, in s.
const HOLDS := 20.0
## How far it is pushed back meanwhile, in m.
const PUSHED := 0.28
## One shove every so many seconds, and faster toward the end.
const SHOVE_SLOW := 2.6
const SHOVE_FAST := 0.9
const FALLEN_AT := Vector3(8.1, 8.23, -8.2)
const FALLEN_TURN := Vector3(-90.0, 140.0, 0.0)

var released := false

var _left := 0.0
var _next_shove := 0.0
var _chair_tween: Tween

@onready var gate: SlidingGate = $Gate
@onready var lever: ReleaseLever = $Lever
@onready var doors: DoubleDoor = $SurgeryDoors
@onready var _gate_lamp: LockLamp = $GateLamp
@onready var _door_lamp: LockLamp = $DoorLamp
@onready var _chair: Node3D = $WedgedChair
@onready var _wedged_x := _chair.position.x
@onready var _scrape: AudioStreamPlayer3D = $Scrape
@onready var _slam: AudioStreamPlayer3D = $Slam


func _ready() -> void:
	# Tipped back, its top under the handles.
	_chair.rotation.x = deg_to_rad(16.0)
	lever.released.connect(_on_released)
	gate.shut.connect(_on_gate_shut)


func _physics_process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_next_shove -= delta
	if _left <= 0.0:
		_give_way()
	elif _next_shove <= 0.0:
		_shove()


## Is something still pushing at the doors?
func is_holding() -> bool:
	return _left > 0.0


func save_state() -> Dictionary:
	return {"released": released, "gate_open": gate.is_open}


## While the chair still held, it has given way by the time he is back.
func load_state(state: Dictionary) -> void:
	if state.get("released") != true:
		return
	released = true
	_door_lamp.show_free(true)
	doors.open(true)
	_drop_chair(true)
	if state.get("gate_open") == true:
		gate.open(true)
		lever.set_down(true, true)
		_gate_lamp.show_free(true)


## In co-op somebody else has pulled the lever or shut the gate.
func take_state(state: Dictionary) -> void:
	if state.gate_open and not gate.is_open:
		lever.set_down(true)
		_on_released()
	elif not state.gate_open and gate.is_open:
		gate.close()


func _on_released() -> void:
	gate.open()
	_gate_lamp.show_free(true)
	if released:
		return
	released = true
	_door_lamp.show_free(true)
	doors.locked_message = "Something is pushing from the other side."
	_left = HOLDS
	_next_shove = 1.5


## The lever comes back up, so the gate can be opened again.
func _on_gate_shut() -> void:
	_gate_lamp.show_free(false)
	lever.set_down(false)


func _shove() -> void:
	var done := 1.0 - _left / HOLDS
	_next_shove = lerpf(SHOVE_SLOW, SHOVE_FAST, done)
	_scrape.pitch_scale = randf_range(0.9, 1.1)
	_scrape.play()
	_chair_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_chair_tween.tween_property(_chair, "position:x", _wedged_x - PUSHED * done, 0.35)


func _give_way() -> void:
	_scrape.stop()
	_slam.play()
	doors.open()
	_drop_chair(false)
	Settings.buzz(120)


func _drop_chair(at_once: bool) -> void:
	if _chair_tween:
		_chair_tween.kill()
	var turn := FALLEN_TURN * PI / 180.0
	if at_once:
		_chair.position = FALLEN_AT
		_chair.rotation = turn
		return
	_chair_tween = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_chair_tween.tween_property(_chair, "position", FALLEN_AT, 0.45)
	_chair_tween.tween_property(_chair, "rotation", turn, 0.45)
