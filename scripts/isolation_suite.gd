class_name IsolationSuite
extends Node3D
## The isolation suite. The fan behind the wall pulls the curtains in, and stops when the inner door opens.
## Each time he looks away from the window, there is one more set of scratches on the inside of the glass.

const FIRST := 5
const MOST := 14
## He has to have seen the window this long for a new set to count, and they come no faster than this.
const SEEN := 0.4
const APART := 3.0
## How near he has to be, in m.
const NEAR := 9.0

@export var player: Player
@export var window: ShaderMaterial
@export var curtain: ShaderMaterial

## Sets of scratches on the glass.
var scratches := FIRST

var _seen := 0.0
var _since := APART
var _pull := 1.0

@onready var airlock: Airlock = $Airlock
@onready var _fan: AudioStreamPlayer3D = $Fan
@onready var _nails: AudioStreamPlayer3D = $Nails
@onready var _points: Array[Node] = $WindowPoints.get_children()


func _ready() -> void:
	var loop: AudioStreamWAV = _fan.stream
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_fan.play()
	curtain.set_shader_parameter("pull", _pull)
	_show_window()


func _physics_process(delta: float) -> void:
	_run_fan(not airlock.inner.is_open and not is_inside(), delta)
	_since += delta
	if _sees_window():
		_seen += delta
		return
	if _seen >= SEEN and _since >= APART and scratches < MOST:
		scratches += 1
		_since = 0.0
		_nails.play()
		_show_window()
	_seen = 0.0


func save_state() -> Dictionary:
	return {"scratches": scratches}


func load_state(state: Dictionary) -> void:
	var many: Variant = state.get("scratches")
	scratches = clampi(int(many), FIRST, MOST) if many is float or many is int else FIRST
	_show_window()


## In the chamber, past the inner door.
func is_inside() -> bool:
	var at := player.global_position
	return at.y > 3.5 and at.y < 7.0 and at.x > -17.5 and at.x < -12.0 and at.z > -16.0 and at.z < -10.1


func _run_fan(runs: bool, delta: float) -> void:
	if runs != _fan.playing:
		_fan.playing = runs
	var pull := move_toward(_pull, 1.0 if runs else 0.0, delta / 2.0)
	if pull != _pull:
		_pull = pull
		curtain.set_shader_parameter("pull", smoothstep(0.0, 1.0, pull))


func _show_window() -> void:
	window.set_shader_parameter("shown", scratches)


## Any part of the glass in his view, from the corridor or from the chamber.
func _sees_window() -> bool:
	var at := player.global_position
	if at.y < 3.5 or at.y > 7.0 or at.distance_to(_nails.global_position) > NEAR:
		return false
	if at.z < -10.0 and not is_inside():
		return false
	var camera := get_viewport().get_camera_3d()
	for point: Node3D in _points:
		if camera.is_position_in_frustum(point.global_position):
			return true
	return false
