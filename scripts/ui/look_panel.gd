class_name LookPanel
extends VBoxContainer
## Dresses Erol and Kent: which part above, and its colors below. In the character select and in the squad lobby.
## What is chosen is kept at once, see scripts/looks.gd.

signal changed

const ACROSS := 3
const TAB := 72.0
const GAP := 8

var character_id := ""
var part := 0

var _look: Array = []
var _tabs: Array[Button] = []
var _swatches: Array[Swatch] = []


## One color. The first one of a cap or of glasses is none at all.
class Swatch extends Button:
	var color := Color.WHITE
	var picked := false

	func _draw() -> void:
		var inside := Rect2(Vector2.ZERO, size).grow(-7.0)
		if color.a == 0.0:
			draw_rect(inside, Color("3a4754"), false, 1.5)
			draw_string(get_theme_font("font"), Vector2(0, size.y / 2.0 + 7.0), "NONE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 19, Color("8a97a4"))
		else:
			draw_rect(inside, color)
			draw_rect(inside, Color(1, 1, 1, 0.16), false, 1.0)
		if picked:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-2.0), Color("d93829"), false, 3.0)
		elif has_focus() or is_hovered():
			draw_rect(Rect2(Vector2.ZERO, size).grow(-2.0), Color("8a97a4"), false, 1.5)


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	var tabs := _grid(ACROSS)
	var group := ButtonGroup.new()
	for i in Looks.PARTS.size():
		var tab := Button.new()
		tab.name = Looks.NAMES[i].capitalize()
		tab.text = Looks.NAMES[i]
		tab.toggle_mode = true
		tab.button_group = group
		tab.theme_type_variation = &"ChoiceButton"
		tab.custom_minimum_size.y = TAB
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 19)
		tab.pressed.connect(_choose_part.bind(i))
		tabs.add_child(tab)
		_tabs.append(tab)
	var colors := _grid(4)
	for i in 8:
		var swatch := Swatch.new()
		swatch.name = "Color%d" % (i + 1)
		swatch.flat = true
		swatch.custom_minimum_size.y = 85.0
		swatch.size_flags_horizontal = SIZE_EXPAND_FILL
		swatch.pressed.connect(_choose_color.bind(i))
		colors.add_child(swatch)
		_swatches.append(swatch)


func _grid(across: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = across
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	add_child(grid)
	return grid


func show_look(of_whom: String) -> void:
	character_id = of_whom
	_look = Looks.of(of_whom)
	_choose_part(part)


func _choose_part(i: int) -> void:
	part = i
	for k in _tabs.size():
		_tabs[k].set_pressed_no_signal(k == i)
	var colors: Array = Looks.COLORS[Looks.PARTS[i]]
	for k in _swatches.size():
		_swatches[k].color = colors[k]
		_swatches[k].picked = _look[i] == k
		_swatches[k].queue_redraw()


func _choose_color(i: int) -> void:
	_look[part] = i
	Looks.keep(character_id, _look)
	_choose_part(part)
	changed.emit()
