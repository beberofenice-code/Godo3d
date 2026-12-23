shader_type spatial;
render_mode unshaded;
// The heart monitor in room 204.

#include "res://assets/shaders/heart_trace.gdshaderinc"

uniform float gap = 4.0;
uniform float first = 2.0;
uniform float sweep = 0.0;
uniform float flat_line : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	ALBEDO = heart_trace(UV, gap, first, sweep, flat_line, 0.16);
}
