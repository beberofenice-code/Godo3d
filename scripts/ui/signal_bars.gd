class_name SignalBars
extends Control
## Four bars for how quickly the other phone answers.

const FULL := Color("4ca67a")
const POOR := Color("d93829")
const EMPTY := Color("252f3a")
const BARS := 4
const GAP := 4.0
## Below so many ms there are 4, 3 and 2 bars.
const STEPS: Array[int] = [60, 120, 220]

## 0: nobody to measure.
var ms := 0:
	set(value):
		ms = value
		queue_redraw()


func bars() -> int:
	return 0 if ms <= 0 else BARS - STEPS.filter(func(step: int) -> bool: return ms > step).size()


func _draw() -> void:
	var width := (size.x - GAP * (BARS - 1)) / BARS
	for i in BARS:
		var tall := size.y * (i + 1.0) / BARS
		draw_rect(Rect2(i * (width + GAP), size.y - tall, width, tall), (POOR if bars() == 1 else FULL) if i < bars() else EMPTY)
