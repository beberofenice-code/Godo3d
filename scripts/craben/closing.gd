class_name CrabenClosing
extends CanvasLayer
## The end of Craben: the road through the night, and the doors of Waipu Hospital, where Harry leaves the man without a name.
## That is where the first map begins. Then back to the main menu.

const ROAD := preload("res://assets/craben/closing_road.jpg")
const DOORS := preload("res://assets/craben/closing_waipu.jpg")
const FONT := preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
const MENU := "res://scenes/ui/main_menu.tscn"

## A picture that begins with this line, the line, and how long it stays, in s.
const LINES := [
	[ROAD, "Craben Hospital comes down behind him. Nobody follows.", 4.6],
	[null, "The man on the stretcher has no name on his card.\nHe has not slept for four weeks.", 5.0],
	[null, "Harry: \"Hold on. There is another hospital, on the other side of the hill.\"", 5.0],
	[null, "Police on the road. Who would believe any of this?", 4.4],
	[DOORS, "So he lays him before the doors, rings, and drives off.", 5.0],
	[null, "WAIPU HOSPITAL\nFriday, October 14, 1988", 5.0],
	[null, "They call him case 14.", 4.2],
	[null, "Harry never knew what he had brought.", 5.2],
]
const FADES := 0.9

var over := false
var line := ""

var _picture := TextureRect.new()
var _text := Label.new()
var _title := Label.new()
var _black := ColorRect.new()
var _engine := AudioStreamPlayer.new()
var _can_leave := false


func _init() -> void:
	name = "Closing"
	layer = 60


func _ready() -> void:
	_black.color = Color.BLACK
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.modulate.a = 0.0
	_text.add_theme_font_override("font", FONT)
	_text.add_theme_font_size_override("font_size", 34)
	_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_text.add_theme_constant_override("outline_size", 12)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_override("font", FONT)
	_title.add_theme_font_size_override("font_size", 64)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.text = "CRABEN HOSPITAL\nTHE ORIGIN"
	_title.modulate = Color("d93829")
	_title.modulate.a = 0.0
	for one: Control in [_black, _picture, _text, _title]:
		add_child(one)
		one.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.offset_left = 120.0
	_text.offset_right = -120.0
	_text.offset_bottom = -54.0
	_black.modulate.a = 0.0
	var hum: AudioStreamWAV = preload("res://assets/sounds/engine_loop.wav").duplicate()
	hum.loop_mode = AudioStreamWAV.LOOP_FORWARD
	hum.loop_end = int(hum.get_length() * hum.mix_rate)
	_engine.stream = hum
	_engine.volume_db = -14.0
	_engine.bus = &"SFX"
	add_child(_engine)


func play(player: Player) -> void:
	Progress.finish(Craben.MAP_ID)
	player.hud.show_working(true)
	Sounds.on(player, "engine_start")
	await create_tween().tween_property(_black, "modulate:a", 1.0, FADES).finished
	Sounds.on(player, "house_falls", 0.0)
	player.hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().create_timer(2.4).timeout
	_engine.play()
	var move: Tween
	for part: Array in LINES:
		if part[0]:
			await _fade(_picture, 0.0, 0.5)
			_picture.texture = part[0]
			_picture.pivot_offset = _picture.size / 2.0
			_picture.scale = Vector2.ONE
			if move:
				move.kill()
			move = create_tween()
			move.tween_property(_picture, "scale", Vector2.ONE * 1.13, 20.0)
			if part[0] == DOORS:
				create_tween().tween_property(_engine, "volume_db", -50.0, 3.0)
			_fade(_picture, 1.0, 1.2)
		line = part[1]
		_text.text = line
		_text.modulate.a = 0.0
		await _fade(_text, 1.0, 0.5)
		await get_tree().create_timer(part[2]).timeout
		await _fade(_text, 0.0, 0.4)
	_picture.hide()
	_engine.stop()
	Sounds.on(player, "cut_to_black")
	Settings.buzz(400)
	over = true
	await get_tree().create_timer(1.6).timeout
	Music.end()
	_can_leave = true
	await _fade(_title, 1.0, 1.4)
	await get_tree().create_timer(9.0).timeout
	_leave()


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
