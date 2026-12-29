class_name Reticle
extends Control
## A dot in the middle of the screen. Over something he can use it opens into a ring with brackets.
## With a gun in his hand it is a cross, red over whoever he would hit, and it flashes when he has hit.

const RING := 9.7
const CORNER := 26.0
const ARM := 10.0
const SPEED := 9.0
## Of the cross: from so far off the middle, and so long.
const GAP := 9.0
const GAP_ON := 5.5
const TICK := 9.0
const RED := Color("ff4a36")
const HIT_FOR := 0.16

var open := false

var _shown := 0.0
var _hit := 0.0
var _cross := 0.0
var _on := 0.0

@onready var _player: Player = owner.owner


func hit() -> void:
	_hit = HIT_FOR


func _process(delta: float) -> void:
	var gun := _player.gun
	var was := [_hit, _cross, _on]
	_hit = maxf(0.0, _hit - delta)
	_cross = move_toward(_cross, 1.0 if gun and gun.is_out() and not open and not _player.frozen else 0.0, SPEED * delta)
	_on = move_toward(_on, 1.0 if gun and gun.target else 0.0, SPEED * 1.5 * delta)
	if was != [_hit, _cross, _on]:
		queue_redraw()
	var to := move_toward(_shown, 1.0 if open else 0.0, SPEED * delta)
	if to != _shown:
		_shown = to
		queue_redraw()


func _draw() -> void:
	var middle := size / 2.0
	draw_circle(middle, 2.0, Color(1, 1, 1, 0.65), true, -1.0, true)
	if _cross > 0.0:
		var tint := Color(Color.WHITE.lerp(RED, _on), 0.9 * _cross)
		var from := lerpf(GAP, GAP_ON, _on)
		for way: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			draw_line(middle + way * from, middle + way * (from + TICK), Color(0, 0, 0, 0.45 * _cross), 4.4, true)
			draw_line(middle + way * from, middle + way * (from + TICK), tint, 2.4, true)
	if _hit > 0.0:
		for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			draw_line(middle + way * 9.0, middle + way * 17.0, Color(1, 1, 1, _hit / HIT_FOR), 3.0, true)
	if _shown == 0.0:
		return
	var ink := Color(1, 1, 1, _shown)
	draw_arc(middle, RING * _shown, 0.0, TAU, 32, ink, 1.6, true)
	var out := lerpf(RING, CORNER, _shown)
	for side: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var corner := middle + side * out
		draw_polyline([corner - Vector2(side.x * ARM, 0), corner, corner - Vector2(0, side.y * ARM)], ink, 2.0, true)
