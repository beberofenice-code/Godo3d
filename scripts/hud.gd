class_name Hud
extends CanvasLayer
## Prompt, messages, and a readout for checking sizes against the sheets.

## Sheet, name, corner and size in m. The second floor is at Y 4, the third at Y 8.
const ROOMS := {
	"03 EMERGENCY": AABB(Vector3(24, -1, -22), Vector3(22, 4, 16)),
	"04 HALLWAY": AABB(Vector3(8, -1, -11), Vector3(16, 4, 4)),
	"01 LOBBY": AABB(Vector3(-8, -1, -14), Vector3(16, 4, 14)),
	"01b LANDING": AABB(Vector3(-10, 3, -14), Vector3(20, 4, 14)),
	"01c PSYCHIATRY": AABB(Vector3(-10, 7, -14), Vector3(20, 4.2, 14)),
	"04 WEST STAIR": AABB(Vector3(-20, 3, -7.4), Vector3(3, 8.2, 5.4)),
	"11 PADDED CELL": AABB(Vector3(-16.8, 7, -7.3), Vector3(5, 4.4, 4.6)),
	"13 CHAPEL": AABB(Vector3(-32, 7, -12), Vector3(12, 4.6, 10)),
	"04 WEST WING": AABB(Vector3(-32, 3, -15.4), Vector3(22, 8.2, 8)),
}

const MESSAGE_SIZE := 22

var _saved_fade: Tween

@onready var _player: Player = owner
@onready var _prompt: Label = $Prompt
@onready var _message: Label = $Message
@onready var _readout: Label = $Readout
@onready var _crosshair: ColorRect = $Crosshair
@onready var _black: ColorRect = $Black
@onready var _saved: Label = $Saved
@onready var _timer: Timer = $MessageTimer


func _ready() -> void:
	_timer.timeout.connect(func() -> void: _message.text = "")


func _process(_delta: float) -> void:
	var at := _player.global_position
	var ahead := _player.distance_ahead()
	_readout.text = "%s   X %.1f  Z %.1f\nahead %s" % [
		room_at(at), at.x, at.z, "%.2f m" % ahead if ahead >= 0.0 else "-"]


func show_prompt(text: String) -> void:
	_prompt.text = text


func show_message(text: String) -> void:
	_message.text = text
	_message.add_theme_font_size_override("font_size", MESSAGE_SIZE)
	_timer.start()


## Something a person says. The settings can hide it or change its size.
func show_subtitle(text: String) -> void:
	if not Settings.value("subtitles"):
		return
	show_message(text)
	_message.add_theme_font_size_override("font_size", Settings.subtitle_size(MESSAGE_SIZE))


func show_saved(worked: bool) -> void:
	_saved.text = "GAME SAVED" if worked else "COULD NOT SAVE"
	_saved.modulate.a = 1.0
	if _saved_fade:
		_saved_fade.kill()
	_saved_fade = create_tween()
	_saved_fade.tween_interval(2.5)
	_saved_fade.tween_property(_saved, "modulate:a", 0.0, 0.6)


func show_crosshair(shown: bool) -> void:
	_crosshair.visible = shown


func show_black(shown: bool) -> void:
	_black.visible = shown


static func room_at(at: Vector3) -> String:
	for room: String in ROOMS:
		if ROOMS[room].has_point(at):
			return room
	return "OUTSIDE"
