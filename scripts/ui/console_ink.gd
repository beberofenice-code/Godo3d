class_name ConsoleInk
extends RefCounted
## Colors, type and the few shapes that everything on the security console is drawn with, sheet UI 06B.

const FRAME := Color("090c10")
const HOUSING := Color("141a22")
const EDGE := Color("34414e")
const QUIET := Color("7a8896")
const INK := Color("eef3f8")
const PHOSPHOR := Color("52d18c")
const LIT := Color("a6ffd0")
const WARNING := Color("d99b38")
const OVERLOAD := Color("d93829")
const ALARM := Color("ff8f80")

const BOLD := preload("res://assets/menu/fonts/barlow_condensed_700.woff2")
const PLAIN := preload("res://assets/menu/fonts/barlow_condensed_600.woff2")
const TYPED := preload("res://assets/menu/fonts/jetbrains_mono_700.ttf")
const SMALLEST := 15


static func plate(on: CanvasItem, at: Rect2, fill: Color, edge: Color, width := 1) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(5)
	on.draw_style_box(box, at)


## One line, `at` is its left end on the baseline. It shrinks to fit into `room`. Returns how wide it is.
static func write(on: CanvasItem, text: String, at: Vector2, font: Font, size: int, color: Color, room := INF, align := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	while width > room and size > SMALLEST:
		size -= 1
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var left := at.x
	if room < INF:
		if align == HORIZONTAL_ALIGNMENT_CENTER:
			left += (room - width) / 2.0
		elif align == HORIZONTAL_ALIGNMENT_RIGHT:
			left += room - width
	on.draw_string(font, Vector2(left, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return width


static func lamp(on: CanvasItem, at: Vector2, color: Color, glows: bool) -> void:
	if glows:
		on.draw_circle(at, 9.0, Color(color, 0.25), true, -1.0, true)
	on.draw_circle(at, 5.0, color, true, -1.0, true)


## A row of blocks, the first `full` of them lit.
static func blocks(on: CanvasItem, at: Rect2, count: int, full: int, color: Callable) -> void:
	var gap := 3.0
	var width := (at.size.x - gap * (count - 1)) / count
	for i in count:
		on.draw_rect(Rect2(at.position + Vector2(i * (width + gap), 0), Vector2(width, at.size.y)), color.call(i) if i < full else Color("252f3a"))
