class_name ScaleWork
extends Control
## The controls of mission 03 in the puzzle frame: the scale, eight weights, powder and the drawer.
## Keys: 1 to 8 move the weights, D and A or the arrows add and take powder, E uses the drawer.

## A held button goes on pouring.
const FIRST_WAIT := 0.4
const EACH := 0.07

var _puzzle: Compound
var _held := 0
var _wait := 0.0

@onready var _scale: BalanceView = %Scale
@onready var _code: Label = %Code
@onready var _cipher: Label = %Cipher
@onready var _total: Label = %Total
@onready var _said: Label = %Said
@onready var _weights: Array[Node] = %Weights.get_children()


func setup(compound: Compound) -> void:
	_puzzle = compound
	for i in _weights.size():
		var button: Button = _weights[i]
		button.text = str(Compound.WEIGHTS[i])
		button.pressed.connect(_puzzle.move_weight.bind(i))
	_hold(%Add, 1)
	_hold(%Take, -1)
	%Drawer.pressed.connect(_puzzle.use_drawer)
	_puzzle.changed.connect(_show)
	_show()


func _hold(button: Button, pinches: int) -> void:
	button.button_down.connect(func() -> void:
		_held = pinches
		_wait = FIRST_WAIT
		_puzzle.pour(pinches))
	button.button_up.connect(func() -> void: _held = 0)


func _process(delta: float) -> void:
	if _held:
		_wait -= delta
		if _wait <= 0.0:
			_wait = EACH
			_puzzle.pour(_held)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	var weight := (event as InputEventKey).physical_keycode - KEY_1
	if event.is_action_pressed("move_left", true):
		_puzzle.pour(-1)
	elif event.is_action_pressed("move_right", true):
		_puzzle.pour(1)
	elif weight >= 0 and weight < _weights.size() and not event.is_echo():
		_puzzle.move_weight(weight)
	elif event.is_action_pressed("interact"):
		_puzzle.use_drawer()
	else:
		return
	get_viewport().set_input_as_handled()


func _show() -> void:
	_scale.show_scale(_puzzle)
	_code.text = "Rx  %s mg" % (_puzzle.code() if _puzzle.knows_weight else "? ? ?")
	_cipher.text = "%s\n1 2 3 4 5 6 7 8 9 0" % " ".join((_puzzle.word if _puzzle.knows_word else "??????????").split(""))
	_total.text = "WEIGHTS %d mg" % _puzzle.weights()
	_said.text = _puzzle.said
	var still := _puzzle.solved or _puzzle.is_busy()
	for i in _weights.size():
		(_weights[i] as Button).set_pressed_no_signal(_puzzle.on_pan & (1 << i) != 0)
		(_weights[i] as Button).disabled = still
	%Add.disabled = still
	%Take.disabled = still
	%Drawer.disabled = still or not _puzzle.is_level()
