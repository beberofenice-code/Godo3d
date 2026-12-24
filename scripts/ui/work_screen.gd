class_name WorkScreen
extends CanvasLayer
## A screen he works at while the game goes on behind it: a puzzle, or the security desk. He stands still, but Dr. Jose can
## see him, hear him and catch him here.

const FADE := 0.15

var _player: Player
var _fade: Tween

@onready var _screen: Control = $Screen


func _ready() -> void:
	hide()
	%StepBack.pressed.connect(step_back)


func _exit_tree() -> void:
	if is_open():
		Input.emulate_mouse_from_touch = false


func is_open() -> bool:
	return _player != null


func _begin(player: Player, place: Vector3) -> void:
	_player = player
	Input.emulate_mouse_from_touch = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.work_at(self, place)
	_fade_to(1.0)
	_fade.tween_callback(_shown)
	show()


## He can walk at once. The picture fades after him.
func step_back() -> void:
	if not is_open():
		return
	_player.stop_working()
	_player = null
	Input.emulate_mouse_from_touch = false
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_fade_to(0.0)
	_fade.tween_callback(_gone)


## It covers what is behind it.
func _shown() -> void:
	pass


func _gone() -> void:
	hide()


func _fade_to(alpha: float) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_screen, "modulate:a", alpha, FADE)
