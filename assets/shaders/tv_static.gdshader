shader_type spatial;
render_mode unshaded;
// A television without a signal: gray blocks that change 12 times a second, and a slow dark bar.

uniform float strength = 1.0;
uniform vec2 blocks = vec2(44.0, 32.0);

float noise(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float frame = mod(floor(TIME * 12.0), 97.0);
	float gray = 0.25 + 0.75 * noise(floor(UV * blocks) + frame * vec2(3.0, 7.0));
	float bar = 0.72 + 0.28 * smoothstep(0.0, 0.25, abs(fract(UV.y + TIME * 0.18) - 0.5));
	ALBEDO = vec3(0.82, 0.9, 0.98) * gray * bar * strength;
}
