class_name WestDoor
extends SwingDoor
## The laundry's door to the boilers, sheet 15. It opens until the growth has it. In mission 10 the bone saw from the
## morgue cuts it free: he holds USE, and may let go and go on later. Then the saw is empty.

signal cut_free
## The saw bites for the first time.
signal bitten

const SAW := "bone_saw"
const EMPTY_SAW := "bone_saw_empty"
const SECONDS := 6.0
const REACH := 2.4
## The blade goes down along the edge with the lock, seen from the hinge.
const FROM := Vector3(1.12, 1.85, 0.3)
const TO := Vector3(1.05, 0.25, 0.36)
const BUZZ_EVERY := 0.2

@export var growth: ShaderMaterial
@export var growth_mesh: Node3D

var grown := false:
	set(value):
		grown = value
		_show_growth()
## 0 to 1.
var cut := 0.0:
	set(value):
		cut = value
		_show_growth()

var _by: Player
var _time := 0.0
var _buzz := 0.0

@onready var _saw: Node3D = $Saw
@onready var _blade: Node3D = $Saw/Blade
@onready var _bits: CPUParticles3D = $Saw/Bits
@onready var _motor: AudioStreamPlayer3D = $Saw/Motor
@onready var _dies: AudioStreamPlayer3D = $SawDies
@onready var _tears: AudioStreamPlayer3D = $Tears


func _ready() -> void:
	var sound: AudioStreamWAV = _motor.stream
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_end = int(sound.get_length() * sound.mix_rate)
	_show_growth()


func get_prompt(player: Player) -> String:
	if not grown:
		return super(player)
	if _by:
		return "Keep holding"
	return "Hold to saw" if player.items.has(SAW) else prompt


## For the HUD.
func needed_item(_player: Player) -> String:
	return SAW if grown else ""


func interact(player: Player) -> void:
	if not grown or not player.items.has(SAW):
		super(player)
		return
	if _by:
		return
	_by = player
	_saw.visible = true
	_bits.emitting = true
	_motor.play()
	growth.set_shader_parameter("awake", 1.0)
	if cut == 0.0:
		bitten.emit()


func _physics_process(delta: float) -> void:
	super(delta)
	if _by == null:
		return
	if not Input.is_action_pressed("interact") or _by.frozen or _by.global_position.distance_to(global_position) > REACH:
		_stop()
		return
	cut = minf(1.0, cut + delta / SECONDS)
	_time += delta
	_blade.rotation.y = _time * 40.0
	_saw.position = FROM.lerp(TO, cut) + Vector3(sin(_time * 71.0), sin(_time * 83.0), sin(_time * 7.0) * 4.0) * 0.004
	_motor.pitch_scale = 0.94 + 0.08 * sin(_time * 5.0) - 0.25 * smoothstep(0.8, 1.0, cut)
	_buzz -= delta
	if _buzz <= 0.0:
		_buzz = BUZZ_EVERY
		Settings.buzz(30)
	if cut == 1.0:
		_free()


func _stop() -> void:
	_by = null
	_saw.visible = false
	_bits.emitting = false
	_motor.stop()
	growth.set_shader_parameter("awake", 0.12)


func _free() -> void:
	var player := _by
	_stop()
	grown = false
	player.items.erase(SAW)
	player.items.append(EMPTY_SAW)
	_dies.play()
	_tears.play()
	Settings.buzz(200)
	player.hud.show_message("The growth lets go of the door. The saw coughs and dies.")
	cut_free.emit()


func _refusal() -> String:
	return "Grown shut. A saw could get through that." if grown else ""


## It dies back from the top, where the blade has been.
func _show_growth() -> void:
	if growth_mesh:
		growth_mesh.visible = grown
		growth.set_shader_parameter("grown", 1.1 * (1.0 - cut))
