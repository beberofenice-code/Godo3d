shader_type spatial;
render_mode unshaded, cull_back;
// The coffee under the skin of the sleepless: his light, his veins and his eyes. bright: 1 is alive, 0 is dead.

uniform float bright = 1.0;

void fragment() {
	vec3 color = OUTPUT_IS_SRGB
			? mix(1.055 * pow(COLOR.rgb, vec3(1.0 / 2.4)) - 0.055, COLOR.rgb * 12.92, lessThan(COLOR.rgb, vec3(0.0031308)))
			: COLOR.rgb;
	ALBEDO = color * mix(0.10, 1.0, clamp(bright, 0.0, 1.0)) + vec3(0.55, 0.38, 0.16) * max(bright - 1.0, 0.0);
}
