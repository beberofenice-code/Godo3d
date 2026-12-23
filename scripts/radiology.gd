class_name Radiology
extends Node3D
## X-ray and MRI, sheet 06. The key of the pharmacy cage hangs on the magnet, among surgical tools. Taking it makes the
## tools slip and slam back. The whole first floor hears it, and it shakes the laundry hatch in the hallway loose.

signal clanged

## The dashed ring on the sheet. Inside it the tools shiver.
const PULL := 3.1
const SLIP_FOR := 0.5
const SLAM_FOR := 0.07

@export var player: Player
@export var films: StandardMaterial3D

## The key is gone and the tools have slammed back.
var spent := false

## The magnet hums, and everything on it shivers.
var humming := false

var _time := 0.0
var _slipping := false

@onready var key: Pickup = $Key
@onready var tuner: MriTuner = $Console/Tuner
@onready var _tools: Array[Node] = $Tools.get_children()
@onready var _rest: Array[Transform3D] = []
@onready var _light: OmniLight3D = $FilmLight
@onready var _full := _light.light_energy
@onready var _hum: AudioStreamPlayer3D = $Hum
@onready var _slide: AudioStreamPlayer3D = $Slide
@onready var _clang: AudioStreamPlayer3D = $Clang


func _ready() -> void:
	for tool: Node3D in _tools:
		_rest.append(tool.transform)
	key.taken.connect(_slip)
	tuner.tone_started.connect(func() -> void: humming = true)
	tuner.tone_ended.connect(func() -> void: humming = false)
	var loop: AudioStreamWAV = _hum.stream
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_hum.play()


func _physics_process(delta: float) -> void:
	_time += delta
	_flicker()
	if not _slipping:
		_shiver()


func save_state() -> Dictionary:
	return {"spent": spent}


func load_state(state: Dictionary) -> void:
	spent = state.get("spent") == true
	# In a save from before the films were a puzzle he has been in there.
	if spent:
		($AirlockDoor as SwingDoor).locked = false


## Old tubes: steady, with a short stutter now and then.
func _flicker() -> void:
	var beat := fmod(_time, 6.0)
	var lit := 1.0
	if beat > 2.7 and beat < 3.4:
		lit = 0.55 if fmod(beat, 0.16) < 0.07 else 0.9
	_light.light_energy = _full * lit
	films.albedo_color = Color(lit, lit, lit)


func _shiver() -> void:
	var to := key_place() - player.global_position
	to.y = 0.0
	var pull := 0.0 if player.global_position.y > 2.5 else clampf(1.0 - to.length() / PULL, 0.0, 1.0)
	if humming:
		pull = 1.0
	for i in _tools.size():
		var shake := sin(_time * 47.0 + i * 2.1) * 0.05 * pull
		(_tools[i] as Node3D).transform = _rest[i] * Transform3D(Basis(Vector3.BACK, shake), Vector3.ZERO)


## Where the key hangs, or hung.
func key_place() -> Vector3:
	return _clang.global_position


func _slip() -> void:
	_slipping = true
	_slide.play()
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in _tools.size():
		var fallen := _rest[i].rotated_local(Vector3.BACK, (0.9 if i % 2 else -0.7))
		fallen.origin += Vector3(0.0, -0.16 - 0.05 * (i % 3), 0.03)
		tween.tween_property(_tools[i], "transform", fallen, SLIP_FOR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	tween = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in _tools.size():
		tween.tween_property(_tools[i], "transform", _rest[i], SLAM_FOR)
	await tween.finished
	_slipping = false
	spent = true
	_clang.play()
	Settings.buzz(350)
	clanged.emit()
	player.hud.show_message("The whole floor heard that. Out in the hallway something metal shakes loose.")
