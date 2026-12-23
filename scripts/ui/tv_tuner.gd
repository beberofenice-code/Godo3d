class_name TvTuner
extends Control
## The controls of mission 02 in the puzzle frame: the screen, the scale, the dial, three tapes and PLAY.
## Keys: A and D or the arrows turn the dial, 1 to 3 put a tape in, E plays.

const TAPE_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3]

var _set: Television

@onready var _screen: ColorRect = %Screen
@onready var _band: TunerBand = %Band
@onready var _knob: DialKnob = %Knob
@onready var _number: Label = %Number
@onready var _signal: ProgressBar = %Signal
@onready var _said: Label = %Said
@onready var _tick: AudioStreamPlayer = $Tick
@onready var _tapes: Array[Node] = %Tapes.get_children()


func setup(television: Television) -> void:
	_set = television
	_knob.stepped.connect(_turn)
	%Play.pressed.connect(_set.play)
	for i in _tapes.size():
		(_tapes[i] as Button).pressed.connect(_set.insert.bind(i + 1))
	_set.changed.connect(_show)
	_show()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	var key := (event as InputEventKey).physical_keycode
	if event.is_action_pressed("move_left", true):
		_turn(-1)
	elif event.is_action_pressed("move_right", true):
		_turn(1)
	elif key in TAPE_KEYS:
		_set.insert(TAPE_KEYS.find(key) + 1)
	elif event.is_action_pressed("interact"):
		_set.play()
	else:
		return
	get_viewport().set_input_as_handled()


func _turn(by: int) -> void:
	var before := _set.tuned
	_set.tune(before + by)
	if _set.tuned != before:
		_tick.play()
		Settings.buzz(8)


func _show() -> void:
	var picture: ShaderMaterial = _screen.material
	picture.set_shader_parameter("picture", float(_set.picture()))
	picture.set_shader_parameter("clear", _set.clearness())
	_number.text = "%.1f" % (_set.tuned / 10.0)
	_band.at = _set.tuned
	_knob.turn_to(_set.tuned - Television.LOWEST)
	_signal.value = _set.clearness()
	_said.text = _set.said
	for i in _tapes.size():
		(_tapes[i] as Button).set_pressed_no_signal(_set.tape == i + 1)
	(%Play as Button).disabled = _set.tape == 0 or _set.is_busy() or _set.line >= 0
