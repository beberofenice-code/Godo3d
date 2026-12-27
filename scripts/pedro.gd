class_name Pedro
extends StaticBody3D
## Pedro, the night guard, sheet characters/02. He stands at his desk on the second floor landing and talks.
##
## The hunch is in his animations. This script turns his head, moves his jaw and lights his radio.

## He looks past the player, not at him.
const LOOK_PAST := deg_to_rad(14.0)
const LOOK_LIMIT := deg_to_rad(65.0)
const LOOK_DISTANCE := 8.0
const LOOK_SPEED := 2.5
const JAW_OPEN := deg_to_rad(14.0)
const BLEND := 0.4
## The red light on his radio, from the left shoulder bone.
const LED_AT := Vector3(0.119, 0.066, 0.16)

@export var player: Player
@export var cap_on := true
## Which lamps shine on him.
@export_flags_3d_render var layers := 8
@export var body_material: Material
@export var metal_material: Material
## One recording per line. The jaw follows its volume, so import it with Compress Mode set to PCM.
@export var lines: Array[String] = []
@export var voices: Array[AudioStreamWAV] = []

var speaking := false

var _next := 0
var _spoken := 0.0
var _voice: AudioStreamWAV
var _look := Vector2.ZERO
var _jaw := 0.0
var _keys_in := 3.0
var _led: StandardMaterial3D
var _bone_neck: int
var _bone_head: int
var _bone_jaw: int
var _bone_shoulder: int

@onready var _skeleton: Skeleton3D = $Model/Skeleton3D
@onready var _animations: AnimationPlayer = $Model/AnimationPlayer
@onready var _radio: Node3D = $Radio
@onready var _speaker: AudioStreamPlayer3D = $Voice
@onready var _keys: AudioStreamPlayer3D = $Keys


func _ready() -> void:
	_bone_neck = _skeleton.find_bone("Neck")
	_bone_head = _skeleton.find_bone("Head")
	_bone_jaw = _skeleton.find_bone("Jaw")
	_bone_shoulder = _skeleton.find_bone("LeftShoulder")
	var mesh: MeshInstance3D = _skeleton.get_node("Pedro")
	var cap: MeshInstance3D = _skeleton.get_node("Cap")
	for part: MeshInstance3D in [mesh, cap]:
		part.layers = layers
		part.set_surface_override_material(0, body_material)
	cap.visible = cap_on
	mesh.set_surface_override_material(1, metal_material)
	_led = mesh.mesh.surface_get_material(2).duplicate()
	mesh.set_surface_override_material(2, _led)
	_show_led(false)
	for title in _animations.get_animation_list():
		_animations.get_animation(title).loop_mode = Animation.LOOP_LINEAR
	_animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_animations.play("Idle")


func get_prompt(_player: Player) -> String:
	return "" if speaking else "Talk to Pedro"


func interact(by: Player) -> void:
	if speaking or lines.is_empty():
		return
	by.hud.show_subtitle("PEDRO: " + lines[_next])
	_voice = voices[_next] if _next < voices.size() else null
	# The last line repeats.
	_next = mini(_next + 1, lines.size() - 1)
	_spoken = 0.0
	speaking = true
	_show_led(true)
	_animations.play("Talk", BLEND)
	if _voice:
		_speaker.stream = _voice
		_speaker.play()


## Something else to say from now on.
func learn(new_lines: Array[String]) -> void:
	lines = new_lines
	voices = []
	_next = 0


func _physics_process(delta: float) -> void:
	if speaking:
		_spoken += delta
		if _spoken > (_voice.get_length() if _voice else 3.0):
			speaking = false
			_show_led(false)
			_animations.play("Idle", BLEND)
	_turn_head(delta)
	_move_jaw(delta)
	_radio.position = to_local(_skeleton.global_transform * (_skeleton.get_bone_global_pose(_bone_shoulder) * LED_AT))
	_keys_in -= delta
	if _keys_in < 0.0:
		_keys_in = randf_range(5.0, 11.0)
		_keys.pitch_scale = randf_range(0.93, 1.07)
		_keys.play()


## Yaw and pitch of his face, from the way his body stands.
func _turn_head(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	# Nobody near: he watches the dark.
	var wanted := Vector2(0.6 * sin(time * 0.37), 0.06)
	if player and global_position.distance_to(player.global_position) < LOOK_DISTANCE and absf(player.global_position.y - global_position.y) < 1.2:
		var to := global_basis.inverse() * (player.head.global_position - (global_position + Vector3.UP * 1.55))
		var yaw := atan2(-to.x, -to.z)
		wanted.x = clampf(yaw - LOOK_PAST, -LOOK_LIMIT, LOOK_LIMIT)
		wanted.y = clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.35, 0.5)
	_look = _look.lerp(wanted, 1.0 - exp(-LOOK_SPEED * delta))
	# The neck leans with the hunch, so take that out first.
	var neck := _skeleton.get_bone_global_pose(_bone_neck).basis
	var face := Basis.from_euler(Vector3(_look.y, _look.x, 0.0))
	_skeleton.set_bone_pose_rotation(_bone_head, (neck.inverse() * face).get_rotation_quaternion())


func _move_jaw(delta: float) -> void:
	var wanted := JAW_OPEN * clampf(_volume() * 4.5, 0.0, 1.0) if speaking and _voice else 0.0
	_jaw = lerpf(_jaw, wanted, 1.0 - exp(-28.0 * delta))
	_skeleton.set_bone_pose_rotation(_bone_jaw, Quaternion(Vector3.RIGHT, _jaw))


## How loud the recording is right now, 0 to 1. Only works on 16 bit PCM.
func _volume() -> float:
	if _voice.format != AudioStreamWAV.FORMAT_16_BITS:
		return 0.0
	var frame := 4 if _voice.stereo else 2
	var at := int(_spoken * _voice.mix_rate)
	var last := _voice.data.size() / frame - 1
	var sum := 0.0
	for i in 32:
		sum += absf(_voice.data.decode_s16(clampi(at + i * 12, 0, last) * frame)) / 32768.0
	return sum / 32.0


func _show_led(on: bool) -> void:
	_led.emission_enabled = on
	_led.albedo_color = Color.WHITE if on else Color(0.2, 0.2, 0.2)
	_radio.visible = on
