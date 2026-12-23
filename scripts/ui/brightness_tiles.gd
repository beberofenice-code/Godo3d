extends Control
## The three test tiles for the brightness. The first mark is nearly invisible on purpose.

const ABYSS := Color("090c10")
const EDGE := Color("1b222a")
const CAPTION := Color("7a8896")
const TILE := Vector2(110, 107)
const STEP := 121.0
const CAPTIONS: Array[String] = ["BARELY", "CLEAR", "BRIGHT"]


func _draw() -> void:
	var fills: Array[Color] = [ABYSS, ABYSS, Color("323d4a")]
	for i in 3:
		var tile := Rect2(Vector2(STEP * i, 0), TILE)
		draw_rect(tile, fills[i])
		draw_rect(tile, EDGE, false, 1.0)
		draw_string(get_theme_font("font", "Note"), Vector2(STEP * i, TILE.y + 19), CAPTIONS[i],
				HORIZONTAL_ALIGNMENT_CENTER, TILE.x, 11, CAPTION)
	_draw_quarantine(TILE / 2.0 + Vector2(0, 5), Color("0d1014"))
	_draw_shield(TILE / 2.0 + Vector2(STEP, 0), EDGE)


func _draw_quarantine(at: Vector2, ink: Color) -> void:
	for i in 3:
		var turn := deg_to_rad(-90.0 + 120.0 * i)
		var gap := deg_to_rad(26.0)
		draw_arc(at + Vector2.from_angle(turn) * 18.0, 20.0, turn + gap, turn + TAU - gap, 32, ink, 6.0)
	draw_arc(at, 15.0, 0.0, TAU, 32, ink, 6.0)


func _draw_shield(at: Vector2, ink: Color) -> void:
	draw_colored_polygon([at + Vector2(-29, -37), at + Vector2(29, -37), at + Vector2(29, 4), at + Vector2(18, 26),
			at + Vector2(0, 39), at + Vector2(-18, 26), at + Vector2(-29, 4)], ink)
	draw_rect(Rect2(at + Vector2(-6.5, -24), Vector2(13, 45)), ABYSS)
	draw_rect(Rect2(at + Vector2(-19.5, -9), Vector2(39, 13)), ABYSS)
