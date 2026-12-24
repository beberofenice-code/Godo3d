shader_type spatial;
// The cell's back wall. Whole at first. Once torn, the bare concrete shows 0.15 m behind the padding,
// with tally marks and chalked rings.

#include "padding.gdshaderinc"

/** What is behind the padding, 3.6 m across. R: the rings. G: the small tally marks. B: how far inside the tear, from -0.3 to 0.72 m. */
uniform sampler2D behind_it : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 vinyl : source_color = vec3(0.549, 0.51, 0.396);
uniform vec3 concrete : source_color = vec3(0.42, 0.427, 0.412);
uniform vec3 stuffing : source_color = vec3(0.725, 0.71, 0.635);
uniform vec3 blood : source_color = vec3(0.33, 0.07, 0.065);
uniform vec3 chalk : source_color = vec3(0.85, 0.847, 0.804);
uniform bool torn = false;
/** How far the rings have turned, in radians. */
uniform float turn = 0.0;
/** The large tally marks: for the outer, middle and inner ring, mission 08. */
uniform ivec3 marks = ivec3(0);

const float THICK = 0.15;
/** Middle of the rings, from the middle of the wall. */
const vec2 MIDDLE = vec2(0.0, 0.06);
const float ACROSS = 3.6;

varying vec2 at;
varying vec3 world;

void vertex() {
	at = VERTEX.xy;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 look_behind(vec2 from_middle) {
	return texture(behind_it, vec2(0.5) + vec2(from_middle.x, -from_middle.y) / ACROSS).rgb;
}

// Above 0 inside the tear, in m from its ragged edge.
float tear(vec2 p) {
	return look_behind(p - MIDDLE).b * 1.02 - 0.3;
}

float line(vec2 p, vec2 a, vec2 b, float width) {
	vec2 ab = b - a;
	float d = length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
	return 1.0 - smoothstep(width * 0.6, width, d);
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
	vec3 cushion = texture(cushions, vec2(at.x, -at.y) / vec2(1.68, 2.0)).rgb;
	vec3 normal = quilt_normal(cushion);
	vec3 color = worn(vinyl, cushion.b, vec2(world.x + world.z, world.y), world.y - FLOOR);
	float rough = 0.42 + 0.3 * (1.0 - cushion.b);
	if (torn) {
		float hole = tear(at);
		if (hole > 0.0) {
			// Look on to the concrete behind.
			vec3 look = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), dot(VIEW, NORMAL));
			vec2 p = at - look.xy / max(look.z, 0.15) * THICK;
			vec3 wall = look_behind(p - MIDDLE);
			float behind = wall.b * 1.02 - 0.3;
			float grain = texture(dirt, p * 2.3).r;
			float stain = texture(dirt, p * vec2(0.5, 0.3) + 0.2).r;
			normal = vec3(0.0, 0.0, 1.0);
			rough = 0.95;
			if (behind < 0.0) {
				color = stuffing * mix(0.25, 1.05, smoothstep(0.25, 0.65, texture(dirt, p * 4.0).r)) * vec3(1.0, 0.94, 0.8);
			} else {
				color = concrete * mix(0.28, 0.85, smoothstep(0.25, 0.65, grain)) * mix(vec3(0.5, 0.47, 0.42), vec3(1.0), smoothstep(0.32, 0.55, stain));
				float seam = abs(fract((p.y + 0.05) / 0.8) - 0.5) * 0.8;
				color *= 1.0 - 0.45 * (1.0 - smoothstep(0.003, 0.012, seam));
				color = mix(color, chalk, wall.g * 0.9);
				vec2 q = p - MIDDLE;
				q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q;
				color = mix(color, blood, look_behind(q).r * 0.95);
				if (marks.x > 0) {
					vec2 m = p - MIDDLE;
					vec2 row = m.y > 0.62 ? marks_row(m - vec2(0.0, 0.79), marks.x) : m.y > 0.24 ? marks_row(m - vec2(0.0, 0.45), marks.y) : marks_row(m, marks.z);
					color = mix(color, concrete * mix(0.5, 0.75, grain), row.y * 0.92);
					color = mix(color, chalk * 1.1, row.x);
				}
				// The torn edge throws a shadow in there.
				color *= smoothstep(-0.02, 0.2, behind) * 0.65 + 0.35;
			}
		} else {
			// The vinyl is stretched and creased around it.
			color *= smoothstep(0.0, 0.07, -hole) * 0.55 + 0.45;
		}
	}
	NORMAL_MAP = normal * 0.5 + 0.5;
	ALBEDO = color * (1.0 - 0.45 * cage(world));
	ROUGHNESS = rough;
}
