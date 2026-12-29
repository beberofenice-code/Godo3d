shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
// What is left of one of them: splinters of glass, all in one mesh. INSTANCE_CUSTOM: which way it flies, and how fast it spins.

uniform float age = 0.0;
uniform float lasts = 1.5;

varying float shine;
varying float fades;

void vertex() {
	vec3 way = INSTANCE_CUSTOM.xyz * 2.0 - 1.0;
	float spin = INSTANCE_CUSTOM.w * 14.0 + 3.0;
	float s = age * lasts;
	vec3 axis = normalize(way + vec3(0.31, 0.53, 0.17));
	float a = spin * s;
	VERTEX = VERTEX * cos(a) + cross(axis, VERTEX) * sin(a) + axis * dot(axis, VERTEX) * (1.0 - cos(a));
	vec3 base = MODEL_MATRIX[3].xyz;
	// It bursts, hangs in the air for a moment, and falls.
	vec3 off = way * vec3(1.5, 1.1, 1.5) * (1.0 - exp(-3.2 * s)) + vec3(0.0, 0.35 * (1.0 - exp(-4.0 * s)) - 1.9 * s * s, 0.0);
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world.xyz += off;
	world.y = max(world.y, 0.02 + fract(INSTANCE_CUSTOM.w * 7.0) * 0.02);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * world;
	shine = 0.55 + 0.9 * pow(abs(sin(a * 1.7 + INSTANCE_CUSTOM.x * 9.0)), 6.0);
	fades = 1.0 - smoothstep(0.6, 1.0, age);
}

void fragment() {
	ALBEDO = vec3(0.22, 0.75, 0.95) * shine * fades;
}
