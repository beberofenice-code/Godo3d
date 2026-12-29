shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled, shadows_disabled, ambient_light_disabled;
// What is written and stained in Bagakay. The same corners as town.gdshader.

#include "daylight.gdshaderinc"

uniform sampler2D signs : source_color, filter_linear_mipmap, repeat_disable;

varying vec3 light;

void vertex() {
	light = daylight(CUSTOM0.z, CUSTOM0.w) + vec3(CUSTOM0.y);
}

void fragment() {
	vec4 look = texture(signs, UV);
	ALBEDO = look.rgb;
	ALPHA = look.a;
	ROUGHNESS = 1.0;
	EMISSION = look.rgb * light;
}
