class_name WiresScreen
extends WorkScreen
## The box of the generator, mission 8: five wires on the left, five sockets on the right, and a note that says which goes
## where. He draws a wire over with his finger, or taps the wire and then the socket.

signal solved

const NOTE := "IF IT STOPS AGAIN:\n\nBLACK goes last.\nRED sits right above\nBLACK.\nYELLOW is higher\nthan BLUE.\nWHITE is between\nthose two."
const GOAL := "Join the wires and start the generator"
## The wires from above, and what belongs into the sockets from above.
const WIRES: Array[String] = ["RED", "WHITE", "BLACK", "YELLOW", "BLUE"]
const RIGHT: Array[String] = ["YELLOW", "WHITE", "BLUE", "RED", "BLACK"]
const COLORS := {"RED": Color("d2362a"), "WHITE": Color("e6e4dc"), "BLACK": Color("16161a"), "YELLOW": Color("e8c02e"), "BLUE": Color("2f74cf")}
const BUZZ_LOUD := 16.0

## For every wire its socket, or -1.
var joined: Array[int] = []
var held := -1

var board := Board.new()
var says := Label.new()
var start := Button.new()


class Board extends Control:
	const SIZE := Vector2(660, 500)
	const LEFT := 150.0
	const ACROSS := 545.0
	const TOP := 62.0
	const EACH := 94.0
	const NEAR := 46.0

	var screen: WiresScreen
	var finger := Vector2.ZERO
	var _font: Font = preload("res://assets/menu/fonts/barlow_condensed_700.woff2")

	func _init() -> void:
		custom_minimum_size = SIZE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	static func wire_at(i: int) -> Vector2:
		return Vector2(LEFT, TOP + EACH * i)

	static func socket_at(i: int) -> Vector2:
		return Vector2(ACROSS, TOP + EACH * i)

	## Which row, or -1. The whole width beside it counts too.
	static func row(at: Vector2, is_right: bool) -> int:
		if is_right and at.x < ACROSS - 90.0 or not is_right and at.x > LEFT + 90.0:
			return -1
		var i := roundi((at.y - TOP) / EACH)
		return i if i >= 0 and i < 5 and absf(at.y - TOP - EACH * i) < NEAR else -1

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			finger = event.position
			if screen.held >= 0:
				queue_redraw()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			finger = event.position
			accept_event()
			if event.pressed:
				var wire := row(finger, false)
				var socket := row(finger, true)
				if wire >= 0:
					screen.hold(wire)
				elif socket >= 0 and screen.held >= 0:
					screen.join(socket)
				elif socket >= 0 and socket in screen.joined:
					screen.hold(screen.joined.find(socket))
			elif screen.held >= 0 and row(finger, true) >= 0:
				screen.join(row(finger, true))
			queue_redraw()

	func _draw() -> void:
		draw_style_box(_metal(), Rect2(Vector2.ZERO, size))
		for i in 5:
			var name := WIRES[i]
			var at := wire_at(i)
			draw_string(_font, at + Vector2(-134, 10), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("eef3f8"))
			_wire(Vector2(LEFT - 46, at.y), at, COLORS[name])
			draw_circle(at, 13, Color("c98b4a"))
			if screen.held == i:
				draw_arc(at, 27, 0, TAU, 28, Color("ffd77a"), 4.0, true)
		for i in 5:
			var at := socket_at(i)
			draw_circle(at, 30, Color("10161c"))
			draw_arc(at, 30, 0, TAU, 28, Color("8b98a4"), 4.0, true)
			draw_circle(at, 11, Color("6b7680"))
			draw_string(_font, at + Vector2(52, 12), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("c8d2dc"))
		for i in 5:
			if screen.joined[i] >= 0:
				_hang(wire_at(i), socket_at(screen.joined[i]), COLORS[WIRES[i]])
		if screen.held >= 0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_hang(wire_at(screen.held), finger, COLORS[WIRES[screen.held]])

	func _metal() -> StyleBoxFlat:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("36414a")
		box.border_color = Color("1c242b")
		box.set_border_width_all(6)
		box.set_corner_radius_all(6)
		return box

	func _wire(from: Vector2, to: Vector2, color: Color) -> void:
		draw_line(from, to, Color("0a0d10"), 18.0)
		draw_line(from, to, color, 12.0)

	func _hang(from: Vector2, to: Vector2, color: Color) -> void:
		var way := PackedVector2Array()
		for i in 19:
			var t := i / 18.0
			way.append(from.lerp(to, t * t * (3.0 - 2.0 * t) if absf(from.y - to.y) < 1.0 else t) + Vector2(0, sin(t * PI) * 26.0))
			way[i].x = lerpf(from.x, to.x, t)
		draw_polyline(way, Color("0a0d10") if color.v > 0.2 else Color("7c8894"), 18.0, true)
		draw_polyline(way, color, 12.0, true)
		draw_circle(to, 12, Color("c98b4a"))


