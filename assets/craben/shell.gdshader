shader_type spatial;
render_mode specular_disabled;
// Walls, floors and ceilings of Craben Hospital. CUSTOM0.x: which picture. UV2: where on the picture with the lamplight.

#include "lamplight.gdshaderinc"

uniform sampler2DArray surfaces : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D light : filter_linear, repeat_disable;

varying flat float layer;

void vertex() {
	layer = CUSTOM0.x;
}

void fragment() {
	vec3 look = texture(surfaces, vec3(UV, layer)).rgb;
	ALBEDO = look;
	ROUGHNESS = 1.0;
	EMISSION = look * lamplight(texture(light, UV2).rgb);
}
