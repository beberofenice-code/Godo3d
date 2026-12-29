class_name CrabenClosing
extends CanvasLayer
## The end of Craben: the clip of the three years after it, ending_clip.gd, the title, and back to the main menu.

const FONT := preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
const CLIP := "res://scenes/clip/craben_ending.tscn"
const MENU := "res://scenes/ui/main_menu.tscn"

const FADES := 0.9
const HOST_GOES_AFTER := 3.0

var over := false
var clip: CrabenClip

var _title := Label.new()
var _black := ColorRect.new()
var _can_leave := false


func _init() -> void:
	name = "Closing"
	layer = 60


func _ready() -> void:
	_black.color = Color.BLACK
	_title.add_theme_font_override("font", FONT)
	_title.add_theme_font_size_override("font_size", 64)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.text = "CRABEN HOSPITAL\nTHE ORIGIN"
	_title.modulate = Color("d93829")
	_title.modulate.a = 0.0
	for one: Control in [_black, _title]:
		add_child(one)
		one.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.modulate.a = 0.0


func play(player: Player) -> void:
	Progress.finish(Craben.MAP_ID)
	if Network.in_match():
		Team.it.is_over = true
		if Network.it.is_host():
			# There is nothing left to go on with.
			SaveGame.erase_squad(Craben.MAP_ID)
		_leave_match()
	player.hud.show_working(true)
	Sounds.on(player, "engine_start")
	await create_tween().tween_property(_black, "modulate:a", 1.0, FADES).finished
	player.hud.hide()
	Music.fade_out()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	clip = (load(CLIP) as PackedScene).instantiate()
	get_parent().add_child(clip)
	await clip.get_ready()
	_black.hide()
	clip.play()
	await clip.finished
	_black.show()
	Settings.buzz(400)
	over = true
	await get_tree().create_timer(1.6).timeout
	Music.end()
	_can_leave = true
	await _fade(_title, 1.0, 1.4)
	await get_tree().create_timer(9.0).timeout
	_leave()


## The rest everybody sees on his own phone. The host goes last, or it would end the match for them before they know.
func _leave_match() -> void:
	if not Network.it.is_host():
		Network.it.leave.call_deferred()
		return
	await get_tree().create_timer(HOST_GOES_AFTER).timeout
	if Network.in_match():
		Network.it.leave()


func _fade(what: CanvasItem, to: float, seconds: float) -> void:
	await create_tween().tween_property(what, "modulate:a", to, seconds).finished


func _input(event: InputEvent) -> void:
	if _can_leave and (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey) and event.is_pressed():
		_leave()


func _leave() -> void:
	if not is_inside_tree() or not _can_leave:
		return
	_can_leave = false
	PauseMenu.forget()
	get_tree().change_scene_to_file(MENU)
