class_name PageScreen
extends WorkScreen
## The nurse's page, mission 13, torn into six. He taps two pieces and they change places, or draws one onto another.

signal solved

const GOAL := "Put the page together"
const START: Array[int] = [4, 2, 3, 5, 0, 1]
const SHOWS_FOR := 1.1

## Which piece lies in which place, from the left, the upper row first.
var pieces: Array[int] = []
var held := -1
var is_whole := false

var page := Page.new()
var says := Label.new()
var _until_solved := 0.0


## All of it, once for every piece.
class Sheet extends Control:
	const INK := Color("22303c")
	const RED := Color("9c2c22")

	var screen: PageScreen
	var place := 0
	var _bold: Font = preload("res://assets/menu/fonts/barlow_condensed_700.woff2")
	var _thin: Font = preload("res://assets/menu/fonts/barlow_condensed_500.woff2")

	func _draw() -> void:
		var its := screen.pieces[place]
		var from := Vector2(its % Page.ACROSS, its / Page.ACROSS) * Page.PIECE
		draw_rect(Rect2(Vector2.ZERO, size), Color("e6ddb8") if its % 2 else Color("e2d8b0"))
		draw_set_transform(-from)
		_all_of_it()
		draw_set_transform(Vector2.ZERO)
		if not screen.is_whole:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-2), Color("8d7f55"), false, 3.0)
		if screen.held == place:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-4), Color("d23a28"), false, 8.0)

	func _middle(at: Vector2, text: String, large: int, color := INK, font: Font = null) -> void:
		draw_string(font if font else _bold, at - Vector2(300, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 600, large, color)

	func _all_of_it() -> void:
		var w := Page.PIECE.x
		draw_string(_bold, Vector2(26, 62), "AGAINST THE BLACK", HORIZONTAL_ALIGNMENT_CENTER, w * 3 - 52, 64, RED)
		draw_line(Vector2(30, 82), Vector2(w * 3 - 30, 82), INK, 4.0, true)
		for i in 3:
			var x := w * (i + 0.5)
			_middle(Vector2(x - w * 0.34, 128), "%d" % (i + 1), 38, RED)
			if i < 2:
				# From one column into the next.
				var from := Vector2(w * (i + 1) - 42, 172)
				draw_line(from, from + Vector2(84, 0), INK, 6.0, true)
				for s: float in [-1.0, 1.0]:
					draw_line(from + Vector2(84, 0), from + Vector2(64, 13 * s), INK, 6.0, true)
		_bottle(Vector2(w * 0.5, 168))
		_splinter(Vector2(w * 1.5, 168))
		_drop(Vector2(w * 2.5, 168))
		for one: Array in [[0.5, "SOMETHING COLD", "2 bottles, on ice"], [1.5, "SOMETHING BLACK", "1 splinter, no more"], [2.5, "SOMEBODY'S BLOOD", "who was near, and well"]]:
			_middle(Vector2(w * one[0], 268), one[1], 32)
			_middle(Vector2(w * one[0], 302), one[2], 27, INK, _thin)
		draw_line(Vector2(30, 326), Vector2(w * 3 - 30, 326), INK, 3.0, true)
		draw_string(_bold, Vector2(26, 372), "IT RUNS FROM THE LIGHT, BUT IT COMES BACK", HORIZONTAL_ALIGNMENT_CENTER, w * 3 - 52, 38, RED)
		draw_string(_thin, Vector2(26, 412), "This way the blood learns to do it alone, in the dark.", HORIZONTAL_ALIGNMENT_CENTER, w * 3 - 52, 31, INK)

	func _bottle(at: Vector2) -> void:
		var edge := PackedVector2Array([Vector2(-10, -52), Vector2(10, -52), Vector2(10, -30), Vector2(24, -16), Vector2(24, 46), Vector2(-24, 46), Vector2(-24, -16), Vector2(-10, -30), Vector2(-10, -52)])
		for i in edge.size():
			edge[i] += at
		draw_rect(Rect2(at + Vector2(-22, 6), Vector2(44, 38)), Color("7fb0c8"))
		draw_polyline(edge, INK, 5.0, true)
		draw_line(at + Vector2(-14, -56), at + Vector2(14, -56), INK, 8.0, true)

	func _splinter(at: Vector2) -> void:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-8, 48), at + Vector2(-22, -10), at + Vector2(6, -56), at + Vector2(20, 4)]), Color("17131b"))
		draw_line(at + Vector2(6, -50), at + Vector2(0, 40), Color("6f6480"), 3.0, true)

	func _drop(at: Vector2) -> void:
		draw_circle(at + Vector2(0, 16), 30.0, RED, true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-27, 4), at + Vector2(0, -54), at + Vector2(27, 4)]), RED)


