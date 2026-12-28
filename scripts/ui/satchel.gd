class_name Satchel
extends Control
## What Lukas carries, in tiles at the bottom: four, and more once he has more kinds of things. A red bar marks the thing that fits what he is looking at.
## Tapping a tile says what it is for. Tapping the spare battery puts it in the lamp, and a
## bandage goes round a wound.

const TILES := 4
const MOST := 7
const TILE := 56.0
const GAP := 9.0
## From the bottom of the screen to the bottom of the tiles.
const BELOW := 30.0
## A tile takes touches this far above and below.
const REACH := 14.5

const GLASS := Color("141a22b8")
const EMPTY := Color("141a2266")
const EDGE := Color("3a4653")
const LIT := Color("8a9aa8")
const RED := Color("d93829")
const MUTED := Color("7a8896")

## The carried item to mark.
var wanted := ""
var tiles := TILES

var _drawn := []
var _kinds: Array[String] = []
var _marked := ""

@onready var _hud: Hud = owner
@onready var _player: Player = _hud.owner


func _process(_delta: float) -> void:
	_kinds = Items.kinds(_player.items)
	tiles = clampi(_kinds.size(), TILES, MOST)
	# With the light nearly gone, the spare is what he needs.
	var marked := wanted if wanted else Lamp.SPARE if _player.lamp.is_weak() else Wounds.BANDAGE if _player.wounds and _player.wounds.count else ""
	var state := [_player.items.duplicate(), marked]
	if state != _drawn:
		_drawn = state
		_marked = marked
		queue_redraw()


## The tile under a finger, or -1.
func tile_at(at: Vector2) -> int:
	for i in tiles:
		if tile_rect(i).grow_individual(GAP / 2.0, REACH, GAP / 2.0, REACH).has_point(at):
			return i
	return -1


func tile_rect(i: int) -> Rect2:
	var width := tiles * TILE + (tiles - 1) * GAP
	return Rect2((size.x - width) / 2.0 + i * (TILE + GAP), size.y - BELOW - TILE, TILE, TILE)


func tap(i: int) -> void:
	if i >= _kinds.size():
		return
	if _kinds[i] == Lamp.SPARE:
		_player.lamp.change()
	elif _kinds[i] == Wounds.BANDAGE and _player.wounds:
		_player.wounds.wrap_up()
	else:
		var info := Items.info(_kinds[i])
		_hud.show_message("%s. %s" % [info.name, info.does])


func _draw() -> void:
	var font := get_theme_default_font()
	for i in tiles:
		var tile := tile_rect(i)
		var full := i < _kinds.size()
		draw_rect(tile, GLASS if full else EMPTY)
		if full:
			var marked: bool = _kinds[i] == _marked
			var icon: Texture2D = Items.info(_kinds[i]).icon
			if icon:
				var room := tile.grow(-7.0)
				var fit := icon.get_size() * minf(room.size.x / icon.get_width(), room.size.y / icon.get_height())
				draw_texture_rect(icon, Rect2(room.get_center() - fit / 2.0, fit), false)
			var count := _player.items.count(_kinds[i])
			if count > 1:
				draw_string(font, tile.position + Vector2(0, TILE - 7), "x%d" % count, HORIZONTAL_ALIGNMENT_RIGHT, TILE - 5, 13)
			draw_rect(tile, LIT if marked else EDGE, false, 1.0)
			if marked:
				draw_rect(Rect2(tile.position + Vector2(0, TILE - 4.0), Vector2(TILE, 4.0)), RED)
		else:
			var corners: Array[Vector2] = [tile.position, Vector2(tile.end.x, tile.position.y), tile.end, Vector2(tile.position.x, tile.end.y)]
			for side in 4:
				draw_dashed_line(corners[side], corners[(side + 1) % 4], EDGE, 1.0, 4.0)
		draw_string(font, tile.position + Vector2(5, 14), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
