class_name MicSign
extends RefCounted
## How a microphone looks, in the hospital and in the lobby: crossed out while it is off, green while it is on, and with
## waves while somebody speaks into it.

const ICON := preload("res://assets/menu/icons/mic.svg")
const GREEN := Color("6fd6a0")
const RED := Color("d93829")
const INK := Color("eef3f8")


static func draw(on: CanvasItem, middle: Vector2, tall: float, is_on: bool, speaks: bool) -> void:
	var box := Vector2.ONE * tall
	on.draw_texture_rect(ICON, Rect2(middle - box / 2.0, box), false, GREEN if is_on else Color(INK, 0.5))
	if not is_on:
		var end := box * 0.34
		on.draw_line(middle - end, middle + end, RED, tall * 0.075, true)
	elif speaks:
		for side: float in [0.0, PI]:
			for far: float in [0.44, 0.6]:
				on.draw_arc(middle - Vector2(0.0, tall * 0.1), tall * far, side - 0.6, side + 0.6, 10, GREEN, tall * 0.055, true)
