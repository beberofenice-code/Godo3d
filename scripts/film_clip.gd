class_name FilmClip
extends Node3D
## What the clips of the game have in common: scripts/october_clip.gd, and the two of Craben, scripts/craben/craben_clip.gd.
## A camera and models that stand still until they are told what they do at one second, a picture as wide as in a movie, a
## subtitle, a line that types itself, and sounds that are heard once.

const VOICES := "res://assets/voices/clips/%s.wav"
const VOICE_LOUD := 2.0
## While somebody speaks, everything that goes on is so much quieter, in dB.
const GIVES_WAY := 6.0
const SKIN := preload("res://assets/characters/patient/body.tres")
const SKIP_WIDE := 150.0

## Seconds of the clip.
var time := 0.0
var running := false
var skipped := false
## The spoken line right now, for the tests.
var said := ""

var _voice := AudioStreamPlayer.new()
var _way := 0.0
## Its own ones, that end. The rooms let some of these files go round and round (scripts/vein_crawl.gd, scripts/circuit_lights.gd).
var _sounds: Dictionary[String, AudioStreamWAV] = {}
var _skip_for := 0.0
var _players := {}
var _skeletons := {}

@onready var _air: Environment = $Camera.environment
@onready var _camera: Camera3D = $Camera
@onready var _places: Node3D = $Places
@onready var _cast: Node3D = $Places/Cast
@onready var _line: Label = %Line
@onready var _stamp: Label = %Stamp
@onready var _frame: ColorRect = %Frame
@onready var _black: ColorRect = %Black
@onready var _card: Control = %Card
@onready var _skip: Button = %Skip


func _look(from: Vector3, to: Vector3, wide: float) -> void:
	if from.is_equal_approx(to):
		return
	_camera.look_at_from_position(_places.position + from, _places.position + to)
	_camera.fov = wide


## It is typed.
func _typed(text: String, since: float) -> String:
	return text.left(int(since * 26.0))


## Puts what is said, and this stamp, on the screen.
func _print(stamp: String) -> void:
	if _line.text != said:
		_line.text = said
		_line.add_theme_font_size_override("font_size", Settings.subtitle_size(30))
	_stamp.text = stamp
	var screen := _frame.size
	# As wide as in a movie, whatever the phone.
	var bar := clampf(0.5 - 0.5 * screen.x / 2.39 / maxf(screen.y, 1.0), 0.02, 0.14)
	var film: ShaderMaterial = _frame.material
	film.set_shader_parameter("bar", bar)
	film.set_shader_parameter("text_shade", 1.0 if said else 0.0)
	var notch := SafeArea.insets(_frame, 48.0)
	_stamp.position = Vector2(notch.x, bar * screen.y + 22.0)
	_skip.offset_left = -notch.y - SKIP_WIDE
	_skip.offset_right = -notch.y


func _get_sound(sound: String) -> AudioStreamWAV:
	if not _sounds.has(sound):
		var file: AudioStreamWAV = load(sound if sound.begins_with("res://") else "res://assets/sounds/%s.wav" % sound)
		if file.loop_mode != AudioStreamWAV.LOOP_DISABLED:
			file = file.duplicate()
			file.loop_mode = AudioStreamWAV.LOOP_DISABLED
		_sounds[sound] = file
	return _sounds[sound]


func _sound(sound: String, loud: float) -> void:
	for player: AudioStreamPlayer in $Once.get_children():
		if not player.playing:
			player.stream = _get_sound(sound)
			player.volume_db = loud
			player.play()
			return


## The voices of the clips, never two at once.
func _speak(voice: String) -> void:
	if not _voice.is_inside_tree():
		_voice.name = "Voice"
		_voice.bus = &"SFX"
		_voice.volume_db = VOICE_LOUD
		add_child(_voice)
	_voice.stream = _get_sound(voice)
	_voice.play()


func _give_way(delta: float) -> void:
	_way = move_toward(_way, GIVES_WAY if _voice.playing else 0.0, delta * 20.0)


func _set_up(pieces: Array, lamps: Node3D) -> void:
	for piece: String in pieces:
		($Places/Sets.get_node(piece) as Node3D).visible = true
	lamps.visible = true
	for lamp: Light3D in lamps.find_children("*", "Light3D", true, false):
		if lamp.is_in_group("throws_shadows") and lamp.shadow_enabled != Settings.shadows():
			lamp.shadow_enabled = Settings.shadows()


func _put(thing: Node3D, at: Vector3) -> void:
	thing.visible = true
	thing.transform = Transform3D(Basis(), at)


## The bodies move only when they are told to.
func _learn(one: Node3D) -> void:
	var player: AnimationPlayer = one.find_children("*", "AnimationPlayer", true, false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_players[one] = player
	_skeletons[one] = one.find_children("*", "Skeleton3D", true, false)[0]
	for mesh: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 1
		if one.has_meta("skins"):
			for i in one.get_meta("skins").size():
				mesh.set_surface_override_material(i, one.get_meta("skins")[i])
		elif mesh.name == "Veins":
			mesh.visible = false
			mesh.material_override = _vein_skin()
		else:
			mesh.set_surface_override_material(0, SKIN)


## What the black veins of a body are painted with.
func _vein_skin() -> Material:
	return null


func _stand(one: Node3D, at: Vector3, turn: float, take: String, when: float) -> void:
	one.visible = true
	one.transform = Transform3D(Basis(Vector3.UP, turn), at)
	_act(one, take, when)


func _act(one: Node3D, take: String, when: float) -> void:
	var player: AnimationPlayer = _players[one]
	var long := player.get_animation(take).length
	if player.assigned_animation != take:
		player.play(take)
	# The short ones go round and round.
	player.seek(fposmod(when, long) if long < 7.0 else clampf(when, 0.0, long), true)


func _bone(one: Node3D, bone: String) -> Transform3D:
	var skeleton: Skeleton3D = _skeletons[one]
	return _places.global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))


func _turn_bone(one: Node3D, bone: String, by: Quaternion) -> void:
	var skeleton: Skeleton3D = _skeletons[one]
	skeleton.set_bone_pose_rotation(skeleton.find_bone(bone), by)


func _part(one: Node3D, part: String) -> MeshInstance3D:
	return one.find_children(part, "MeshInstance3D", true, false)[0]


func _shade(thing: MeshInstance3D, what: String, value: float) -> void:
	(thing.material_override as ShaderMaterial).set_shader_parameter(what, value)



func _exit_tree() -> void:
	if not _voice.is_inside_tree() and _voice.get_parent() == null:
		_voice.free()
