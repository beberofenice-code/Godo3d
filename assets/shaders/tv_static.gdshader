shader_type spatial;
render_mode unshaded;
// The television in the waiting room.

#include "res://assets/shaders/tv_picture.gdshaderinc"

uniform float strength = 1.0;
uniform sampler2D film : source_color, filter_linear;
uniform float picture = 0.0;
uniform float clear : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	ALBEDO = tv_picture(UV, TIME, film, picture, clear) * strength;
}
