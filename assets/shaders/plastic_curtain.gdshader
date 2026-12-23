shader_type spatial;
render_mode cull_disabled;
// Heavy see-through plastic without blending: a fixed pattern of holes. +Z of the mesh is the side it is pulled to.

uniform vec3 plastic : source_color = vec3(0.78, 0.827, 0.706);
// 1 while the fan runs.
uniform float pull = 1.0;

varying float down;
varying float fold;

void vertex() {
	down = UV.y;
	float along = (MODEL_MATRIX * vec4(VERTEX, 1.0)).x + (MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
	fold = sin(along * 21.0) * 0.7 + sin(along * 8.3 + 1.0) * 0.3;
	float flutter = 1.0 + 0.12 * sin(TIME * 2.3 + along * 1.7) + 0.06 * sin(TIME * 5.1 + along * 4.0);
	VERTEX.z += fold * 0.03 + pull * 0.3 * down * down * flutter;
	VERTEX.y += pull * 0.04 * down * down;
}

void fragment() {
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	const float order[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};
	float cover = 0.5 + 0.16 * fold + 0.3 * smoothstep(0.85, 1.0, down);
	if ((order[cell.y * 4 + cell.x] + 0.5) / 16.0 > cover) {
		discard;
	}
	ALBEDO = plastic * (0.72 + 0.28 * fold) * mix(1.0, 0.55, smoothstep(0.7, 1.0, down));
	ROUGHNESS = 0.35;
}
