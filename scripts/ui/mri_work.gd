class_name MriWork
extends VBoxContainer
## The controls of mission 10 in the puzzle frame: the scope, a dial for each thumb and SEND between them.
## Keys: A and D or the arrows turn the frequency, W and S the amplitude, E sends.

var _tuner: MriTuner

@onready var _scope: ScopeView = %Scope
@onready var _frequency: DialKnob = %Frequency
@onready var _strength: DialKnob = %Strength
@onready var _hertz: Label = %Hertz
@onready var _amount: Label = %Amount
@onready var _said: Label = %Said
@onready var _send: Button = %Send
@onready var _tick: AudioStreamPlayer = $Tick


func setup(tuner: MriTuner) -> void:
	_tuner = tuner
	_scope.tuner = tuner
	_frequency.stepped.connect(_turn.bind(true))
	_strength.stepped.connect(_turn.bind(false))
	_send.pressed.connect(_tuner.send)
	_tuner.changed.connect(_show)
	_show()


func _process(_delta: float) -> void:
	if _tuner and _tuner.sounding > 0.0:
		_send.text = "%d s" % ceili(_tuner.sounding)


func _turn(by: int, frequency: bool) -> void:
	var before := Vector2i(_tuner.frequency, _tuner.strength)
	if frequency:
		_tuner.turn_frequency(by)
	else:
		_tuner.turn_strength(by)
	if before != Vector2i(_tuner.frequency, _tuner.strength):
		_tick.play()
		Settings.buzz(8)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	if event.is_action_pressed("move_left", true):
		_turn(-1, true)
	elif event.is_action_pressed("move_right", true):
		_turn(1, true)
	elif event.is_action_pressed("move_forward", true):
		_turn(1, false)
	elif event.is_action_pressed("move_back", true):
		_turn(-1, false)
	elif event.is_action_pressed("interact"):
		_tuner.send()
	else:
		return
	get_viewport().set_input_as_handled()


func _show() -> void:
	_frequency.turn_to(_tuner.frequency)
	_strength.turn_to(_tuner.strength)
	_hertz.text = "%.1f Hz" % (_tuner.frequency / 10.0)
	_amount.text = "%.2f" % (_tuner.strength / 100.0)
	_said.text = _tuner.said
	_send.disabled = _tuner.is_busy() or _tuner.sounding > 0.0 or not _tuner.powered
	_send.text = "SEND"
	_scope.queue_redraw()
