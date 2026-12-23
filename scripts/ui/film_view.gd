class_name FilmView
extends Control
## The lightbox of mission 04 from the front, with the films on it. A finger anywhere on it drags the chosen film.

signal dragged(by: Vector2i)
signal let_go

const PICTURE := preload("res://assets/textures/xray_puzzle.png")
const FONT := preload("res://assets/menu/fonts/jetbrains_mono_700.ttf")
const FILM := Vector2(320, 400)
## What the lightbox shows, in the units of the films.
const AREA := Vector2(434, 514)
const LIGHT := Color("b8e3ff")
const RED := Color("d93829")
const GREEN := Color("52d18c")
const DIGIT := Vector2(22, 38)
## Where the three digits begin on a film, and how far apart they are.
const DIGITS_AT := Vector2(158, 338)
const DIGITS_APART := 36.0

var _films: XrayFilms
var _grabbed := false
var _rest := Vector2.ZERO


func setup(films: XrayFilms) -> void:
	_films = films
	resized.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_grabbed = event.pressed
		_rest = Vector2.ZERO
		if not _grabbed:
			let_go.emit()
		accept_event()
	elif event is InputEventMouseMotion and _grabbed:
		_rest += event.relative / _zoom()
		var by := Vector2i(_rest)
		if by:
			_rest -= Vector2(by)
			dragged.emit(by)
		accept_event()


func _zoom() -> float:
	return minf(size.x / AREA.x, size.y / AREA.y)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0f13"))
	if _films == null:
		return
	var zoom := _zoom()
	draw_set_transform((size - AREA * zoom) / 2.0, 0.0, Vector2.ONE * zoom)
	draw_rect(Rect2(Vector2.ZERO, AREA), LIGHT.darkened(0.12))
	draw_rect(Rect2(Vector2(8, 8), AREA - Vector2(16, 16)), LIGHT)
	for film in XrayFilms.FILMS:
		if film != _films.chosen:
			_draw_film(film)
	# The chosen one on top.
	_draw_film(_films.chosen)
	# Scratched through, so no film dims them.
	for film in XrayFilms.FILMS:
		_draw_strokes(film)


func _corner(film: int) -> Vector2:
	return (AREA - FILM) / 2.0 + Vector2(_films.places[film])


func _draw_film(film: int) -> void:
	if not _films.is_there(film):
		return
	var at := _corner(film)
	draw_texture_rect_region(PICTURE, Rect2(at, FILM), Rect2(Vector2(FILM.x * film, 0), FILM))
	if film == _films.chosen and not _films.solved:
		draw_rect(Rect2(at, FILM), GREEN if _films.is_clipped(film) else RED, false, 3.0)


func _draw_strokes(film: int) -> void:
	if not _films.is_there(film):
		return
	var at := _corner(film)
	if film == 0:
		draw_string(FONT, at + DIGITS_AT + Vector2(-92, 34), "#88-", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color.WHITE)
	for stroke: Array in _films.strokes_of(film):
		var from := at + DIGITS_AT + Vector2(DIGITS_APART * stroke[0], 0)
		var line := _line_of(stroke[1])
		draw_line(from + line[0] * DIGIT, from + line[1] * DIGIT, Color.WHITE, 6.0, true)


## A stroke of a digit, on a field of 1 x 1.
func _line_of(stroke: int) -> Array[Vector2]:
	match stroke:
		0: return [Vector2(0, 0), Vector2(1, 0)]
		1: return [Vector2(0, 0), Vector2(0, 0.5)]
		2: return [Vector2(1, 0), Vector2(1, 0.5)]
		3: return [Vector2(0, 0.5), Vector2(1, 0.5)]
		4: return [Vector2(0, 0.5), Vector2(0, 1)]
		5: return [Vector2(1, 0.5), Vector2(1, 1)]
	return [Vector2(0, 1), Vector2(1, 1)]
