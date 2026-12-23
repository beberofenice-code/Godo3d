class_name FilmWork
extends Control
## The controls of mission 04 in the puzzle frame: the lightbox, a button for each film, and the number of the patient.
## Keys: 1 to 4 choose a film and WASD or the arrows move it. Once all four fit, the number keys type the number. E calls it.

const STEP := 4

var _puzzle: XrayFilms

@onready var _view: FilmView = %View
@onready var _digits: Array[Node] = %Digits.get_children()
@onready var _films: Array[Node] = %Films.get_children()
@onready var _more: Array[Node] = %More.get_children()
@onready var _less: Array[Node] = %Less.get_children()
@onready var _said: Label = %Said
@onready var _call: Button = %Call


func setup(films: XrayFilms) -> void:
	_puzzle = films
	_view.setup(films)
	_view.dragged.connect(_puzzle.move_film)
	_view.let_go.connect(_puzzle.let_go)
	for i in _films.size():
		(_films[i] as Button).pressed.connect(_choose.bind(i))
	for i in _more.size():
		(_more[i] as Button).pressed.connect(_puzzle.turn_digit.bind(i, 1))
		(_less[i] as Button).pressed.connect(_puzzle.turn_digit.bind(i, -1))
	_call.pressed.connect(_puzzle.call_number)
	_puzzle.changed.connect(_show)
	_show()


func _choose(film: int) -> void:
	_puzzle.choose(film)
	_show()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	var digit := (event as InputEventKey).physical_keycode - KEY_0
	if event.is_action_pressed("move_left", true):
		_nudge(Vector2i.LEFT)
	elif event.is_action_pressed("move_right", true):
		_nudge(Vector2i.RIGHT)
	elif event.is_action_pressed("move_forward", true):
		_nudge(Vector2i.UP)
	elif event.is_action_pressed("move_back", true):
		_nudge(Vector2i.DOWN)
	elif digit >= 0 and digit <= 9 and not event.is_echo():
		if _puzzle.clipped() == XrayFilms.FILMS:
			_puzzle.type_digit(digit)
		elif digit >= 1 and digit <= XrayFilms.FILMS:
			_choose(digit - 1)
	elif event.is_action_pressed("interact"):
		_puzzle.call_number()
	else:
		return
	get_viewport().set_input_as_handled()


func _nudge(way: Vector2i) -> void:
	_puzzle.move_film(way * STEP)
	if Vector2(_puzzle.places[_puzzle.chosen]).length() <= XrayFilms.SNAP:
		_puzzle.let_go()


func _show() -> void:
	_view.queue_redraw()
	_said.text = _puzzle.said
	var still := _puzzle.solved or _puzzle.is_busy()
	for i in _films.size():
		var button: Button = _films[i]
		button.text = "FILM %d" % (i + 1)
		button.set_pressed_no_signal(i == _puzzle.chosen)
		button.disabled = not _puzzle.is_there(i) or _puzzle.solved
		button.icon = preload("res://assets/menu/icons/check.svg") if _puzzle.is_clipped(i) else null
	for i in _digits.size():
		(_digits[i] as Label).text = str(_puzzle.entered[i])
		(_more[i] as Button).disabled = still
		(_less[i] as Button).disabled = still
	_call.disabled = still
