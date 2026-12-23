shader_type spatial;
// Old hospital surfaces behind the main menu: tiles of slightly different shades, grime, and on the floor
// the department stripes from sheet 04 and puddles.

uniform vec3 color : source_color = vec3(0.5);
/// Below this height, in m, the wall is tiled in `low_color`.
uniform float low_height = 0.0;
uniform vec3 low_color : source_color = vec3(0.36, 0.44, 0.4);
uniform float tile_size = 0.4;
uniform float joint : hint_range(0.0, 1.0) = 0.6;
uniform float grime : hint_range(0.0, 1.0) = 0.6;
uniform float puddles : hint_range(0.0, 1.0) = 0.0;
/// The red of the sign and the white of his lamp, drawn into the puddles. The real reflections fall below the picture.
uniform vec3 glint : source_color = vec3(0.0);
uniform float glint_strength = 0.5;
uniform bool stripes = false;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
}

float random(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 side = abs(facing);
	vec2 flat_at = side.y > 0.6 ? at.xz : (side.x > 0.6 ? at.zy : at.xy);
	float dirt = texture(noise, flat_at * 0.23).r;
	float fine = texture(noise, flat_at * 1.7 + 0.37).r;
	bool low = side.y < 0.6 && at.y < low_height;
	vec3 base = low ? low_color : color;

	vec2 tile = flat_at / tile_size;
	float shade = mix(0.84, 1.08, random(floor(tile)));
	vec2 edge = abs(fract(tile) - 0.5) * tile_size;
	float line = smoothstep(tile_size * 0.5 - 0.008, tile_size * 0.5 - 0.003, max(edge.x, edge.y));
	base *= mix(1.0, shade * (1.0 - line * 0.75), low ? 1.0 : joint);

	if (stripes) {
		vec3 paint = abs(at.x) < 0.075 ? vec3(0.05, 0.17, 0.45) : (at.x < 0.0 ? vec3(0.55, 0.05, 0.03) : vec3(0.05, 0.33, 0.12));
		float across = min(abs(at.x), abs(abs(at.x) - 0.28));
		float worn = smoothstep(0.33, 0.42, fine * 0.55 + dirt * 0.45);
		base = mix(base, paint, step(across, 0.075) * worn);
	}

	// Damp runs down the walls, blotches elsewhere.
	float run = texture(noise, side.y > 0.6 ? flat_at * 0.5 : flat_at * vec2(1.1, 0.08)).r;
	base *= 1.0 - grime * 0.8 * smoothstep(0.45, 0.78, run * 0.6 + dirt * 0.4);
	base *= mix(1.0, 0.7 + fine * 0.6, grime);

	float wet = side.y > 0.6 ? smoothstep(0.52, 0.57, dirt * 0.75 + fine * 0.15 + puddles * 0.1) * step(0.01, puddles) : 0.0;
	ALBEDO = mix(base, base * 0.25, wet);
	ROUGHNESS = mix(low ? 0.42 : 0.78, 0.04, wet) - (side.y > 0.6 && puddles > 0.0 ? 0.22 * (1.0 - wet) : 0.0);
	SPECULAR = mix(0.4, 0.8, wet);
	float ripple = 0.75 + 0.5 * fine;
	EMISSION = wet * ripple * glint_strength * (glint * exp(-at.x * at.x * 1.6) * 0.55
			+ vec3(0.7, 0.85, 1.0) * exp(-pow((at.x - 0.42 - (at.z + 7.0) * -0.04) / 0.09, 2.0)) * smoothstep(-4.0, -6.0, at.z));
}
