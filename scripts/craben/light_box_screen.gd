class_name LightBoxScreen
extends WorkScreen
## The light box of the X-ray booth, mission 3: three films of one doctor. Two taps change places. In the order of their
## times the light in him goes up: stomach, chest, head.

signal solved

const TIMES: Array[String] = ["08:10", "13:40", "19:05"]
## Where the light is on each, from the middle of the film, in parts of its height.
const LIGHTS: Array[Vector2] = [Vector2(0.03, 0.215), Vector2(0.0, -0.05), Vector2(0.0, -0.345)]
const FIRST: Array[int] = [2, 0, 1]
const WRONG := "It buzzes and goes out. Something is in the wrong place."
const SAYS := "Tap two films, and they change places."
## One after the other, in s.
const LIGHTS_UP := 0.55
const LOOKS_AT := 1.6
const BUZZ_LOUD := 14.0

## Which film hangs where.
var order: Array[int] = FIRST.duplicate()
var is_solved := false

var _picked := -1
var _films: Array[Film] = []
var _says := Label.new()
var _switch := Button.new()


## One of them, drawn: his bones, the light, and the time in the corner.
class Film extends Button:
	var which := 0
	var lit := 0.0
	var picked := false

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		flat = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		for style: String in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(style, StyleBoxEmpty.new())

	func _draw() -> void:
		var tall := minf(size.y - 12.0, (size.x - 12.0) * 1.22)
		var film := Rect2((size - Vector2(tall / 1.22, tall)) / 2.0, Vector2(tall / 1.22, tall))
		draw_rect(film, Color("0b131c").lerp(Color("35506a"), lit))
		var middle := film.get_center() + Vector2(0, tall * 0.02)
		var bone := Color("6f8799").lerp(Color("dcecf5"), lit)
		var dim := Color(bone, 0.55)
		# Skull, spine, ribs, collar bones, arms, hips.
		draw_circle(middle + Vector2(0, -0.345) * tall, 0.088 * tall, Color(bone, 0.75), true, -1.0, true)
		draw_rect(Rect2(middle + Vector2(-0.042, -0.285) * tall, Vector2(0.084, 0.050) * tall), Color(bone, 0.75))
		for i in 15:
			draw_rect(Rect2(middle + Vector2(-0.017, -0.225 + i * 0.034) * tall, Vector2(0.034, 0.024) * tall), bone)
		for side: float in [-1.0, 1.0]:
			draw_line(middle + Vector2(0.02 * side, -0.185) * tall, middle + Vector2(0.200 * side, -0.215) * tall, bone, 0.013 * tall, true)
			for i in 7:
				var wide := 0.105 + 0.045 * sin(PI * (i + 1.5) / 8.5)
				var from := -0.165 + i * 0.041
				var rib := PackedVector2Array()
				for k in 9:
					var way := k / 8.0 * PI * 0.62
					rib.append(middle + Vector2(side * (0.018 + wide * sin(way)), from + 0.050 * (1.0 - cos(way))) * tall)
				draw_polyline(rib, dim, 0.010 * tall, true)
			draw_line(middle + Vector2(0.215 * side, -0.200) * tall, middle + Vector2(0.255 * side, 0.080) * tall, dim, 0.026 * tall, true)
			draw_line(middle + Vector2(0.255 * side, 0.095) * tall, middle + Vector2(0.285 * side, 0.330) * tall, dim, 0.020 * tall, true)
			draw_arc(middle + Vector2(0.075 * side, 0.345) * tall, 0.062 * tall, 0.0, TAU, 24, bone, 0.020 * tall, true)
		var at := middle + LIGHTS[which] * tall
		var warm := 0.65 + 0.35 * lit
		for i in 14:
			draw_circle(at, (0.115 - 0.0075 * i) * tall, Color(1.0, 0.50 + 0.03 * i, 0.12 + 0.045 * i, 0.10 * warm), true, -1.0, true)
		draw_circle(at, 0.018 * tall, Color(1.0, 0.95, 0.80, warm), true, -1.0, true)
		var font := preload("res://assets/menu/fonts/jetbrains_mono_400.ttf")
		draw_rect(Rect2(film.position + Vector2(8, 8), Vector2(74, 30)), Color("dfe6ea"))
		draw_string(font, film.position + Vector2(8, 30), TIMES[which], HORIZONTAL_ALIGNMENT_CENTER, 74, 20, Color("18222c"))
		draw_rect(film, Color("ffd27a") if picked else Color("5b6a78"), false, 5.0 if picked else 2.0)


func _ready() -> void:
	super()
	%Goal.text = "Hang the films in order"
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 10)
	var margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_child(lines)
	%Work.add_child(margin)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	lines.add_child(row)
	for i in 3:
		var film := Film.new()
		film.name = "Film%d" % (i + 1)
		film.pressed.connect(_on_film.bind(i))
		row.add_child(film)
		_films.append(film)
	var below := HBoxContainer.new()
	below.add_theme_constant_override("separation", 16)
	lines.add_child(below)
	_says.theme_type_variation = &"Body"
	_says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	below.add_child(_says)
	_switch.name = "Switch"
	_switch.text = "SWITCH THE BOX ON"
	_switch.theme_type_variation = &"MainButton"
	_switch.focus_mode = Control.FOCUS_NONE
	_switch.custom_minimum_size = Vector2(360, 86)
	_switch.pressed.connect(_on_switch)
	below.add_child(_switch)
	_show()


func open(player: Player, place: Vector3) -> void:
	_picked = -1
	_says.text = SAYS
	_show()
	_begin(player, place)


func _show() -> void:
	for i in 3:
		_films[i].which = order[i]
		_films[i].picked = i == _picked
		_films[i].queue_redraw()


func _on_film(i: int) -> void:
	if is_solved or not is_open():
		return
	Sounds.on(_player, "film", -4.0)
	if _picked == -1:
		_picked = i
	else:
		var before := order[i]
		order[i] = order[_picked]
		order[_picked] = before
		_picked = -1
	_show()


func _on_switch() -> void:
	if is_solved or not is_open():
		return
	_picked = -1
	_show()
	if order != [0, 1, 2]:
		_says.text = WRONG
		Sounds.on(_player, "no_entry", -4.0)
		Settings.buzz(80)
		LooseThings.it.heard(_player.global_position, BUZZ_LOUD)
		return
	is_solved = true
	_says.text = ""
	_switch.disabled = true
	Sounds.on(_player, "breaker", -6.0)
	var lights := create_tween()
	for film in _films:
		lights.tween_method(_light_up.bind(film), 0.0, 1.0, LIGHTS_UP)
	lights.tween_interval(LOOKS_AT)
	lights.tween_callback(_done)


func _light_up(how_much: float, film: Film) -> void:
	film.lit = how_much
	film.queue_redraw()


## Somebody may have thrown him down meanwhile. It is solved all the same.
func _done() -> void:
	step_back()
	solved.emit()


## From a save.
func put_right() -> void:
	is_solved = true
	order = [0, 1, 2]
