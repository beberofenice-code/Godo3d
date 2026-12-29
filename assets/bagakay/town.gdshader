shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// Everything in Bagakay that stands still. CUSTOM0: which picture, how much it shines by itself, how much of the sky gets
// there, how much of the candles. COLOR: its paint. The light is worked out beforehand by tools/bagakay/build_town.gd.

#include "daylight.gdshaderinc"

uniform sampler2DArray town : source_color, filter_linear_mipmap, repeat_enable;

varying flat float layer;
varying vec3 light;

void vertex() {
	layer = CUSTOM0.x;
	light = daylight(CUSTOM0.z, CUSTOM0.w) + vec3(CUSTOM0.y)
			+ lamplight((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * NORMAL));
}

void fragment() {
	vec3 look = texture(town, vec3(UV, layer)).rgb * COLOR.rgb;
	ALBEDO = look;
	ROUGHNESS = 1.0;
	EMISSION = look * light;
}
