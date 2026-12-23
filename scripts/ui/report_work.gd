class_name ReportWork
extends HBoxContainer
## The controls of mission 09 in the puzzle frame: the three gaps of the report, and a keypad.
## Keys: 0 to 9 type, Backspace erases, W and S or the arrows choose a gap, E files the report.

var _report: AutopsyReport
var _gap := 0

@onready var _gaps: Array[Node] = %Gaps.get_children()
@onready var _keys: Array[Node] = %Keys.get_children()
@onready var _said: Label = %Said
@onready var _file: Button = %File

## The look of the gap that is typed in, and of the others.
@export var chosen_box: StyleBox
@export var plain_box: StyleBox


func setup(report: AutopsyReport) -> void:
	_report = report
	for i in _gaps.size():
		(_gaps[i] as Button).pressed.connect(_choose.bind(i))
	# 1 to 9, then 0 between DEL and FILE.
	for key: Button in _keys:
		if key.text.is_valid_int():
			key.pressed.connect(_type.bind(int(key.text)))
	%Del.pressed.connect(_erase)
	_file.pressed.connect(_report.file)
	_report.changed.connect(_show)
	while _gap < 2 and _report.is_full(_gap):
		_gap += 1
	_show()


func _choose(gap: int) -> void:
	_gap = clampi(gap, 0, 2)
	_show()


## A full gap leads to the next one that is not.
func _type(digit: int) -> void:
	_report.type(_gap, digit)
	Settings.buzz(8)
	if _report.is_full(_gap):
		for i in range(1, 3):
			if not _report.is_full((_gap + i) % 3):
				_choose((_gap + i) % 3)
				break


func _erase() -> void:
	_report.erase(_gap)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	var key := (event as InputEventKey).physical_keycode
	if key >= KEY_0 and key <= KEY_9:
		_type(key - KEY_0)
	elif key == KEY_BACKSPACE:
		_erase()
	elif event.is_action_pressed("move_forward", true):
		_choose(_gap - 1)
	elif event.is_action_pressed("move_back", true):
		_choose(_gap + 1)
	elif event.is_action_pressed("interact"):
		_report.file()
	else:
		return
	get_viewport().set_input_as_handled()


func _show() -> void:
	if _report.is_busy():
		_gap = 0
	for i in _gaps.size():
		var gap: Button = _gaps[i]
		(gap.get_node("Name") as Label).text = AutopsyReport.GAPS[i]
		(gap.get_node("Value") as Label).text = _report.shown(i)
		var box := chosen_box if i == _gap and not _report.solved else plain_box
		for look: String in ["normal", "hover", "pressed"]:
			gap.add_theme_stylebox_override(look, box)
	_said.text = _report.said
	var still := _report.solved or _report.is_busy()
	for key: Button in _keys:
		key.disabled = still
