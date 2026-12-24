shader_type spatial;
// The three snares of its right arm, sheet 04: up to 9 m long, a claw at the end of each. The mesh is from
// tools/build_tar_patch.gd and 1 m long: here it gets its length, and the claws keep their size.

// In metres.
uniform float reach = 1.0;
// How far they swing apart on the way, in metres. Tight when they hold somebody.
uniform float slack = 0.2;
uniform vec3 oil : source_color = vec3(0.02, 0.024, 0.031);
uniform vec3 claw : source_color = vec3(0.76, 0.74, 0.68);

varying float is_claw;

vec2 swing(float t, float one) {
	float turn = TAU * one / 3.0;
	vec2 apart = vec2(cos(turn), sin(turn)) * mix(0.05, 0.13, t);
	float wave = sin(t * 9.0 + turn - TIME * 22.0) * sin(t * PI);
	return apart + vec2(cos(turn + 1.3), sin(turn + 1.3)) * wave * slack - vec2(0.0, slack * 0.6 * sin(t * PI));
}

void vertex() {
	float one = floor(COLOR.r * 2.0 + 0.5);
	is_claw = COLOR.g;
	float t = is_claw > 0.5 ? 1.0 : VERTEX.z;
	VERTEX.xy += swing(t, one);
	VERTEX.z = is_claw > 0.5 ? reach + VERTEX.z : VERTEX.z * reach;
}

void fragment() {
	ALBEDO = mix(oil, claw, is_claw);
	ROUGHNESS = mix(0.16, 0.45, is_claw);
	SPECULAR = 0.75;
}
