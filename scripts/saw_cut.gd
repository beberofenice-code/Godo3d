class_name SawCut
extends Node3D
## Growth that the bone saw cuts while he holds USE. He may let go and go on later. The growth dies back from its tips.

## The saw bites for the first time.
signal bitten
signal done(player: Player)

const BUZZ_EVERY := 0.2
const ASLEEP := 0.12

@export var growth: ShaderMaterial
@export var growth_mesh: Node3D
@export var seconds := 6.0
## How far from here he may stand.
@export var reach := 2.4
## The way of the blade, from here.
@export var from := Vector3.ZERO
@export var to := Vector3.DOWN
## How much of the growth shows before the cut and after it, see growth.gdshader.
@export var shows := Vector2(1.1, 0.0)
@export_flags_3d_render var room_layers := 1

## The growth is there, and not cut through.
var held := false:
	set(value):
		held = value
		show_growth()
## 0 to 1.
var cut := 0.0:
	set(value):
		cut = value
		show_growth()
var by: Player

var _time := 0.0
var _buzz := 0.0

@onready var saw: BoneSaw = $Saw
@onready var _tears: AudioStreamPlayer3D = $Tears


func _ready() -> void:
	for part: VisualInstance3D in saw.find_children("*", "VisualInstance3D", true, false):
		part.layers = room_layers
	show_growth()


func begin(player: Player) -> void:
	if by or not held:
		return
	by = player
	saw.run(true)
	growth.set_shader_parameter("awake", 1.0)
	if cut == 0.0:
		bitten.emit()


func _physics_process(delta: float) -> void:
	if by == null:
		return
	if not Input.is_action_pressed("interact") or by.frozen or by.global_position.distance_to(global_position) > reach:
		_stop()
		return
	cut = minf(1.0, cut + delta / seconds)
	_time += delta
	saw.position = from.lerp(to, cut) + Vector3(sin(_time * 71.0), sin(_time * 83.0), sin(_time * 7.0) * 4.0) * 0.004
	saw.strain(0.94 + 0.08 * sin(_time * 5.0) - 0.25 * smoothstep(0.8, 1.0, cut))
	_buzz -= delta
	if _buzz <= 0.0:
		_buzz = BUZZ_EVERY
		Settings.buzz(30)
	if cut == 1.0:
		var player := by
		_stop()
		held = false
		_tears.play()
		Settings.buzz(200)
		done.emit(player)


func _stop() -> void:
	by = null
	saw.run(false)
	growth.set_shader_parameter("awake", ASLEEP)


func show_growth() -> void:
	if growth_mesh:
		growth_mesh.visible = held
		growth.set_shader_parameter("grown", lerpf(shows.x, shows.y, cut))
