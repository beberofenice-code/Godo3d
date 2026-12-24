shader_type spatial;
render_mode cull_disabled;
// The wet black skin of the stalker, sheet 04: vertex colours, a hard shine, a cold edge light, and it creeps.
// Far away it holds still, which nobody can tell from there.

uniform vec3 sheen : source_color = vec3(0.227, 0.294, 0.361);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.5;
uniform float roughness : hint_range(0.0, 1.0) = 0.26;
uniform float specular : hint_range(0.0, 1.0) = 0.7;
// In metres.
uniform float wobble = 0.006;
uniform float wobble_ends = 12.0;

void vertex() {
	float away = distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz);
	VERTEX += NORMAL * sin(TIME * 3.0 + VERTEX.y * 9.0 + VERTEX.x * 5.0) * wobble * (1.0 - smoothstep(wobble_ends * 0.7, wobble_ends, away));
}

void fragment() {
	// The model stores linear colours. The Compatibility renderer wants sRGB here, Mobile does not.
	ALBEDO = OUTPUT_IS_SRGB
			? mix(1.055 * pow(COLOR.rgb, vec3(1.0 / 2.4)) - 0.055, COLOR.rgb * 12.92, lessThan(COLOR.rgb, vec3(0.0031308)))
			: COLOR.rgb;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	EMISSION = sheen * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5) * rim_strength * 0.25;
}
