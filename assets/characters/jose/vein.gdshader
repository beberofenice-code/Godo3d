shader_type spatial;
render_mode cull_disabled;
// Black-red growth that swells once every 0.9 s, like a pulse. The same growth is in surgery, 12.

uniform vec3 edge_color : source_color = vec3(0.541, 0.227, 0.251);
uniform float edge_strength : hint_range(0.0, 1.0) = 0.35;
uniform float swell = 0.0035;
uniform float period = 0.9;

varying float beat;

void vertex() {
	// Runs down the body, so the pulse can be seen to travel.
	float t = fract(TIME / period + VERTEX.y * 0.6);
	beat = exp(-t * 5.0) + 0.5 * exp(-abs(t - 0.28) * 14.0);
	VERTEX += NORMAL * swell * beat;
}

void fragment() {
	// The model stores linear colours. The Compatibility renderer wants sRGB here, Mobile does not.
	ALBEDO = OUTPUT_IS_SRGB
			? mix(1.055 * pow(COLOR.rgb, vec3(1.0 / 2.4)) - 0.055, COLOR.rgb * 12.92, lessThan(COLOR.rgb, vec3(0.0031308)))
			: COLOR.rgb;
	ROUGHNESS = 0.35;
	EMISSION = edge_color * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0) * edge_strength * (0.35 + 0.65 * beat);
}
