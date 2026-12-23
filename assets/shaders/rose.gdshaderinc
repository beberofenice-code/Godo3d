// The rose in the chapel window, mission 08: three rings of eight panes that turn, and the shadow they throw.
// Points are given from its middle, radius 1, y up. Rings in the order outer, middle, inner.

/** How far each ring stands turned, in stops, clockwise. */
uniform vec3 turned = vec3(0.0);
/** The same, from where the shadow is whole. */
uniform vec3 off = vec3(0.0);
/** The whole shadow. */
uniform sampler2D mask : filter_linear, repeat_disable;

float of_ring(float r, vec3 values) {
	return r > 0.6667 ? values.x : r > 0.3333 ? values.y : values.z;
}

vec3 rose(vec2 p, vec3 violet, vec3 amber, vec3 clear, vec3 lead) {
	float r = length(p);
	float part = atan(p.x, p.y) / TAU * 8.0 - of_ring(r, turned) + 0.5;
	float pane = mod(floor(part), 8.0);
	float other = mod(pane + floor(min(r, 0.999) * 3.0), 2.0);
	vec3 color = mix(violet, amber, other);
	color *= 0.8 + 0.3 * fract(sin(pane * 12.9 + floor(r * 3.0) * 7.0) * 43.7);
	if (pane < 0.5) {
		color = clear;
	}
	float near = min(fract(part), 1.0 - fract(part)) * r * TAU / 8.0;
	float line = 1.0 - smoothstep(0.018, 0.034, near);
	line = max(line, 1.0 - smoothstep(0.02, 0.036, abs(r - 0.3333)));
	line = max(line, 1.0 - smoothstep(0.02, 0.036, abs(r - 0.6667)));
	line = max(line, smoothstep(0.95, 0.965, r));
	return mix(color, lead, line);
}

/** 1 where the shadow falls. */
float rose_shadow(vec2 p) {
	float a = of_ring(length(p), off) * TAU / 8.0;
	vec2 q = vec2(cos(a) * p.x - sin(a) * p.y, sin(a) * p.x + cos(a) * p.y);
	return texture(mask, vec2(q.x, -q.y) * 0.5 + 0.5).r;
}
