shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled, shadows_disabled;
// Signs, posters, stains and scratches of Craben Hospital. COLOR: lamplight. CUSTOM0.x: its own light.

#include "lamplight.gdshaderinc"

uniform sampler2D marks : source_color, filter_linear_mipmap, repeat_disable;

varying flat float glow;

void vertex() {
	glow = CUSTOM0.x;
}

void fragment() {
	vec4 look = texture(marks, UV);
	ALBEDO = look.rgb;
	ALPHA = look.a;
	ROUGHNESS = 1.0;
	EMISSION = look.rgb * (lamplight(COLOR.rgb) + glow * craben_power);
}
