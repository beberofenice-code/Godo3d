shader_type canvas_item;
// The rose in the puzzle frame, with eight stops round its rim. With the lantern behind it, the shadow.
#include "rose.gdshaderinc"

/** 0 outer, 1 middle, 2 inner. */
uniform int chosen = 0;
/** 0: the glass. 1: the shadow it throws. */
uniform float shone = 0.0;

const float RIM = 0.9;

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	float r = length(p) / RIM;
	vec3 glass = rose(p / RIM, vec3(0.36, 0.24, 0.47), vec3(0.72, 0.48, 0.2), vec3(1.0, 0.95, 0.82), vec3(0.02, 0.016, 0.026));
	float from = chosen == 0 ? 0.6667 : chosen == 1 ? 0.3333 : 0.0;
	float in_ring = step(from, r) * step(r, from + 0.3333);
	glass *= 0.62 + 0.55 * in_ring;
	vec3 light = vec3(0.86, 0.68, 0.42) * (1.1 - 0.45 * r);
	vec3 color = mix(glass, mix(light, vec3(0.03, 0.02, 0.04), rose_shadow(p / RIM)), shone);
	// Eight stops, the one at the top is the start.
	float part = atan(p.x, p.y) / TAU * 8.0;
	float near = abs(fract(part + 0.5) - 0.5) * TAU / 8.0 * r;
	float top = step(abs(part), 0.5);
	float tick = 1.0 - smoothstep(0.012 + 0.014 * top, 0.02 + 0.014 * top, near);
	float rim = step(1.0, r);
	color = mix(color, mix(vec3(0.36, 0.42, 0.47), vec3(0.32, 0.82, 0.55), top), rim);
	COLOR = vec4(color, mix(1.0, tick * step(1.02, r) * step(r, 1.1), rim));
}
