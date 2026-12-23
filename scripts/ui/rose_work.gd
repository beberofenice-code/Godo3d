class_name RoseWork
extends HBoxContainer
## The controls of mission 08 in the puzzle frame: the rose, where its rings stand, and the lantern.
## Keys: 1 to 3 choose a ring, A and D or the arrows turn it, E shines the lantern.

const RING_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3]
const CHOSEN := Color("ffbf47")
const PLAIN := Color("eef3f8")

var _rose: RoseWindow
var _ring := 0
var _shone := 0.0

@onready var _view: RoseView = %View
@onready var _material: ShaderMaterial = _view.material
@onready var _rows: Array[Node] = %Rows.get_children()
@onready var _said: Label = %Said
@onready var _shine: Button = %Shine


func setup(rose: RoseWindow) -> void:
	_rose = rose
	_view.chosen.connect(_choose)
	_view.turned.connect(_turn)
	_shine.pressed.connect(_rose.shine)
	_rose.changed.connect(_show)
	_show()


func _process(delta: float) -> void:
	if _rose == null:
		return
	_material.set_shader_parameter("turned", _rose.shown)
	_material.set_shader_parameter("off", _rose.shadow_off())
	_shone = move_toward(_shone, 1.0 if _rose.solved or _rose.is_busy() else 0.0, delta * 5.0)
	_material.set_shader_parameter("shone", _shone)


func _choose(ring: int) -> void:
	_ring = ring
	_show()


func _turn(ring: int, by: int) -> void:
	_ring = ring
	_rose.turn(ring, by)
	Settings.buzz(8)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	var key := (event as InputEventKey).physical_keycode
	if event.is_action_pressed("move_left", true):
		_turn(_ring, -1)
	elif event.is_action_pressed("move_right", true):
		_turn(_ring, 1)
	elif key in RING_KEYS:
		_choose(RING_KEYS.find(key))
	elif event.is_action_pressed("interact"):
		_rose.shine()
	else:
		return
	get_viewport().set_input_as_handled()


func _show() -> void:
	_material.set_shader_parameter("chosen", _ring)
	for i in _rows.size():
		var row: Label = _rows[i]
		row.text = "%-7s%d" % [RoseWindow.RINGS[i], _rose.turns[i]]
		row.modulate = CHOSEN if i == _ring else PLAIN
	_said.text = _rose.said
	_shine.disabled = _rose.solved or _rose.is_busy()
