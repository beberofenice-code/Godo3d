class_name IceScreen
extends WorkScreen
## Mission 16, the ice box before the store, seen from above. The nurse's tin has frozen in on the left, and there is one gap
## on the right. Every block slides only the way it lies. Nine moves are enough, and he can never get stuck.

signal solved

const GOAL := "Slide the tin out on the right"
const CELLS := 5
## What lies in there: how long, and does it lie across? The first one is the tin.
const BLOCKS := [[2, true], [2, false], [2, false], [2, false], [2, false], [2, true], [2, false], [2, false]]
const START: Array[Vector2i] = [Vector2i(0, 2), Vector2i(3, 1), Vector2i(4, 2), Vector2i(2, 0), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 0), Vector2i(1, 3)]
const SHOWS_FOR := 0.9

var places: Array[Vector2i] = []
var is_free := false
var moves := 0

var box := Box.new()
var says := Label.new()
var _until_solved := 0.0


class Box extends Control:
	const CELL := 94.0
	const EDGE := 26.0
	const ICE := Color("9cc6d6")
	const TIN := Color("e4e0d2")

	var screen: IceScreen
	var held := -1
	## How far he has drawn it from its place, in pixels.
	var drawn := 0.0
	var _from := Vector2.ZERO
	var _room := Vector2.ZERO
	var _bold: Font = preload("res://assets/menu/fonts/barlow_condensed_700.woff2")

	func _init() -> void:
		custom_minimum_size = Vector2.ONE * (CELL * CELLS + EDGE * 2)

	func rect_of(i: int) -> Rect2:
		var long: int = BLOCKS[i][0]
		var across: bool = BLOCKS[i][1]
		var at := Vector2(screen.places[i]) * CELL + Vector2.ONE * EDGE
		if i == held:
			at += (Vector2.RIGHT if across else Vector2.DOWN) * drawn
		return Rect2(at, Vector2(long if across else 1, 1 if across else long) * CELL).grow(-3)

	func block_at(at: Vector2) -> int:
		for i in BLOCKS.size():
			if rect_of(i).grow(3).has_point(at):
				return i
		return -1

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if event.pressed:
				if screen.is_free or not screen.is_open():
					return
				held = block_at(event.position)
				drawn = 0.0
				_from = event.position
				if held >= 0:
					_room = Vector2(screen.room(held)) * CELL
			elif held >= 0:
				var one := held
				var steps := roundi(drawn / CELL)
				held = -1
				screen.slide(one, steps)
			queue_redraw()
		elif event is InputEventMouseMotion and held >= 0:
			accept_event()
			var went: Vector2 = event.position - _from
			drawn = clampf(went.x if BLOCKS[held][1] else went.y, _room.x, _room.y)
			queue_redraw()

	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, custom_minimum_size)
		draw_rect(all, Color("5a6a74"))
		draw_rect(all.grow(-EDGE), Color("131b22"))
		# The gap, and which way out.
		var gap := Rect2(all.size.x - EDGE, EDGE + 2 * CELL, EDGE, CELL)
		draw_rect(gap, Color("131b22"))
		var y := EDGE + 2.5 * CELL
		for k in 2:
			var x := all.size.x - 20.0 + k * 9.0
			draw_polyline(PackedVector2Array([Vector2(x, y - 13), Vector2(x + 8, y), Vector2(x, y + 13)]), Color("e2a33a"), 4.0, true)
		for i in BLOCKS.size():
			_block(i)

	func _block(i: int) -> void:
		var r := rect_of(i)
		if i == 0:
			draw_rect(r, TIN)
			draw_rect(r.grow(-5), Color("c9c4b2"), false, 3.0)
			var middle := r.get_center() - Vector2(r.size.x * 0.25, 0)
			draw_rect(Rect2(middle - Vector2(8, 26), Vector2(16, 52)), Color("b3261e"))
			draw_rect(Rect2(middle - Vector2(26, 8), Vector2(52, 16)), Color("b3261e"))
			draw_string(_bold, r.get_center() + Vector2(4, 12), "NURSE", HORIZONTAL_ALIGNMENT_CENTER, r.size.x * 0.46, 32, Color("22303c"))
			return
		var tone := ICE.lightened(0.10 * (i % 3)) if i != held else Color("d6f0fa")
		draw_rect(r, tone.darkened(0.30))
		draw_rect(Rect2(r.position, r.size - Vector2(5, 7)), tone)
		draw_rect(Rect2(r.position + Vector2(8, 7), Vector2(r.size.x - 24, 7)), Color(1, 1, 1, 0.55))
		# Cracks, never the same.
		var at := r.position + r.size * Vector2(0.3 + 0.07 * (i % 4), 0.35)
		draw_polyline(PackedVector2Array([at, at + Vector2(14, 18), at + Vector2(8, 34), at + Vector2(26, 48)]), Color(1, 1, 1, 0.42), 2.0, true)
		var way := Vector2.RIGHT if BLOCKS[i][1] else Vector2.DOWN
		for s: float in [-1.0, 1.0]:
			var tip := r.get_center() + way * s * (maxf(r.size.x, r.size.y) / 2.0 - 12.0)
			var side := way.orthogonal() * 8.0
			draw_colored_polygon(PackedVector2Array([tip, tip - way * s * 11.0 + side, tip - way * s * 11.0 - side]), Color(0.10, 0.22, 0.30, 0.55))


