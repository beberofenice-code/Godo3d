class_name KeypadScreen
extends WorkScreen
## The lock beside the door of the guards, mission 4. The note on it says what the code is, and their book says when that was.
## The safe of the director has the same one, with a code and a note of its own, see scripts/craben/director.gd.

## With this code.
signal solved(with: String)

const CODE := "0908"
const NOTE := "NEW CODE!\n\nThe day we carried\nthe mother out.\nMonth, then day.\n\nIt is in the book.\nStop asking me."
const GOAL := "Open the security room"
const KEYS: Array[String] = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "CLEAR", "0"]
const KEY_SIZE := Vector2(116, 92)
const BUZZ_LOUD := 14.0
const WAITS := 0.45

var typed := ""
var code := CODE

var note := Label.new()

var _shows := Label.new()
var _checks := false


func _ready() -> void:
	super()
	%Goal.text = GOAL
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 56)
	%Work.add_child(row)
	var pad := VBoxContainer.new()
	pad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pad.add_theme_constant_override("separation", 10)
	row.add_child(pad)
	_shows.name = "Shows"
	_shows.add_theme_font_override("font", preload("res://assets/menu/fonts/jetbrains_mono_400.ttf"))
	_shows.add_theme_font_size_override("font_size", 44)
	_shows.add_theme_color_override("font_color", Color("8fe39a"))
	_shows.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color("0c1610")
	glass.set_corner_radius_all(4)
	glass.set_content_margin_all(6)
	_shows.add_theme_stylebox_override("normal", glass)
	pad.add_child(_shows)
	var grid := GridContainer.new()
	grid.columns = 3
	for gap: String in ["h_separation", "v_separation"]:
		grid.add_theme_constant_override(gap, 8)
	pad.add_child(grid)
	for key in KEYS:
		var button := Button.new()
		button.name = "Key" + key
		button.text = key
		button.focus_mode = Control.FOCUS_NONE
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		button.custom_minimum_size = KEY_SIZE
		button.theme_type_variation = &"SideButton"
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_font_size_override("font_size", 24 if key == "CLEAR" else 38)
		button.add_theme_color_override("font_color", Color("eef3f8"))
		button.pressed.connect(press.bind(key))
		grid.add_child(button)
	note.name = "Note"
	note.text = NOTE
	note.custom_minimum_size = Vector2(330, 0)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	note.add_theme_font_size_override("font_size", 28)
	note.add_theme_color_override("font_color", Color("23180f"))
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color("e4d9a8")
	sheet.set_content_margin_all(24)
	note.add_theme_stylebox_override("normal", sheet)
	row.add_child(note)
	_show()


func open(player: Player, place: Vector3, with := CODE, says := NOTE, goal := GOAL) -> void:
	typed = ""
	code = with
	note.text = says
	%Goal.text = goal
	_checks = false
	_show()
	_begin(player, place)


func _show() -> void:
	_shows.text = " ".join(Array(typed.rpad(code.length(), "_").split("")))


func press(key: String) -> void:
	if _checks or not is_open():
		return
	Sounds.on(_player, "keypad", -4.0)
	if key == "CLEAR":
		typed = ""
	else:
		typed += key
	_show()
	if typed.length() < code.length():
		return
	_checks = true
	await get_tree().create_timer(WAITS, false).timeout
	if not is_open():
		return
	if typed == code:
		step_back()
		solved.emit(code)
		return
	Sounds.on(_player, "no_entry", -4.0)
	Settings.buzz(80)
	LooseThings.it.heard(_player.global_position, BUZZ_LOUD)
	typed = ""
	_checks = false
	_show()
