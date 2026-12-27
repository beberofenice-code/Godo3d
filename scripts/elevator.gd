class_name Elevator
extends Node3D
## The west car, 7 on sheet 16. It hangs 1.35 m above the lobby floor until circuit B1 is on: then it comes down to the
## basement when it is called, and takes him up to the second floor if 2F is on too. Once he has walked away from it up
## there B1 trips, and the car sinks back. In mission 10, with B1 and 1F on, it takes him to the lobby, and its lantern
## burns.

## Up in the lobby, before the doors open.
signal at_lobby

const ORDERS := ["ride", "sink_back", "open_basement"]

enum At { STUCK, BASEMENT, UPSTAIRS, LOBBY }

## Where the car's floor is, by At.
const HEIGHTS: Array[float] = [1.35, -4.0, 4.0, 0.0]
const SPEED := 1.3
const PICKS_UP := 1.1
const CABLES_FROM := 8.4
const CAR_HEIGHT := 2.2
## The middle of the car, and how deep he must stand in it before the doors shut.
const MIDDLE := Vector3(-1.075, 0.0, -10.95)
const DEPTH := -10.38
const WIDTH := 0.95
## This far south of the doors, or beside them, he has left.
const LEFT_AT := -8.3
const FIRST_FLOOR := 0.0
## Two phones do not differ more than this. The floors are 4 m apart.
const SAME_CAR := 2.5

static var it: Elevator

## BoilerRoom gives it these.
var player: Player
var lobby_doors: ElevatorDoors
var landing_doors: ElevatorDoors

var place := At.STUCK
var moving := false
## It has taken him up and sunk back.
var spent := false

var _speed := 0.0
var _sinks := false

@onready var grid: PowerGrid = $"../Grid"
@onready var car: AnimatableBody3D = $Car
@onready var car_doors: ElevatorDoors = $Car/Doors
@onready var basement_doors: ElevatorDoors = $BasementDoors
@onready var call_button: PushButton = $CallButton
@onready var car_button: PushButton = $Car/Button
@onready var lantern: Lantern = $Car/Lantern
@onready var _light: OmniLight3D = $Car/Light
@onready var _tube: Node3D = $Car/Tube
@onready var _cables: Node3D = $Cables
@onready var _signs: Array[Label3D] = [$BasementSign, $Car/Sign]
@onready var _hum: AudioStreamPlayer3D = $Car/Hum
@onready var _bell: AudioStreamPlayer3D = $Car/Bell
@onready var _trip: AudioStreamPlayer3D = $Car/Trip
@onready var _falls: AudioStreamPlayer3D = $Falls


func _enter_tree() -> void:
	it = self


func _exit_tree() -> void:
	if it == self:
		it = null


func _ready() -> void:
	var loop: AudioStreamWAV = _hum.stream
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	call_button.pressed.connect(_on_called)
	car_button.pressed.connect(_on_car_button)
	grid.changed.connect(_show_power)
	_put_car(HEIGHTS[place])
	_show_power()


func _physics_process(_delta: float) -> void:
	# In co-op the host's phone looks after it.
	if place == At.UPSTAIRS and not moving and not _sinks and _has_left() and (not Network.in_match() or Network.it.is_host()):
		_sinks = true
		SharedWorld.order(self, "sink_back")


## How high somebody is who stands at this place. A teammate in the car goes with the car on this phone: his own is a moment
## ahead or behind.
static func height_at(at: Vector3) -> float:
	return it.car.position.y if it and it._rides(at) and absf(at.y - it.car.position.y) < SAME_CAR else at.y


func is_inside() -> bool:
	return _is_in(player.global_position)


func _is_in(at: Vector3) -> bool:
	return absf(at.x - MIDDLE.x) < WIDTH and at.z < -9.9 and at.z > -12.0 and absf(at.y - car.position.y) < 1.0


func save_state() -> Dictionary:
	return {
		"moved": place != At.STUCK or moving, "spent": spent, "lobby": place == At.LOBBY and not moving,
		"open": place == At.BASEMENT and basement_doors.is_open(),
	}


## In co-op it goes by orders, not by what has changed.
func shared_state() -> Dictionary:
	return {}


func load_state(state: Dictionary) -> void:
	spent = state.get("spent") == true
	if state.get("moved") != true:
		return
	place = At.LOBBY if state.get("lobby") == true else At.BASEMENT
	_put_car(HEIGHTS[place])
	_leave_lobby()
	if spent:
		_close_landing()
	if place == At.LOBBY:
		_open_lobby()
		car_doors.slide(1.0)
	elif not spent or state.get("open") == true:
		car_doors.slide(1.0, true)
		basement_doors.slide(1.0, true)
	_show_power()


func _on_called(_by: Player) -> void:
	if moving:
		return
	if not grid.is_on("B1"):
		player.hud.show_message("Dead. The boiler room feeds it, circuit B1.")
	elif place == At.BASEMENT:
		if not basement_doors.is_open():
			SharedWorld.order(self, "open_basement")
	else:
		_go(At.BASEMENT)


