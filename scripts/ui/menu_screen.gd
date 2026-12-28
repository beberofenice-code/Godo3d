class_name MenuScreen
extends CanvasLayer
## What every menu shares: a free mouse, buttons that work by touch, the back button, and fades through black.

const FADE := 0.25

## Where Escape and the phone's back button lead. Empty: back closes the game.
@export_file("*.tscn") var back_scene := ""

var _leaving := false
var _asks: AskContinue
var _was_quitting := false
var _black := ColorRect.new()


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# The game reads fingers itself, so the project has this off. Buttons need it.
	Input.emulate_mouse_from_touch = true
	get_tree().quit_on_go_back = back_scene.is_empty()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_make_buttons_click.call_deferred()
	create_tween().tween_property(_black, "modulate:a", 0.0, FADE)


## Later than _ready(): some menus only make their cards then.
func _make_buttons_click() -> void:
	Sounds.wire(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


## To the loading screen. Craben may have been saved: then he is asked first.
func start_level(loading: String) -> void:
	SaveGame.resuming = false
	if GameSession.selected_map.own_save:
		_asks = AskContinue.over(self, GameSession.selected_map.map_id)
		if _asks:
			_was_quitting = get_tree().quit_on_go_back
			get_tree().quit_on_go_back = false
			SaveGame.resuming = await _asks.answered
	go_to(loading)


## Back closes the question. False if there was none.
func stop_asking() -> bool:
	if not is_instance_valid(_asks):
		return false
	_asks.queue_free()
	_asks = null
	get_tree().quit_on_go_back = _was_quitting
	return true


func go_back() -> void:
	if stop_asking():
		return
	if back_scene:
		go_to(back_scene)


func go_to(path: String) -> void:
	if await fade_out():
		get_tree().change_scene_to_file(path)


## False if the screen is already on its way out.
func fade_out() -> bool:
	if _leaving:
		return false
	_leaving = true
	# Swallows every tap from here on.
	_black.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade := create_tween()
	fade.tween_property(_black, "modulate:a", 1.0, FADE)
	await fade.finished
	return true


## Keyboards and gamepads need a starting point. On a phone the outline would only distract.
func focus(button: Button) -> void:
	if not DisplayServer.is_touchscreen_available():
		button.grab_focus()
