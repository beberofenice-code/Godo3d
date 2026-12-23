extends Control
## Left side of the screen: move stick. Right side: look. Buttons press input actions.

const STICK_RADIUS := 90.0
const BUTTON_RADIUS := 46.0
const LOOK_SENSITIVITY := 0.005
const FIXED_STICK := Vector2(190, -170)
const PAUSE_SIZE := 85.0
## action -> label and offset from the bottom right corner
const BUTTONS := {
	"interact": ["USE", Vector2(-110, -250)],
	"run": ["RUN", Vector2(-230, -90)],
	"crouch": ["CROUCH", Vector2(-110, -120)],
	"flashlight": ["LIGHT", Vector2(-70, -370)],
	"work_light": ["WORK", Vector2(-180, -370)],
	"change_view": ["VIEW", Vector2(-290, -370)],
}

var _stick_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_at := Vector2.ZERO
var _look_finger := -1
var _button_fingers := {}

@onready var _player: Player = owner
@onready var _pause_menu: PauseMenu = %PauseMenu


func _ready() -> void:
	add_to_group("settings")
	visible = DisplayServer.is_touchscreen_available()
	set_process_input(visible)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			_stick_at = event.position
			_player.touch_move = ((_stick_at - _stick_origin) / STICK_RADIUS).limit_length(1.0)
			queue_redraw()
		elif event.index == _look_finger:
			_player.look(event.relative * LOOK_SENSITIVITY)


## Drops every finger, or Lukas would keep walking through a pause.
func let_go() -> void:
	for action: String in _button_fingers.values():
		Input.action_release(action)
	_button_fingers.clear()
	_stick_finger = -1
	_look_finger = -1
	_player.touch_move = Vector2.ZERO
	queue_redraw()


func apply_settings() -> void:
	queue_redraw()


func pause_rect() -> Rect2:
	return Rect2(SafeArea.insets(self).x, 16.0, PAUSE_SIZE, PAUSE_SIZE)


func _fixed_stick() -> Vector2:
	return Vector2(SafeArea.insets(self).x + FIXED_STICK.x - 70.0, size.y + FIXED_STICK.y)


func _press(finger: int, at: Vector2) -> void:
	if pause_rect().has_point(at):
		_pause_menu.pause()
		return
	for action: String in BUTTONS:
		if at.distance_to(_button_position(action)) <= BUTTON_RADIUS:
			_button_fingers[finger] = action
			Input.action_press(action)
			return
	var fixed: bool = Settings.value("stick") == "fixed"
	if at.x < size.x * 0.45 and _stick_finger == -1:
		if fixed and at.distance_to(_fixed_stick()) > STICK_RADIUS * 1.5:
			return
		_stick_finger = finger
		_stick_origin = _fixed_stick() if fixed else at
		_stick_at = at
		_player.touch_move = ((_stick_at - _stick_origin) / STICK_RADIUS).limit_length(1.0)
	elif _look_finger == -1:
		_look_finger = finger


func _release(finger: int) -> void:
	if _button_fingers.has(finger):
		Input.action_release(_button_fingers[finger])
		_button_fingers.erase(finger)
	elif finger == _stick_finger:
		_stick_finger = -1
		_player.touch_move = Vector2.ZERO
	elif finger == _look_finger:
		_look_finger = -1


func _button_position(action: String) -> Vector2:
	return size + BUTTONS[action][1]


func _draw() -> void:
	var font := get_theme_default_font()
	for action: String in BUTTONS:
		var at := _button_position(action)
		var held := _button_fingers.values().has(action)
		draw_circle(at, BUTTON_RADIUS, Color(1, 1, 1, 0.3 if held else 0.12))
		draw_string(font, at + Vector2(-BUTTON_RADIUS, 6), BUTTONS[action][0],
				HORIZONTAL_ALIGNMENT_CENTER, BUTTON_RADIUS * 2.0, 17)
	var pause := pause_rect()
	draw_rect(pause, Color(0.078, 0.102, 0.133, 0.55))
	draw_rect(pause, Color(0.173, 0.212, 0.259, 0.9), false, 1.0)
	for x: float in [-9.0, 9.0]:
		draw_rect(Rect2(pause.get_center() + Vector2(x - 3.5, -14.0), Vector2(7.0, 28.0)), Color(1, 1, 1, 0.8))
	if _stick_finger == -1 and Settings.value("stick") == "fixed":
		draw_circle(_fixed_stick(), STICK_RADIUS, Color(1, 1, 1, 0.08))
		draw_circle(_fixed_stick(), 34.0, Color(1, 1, 1, 0.16))
	if _stick_finger != -1:
		draw_circle(_stick_origin, STICK_RADIUS, Color(1, 1, 1, 0.08))
		draw_circle(_stick_origin + (_stick_at - _stick_origin).limit_length(STICK_RADIUS),
				34.0, Color(1, 1, 1, 0.3))