func _ready() -> void:
	super()
	places.assign(START)
	box.screen = self
	%Goal.text = GOAL
	%Step.text = "ICE BOX"
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 34)
	%Work.add_child(row)
	box.name = "Box"
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(box)
	says.name = "Says"
	says.custom_minimum_size.x = 300
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	says.add_theme_font_size_override("font_size", 27)
	row.add_child(says)
	set_process(false)


func open(player: Player, place: Vector3) -> void:
	says.text = "The nurse's tin has frozen in. Draw the blocks with your finger. Each slides only along the way it lies."
	box.queue_redraw()
	_begin(player, place)


## How far it can slide: back, and on, in cells.
func room(i: int) -> Vector2i:
	var full := {}
	for k in BLOCKS.size():
		if k != i:
			for at in _cells(k):
				full[at] = true
	var way := Vector2i.RIGHT if BLOCKS[i][1] else Vector2i.DOWN
	var first := places[i]
	var last: Vector2i = places[i] + way * (BLOCKS[i][0] - 1)
	var out := Vector2i.ZERO
	while _is_free(first + way * (out.x - 1), full):
		out.x -= 1
	while _is_free(last + way * (out.y + 1), full):
		out.y += 1
	return out


func _is_free(at: Vector2i, full: Dictionary) -> bool:
	return at.x >= 0 and at.y >= 0 and at.x < CELLS and at.y < CELLS and not full.has(at)


func _cells(i: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k: int in BLOCKS[i][0]:
		out.append(places[i] + (Vector2i(k, 0) if BLOCKS[i][1] else Vector2i(0, k)))
	return out


func slide(i: int, steps: int) -> void:
	if is_free or not is_open():
		return
	var can := room(i)
	steps = clampi(steps, can.x, can.y)
	if steps == 0:
		return
	places[i] += (Vector2i.RIGHT if BLOCKS[i][1] else Vector2i.DOWN) * steps
	moves += 1
	Sounds.on(_player, "ice_slides", -3.0)
	Settings.buzz(15)
	if i == 0 and places[0].x == CELLS - BLOCKS[0][0]:
		is_free = true
		says.text = "It is free. Two bottles, frozen through."
		_until_solved = SHOWS_FOR
		set_process(true)
		Settings.buzz(50)
	box.queue_redraw()


func _process(delta: float) -> void:
	_until_solved -= delta
	if _until_solved <= 0.0:
		set_process(false)
		step_back()
		solved.emit()
