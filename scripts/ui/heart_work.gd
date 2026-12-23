class_name HeartWork
extends Control
## The controls of mission 06 in the puzzle frame: the trace, the IV chart once he has read it, pulse and drip.
## Keys: 1 and 2 choose pulse or drip, A and D or the arrows change it, E ends the alarm.

const CHOSEN := Color("ffbf47")
const PLAIN := Color("eef3f8")

var _monitor: HeartMonitor
var _pulse_is_chosen := true

@onready var _trace: ColorRect = %Trace
@onready var _cells: Array[Node] = %Chart.get_children()
@onready var _pulse: Label = %Pulse
@onready var _drip: Label = %Drip
@onready var _said: Label = %Said
@onready var _tick: AudioStreamPlayer = $Tick


func setup(monitor: HeartMonitor) -> void:
	_monitor = monitor
	%PulseLess.pressed.connect(_turn.bind(true, -1))
	%PulseMore.pressed.connect(_turn.bind(true, 1))
	%DripLess.pressed.connect(_turn.bind(false, -1))
	%DripMore.pressed.connect(_turn.bind(false, 1))
	%End.pressed.connect(_monitor.end_alarm)
	_monitor.changed.connect(_show)
	_show()


func _process(_delta: float) -> void:
	if _monitor:
		_trace.material.set_shader_parameter("sweep", _monitor.sweep)


func _turn(pulse: bool, by: int) -> void:
	_pulse_is_chosen = pulse
	var before := [_monitor.pulse, _monitor.drip]
	if pulse:
		_monitor.turn_pulse(by)
	else:
		_monitor.turn_drip(by)
	if before != [_monitor.pulse, _monitor.drip]:
		_tick.play()
		Settings.buzz(8)
	_show()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	var key := (event as InputEventKey).physical_keycode
	if event.is_action_pressed("move_left", true):
		_turn(_pulse_is_chosen, -1)
	elif event.is_action_pressed("move_right", true):
		_turn(_pulse_is_chosen, 1)
	elif key == KEY_1 or key == KEY_2:
		_pulse_is_chosen = key == KEY_1
		_show()
	elif event.is_action_pressed("interact"):
		_monitor.end_alarm()
	else:
		return
	get_viewport().set_input_as_handled()


func _show() -> void:
	_trace.material.set_shader_parameter("gap", float(_monitor.squares))
	_trace.material.set_shader_parameter("first", float(_monitor.first))
	_trace.material.set_shader_parameter("flat_line", 1.0 if _monitor.solved else 0.0)
	%Order.text = "PULSE = 300 ÷ SQUARES, BEAT TO BEAT" if _monitor.knows_order else "BED B  ALARM"
	for i in _cells.size():
		(_cells[i].get_node("Pulse") as Label).text = str(HeartMonitor.PULSES[i])
		(_cells[i].get_node("Drops") as Label).text = str(_monitor.drops[i]) if _monitor.knows_chart else "?"
	_pulse.text = str(_monitor.pulse) if _monitor.pulse else "--"
	_drip.text = str(_monitor.drip) if _monitor.drip else "--"
	_pulse.modulate = CHOSEN if _pulse_is_chosen else PLAIN
	_drip.modulate = PLAIN if _pulse_is_chosen else CHOSEN
	_said.text = _monitor.said
	var still := _monitor.solved or _monitor.is_busy()
	for button: Button in [%PulseLess, %PulseMore, %DripLess, %DripMore, %End]:
		button.disabled = still
