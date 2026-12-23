class_name ValveWork
extends Control
## The controls of mission 05 in the puzzle frame: the gauge and a wheel for each valve. A tap is one more turn.
## Keys: 1, 2 and 3 turn A, B and C.

var _valves: BoilerValves

@onready var _gauge: GaugeView = %Gauge
@onready var _wheels: Array[Node] = %Wheels.get_children()
@onready var _said: Label = %Said


func setup(valves: BoilerValves) -> void:
	_valves = valves
	_gauge.valves = valves
	for i in _wheels.size():
		(_wheels[i].get_node("Turn") as Button).pressed.connect(_valves.turn.bind(i))
	_valves.changed.connect(_show)
	_show()


func _unhandled_key_input(event: InputEvent) -> void:
	var i := (event as InputEventKey).physical_keycode - KEY_1
	if event.is_pressed() and not event.is_echo() and i >= 0 and i < _wheels.size():
		_valves.turn(i)
		get_viewport().set_input_as_handled()


func _show() -> void:
	_gauge.queue_redraw()
	for i in _wheels.size():
		var amount: Label = _wheels[i].get_node("About/Amount")
		amount.text = "+%d PSI A TURN" % _valves.amounts[i] if _valves.knows[i] else "+? PSI A TURN"
		var marks := _wheels[i].get_node("About/Marks").get_children()
		for mark in marks.size():
			(marks[mark] as ColorRect).color = Color("ffbf47") if mark < _valves.turns[i] else Color("2b343d")
		(_wheels[i].get_node("Turn") as Button).disabled = _valves.solved or _valves.is_busy()
	_said.text = _valves.said
