class_name Vitals
extends Control
## The panel at the top left of sheet UI 04A: a hairline for his breath and five pips for the lamp's battery.
## The hairline is only there while he is short of breath, red when he is out of it. The heart is not in the game yet.

const AT := Vector2(34, 84)
const SIZE := Vector2(262, 54)
const LINE := Rect2(16, 13, 230, 4)
const PIPS := 5
const PIP := Rect2(16, 28, 16, 11)
const PIP_STEP := 20.5
const FADE := 3.0
const RED := Color("d93829")
const WARM := Color("fff1cf")
const FONT := preload("res://assets/menu/fonts/jetbrains_mono_400.ttf")

## How visible the hairline is.
var line := 0.0

var _drawn := []

@onready var _player: Player = owner.owner


func _process(delta: float) -> void:
	line = move_toward(line, 1.0 if _player.stamina < 1.0 else 0.0, FADE * delta)
	var state := [line, _player.stamina, _player.winded, pips(), _player.lamp.is_weak(), _player.flashlight.visible]
	if state != _drawn:
		_drawn = state
		queue_redraw()


func panel_rect() -> Rect2:
	return Rect2(Vector2(SafeArea.insets(self).x, 0.0) + AT, SIZE)


## Lit pips: the last one stays until the battery is empty.
func pips() -> int:
	return ceili(_player.lamp.charge * PIPS)


func _draw() -> void:
	var panel := panel_rect()
	draw_rect(panel, Color("141a2299"))
	draw_rect(panel, Color("3a4653"), false, 1.0)
	var bar := Rect2(panel.position + LINE.position, LINE.size)
	draw_rect(bar, Color(Color("2c3642"), line))
	bar.size.x *= _player.stamina
	draw_rect(bar, Color(RED if _player.winded else Color("eef3f8"), line))
	var weak := _player.lamp.is_weak()
	var shade := 1.0 if _player.flashlight.visible else 0.45
	for i in PIPS:
		var pip := Rect2(panel.position + PIP.position + Vector2(i * PIP_STEP, 0), PIP.size)
		if i < pips():
			draw_rect(pip, Color(RED if weak else WARM, shade))
		else:
			draw_rect(pip, Color("0b0f13"))
			draw_rect(pip, RED if weak and i == 0 else Color("4a5663"), false, 1.0)
	draw_string(FONT, panel.position + Vector2(130, 39), "LAMP // LUKAS", HORIZONTAL_ALIGNMENT_RIGHT, 116, 13, Color("a9b6c2"))
