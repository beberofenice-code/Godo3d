shader_type spatial;
// The cell's back wall. Whole at first. Once torn, the bare concrete shows 0.15 m behind the padding,
// with tally marks and chalked rings.

#include "padding.gdshaderinc"

uniform vec3 vinyl : source_color = vec3(0.549, 0.51, 0.396);
uniform vec3 concrete : source_color = vec3(0.42, 0.427, 0.412);
uniform vec3 stuffing : source_color = vec3(0.725, 0.71, 0.635);
uniform vec3 blood : source_color = vec3(0.369, 0.129, 0.129);
uniform vec3 chalk : source_color = vec3(0.85, 0.847, 0.804);
uniform bool torn = false;
/** How far the rings have turned, in radians. */
uniform float turn = 0.0;
/** The large tally marks: for the outer, middle and inner ring, mission 08. */
uniform ivec3 marks = ivec3(0);

const float THICK = 0.15;
/** Middle of the rings, from the middle of the wall. */
const vec2 MIDDLE = vec2(0.0, 0.06);
const float RING = 0.984;

varying vec2 at;
varying vec3 world;

void vertex() {
	at = VERTEX.xy;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Above 0 inside the tear, in m from its ragged edge.
float tear(vec2 p) {
	p -= MIDDLE;
	float a = atan(p.y / 0.86, p.x) / TAU * 30.0 + 15.0;
	float n = floor(a);
	vec2 r = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		float k = mod(n + float(i), 30.0);
		r[i] = (mod(k, 2.0) < 0.5 ? 1.2 : 1.52) * (0.87 + 0.22 * hash(vec2(k, 3.0)));
	}
	return mix(r.x, r.y, a - n) - length(p / vec2(1.02, 0.86));
}

float line(vec2 p, vec2 a, vec2 b, float width) {
	vec2 ab = b - a;
	float d = length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
	return 1.0 - smoothstep(width * 0.6, width, d);
}

float ring(float r, float at_r, float width) {
	return 1.0 - smoothstep(width * 0.6, width, abs(r - at_r));
}

vec2 spoke(float i, float n, float r) {
	float a = i / n * TAU + PI / 2.0;
	return vec2(cos(a), sin(a)) * r;
}

float rings(vec2 p) {
	float r = length(p);
	if (r > RING + 0.05) {
		return 0.0;
	}
	float s = ring(r, RING, 0.022);
	s = max(s, ring(r, RING * 0.907, 0.011));
	s = max(s, ring(r, RING * 0.653, 0.018));
	s = max(s, ring(r, RING * 0.587, 0.01));
	s = max(s, ring(r, RING * 0.307, 0.016));
	s = max(s, 1.0 - smoothstep(0.06, 0.075, r));
	for (int i = 0; i < 7; i++) {
		s = max(s, line(p, spoke(float(i), 7.0, RING * 0.907), spoke(float(i) + 3.0, 7.0, RING * 0.907), 0.015));
		s = max(s, ring(length(p - spoke(float(i) + 0.5, 7.0, RING * 0.78)), 0.055, 0.011));
	}
	for (int i = 0; i < 3; i++) {
		s = max(s, line(p, spoke(float(i) + 0.5, 3.0, RING * 0.587), spoke(float(i) + 1.5, 3.0, RING * 0.587), 0.014));
	}
	float tick = abs(fract(atan(p.y, p.x) / TAU * 28.0) - 0.5) / 28.0 * TAU * r;
	s = max(s, (1.0 - smoothstep(0.006, 0.011, tick)) * step(RING * 0.92, r) * step(r, RING * 0.98));
	return s;
}

// Groups of five, 8 cm tall.
float tallies(vec2 p) {
	vec2 size = vec2(0.15, 0.135);
	vec2 n = floor(p / size);
	vec2 f = p - n * size - vec2(0.025 + 0.02 * hash(n), 0.025);
	float r = length((n + 0.5) * size - MIDDLE);
	if (r < RING * 0.62 || (r > RING * 0.86 && r < RING * 1.06) || hash(n + 7.0) < 0.12) {
		return 0.0;
	}
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		float x = float(i) * 0.021 + 0.004 * hash(n + float(i));
		s = max(s, line(f, vec2(x, 0.0), vec2(x + 0.004, 0.082), 0.005));
	}
	return max(s, line(f, vec2(-0.012, 0.015), vec2(0.078, 0.068), 0.005));
}

