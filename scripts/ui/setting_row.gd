class_name SettingRow
extends HBoxContainer
## One line of the settings screen: a name, and a slider, a choice or a toggle for one value in Settings.

enum Kind { SLIDER, CHOICE, TOGGLE }

const HEIGHT := 85.0

@export var key := ""
@export var title := ""
@export var kind := Kind.TOGGLE
@export_group("Slider")
@export var minimum := 0.0
@export var maximum := 1.0
@export var step := 0.05
## Shows 85% instead of 0.85.
@export var percent := true
@export var marks: PackedStringArray = []
@export_group("Choice")
## What the buttons say, and the value of each.
@export var options: PackedStringArray = []
@export var values: Array = []

var _slider: SettingSlider
var _number: Label
var _toggle: SettingToggle
var _buttons: Array[Button] = []


func _ready() -> void:
	custom_minimum_size.y = HEIGHT
	add_theme_constant_override("separation", 12)
	var label := Label.new()
	label.text = title
	label.theme_type_variation = &"RowName"
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.size_flags_vertical = SIZE_SHRINK_CENTER
	add_child(label)
	match kind:
		Kind.SLIDER:
			_add_slider()
		Kind.CHOICE:
			_add_choice()
		Kind.TOGGLE:
			_toggle = SettingToggle.new()
			_toggle.toggled.connect(_set_value)
			add_child(_toggle)
	add_to_group("settings")
	apply_settings()


func apply_settings() -> void:
	var now: Variant = Settings.value(key)
	match kind:
		Kind.SLIDER:
			_slider.set_value_no_signal(now)
			_slider.queue_redraw()
			_number.text = "%d%%" % roundi(now * 100.0) if percent else "%.2f" % now
		Kind.CHOICE:
			for i in _buttons.size():
				_buttons[i].set_pressed_no_signal(values[i] == now)
		Kind.TOGGLE:
			_toggle.set_pressed_no_signal(now)
			_toggle.queue_redraw()


func _set_value(to: Variant) -> void:
	Settings.change(key, to)


func _add_slider() -> void:
	_slider = SettingSlider.new()
	_slider.marks = marks
	_slider.min_value = minimum
	_slider.max_value = maximum
	_slider.step = step
	_slider.custom_minimum_size.y = HEIGHT
	_slider.size_flags_horizontal = SIZE_EXPAND_FILL
	_slider.size_flags_stretch_ratio = 1.25
	_slider.value_changed.connect(_set_value)
	add_child(_slider)
	_number = Label.new()
	_number.theme_type_variation = &"Bold"
	_number.custom_minimum_size.x = 70
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_number.size_flags_vertical = SIZE_SHRINK_CENTER
	add_child(_number)


func _add_choice() -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = SIZE_EXPAND_FILL
	row.size_flags_stretch_ratio = 1.5
	row.add_theme_constant_override("separation", 0)
	add_child(row)
	for i in options.size():
		# No ButtonGroup: with CUSTOM none of the presets is lit.
		var button := TallTouchButton.new()
		button.text = options[i]
		button.toggle_mode = true
		button.reach = 13.5
		button.custom_minimum_size.y = 58
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.size_flags_vertical = SIZE_SHRINK_CENTER
		button.theme_type_variation = &"ChoiceButton"
		button.pressed.connect(_set_value.bind(values[i]))
		row.add_child(button)
		_buttons.append(button)
