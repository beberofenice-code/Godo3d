class_name Vitals
extends Control
## The panel at the top left of sheet UI 04A: his heart, a hairline for his breath and five pips for the lamp's battery.
## The heart runs faster near danger, and is red while he is hunted.
## The hairline is only there while he is short of breath, red when he is out of it.

const AT := Vector2(34, 84)
const SIZE := Vector2(262, 92)
const LINE := Rect2(16, 51, 230, 4)
const PIPS := 5
const PIP := Rect2(16, 66, 16, 11)
const PIP_STEP := 20.5
const FADE := 3.0
## The heart line: where, and how many seconds fit in it.
const HEART := Rect2(16, 8, 230, 38)
const SPAN := 3.0
## One beat: seconds after it starts, and height.
const BEAT: Array[Vector2] = [Vector2(0, 0), Vector2(0.05, 0.12), Vector2(0.09, 0), Vector2(0.115, -0.1), Vector2(0.145, 1), Vector2(0.18, -0.45), Vector2(0.21, 0), Vector2(0.27, 0.2), Vector2(0.33, 0)]
const RED := Color("d93829")
const WARM := Color("fff1cf")
const FONT := preload("res://assets/menu/fonts/jetbrains_mono_400.ttf")

## How visible the hairline is.
var line := 0.0

var _drawn := []

@onready var _player: Player = owner.owner


func _process(delta: float) -> void:
	line = move_toward(line, 1.0 if _player.stamina < 1.0 else 0.0, FADE * delta)
	var state := [line, _player.stamina, _player.winded, pips(), _player.lamp.is_weak(), _player.flashlight.visible, _player.heart.beats.duplicate()]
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
	_draw_heart(Rect2(panel.position + HEART.position, HEART.size))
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
	draw_string(FONT, panel.position + Vector2(130, 77), "LAMP // " + GameSession.character_id().to_upper(), HORIZONTAL_ALIGNMENT_RIGHT, 116, 13, Color("a9b6c2"))


## Runs from right to left, like a monitor. The newest beat is on the right.
func _draw_heart(area: Rect2) -> void:
	var points := PackedVector2Array()
	var base := area.position.y + area.size.y * 0.66
	var corners := PackedFloat32Array([0.0, SPAN])
	for since in _player.heart.beats:
		for corner in BEAT:
			var ago := since - corner.x
			if ago > 0.0 and ago < SPAN:
				corners.append(ago)
	corners.sort()
	for ago in corners:
		points.append(Vector2(area.end.x - ago / SPAN * area.size.x, base - _height(ago) * area.size.y * 0.6))
	var ink := RED if _player.heart.hunted else Color("eef3f8")
	draw_polyline(points, ink, 2.2 if _player.heart.hunted else 1.6, true)


## How high the line stood so many seconds ago.
func _height(ago: float) -> float:
	var height := 0.0
	for since in _player.heart.beats:
		var into := since - ago
		for i in BEAT.size() - 1:
			if into >= BEAT[i].x and into <= BEAT[i + 1].x:
				height = lerpf(BEAT[i].y, BEAT[i + 1].y, inverse_lerp(BEAT[i].x, BEAT[i + 1].x, into))
				break
	return height
