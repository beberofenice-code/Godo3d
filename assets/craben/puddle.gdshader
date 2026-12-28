shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, vertex_lighting;
// Coffee that runs out over the floor. grown: from 0 to 1.

uniform float grown = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float noise(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 at = UV - 0.5;
	float edge = 0.40 * grown * (0.55 + 0.45 * noise(at * 5.0 + 3.0) + 0.22 * noise(at * 14.0));
	float far = length(at);
	ALBEDO = mix(vec3(0.050, 0.022, 0.008), vec3(0.16, 0.08, 0.03), smoothstep(edge - 0.03, edge, far));
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	ALPHA = 0.94 * (1.0 - smoothstep(edge - 0.012, edge + 0.004, far)) * step(0.02, grown);
}
