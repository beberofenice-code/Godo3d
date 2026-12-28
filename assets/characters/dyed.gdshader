shader_type spatial;
render_mode cull_disabled;
// The clothes and the hair of a survivor whom the player dresses, see scripts/looks.gd. The model has them in light gray:
// this gives them their color. Else the same as character.gdshader.

uniform vec3 tint = vec3(1.0);
// Off: a cap he does not wear.
uniform bool worn = true;
uniform vec3 rim_color : source_color = vec3(0.498, 0.576, 0.612);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.12;

// The gray of the model, PLAIN in tools/build_friends.py, comes out as the color itself.
const float PLAIN = 0.769;

vec3 to_srgb(vec3 c) {
	return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308)));
}

void vertex() {
	if (!worn) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	// White cloth is never as white as paper, or a lamp burns it out.
	vec3 color = to_srgb(COLOR.rgb) / PLAIN * tint * 0.84;
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(max(color, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	EMISSION = rim_color * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_strength;
}
