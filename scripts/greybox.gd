extends Node3D
## Joins the rooms. All rooms share the origin of sheet 00, so each sits at 0,0,0.

@export var dark_ambient := 0.12
@export var work_ambient := 1.3

## How far the sound of a door carries, in m.
const DOOR_NOISE := 16.0
const BLACKOUT := 2.5

var work_light := false

@onready var _environment: Environment = $WorldEnvironment.environment
@onready var _player: Player = $Player
@onready var _jose: Jose = $Jose
@onready var _landing: Landing = $Landing
@onready var _third_floor: ThirdFloor = $ThirdFloor
@onready var _saving: LevelSave = $Saving
@onready var _start := _player.global_transform


func _ready() -> void:
	_environment.ambient_light_energy = dark_ambient
	_jose.caught_player.connect(_on_player_caught)
	for door: DoubleDoor in [$Emergency/Quarantine/Doors, $Hallway/Doors/FireDoors, $Lobby/Doors/ToHallway]:
		door.opened.connect(_jose.hear.bind(door.global_position, DOOR_NOISE))
	for gate: Gate in [$Lobby/GrandStair/FlightWest/CardGate, $Lobby/GrandStair/FlightEast/CardGate]:
		gate.opened.connect(_jose.hear.bind(gate.global_position, DOOR_NOISE))
	($Landing/Pedro as Pedro).player = _player
	_join_west_stair()
	# After _start is set, which stays the ambulance doors.
	_saving.resume()


## The west wing is not built, so its stair joins 01b and 01c directly.
func _join_west_stair() -> void:
	var up: WestStair = _third_floor.get_node("WestDoors/ToWestStair")
	up.arrival = Vector3(-8.0, 4.02, -9.0)
	up.facing = -PI / 2.0
	up.arrival_message = "The doors give. You are back on the second floor."
	up.used.connect(_landing.open_west)
	var down := _landing.west_doors
	down.arrival = Vector3(-9.0, 8.02, -9.0)
	down.facing = -PI / 2.0
	down.arrival_message = "The third floor, behind the bars."


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("work_light"):
		toggle_work_light()


## Flat, even light and no fog, for checking sizes.
func toggle_work_light() -> void:
	work_light = not work_light
	_environment.ambient_light_energy = work_ambient if work_light else dark_ambient
	_environment.fog_enabled = not work_light


## Black screen, then back to the last lantern, as it was saved there.
## Before the first save: to the ambulance doors, and doors and items stay as they were.
func _on_player_caught() -> void:
	_player.frozen = true
	_player.hud.show_black(true)
	Settings.buzz(400)
	await get_tree().create_timer(BLACKOUT, true, true).timeout
	if _saving.go_back():
		return
	_player.global_transform = _start
	_player.velocity = Vector3.ZERO
	_player.head.rotation = Vector3.ZERO
	_jose.reset()
	_player.frozen = false
	_player.hud.show_black(false)
	_player.hud.show_message("You wake up at the ambulance doors. He dragged you back.")
