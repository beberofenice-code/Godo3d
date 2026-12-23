shader_type spatial;
// The cell's padding. No normal map: the cushions are worked out here.

#include "padding.gdshaderinc"

uniform vec3 vinyl : source_color = vec3(0.549, 0.51, 0.396);
uniform bool square = false;

varying vec2 at;
varying vec3 world;

void vertex() {
	at = VERTEX.xy;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 pad = quilt(at, square);
	NORMAL_MAP = normalize(vec3(pad.xy * 0.55, 1.0)) * 0.5 + 0.5;
	ALBEDO = vinyl * (1.0 - 0.75 * pad.z) * (1.0 - 0.6 * pad.w) * (1.0 - 0.45 * cage(world));
	ROUGHNESS = 0.55;
}
