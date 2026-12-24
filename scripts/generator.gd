class_name Generator
extends StaticBody3D
## The old diesel, sheet 16. He turns the crank for 5 s, bent over it, with his back to the room. Letting go loses it all.

signal started

const HOLD := 5.0
const BEND := 0.35
const FASTEST := 11.0
## Where he stands and what he does, from the crank.
const STANDS := Vector3(0.0, 0.0, 0.62)
const LOOK_DOWN := 0.35
const EYE := 1.3

var running := false

var _busy := false
var _speed := 0.0

@onready var _crank: Node3D = $Crank
@onready var _cough: AudioStreamPlayer3D = $Cough
@onready var _start: AudioStreamPlayer3D = $Start
@onready var _engine: AudioStreamPlayer3D = $Engine
@onready var _lamp: Node3D = $Lamp


func _ready() -> void:
	var loop: AudioStreamWAV = _engine.stream
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_lamp.visible = false


func _process(delta: float) -> void:
	_crank.rotate_z(-_speed * delta)


func get_prompt(_player: Player) -> String:
	return "" if running or _busy else "Hold to crank the generator"


func interact(player: Player) -> void:
	if running or _busy:
		return
	_busy = true
	var at := _crank.global_position + STANDS
	at.y = global_position.y
	await player.bend(at, 0.0, LOOK_DOWN, EYE, BEND)
	var held := 0.0
	var next_cough := 0.0
	while held < HOLD and Input.is_action_pressed("interact"):
		player.hud.show_prompt("Keep cranking" + " .".repeat(1 + int(held)))
		await get_tree().physics_frame
		held += get_physics_process_delta_time()
		_speed = lerpf(2.5, FASTEST, held / HOLD)
		if held > next_cough:
			next_cough = held + lerpf(0.8, 0.3, held / HOLD)
			_cough.pitch_scale = lerpf(0.75, 1.15, held / HOLD)
			_cough.play()
			Settings.buzz(25)
	if held >= HOLD:
		start()
		Settings.buzz(400)
	_speed = 0.0
	await player.straighten(BEND)
	if not running:
		player.hud.show_message("It coughs and dies. Hold on for longer.")
	_busy = false


## With its noise.
func start() -> void:
	run()
	_start.play()


func run() -> void:
	running = true
	_engine.play()
	_lamp.visible = true
	started.emit()
