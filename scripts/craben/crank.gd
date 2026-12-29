class_name Crank
extends StaticBody3D
## Something he turns round and round with INTERACT held: the fuel tap and the crank of the generator, in the basement of
## Craben. Its model turns round Z and he stands before it. Letting go too early loses it all.

signal turned

const BEND := 0.35
const STANDS := 0.72
const LOOK_DOWN := 0.35
const EYE := 1.35

@export var seconds := 3.0
@export var prompt := "Hold to turn it"
@export var works := "Keep turning"
@export var too_short := "It turns back. Hold on for longer."
## In rad per s, at the end.
@export var fastest := 9.0
## The sound, and how often it comes: at the start and at the end, in s. 0: only once.
@export var sound: AudioStream
@export var every := Vector2(0.8, 0.3)
## Asked when he uses it: empty, or why it does not turn.
var refuses := Callable()

var done := false

var _busy := false
var _player_of_sound := AudioStreamPlayer3D.new()


func _ready() -> void:
	_player_of_sound.stream = sound
	_player_of_sound.bus = &"SFX"
	_player_of_sound.unit_size = 5.0
	_player_of_sound.max_distance = 30.0
	add_child(_player_of_sound)


func get_prompt(_player: Player) -> String:
	return "" if done or _busy else prompt


func interact(player: Player) -> void:
	if done or _busy:
		return
	var why: String = refuses.call() if refuses else ""
	if why:
		player.hud.show_message(why)
		return
	_busy = true
	var at := global_position + global_basis.z * STANDS
	at.y = player.global_position.y
	await player.bend(at, global_rotation.y, LOOK_DOWN, EYE, BEND)
	var held := 0.0
	var next_sound := 0.0
	while held < seconds and not done and Input.is_action_pressed("interact"):
		player.hud.show_prompt(works + " .".repeat(1 + int(held)))
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		held += delta
		($Mesh as Node3D).rotate_z(-lerpf(2.0, fastest, held / seconds) * delta)
		if held > next_sound:
			next_sound = held + lerpf(every.x, every.y, held / seconds) if every else INF
			_player_of_sound.pitch_scale = lerpf(0.75, 1.15, held / seconds) if every else 1.0
			_player_of_sound.play()
			Settings.buzz(25)
	# Meanwhile a friend may have done it at the same time.
	var did := held >= seconds and not done
	done = done or did
	if not done and not every:
		_player_of_sound.stop()
	if did:
		turned.emit()
		Settings.buzz(300)
	await player.straighten(BEND)
	if not done:
		player.hud.show_message(too_short)
	_busy = false
