class_name AskContinue
extends ColorRect
## Before a map with a save of its own starts, like Craben, if it has been saved there: go on, or start again. Starting again leaves the save alone until the
## level saves the next time.

signal answered(goes_on: bool)

var _go_on := Button.new()


## Over the whole menu. Null if there is nothing to go on from.
static func over(menu: MenuScreen, map_id: String) -> AskContinue:
	var save := SaveGame.read_of(map_id)
	if save.is_empty():
		return null
	var one := AskContinue.new()
	one._build((load(SaveGame.map_path(map_id)) as MapData).display_name.to_upper(), save.lantern)
	menu.add_child(one)
	Sounds.wire(one)
	menu.focus(one._go_on)
	return one


func _build(title: String, place: String) -> void:
	name = "AskContinue"
	color = Color(0.0196, 0.0275, 0.0392, 0.8)
	theme = preload("res://assets/menu/menu_theme.tres")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 640
	center.add_child(panel)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 14)
	panel.add_child(lines)
	for text: Array in [[&"Title", title], [&"Body", "Your last save is at %s." % place]]:
		var label := Label.new()
		label.theme_type_variation = text[0]
		label.text = text[1]
		lines.add_child(label)
	(lines.get_child(0) as Label).add_theme_font_size_override("font_size", 38)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 13)
	lines.add_child(buttons)
	var again := Button.new()
	_go_on.name = "GoOn"
	_go_on.text = "CONTINUE"
	_go_on.theme_type_variation = &"MainButton"
	again.name = "Again"
	again.text = "START AGAIN"
	again.theme_type_variation = &"SideButton"
	for button: Button in [_go_on, again]:
		button.custom_minimum_size.y = 85
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: answered.emit(button == _go_on))
		buttons.add_child(button)