func _ready() -> void:
	super()
	joined.assign([-1, -1, -1, -1, -1])
	board.screen = self
	%Goal.text = GOAL
	%Step.text = "GENERATOR"
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	%Work.add_child(row)
	board.name = "Board"
	row.add_child(board)
	var side := VBoxContainer.new()
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.add_theme_constant_override("separation", 14)
	row.add_child(side)
	var note := Label.new()
	note.text = NOTE
	note.custom_minimum_size = Vector2(330, 0)
	note.add_theme_font_size_override("font_size", 25)
	note.add_theme_color_override("font_color", Color("23180f"))
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color("e4d9a8")
	sheet.set_content_margin_all(20)
	note.add_theme_stylebox_override("normal", sheet)
	side.add_child(note)
	says.name = "Says"
	says.custom_minimum_size = Vector2(330, 34)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	says.add_theme_font_size_override("font_size", 23)
	says.add_theme_color_override("font_color", Color("ffb7a6"))
	side.add_child(says)
	start.name = "Start"
	start.text = "START"
	start.focus_mode = Control.FOCUS_NONE
	start.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	start.custom_minimum_size = Vector2(330, 88)
	start.theme_type_variation = &"SideButton"
	start.alignment = HORIZONTAL_ALIGNMENT_CENTER
	start.add_theme_font_size_override("font_size", 38)
	start.add_theme_color_override("font_color", Color("eef3f8"))
	start.pressed.connect(turn_on)
	side.add_child(start)


## What he has joined stays, if he steps back.
func open(player: Player, place: Vector3) -> void:
	held = -1
	says.text = ""
	board.queue_redraw()
	_begin(player, place)


func hold(wire: int) -> void:
	held = wire
	joined[wire] = -1
	says.text = ""
	Sounds.on(_player, "lamp_click", -8.0)
	board.queue_redraw()


func join(socket: int) -> void:
	var was := joined.find(socket)
	if was >= 0:
		joined[was] = -1
	joined[held] = socket
	held = -1
	Sounds.on(_player, "keypad", -5.0)
	board.queue_redraw()


func right() -> int:
	var many := 0
	for i in 5:
		many += int(joined[i] >= 0 and RIGHT[joined[i]] == WIRES[i])
	return many


func turn_on() -> void:
	if not is_open():
		return
	if -1 in joined:
		says.text = "One wire hangs loose." if joined.count(-1) == 1 else "%d wires hang loose." % joined.count(-1)
		Sounds.on(_player, "lever", -6.0)
		return
	if right() == 5:
		Sounds.on(_player, "lever", -2.0)
		step_back()
		solved.emit()
		return
	says.text = "It sparks. %s right." % ("None is" if right() == 0 else "One is" if right() == 1 else "%d are" % right())
	Sounds.on(_player, "breaker", -2.0)
	Settings.buzz(80)
	LooseThings.it.heard(_player.global_position, BUZZ_LOUD)
