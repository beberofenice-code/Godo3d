shader_type canvas_item;
// The same television, close up in the puzzle: round corners and darker edges.

#include "res://assets/shaders/tv_picture.gdshaderinc"

uniform sampler2D film : source_color, filter_linear;
uniform float picture = 0.0;
uniform float clear : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 from_middle = abs(UV - 0.5) * 2.0;
	vec3 light = tv_picture(UV, TIME, film, picture, clear);
	light *= 1.0 - 0.55 * pow(max(from_middle.x, from_middle.y), 4.0);
	vec2 corner = max(from_middle - vec2(0.88, 0.84), 0.0) / vec2(0.12, 0.16);
	COLOR = vec4(light, 1.0 - smoothstep(0.94, 1.0, length(corner)));
}
