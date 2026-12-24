class_name ShiftReport
extends CanvasLayer
## The end of a quarantine shift: cut to black, who got out, by which way, and how long it took. Then the main menu.

const MENU := "res://scenes/ui/main_menu.tscn"
const BOLD := preload("res://assets/menu/fonts/barlow_condensed_700.woff2")
const MONO := preload("res://assets/menu/fonts/jetbrains_mono_400.ttf")
const FADES := 1.4
const STAYS := 2.5
const LEAVES_AFTER := 25.0

var lines: Array[Label] = []

var _can_leave := false
var _rows := VBoxContainer.new()


func _init() -> void:
	layer = 60


func play(player: Player, number: int, way: String, seconds: int) -> void:
	player.frozen = true
	player.velocity = Vector3.ZERO
	var team := [[GameSession.character_id(), not player.is_down()]]
	for mate in Team.others():
		team.append([mate.character.character_id, not mate.is_down()])
	if Network.in_match() and not Network.it.is_host():
		# The host goes a little later, or the others would not hear of the end.
		Network.it.leave.call_deferred()
	var black := ColorRect.new()
	black.color = Color(0.02, 0.025, 0.03, 0.0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_rows.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rows.alignment = BoxContainer.ALIGNMENT_CENTER
	_rows.add_theme_constant_override("separation", 10)
	_rows.modulate.a = 0.0
	add_child(_rows)
	_line("QUARANTINE SHIFT %d" % number, MONO, 24, Color("d99b38"))
	_line("YOU ARE OUT" if team.all(func(one: Array) -> bool: return one[1]) else "NOT ALL OF YOU ARE OUT", BOLD, 84, Color("eef3f8"))
	_line("EXIT %s  ·  %d:%02d" % [way, seconds / 60, seconds % 60], MONO, 24, Color("9fb0bf"))
	for one: Array in team:
		_line("%s  ·  %s" % [String(one[0]).to_upper(), "OUT" if one[1] else "LEFT BEHIND"], MONO, 28, Color("4ca67a") if one[1] else Color("d93829"))
	Music.end()
	var tween := create_tween()
	tween.tween_property(black, "color:a", 1.0, FADES)
	tween.tween_property(_rows, "modulate:a", 1.0, 0.6)
	tween.tween_interval(STAYS)
	await tween.finished
	player.hud.show_working(true)
	if Network.in_match():
		Network.it.leave()
	_line("TAP TO GO ON", MONO, 20, Color("6b7f92"))
	_can_leave = true
	await get_tree().create_timer(LEAVES_AFTER).timeout
	_leave()


func _line(text: String, font: Font, size: int, color: Color) -> void:
	var one := Label.new()
	one.text = text
	one.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	one.add_theme_font_override("font", font)
	one.add_theme_font_size_override("font_size", size)
	one.add_theme_color_override("font_color", color)
	_rows.add_child(one)
	lines.append(one)


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if event.is_pressed() and not event.is_echo():
		_leave()


func _leave() -> void:
	if not _can_leave:
		return
	_can_leave = false
	get_tree().change_scene_to_file(MENU)
