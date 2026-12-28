shader_type spatial;
render_mode vertex_lighting, cull_back;
// Knives, bottles and other things he can fight with. Lit like everything else, with a faint gleam that comes and goes, so
// that they are found in the dark.

// For large things that hang in a lit room: the lamps are painted into the building only.
uniform float shines = 0.0;

void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = paint;
	ROUGHNESS = 0.45;
	float near = clamp((6.0 + VERTEX.z) / 4.0, 0.0, 1.0);
	float gleam = pow(max(sin(TIME * 2.2), 0.0), 6.0);
	EMISSION = (paint * 0.25 + vec3(0.10)) * near * gleam * (1.0 - step(0.001, shines)) + paint * shines;
}
