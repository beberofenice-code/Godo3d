class_name Hud
extends CanvasLayer
## Prompt, messages, and a readout for checking sizes against the sheets.

const ROOMS := {
	"03 EMERGENCY": Rect2(24, -22, 22, 16),
	"04 HALLWAY": Rect2(8, -11, 16, 4),
	"01 LOBBY": Rect2(-8, -14, 16, 14),
}

@onready var _player: Player = owner
@onready var _prompt: Label = $Prompt
@onready var _message: Label = $Message
@onready var _readout: Label = $Readout
@onready var _crosshair: ColorRect = $Crosshair
@onready var _black: ColorRect = $Black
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
	_timer.start()


func show_crosshair(shown: bool) -> void:
	_crosshair.visible = shown


func show_black(shown: bool) -> void:
	_black.visible = shown


static func room_at(at: Vector3) -> String:
	for room: String in ROOMS:
		if ROOMS[room].has_point(Vector2(at.x, at.z)):
			return room
	return "OUTSIDE"
