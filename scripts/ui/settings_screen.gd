class_name SettingsScreen
extends CanvasLayer
## Sheet docs/sketches/ui/03. Opens over the main menu or the pause menu. Changes show at once,
## but only APPLY & SAVE keeps them.

signal closed

const SECTIONS: Array[String] = ["graphics", "controls", "audio", "accessibility"]

var _before := {}

@onready var _pages: TabContainer = %Pages
@onready var _tabs: Array[Node] = %TabList.get_children()
@onready var _brightness: HSlider = %Brightness


func _ready() -> void:
	add_to_group("settings")
	hide()
	Sounds.wire(self)
	var group := ButtonGroup.new()
	for i in _tabs.size():
		var tab: Button = _tabs[i]
		tab.button_group = group
		tab.pressed.connect(_show_page.bind(i))
	_brightness.value_changed.connect(func(to: float) -> void: Settings.change("brightness", to))
	%Back.pressed.connect(go_back)
	%Reset.pressed.connect(func() -> void: Settings.reset(SECTIONS[_pages.current_tab]))
	%Apply.pressed.connect(_on_apply)
	_show_page(0)
	apply_settings()


func open() -> void:
	_before = Settings.copy()
	_show_page(0)
	show()
	if not DisplayServer.is_touchscreen_available():
		_tabs[0].grab_focus()


## Leaves without keeping the changes.
func go_back() -> void:
	Settings.restore(_before)
	_close()


func apply_settings() -> void:
	_brightness.set_value_no_signal(Settings.value("brightness"))
	%BrightnessNumber.text = "%.2f" % Settings.value("brightness")
	var renderer := RenderingServer.get_current_rendering_method().trim_prefix("gl_").to_upper()
	%Renderer.text = "RENDERER: %s · TARGET %d FPS" % [renderer, Settings.value("fps")]


func _show_page(index: int) -> void:
	_pages.current_tab = index
	for i in _tabs.size():
		(_tabs[i] as Button).set_pressed_no_signal(i == index)
		_tabs[i].get_node("Chevron").visible = i == index
		_tabs[i].get_node("Edge").visible = i == index
		_tabs[i].get_node("Number").add_theme_color_override("font_color", Color("d93829") if i == index else Color("64707d"))


func _on_apply() -> void:
	var result := Settings.save_file()
	if result != OK:
		%Problem.text = "Could not save the settings."
		push_error("Saving %s failed: %s" % [Settings.path, error_string(result)])
		return
	_close()


func _close() -> void:
	%Problem.text = ""
	hide()
	closed.emit()
