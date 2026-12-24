class_name Exterior
extends Node3D
## Outside, sheet 00, for the last walk of sheet 01d: 46 m from the front doors to the south gate, and nobody there. Behind
## him one window after another lights. At the gate the toe tag of case 14 has a name on it. Hidden until the doors open.

signal left

## Beyond this the doors shut behind him.
const CLEAR_OF_DOORS := 2.6
const FIRST_WINDOW := 6.0
const EACH := 2.4
const GATE := 44.6
## So near the others of a squad must be, in m, before the first one goes through.
const NEAR_GATE := 6.0
const ORDERS := ["end"]
const DARK := Color(0.045, 0.06, 0.075)
const LIT := Color(1.0, 0.72, 0.36)
## Indoors the fog is thick.
const FOG := 0.012
const FOG_COLOR := Color(0.11, 0.14, 0.18)
const AMBIENT := 0.75
## Lighter than on the sheet, or it is black on a phone.
const SKY := Color(0.1, 0.125, 0.16)

@export var environment: WorldEnvironment
@export var ending: EndingScreen
## Nobody sees them any more once the doors are shut.
@export var rooms: Array[Node3D] = []
## Where the windows are, in the order of the MultiMesh.
@export var window_places: PackedVector3Array = []

var walking := false
var ended := false
var windows_lit := 0
## The one that is lit now.
var lit_window := -1

var _player: Player
var _doors: FrontDoors
var _behind_him := false
var _asked_to_wait := false
var _fog_before := 0.0
var _fog_color_before := Color()
var _ambient_before := 0.0

@onready var _windows: MultiMesh = ($Windows as MultiMeshInstance3D).multimesh
@onready var _glow: SpotLight3D = $WindowGlow
@onready var _wind: AudioStreamPlayer = $Wind
@onready var _window_on: AudioStreamPlayer3D = $WindowOn
@onready var _order := _pick_windows()


func _ready() -> void:
	visible = false
	_wall(true)
	for i in _windows.instance_count:
		_windows.set_instance_color(i, DARK)
	set_process(false)


func begin(player: Player, doors: FrontDoors) -> void:
	_player = player
	_doors = doors
	walking = true
	visible = true
	Music.hush()
	$OpenGate.visible = true
	_wall(false)
	var sky := environment.environment
	_fog_before = sky.fog_density
	_fog_color_before = sky.fog_light_color
	_ambient_before = sky.ambient_light_energy
	# Seen through the open doors, while it is still dark inside.
	sky.background_color = SKY
	var loop: AudioStreamWAV = _wind.stream
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_wind.play()
	set_process(true)


func _process(_delta: float) -> void:
	var z := _player.global_position.z
	var out := smoothstep(-0.5, CLEAR_OF_DOORS, z)
	var sky := environment.environment
	sky.fog_density = lerpf(_fog_before, FOG, sqrt(out))
	sky.fog_light_color = _fog_color_before.lerp(FOG_COLOR, out)
	sky.ambient_light_energy = lerpf(_ambient_before, AMBIENT, out)
	_wind.volume_db = lerpf(-24.0, -6.0, out)
	if not _behind_him and z > CLEAR_OF_DOORS and _all_past(CLEAR_OF_DOORS):
		_behind_him = true
		_shut_behind_him()
	while windows_lit < _order.size() and z > FIRST_WINDOW + EACH * windows_lit:
		_light_window()
	if walking and z > GATE:
		if _all_past(GATE - NEAR_GATE):
			walking = false
			SharedWorld.order(self, "end")
		elif not _asked_to_wait:
			_asked_to_wait = true
			_player.hud.show_message("Wait for the others at the gate.")


## Through the gate. In co-op it is the end for the whole squad.
func end() -> void:
	if ended:
		return
	ended = true
	walking = false
	left.emit()
	ending.play(_player, _wind)


## Everybody of the squad who is on his feet.
func _all_past(z: float) -> bool:
	return Team.others().all(func(mate: Teammate) -> bool: return mate.is_down() or mate.global_position.z > z)


func _shut_behind_him() -> void:
	await _doors.shut()
	for room in rooms:
		room.visible = false
	_player.hud.show_message("The doors shut behind you.")


## Every window of this kind, for good: x from, x to, and the height of its middle.
func tint_windows(from: float, to: float, high: float, color: Color) -> void:
	for i in window_places.size():
		var at := window_places[i]
		if at.x > from and at.x < to and absf(at.y - high) < 1.0:
			_windows.set_instance_color(i, color)


## One at a time, and it comes after him.
func _light_window() -> void:
	if lit_window >= 0:
		_windows.set_instance_color(lit_window, DARK)
	lit_window = _order[windows_lit]
	_windows.set_instance_color(lit_window, LIT)
	windows_lit += 1
	var at := to_global(window_places[lit_window])
	_glow.global_position = at + Vector3(0, 0, 0.4)
	_glow.look_at(_player.global_position + Vector3(0, 0.6, 1.5))
	_glow.visible = true
	_window_on.global_position = at
	_window_on.play()
	if windows_lit == 1:
		_player.hud.show_message("Behind you a window lights.")


## Any above the first floor, the same ones every time.
func _pick_windows() -> Array[int]:
	var order: Array[int] = []
	for i in window_places.size():
		if window_places[i].y > 5.0:
			order.append(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	for i in range(order.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var other := order[k]
		order[k] = order[i]
		order[i] = other
	return order


## Keeps the solid parts out of the way of the rooms until he is here.
func _wall(off: bool) -> void:
	for shape: CollisionShape3D in $Solid.get_children():
		shape.set_deferred("disabled", off)
