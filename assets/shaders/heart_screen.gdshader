shader_type canvas_item;
// The same monitor, close up in the puzzle.

#include "res://assets/shaders/heart_trace.gdshaderinc"

uniform float gap = 4.0;
uniform float first = 2.0;
uniform float sweep = 0.0;
uniform float flat_line : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	COLOR = vec4(heart_trace(UV, gap, first, sweep, flat_line, 0.1), 1.0);
}
