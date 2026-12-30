class_name BagakayClosing
extends CanvasLayer
## The end of Bagakay: it rings at the door of the church, and everything goes black. Then back to the main menu.

const FONT := preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
const MENU := "res://scenes/ui/main_menu.tscn"
const HOST_GOES_AFTER := 3.0
const TITLE := "THE END"
const LAST := "Nobody in Bagakay ever found the doorbell."

var over := false

var _title := Label.new()
var _last := Label.new()
var _black := ColorRect.new()
var _can_leave := false


func _init() -> void:
	name = "Closing"
	layer = 60


func _ready() -> void:
	_black.color = Color.BLACK
	for one: Array in [[_title, TITLE, 84, Color("d93829"), 0.0], [_last, LAST, 34, Color("c9d2d8"), 0.24]]:
		var label: Label = one[0]
		label.text = one[1]
		label.add_theme_font_override("font", FONT)
		label.add_theme_font_size_override("font_size", one[2])
		label.modulate = one[3]
		label.modulate.a = 0.0
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for one: Control in [_black, _title, _last]:
		add_child(one)
		one.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_last.offset_top = 170.0


func play(player: Player) -> void:
	Progress.finish(Bagakay.MAP_ID)
	if Team.it and Team.it.is_over:
		# With friends, see scripts/bagakay/ride.gd. His own save stays.
		_leave_match()
	else:
		SaveGame.erase()
	player.hud.show_working(true)
	player.hud.hide()
	Music.fade_out()
	Sounds.on(player, "cut_to_black")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	over = true
	Settings.buzz(400)
	await get_tree().create_timer(1.8).timeout
	Music.end()
	await _fade(_title, 1.4)
	_can_leave = true
	await _fade(_last, 1.4)
	await get_tree().create_timer(10.0).timeout
	_leave()


## The rest everybody sees on his own phone. The host goes last, or it would end the match for them before they know.
func _leave_match() -> void:
	if not Network.in_match():
		return
	if Network.it.is_host():
		# There is nothing left to go on with.
		SaveGame.erase_squad(Bagakay.MAP_ID)
		await get_tree().create_timer(HOST_GOES_AFTER).timeout
	else:
		await get_tree().process_frame
	if Network.in_match():
		Network.it.leave()


func _fade(what: CanvasItem, seconds: float) -> void:
	await create_tween().tween_property(what, "modulate:a", 1.0, seconds).finished


func _input(event: InputEvent) -> void:
	if _can_leave and (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey) and event.is_pressed():
		_leave()


func _leave() -> void:
	if not is_inside_tree() or not _can_leave:
		return
	_can_leave = false
	PauseMenu.forget()
	get_tree().change_scene_to_file(MENU)