class Page extends Control:
	const PIECE := Vector2(270, 222)
	const ACROSS := 3
	const GAP := 8.0

	var screen: PageScreen
	var sheets: Array[Sheet] = []
	var gap := GAP

	func _init() -> void:
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		custom_minimum_size = Vector2(PIECE.x * ACROSS + GAP * 2, PIECE.y * 2 + GAP)

	func corner(place: int) -> Vector2:
		var way := Vector2(place % ACROSS, place / ACROSS)
		return way * (PIECE + Vector2.ONE * gap) + Vector2(GAP - gap, (GAP - gap) / 2.0)

	func middle(place: int) -> Vector2:
		return corner(place) + PIECE / 2.0

	func fill() -> void:
		for i in ACROSS * 2:
			var one := Sheet.new()
			one.screen = screen
			one.place = i
			one.size = PIECE
			one.clip_contents = true
			one.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(one)
			sheets.append(one)
		lay()

	func lay() -> void:
		for i in sheets.size():
			sheets[i].position = corner(i)
			sheets[i].queue_redraw()

	func place_at(at: Vector2) -> int:
		for i in sheets.size():
			if Rect2(corner(i), PIECE).grow(gap / 2.0).has_point(at):
				return i
		return -1

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			var here := place_at(event.position)
			if here < 0:
				return
			if event.pressed:
				screen.tap(here)
			elif screen.held >= 0 and here != screen.held:
				screen.tap(here)


func _ready() -> void:
	super()
	pieces.assign(START)
	page.screen = self
	%Goal.text = GOAL
	%Step.text = "HEALTH CENTER"
	var rows := VBoxContainer.new()
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation", 8)
	%Work.add_child(rows)
	page.name = "Page"
	page.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.add_child(page)
	page.fill()
	says.name = "Says"
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	says.add_theme_font_size_override("font_size", 24)
	rows.add_child(says)
	set_process(false)


func open(player: Player, place: Vector3, whole: bool) -> void:
	held = -1
	if whole:
		pieces.assign(range(6))
		is_whole = true
		page.gap = 0.0
	says.text = "The nurse's hand. She had been working on it for years." if is_whole else "Tap one piece, then another. They change places."
	page.lay()
	_begin(player, place)
	Sounds.on(player, "paper")


func tap(place: int) -> void:
	if is_whole or not is_open():
		return
	if held < 0:
		held = place
		Sounds.on(_player, "lamp_click", -10.0)
	elif held == place:
		held = -1
	else:
		var was := pieces[held]
		pieces[held] = pieces[place]
		pieces[place] = was
		held = -1
		Sounds.on(_player, "paper", -3.0)
		if right() == 6:
			_whole()
	page.lay()


func right() -> int:
	var many := 0
	for i in 6:
		many += int(pieces[i] == i)
	return many


func _whole() -> void:
	is_whole = true
	page.gap = 0.0
	says.text = "All of it is there."
	_until_solved = SHOWS_FOR
	set_process(true)
	Settings.buzz(40)


## He has a moment to read it, and may go on reading: the page stays until he steps back.
func _process(delta: float) -> void:
	_until_solved -= delta
	if _until_solved <= 0.0:
		set_process(false)
		solved.emit()
