extends Control
## Left side of the screen: move stick. Right side: look. Buttons press input actions.

const STICK_RADIUS := 90.0
const BUTTON_RADIUS := 46.0
const LOOK_SENSITIVITY := 0.005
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


func _ready() -> void:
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


func _press(finger: int, at: Vector2) -> void:
	for action: String in BUTTONS:
		if at.distance_to(_button_position(action)) <= BUTTON_RADIUS:
			_button_fingers[finger] = action
			Input.action_press(action)
			return
	if at.x < size.x * 0.45 and _stick_finger == -1:
		_stick_finger = finger
		_stick_origin = at
		_stick_at = at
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
	if _stick_finger != -1:
		draw_circle(_stick_origin, STICK_RADIUS, Color(1, 1, 1, 0.08))
		draw_circle(_stick_origin + (_stick_at - _stick_origin).limit_length(STICK_RADIUS),
				34.0, Color(1, 1, 1, 0.3))
