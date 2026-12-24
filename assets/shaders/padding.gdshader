shader_type spatial;
// The cell's padding: the walls in diamonds, the floor in squares.

#include "padding.gdshaderinc"

uniform vec3 vinyl : source_color = vec3(0.549, 0.51, 0.396);
/** The size of what the texture shows, in m. */
uniform vec2 tile = vec2(1.68, 2.0);
uniform bool on_floor = false;

varying vec2 at;
varying vec3 world;

void vertex() {
	at = VERTEX.xy;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 cushion = texture(cushions, vec2(at.x, -at.y) / tile).rgb;
	vec3 color = on_floor ? worn(vinyl * 0.8, cushion.b, world.xz, 0.55) : worn(vinyl, cushion.b, vec2(world.x + world.z, world.y), world.y - FLOOR);
	NORMAL_MAP = quilt_normal(cushion) * 0.5 + 0.5;
	ALBEDO = color * (1.0 - 0.45 * cage(world));
	ROUGHNESS = 0.42 + 0.3 * (1.0 - cushion.b);
}