func open_basement() -> void:
	basement_doors.slide(1.0)
	car_doors.slide(1.0)


func _on_car_button(_by: Player) -> void:
	if moving:
		return
	if not grid.is_on("B1"):
		player.hud.show_message("The buttons are dark. Circuit B1 is off.")
	elif place == At.LOBBY and not grid.is_on("1F") and not grid.is_on("2F"):
		# The door to the levers is shut for good by then: down there he could not get out again.
		player.hud.show_message("1 and 2 are dark. The car would not come up again.")
	elif place != At.BASEMENT:
		_go(At.BASEMENT)
	elif grid.is_on("2F"):
		_go(At.UPSTAIRS)
	elif grid.is_on("1F"):
		_go(At.LOBBY)
	else:
		player.hud.show_message("2 stays dark. Circuit 2F is off.")


func _go(to: At) -> void:
	SharedWorld.order(self, "ride", [to])


## Shuts, rides and opens. On all phones of a co-op match.
func ride(to: At) -> void:
	# On this phone it may still have a little way to go.
	while moving:
		await get_tree().physics_frame
	if place == to:
		return
	moving = true
	_sinks = false
	if is_inside() and player.global_position.z > DEPTH:
		await player.step_back(Vector3(MIDDLE.x, player.global_position.y, MIDDLE.z), 0.5)
	match place:
		At.STUCK:
			_leave_lobby()
		At.BASEMENT:
			basement_doors.slide(0.0)
		At.UPSTAIRS:
			landing_doors.slide(0.0)
		At.LOBBY:
			_leave_lobby(false)
	await car_doors.slide(0.0)
	await _ride(HEIGHTS[to])
	place = to
	_bell.play()
	Settings.buzz(40)
	if to == At.LOBBY:
		moving = false
		at_lobby.emit()
		moving = true
		_open_lobby()
	else:
		(basement_doors if to == At.BASEMENT else landing_doors).slide(1.0)
	await car_doors.slide(1.0)
	moving = false


## Softly off and softly down, or his feet leave the floor.
func _ride(to: float) -> void:
	_speed = 0.0
	_hum.play()
	while not is_equal_approx(car.position.y, to):
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		_speed = minf(minf(_speed + PICKS_UP * delta, SPEED), sqrt(2.0 * PICKS_UP * absf(to - car.position.y)) + 0.02)
		_put_car(move_toward(car.position.y, to, _speed * delta))
	_hum.stop()


## Circuit B1 trips. Nobody is in the car.
func sink_back() -> void:
	while moving:
		await get_tree().physics_frame
	moving = true
	spent = true
	_trip.play()
	Settings.buzz(120)
	grid.turn_off("B1")
	player.hud.show_message("A breaker trips far below. The car sinks back into the dark.")
	_close_landing(false)
	await car_doors.slide(0.0)
	await _ride(HEIGHTS[At.BASEMENT])
	place = At.BASEMENT
	moving = false


## The ending, sheet 01d: the cables give way, and the lantern goes with the car.
func fall() -> void:
	moving = true
	lantern.lit = false
	lobby_doors.message = "The car has fallen. There is no way back."
	lobby_doors.slide(0.0)
	car_doors.slide(0.0, true)
	_falls.play()
	Settings.buzz(400)
	grid.turn_off("B1")
	var speed := 0.0
	while car.position.y > HEIGHTS[At.BASEMENT]:
		await get_tree().physics_frame
		speed += 9.8 * get_physics_process_delta_time()
		_put_car(maxf(HEIGHTS[At.BASEMENT], car.position.y - speed * get_physics_process_delta_time()))
	place = At.BASEMENT


func _has_left() -> bool:
	return _is_far(player.global_position) and Team.others().all(func(mate: Teammate) -> bool: return _is_far(mate.global_position) and not _rides(mate.global_position))


## In the shaft at any height: on a slow phone the car may still be on its way.
func _rides(at: Vector3) -> bool:
	return absf(at.x - MIDDLE.x) < WIDTH and at.z < -9.9 and at.z > -12.0


func _is_far(at: Vector3) -> bool:
	return at.z > LEFT_AT or absf(at.x - MIDDLE.x) > 1.9 or absf(at.y - car.position.y) > 1.5


func _open_lobby() -> void:
	lobby_doors.message = ""
	lobby_doors.slide(1.0)


func _leave_lobby(at_once := true) -> void:
	lobby_doors.slide(0.0, at_once)
	lobby_doors.message = "Shut. The car has gone down to the basement."


func _close_landing(at_once := true) -> void:
	landing_doors.slide(0.0, at_once)
	landing_doors.message = "Shut. The car sank back to the basement."


func _put_car(height: float) -> void:
	car.position.y = height
	_cables.scale.y = CABLES_FROM - height - CAR_HEIGHT
	var floor_name := "B1" if height < FIRST_FLOOR - 1.0 else "1" if height < 2.8 else "2"
	for sign in _signs:
		sign.text = floor_name


func _show_power() -> void:
	var on := grid.is_on("B1")
	_light.visible = on
	_tube.visible = on
	for sign in _signs:
		sign.visible = on
