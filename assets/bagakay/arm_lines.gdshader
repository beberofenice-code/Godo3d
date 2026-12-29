shader_type spatial;
render_mode cull_disabled;
// The black lines on the arm of the carpenter. UV.y: how far up they are, from his hand. NORMAL points out of the arm.
uniform float grown = 0.8;
uniform float wide = 0.0045;

void vertex() {
	float beat = 0.85 + 0.15 * sin(TIME * 5.0 - UV.y * 9.0);
	float left = clamp((grown - UV.y) * 7.0, 0.0, 1.0);
	VERTEX += normalize(TANGENT.xyz) * UV.x * wide * left * beat;
}

void fragment() {
	ALBEDO = vec3(0.012, 0.008, 0.018);
	ROUGHNESS = 0.25;
	SPECULAR = 0.6;
}
