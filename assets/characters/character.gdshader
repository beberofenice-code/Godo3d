shader_type spatial;
render_mode cull_disabled;
// Vertex colours plus a soft edge light, so dark clothes still read in a dark corridor.
// Shared by every character.

uniform vec3 rim_color : source_color = vec3(0.498, 0.576, 0.612);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.12;
uniform float roughness : hint_range(0.0, 1.0) = 0.85;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// The model stores linear colours. The Compatibility renderer wants sRGB here, Mobile does not.
	ALBEDO = OUTPUT_IS_SRGB
			? mix(1.055 * pow(COLOR.rgb, vec3(1.0 / 2.4)) - 0.055, COLOR.rgb * 12.92, lessThan(COLOR.rgb, vec3(0.0031308)))
			: COLOR.rgb;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	SPECULAR = 0.3;
	EMISSION = rim_color * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_strength;
}
