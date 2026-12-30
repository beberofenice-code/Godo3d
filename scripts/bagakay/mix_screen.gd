class_name MixScreen
extends WorkScreen
## Mission 19, on the nurse's table. First the amount: three glasses that hold 8, 5 and 3 parts and have no lines on them. He
## pours from one into another until the middle one holds 4. Then the heat: he opens the gas as long as he holds the button,
## and keeps the needle in the green.

signal solved

const HOLDS: Array[int] = [8, 5, 3]
const START: Array[int] = [8, 0, 0]
const WANTED := 4
const MIDDLE := 1
const AMOUNT := "Get 4 parts into the middle glass"
const HEAT := "Keep the needle in the green"
## The needle, 0 to 1: how fast it climbs and falls, in 1/s, and between where it is right.
const CLIMBS := 0.62
const FALLS := 0.50
const GREEN := Vector2(0.52, 0.76)
## So long in the green, in s. Outside it is lost again, slower.
const TAKES := 7.0
const LOSES := 0.35
const SHOWS_FOR := 1.2

enum Step { AMOUNT, HEAT, DONE }

var step := Step.AMOUNT
var parts: Array[int] = []
var held := -1
var pours := 0
var heat := 0.0
var done := 0.0
var is_open_gas := false

var table := Table.new()
var says := Label.new()
var again := Button.new()
var _speed := 0.0
var _until_solved := 0.0


class Table extends Control:
	const WIDE: Array[float] = [170.0, 140.0, 112.0]
	const PART := 40.0
	const FLOOR := 400.0
	const AT: Array[float] = [135.0, 365.0, 565.0]
	const GLASS := Color("c5dbe2")
	const INK := Color("0c1014")

	var screen: MixScreen
	var _bold: Font = preload("res://assets/menu/fonts/barlow_condensed_700.woff2")

	func _init() -> void:
		custom_minimum_size = Vector2(680, 470)

	func rect_of(i: int) -> Rect2:
		var high := HOLDS[i] * PART + 16.0
		return Rect2(AT[i] - WIDE[i] / 2.0, FLOOR - high - (18.0 if screen.held == i else 0.0), WIDE[i], high)

	func gas_button() -> Rect2:
		return Rect2(210, 330, 260, 110)

	func _gui_input(event: InputEvent) -> void:
		if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
			return
		accept_event()
		if screen.step == Step.HEAT:
			screen.is_open_gas = event.pressed and gas_button().grow(24).has_point(event.position)
			queue_redraw()
			return
		if not event.pressed:
			return
		for i in HOLDS.size():
			# The whole column is the glass: a finger is broad.
			if absf(event.position.x - AT[i]) < WIDE[i] / 2.0 + 22.0:
				screen.tap(i)
				return

	func _draw() -> void:
		if screen.step == Step.AMOUNT:
			_glasses()
		else:
			_heat()

	func _text(at: Vector2, text: String, large: int, color: Color) -> void:
		draw_string(_bold, at - Vector2(200, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 400, large, color)

	func _glasses() -> void:
		draw_line(Vector2(20, FLOOR + 4), Vector2(660, FLOOR + 4), Color("6d7880"), 6.0)
		for i in HOLDS.size():
			var r := rect_of(i)
			var full: float = screen.parts[i] * PART
			if full > 0.0:
				var wet := Rect2(r.position.x + 6, r.end.y - full - 6, r.size.x - 12, full)
				draw_rect(wet, Color("6b3fa0"))
				draw_rect(Rect2(wet.position, Vector2(wet.size.x, 7)), Color("a57fd6"))
			var edge := Color("e2a33a") if screen.held == i else GLASS
			draw_polyline(PackedVector2Array([r.position, Vector2(r.position.x, r.end.y), r.end, Vector2(r.end.x, r.position.y)]), edge, 7.0, true)
			draw_line(r.position + Vector2(14, 14), Vector2(r.position.x + 14, r.end.y - 18), Color(1, 1, 1, 0.22), 6.0, true)
			_text(Vector2(AT[i], FLOOR + 50), "%d / %d" % [screen.parts[i], HOLDS[i]], 40, Color("9ede7a") if i == MIDDLE and screen.parts[i] == WANTED else Color.WHITE)

	func _heat() -> void:
		var middle := Vector2(340, 280)
		var far := 215.0
		draw_arc(middle, far, PI, TAU, 60, Color("2a3640"), 40.0, true)
		draw_arc(middle, far, PI, PI + PI * GREEN.x, 30, Color("4c7fa6"), 28.0, true)
		draw_arc(middle, far, PI + PI * GREEN.x, PI + PI * GREEN.y, 24, Color("5fae4e"), 40.0, true)
		draw_arc(middle, far, PI + PI * GREEN.y, TAU, 24, Color("b3372a"), 28.0, true)
		var a := PI + PI * screen.heat
		var way := Vector2(cos(a), sin(a))
		var side := way.orthogonal() * 9.0
		draw_colored_polygon(PackedVector2Array([middle + side, middle + way * (far + 12.0), middle - side]), Color.WHITE)
		draw_circle(middle, 17.0, Color.WHITE, true, -1.0, true)
		# How far it is.
		var bar := Rect2(140, 306, 400, 14)
		draw_rect(bar, Color("2a3640"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * screen.done, bar.size.y)), Color("a57fd6"))
		var r := gas_button()
		draw_rect(r, Color("e2a33a") if screen.is_open_gas else Color("3a2a12"))
		draw_rect(r, Color("e2a33a"), false, 4.0)
		_text(r.get_center() + Vector2(0, 16), "HOLD: GAS", 46, INK if screen.is_open_gas else Color("f3cf8e"))


