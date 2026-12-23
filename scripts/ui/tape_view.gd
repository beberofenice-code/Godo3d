class_name TapeView
extends Control
## The strobe of the tape and the four notes of its song. The dots drift while the speed is wrong, and stand still when it
## is right. Only then the notes stand on their lines.

const FONT := preload("res://assets/menu/fonts/jetbrains_mono_400.ttf")
const GREEN := Color("52d18c")
const RED := Color("d93829")
const QUIET := Color("5b6a78")
const INK := Color("eef3f8")
const GAP := 34.0
const STROBE := 46.0
## How fast the dots drift for each step of the dial.
const DRIFT := 9.0

var tape: CassettePlayer

var _shift := 0.0
var _time := 0.0


func _process(delta: float) -> void:
	if tape == null:
		return
	_time += delta
	if tape.is_working():
		_shift = fposmod(_shift + tape.off() * DRIFT * delta, GAP)
	queue_redraw()


## How high a note stands, 1 to 5. It wanders while the tape is out of tune.
func height_of(index: int) -> float:
	if tape.in_tune() or tape.solved:
		return tape.dots[tape.song[index]]
	return 3.0 + 1.9 * sin(_time * (2.3 + 0.7 * index) + index * 2.1)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0f13"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("2c3642"), false, 1.0)
	if tape == null:
		return
	var clear := tape.in_tune() or tape.solved
	var color := GREEN if clear else RED
	draw_string(FONT, Vector2(12, 19), "DOTS STAND STILL: SPEED IS RIGHT", HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 14, QUIET)
	var x := 12.0 + _shift
	while x < size.x - 10.0:
		draw_circle(Vector2(x, STROBE - 12.0), 6.0, color, true, -1.0, true)
		x += GAP
	var top := STROBE + 16.0
	var row := (size.y - top - 14.0) / 4.0
	for line in 5:
		var y := size.y - 14.0 - line * row
		draw_line(Vector2(34, y), Vector2(size.x - 12, y), Color("2c3642"), 1.0)
		draw_string(FONT, Vector2(12, y + 5), str(line + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK if clear else QUIET)
	var wide := (size.x - 46.0) / CassettePlayer.NOTES
	for i in CassettePlayer.NOTES:
		var at := Vector2(34.0 + (i + 0.5) * wide, size.y - 14.0 - (height_of(i) - 1.0) * row)
		var bright := INK if tape.sounding == i else color
		draw_rect(Rect2(at - Vector2(wide * 0.32, 6), Vector2(wide * 0.64, 12)), Color(bright, 1.0 if clear else 0.45))