// One row of large marks and an arrow to the right. x: the chalk, y: the wall rubbed clean behind it.
vec2 marks_row(vec2 p, int n) {
	float wide = n < 6 ? float(min(n - 1, 3)) * 0.05 : 0.23 + float(n - 6) * 0.05;
	vec2 f = p + vec2(wide * 0.5 + 0.08, 0.07);
	float s = 0.0;
	for (int i = 0; i < n; i++) {
		if (i == 4) {
			s = max(s, line(f, vec2(-0.03, 0.03), vec2(0.18, 0.11), 0.012));
		} else {
			float x = i < 4 ? float(i) * 0.05 : 0.23 + float(i - 5) * 0.05;
			s = max(s, line(f, vec2(x, 0.0), vec2(x + 0.006, 0.14), 0.012));
		}
	}
	vec2 g = f - vec2(wide + 0.07, 0.07);
	s = max(s, line(g, vec2(0.0), vec2(0.09, 0.0), 0.009));
	s = max(s, line(g, vec2(0.09, 0.0), vec2(0.06, 0.025), 0.009));
	s = max(s, line(g, vec2(0.09, 0.0), vec2(0.06, -0.025), 0.009));
	vec2 box = abs(p) - vec2(wide * 0.5 + 0.14, 0.105);
	return vec2(s, 1.0 - smoothstep(-0.02, 0.01, max(box.x, box.y)));
}

void fragment() {
	vec4 pad = quilt(at, false);
	vec3 normal = normalize(vec3(pad.xy * 0.55, 1.0));
	vec3 color = vinyl * (1.0 - 0.75 * pad.z) * (1.0 - 0.6 * pad.w);
	float rough = 0.55;
	if (torn) {
		float hole = tear(at);
		if (hole > 0.0) {
			// Look on to the concrete behind.
			vec3 look = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), dot(VIEW, NORMAL));
			vec2 slide = look.xy / max(look.z, 0.15) * THICK;
			vec2 p = at - slide;
			float behind = tear(p);
			normal = vec3(0.0, 0.0, 1.0);
			rough = 0.95;
			if (behind < 0.0) {
				color = stuffing * (0.55 + 0.35 * hash(floor(p * 60.0)));
			} else {
				float grain = hash(floor(p * 90.0));
				float stain = hash(floor(p * 5.0)) * 0.12 + 0.05 * sin(p.x * 7.0 + p.y * 3.0);
				color = concrete * (0.8 + 0.12 * grain + stain);
				float seam = abs(fract((p.y + 0.05) / 0.8) - 0.5) * 0.8;
				color *= 1.0 - 0.3 * (1.0 - smoothstep(0.004, 0.01, seam));
				color = mix(color, chalk, tallies(p) * (0.6 + 0.35 * grain));
				vec2 q = p - MIDDLE;
				q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q;
				color = mix(color, blood, rings(q) * (0.65 + 0.35 * grain));
				if (marks.x > 0) {
					vec2 m = p - MIDDLE;
					vec2 row = m.y > 0.62 ? marks_row(m - vec2(0.0, 0.79), marks.x) : m.y > 0.24 ? marks_row(m - vec2(0.0, 0.45), marks.y) : marks_row(m, marks.z);
					color = mix(color, concrete * 0.62, row.y * 0.92);
					color = mix(color, chalk * 1.1, row.x);
				}
				// The torn edge throws a shadow in there.
				color *= smoothstep(-0.02, 0.16, behind) * 0.6 + 0.4;
			}
		} else {
			color *= smoothstep(0.0, 0.05, -hole) * 0.5 + 0.5;
		}
	}
	NORMAL_MAP = normal * 0.5 + 0.5;
	ALBEDO = color * (1.0 - 0.45 * cage(world));
	ROUGHNESS = rough;
}