func _ready() -> void:
	super()
	parts.assign(START)
	table.screen = self
	%Step.text = "NURSE'S TABLE"
	%Goal.text = AMOUNT
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	%Work.add_child(row)
	table.name = "Table"
	table.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(table)
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 26)
	row.add_child(side)
	says.name = "Says"
	says.custom_minimum_size.x = 300
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.add_theme_font_size_override("font_size", 25)
	side.add_child(says)
	again.name = "Again"
	again.text = "START OVER"
	again.focus_mode = Control.FOCUS_NONE
	again.custom_minimum_size = Vector2(230, 76)
	again.add_theme_font_size_override("font_size", 28)
	again.pressed.connect(start_over)
	side.add_child(again)
	set_process(false)


func open(player: Player, place: Vector3) -> void:
	held = -1
	is_open_gas = false
	_say()
	_begin(player, place)
	table.queue_redraw()
	set_process(true)


func step_back() -> void:
	is_open_gas = false
	set_process(false)
	super()


func _say() -> void:
	again.visible = step == Step.AMOUNT
	%Goal.text = AMOUNT if step == Step.AMOUNT else HEAT
	match step:
		Step.AMOUNT:
			says.text = "The nurse: \"Four parts, no more. My glasses hold 8, 5 and 3.\"\n\nTap one glass, then another, to pour."
		Step.HEAT:
			says.text = "The nurse: \"Now warm it. Slowly!\"\n\nHold the button for gas, let go to cool."
		Step.DONE:
			says.text = "The nurse: \"It turns clear! Do you see that?\""


func start_over() -> void:
	if step != Step.AMOUNT or not is_open():
		return
	parts.assign(START)
	held = -1
	Sounds.on(_player, "splash", -14.0)
	table.queue_redraw()


func tap(i: int) -> void:
	if step != Step.AMOUNT or not is_open():
		return
	if held == i:
		held = -1
	elif held < 0:
		if parts[i] > 0:
			held = i
			Sounds.on(_player, "blade_clink", -14.0)
	else:
		pour(held, i)
		held = -1
	table.queue_redraw()


func pour(from: int, to: int) -> void:
	var much := mini(parts[from], HOLDS[to] - parts[to])
	if much == 0:
		return
	parts[from] -= much
	parts[to] += much
	pours += 1
	Sounds.on(_player, "splash", -14.0)
	if parts[MIDDLE] == WANTED:
		step = Step.HEAT
		Settings.buzz(40)
		Sounds.on(_player, "match", -4.0)
		_say()


func _process(delta: float) -> void:
	if step == Step.HEAT:
		_speed = lerpf(_speed, CLIMBS if is_open_gas else -FALLS, 1.0 - exp(-3.2 * delta))
		heat = clampf(heat + _speed * delta, 0.0, 1.0)
		if heat in [0.0, 1.0]:
			_speed = 0.0
		var is_right := heat > GREEN.x and heat < GREEN.y
		done = clampf(done + (delta / TAKES if is_right else -delta / TAKES * LOSES), 0.0, 1.0)
		table.queue_redraw()
		if done >= 1.0:
			step = Step.DONE
			is_open_gas = false
			_until_solved = SHOWS_FOR
			Settings.buzz(60)
			_say()
	elif step == Step.DONE:
		_until_solved -= delta
		if _until_solved <= 0.0:
			step_back()
			solved.emit()
