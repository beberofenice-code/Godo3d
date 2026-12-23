class_name StaminaBar
extends Control
## The hairline from the vitals panel of sheet UI 04A. Only there while Lukas is short of breath, red when he is out of it.

const AT := Vector2(34, 84)
const BAR := Vector2(230, 4)
const MARGIN := Vector2(16, 12)
const FADE := 3.0
const RED := Color("d93829")

var _drawn := []

@onready var _player: Player = owner.owner


func _ready() -> void:
	modulate.a = 0.0


func _process(delta: float) -> void:
	modulate.a = move_toward(modulate.a, 1.0 if _player.stamina < 1.0 else 0.0, FADE * delta)
	var state := [_player.stamina, _player.winded]
	if state != _drawn:
		_drawn = state
		queue_redraw()


func panel_rect() -> Rect2:
	return Rect2(Vector2(SafeArea.insets(self).x, 0.0) + AT, BAR + 2.0 * MARGIN)


func _draw() -> void:
	var panel := panel_rect()
	draw_rect(panel, Color("141a2299"))
	draw_rect(panel, Color("3a4653"), false, 1.0)
	var bar := Rect2(panel.position + MARGIN, BAR)
	draw_rect(bar, Color("2c3642"))
	bar.size.x *= _player.stamina
	draw_rect(bar, RED if _player.winded else Color("eef3f8"))
