class_name WayOut
extends Node
## The ending, sheet 01d. One clock drives it, the time of the saw: the side doors slam at the first bite, the monitors
## light up, the elevator falls, a card gate clicks green, the shutter of the desk comes down, and the front doors give
## way. The noise of the saw drowns the tone of the MRI. So the night nurse wakes, and walks while he saws.
## Nothing of this is saved. The last lantern falls with the elevator.

const MONITORS_AT := 6.0
const CAR_AT := 12.0
const GATE_AT := 18.0
const SHUTTER_AT := 24.0
## In the turnstile it needs this long, and then it has him.
const TURNSTILE := 3.0
## From the half landing down the east flight, round the desk, to the turnstile.
const NURSE_WAY: Array[Vector3] = [
	Vector3(2.0, 2.0, -13.0), Vector3(4.15, 2.0, -13.0), Vector3(4.15, 2.0, -12.0), Vector3(4.15, 0.0, -8.5), Vector3(3.5, 0.0, -7.2),
	Vector3(3.2, 0.0, -5.0), Vector3(3.0, 0.0, -3.4), Vector3(1.3, 0.0, -2.9), Vector3(1.15, 0.0, -2.3),
]
const NURSE_IN_LANE := Vector3(1.15, 0.0, -1.35)
const SHUTTER_SHUT := 1.55

@export var player: Player
@export var doors: FrontDoors
@export var side_doors: Array[DoubleDoor] = []
@export var elevator: Elevator
@export var gate: Gate
@export var nurse: NightNurse
@export var tuner: MriTuner
@export var reception: Node3D
@export var exterior: Exterior

var _done := 0.0
var _crt_light: OmniLight3D
var _screens: Array[Node3D] = []

@onready var _snaps_on: AudioStreamPlayer3D = $MonitorsOn
@onready var _shutter_sound: AudioStreamPlayer3D = $ShutterFalls


func _ready() -> void:
	_crt_light = reception.get_node("CrtGlow")
	for title: String in ["Monitor", "Monitor2", "Monitor3"]:
		_screens.append(reception.get_node(title))
	_show_monitors(false)
	doors.first_bite.connect(_lock_in)
	doors.board_down.connect(_on_board)
	doors.gave_way.connect(_let_out)


func _physics_process(_delta: float) -> void:
	if doors.is_open or doors.used == 0.0 and _done == 0.0:
		return
	tuner.drown(doors.is_sawing())
	nurse.walks = doors.is_sawing() or doors.used >= FrontDoors.BATTERY
	if nurse.coming and nurse.puppet and doors.by != null:
		# It is after whoever saws.
		SharedHunters.it.take(nurse)
	var now := doors.used
	if _passed(MONITORS_AT):
		_show_monitors(true)
	if _passed(CAR_AT):
		elevator.fall()
	if _passed(GATE_AT):
		_send_nurse()
	if _passed(SHUTTER_AT):
		_drop_shutter()
	_done = now


func _passed(at: float) -> bool:
	return _done < at and doors.used >= at


func _lock_in() -> void:
	tuner.hold()
	for door in side_doors:
		door.slam_shut("Shut tight, from the other side.")
	player.hud.show_message("Both side doors slam. There is no way out but this one.")


func _show_monitors(on: bool) -> void:
	_crt_light.visible = on
	for monitor in _screens:
		(monitor.get_node("Screen") as Node3D).visible = on
		if on:
			var to := player.global_position - monitor.global_position
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(monitor, "rotation:y", atan2(to.x, to.z), 1.6)
	if on:
		_snaps_on.play()


func _send_nurse() -> void:
	if not gate.is_open:
		gate.open()
	nurse.come_down(NURSE_WAY, NURSE_IN_LANE, TURNSTILE)


func _drop_shutter() -> void:
	var shutter: CSGBox3D = reception.get_node("Shutter")
	var top := shutter.position.y + shutter.size.y / 2.0
	var bar: Node3D = shutter.get_node("ShutterBar")
	var bar_below := bar.position.y + shutter.size.y / 2.0
	_shutter_sound.play()
	Settings.buzz(100)
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).tween_method(
			func(tall: float) -> void:
				shutter.size.y = tall
				shutter.position.y = top - tall / 2.0
				bar.position.y = bar_below - tall / 2.0,
			shutter.size.y, SHUTTER_SHUT, 0.35)


## An engine out there, and a horn.
func _on_board(left: int) -> void:
	if left != 2:
		return
	exterior.ambulance.pull_up()
	await get_tree().create_timer(1.6, false, true).timeout
	player.hud.show_subtitle("%s: I see your light! Keep cutting!" % ("DRIVER" if Team.plays("pedro") else "PEDRO"))


## The saw is quiet, and it stands still for good.
func _let_out() -> void:
	nurse.walks = false
	tuner.drown(false)
	exterior.begin(player)


## He was caught and there was no save: he can come back and try again.
func reset() -> void:
	doors.rest()
	_done = 0.0
	tuner.release()
	for door in side_doors:
		if door.slammed:
			door.open(true)
