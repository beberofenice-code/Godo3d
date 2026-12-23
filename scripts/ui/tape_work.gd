class_name TapeWork
extends VBoxContainer
## The controls of mission 07 in the puzzle frame: the strobe, the notes, the speed dial and the five animals.
## Keys: A and D or the arrows turn the dial, 1 to 5 press an animal.

const ANIMAL_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
const MURAL := preload("res://assets/textures/forest_mural.png")
## Their heads in the mural.
const HEADS: Array[Rect2] = [Rect2(28, 232, 104, 104), Rect2(289, 165, 140, 140), Rect2(595, 65, 100, 100), Rect2(730, 140, 110, 110), Rect2(905, 255, 100, 100)]

var _tape: CassettePlayer

@onready var _view: TapeView = %View
@onready var _knob: DialKnob = %Knob
@onready var _speed: Label = %Speed
@onready var _pressed: Label = %Pressed
@onready var _said: Label = %Said
@onready var _animals: Array[Node] = %Animals.get_children()
@onready var _tick: AudioStreamPlayer = $Tick


func setup(tape: CassettePlayer) -> void:
	_tape = tape
	_view.tape = tape
	_knob.stepped.connect(_turn)
	for i in _animals.size():
		var head := AtlasTexture.new()
		head.atlas = MURAL
		head.region = HEADS[i]
		(_animals[i] as Button).icon = head
		(_animals[i] as Button).pressed.connect(_press.bind(i))
	_tape.changed.connect(_show)
	_show()


func _turn(by: int) -> void:
	var before := _tape.speed
	_tape.turn(by)
	if _tape.speed != before:
		_tick.play()
		Settings.buzz(8)


func _press(animal: int) -> void:
	_tick.play()
	Settings.buzz(8)
	_tape.press(animal)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	var key := (event as InputEventKey).physical_keycode
	if event.is_action_pressed("move_left", true):
		_turn(-1)
	elif event.is_action_pressed("move_right", true):
		_turn(1)
	elif key in ANIMAL_KEYS and not event.is_echo():
		_press(ANIMAL_KEYS.find(key))
	else:
		return
	get_viewport().set_input_as_handled()


func _show() -> void:
	_knob.turn_to(_tape.speed)
	_speed.text = "%+d %%" % (_tape.speed * 2) if _tape.speed else "0 %"
	var order: Array[int] = _tape.song if _tape.solved else _tape.pressed
	var names: Array[String] = []
	for i in CassettePlayer.NOTES:
		names.append(CassettePlayer.ANIMALS[order[i]] if i < order.size() else "____")
	_pressed.text = "  ".join(names)
	_said.text = _tape.said
	for i in _animals.size():
		var button: Button = _animals[i]
		button.text = "%s\n%s" % [CassettePlayer.ANIMALS[i], str(_tape.dots[i]) if _tape.knows_marks else "?"]
		button.disabled = _tape.solved or _tape.is_busy()
