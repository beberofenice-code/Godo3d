shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Three stained-glass lancets in a lightbox, 3.9 x 2.3 m. The middle one is cracked and holds the rose of mission 08.
// One pane is missing.
#include "rose.gdshaderinc"

uniform vec3 violet : source_color = vec3(0.56, 0.4, 0.67);
uniform vec3 amber : source_color = vec3(0.88, 0.63, 0.3);
uniform float violet_glow = 1.0;
uniform float amber_glow = 1.0;

const vec3 LEAD = vec3(0.012, 0.009, 0.016);

// Distance to the edge of a pointed window, below 0 inside. From its foot, half width 0.52.
float lancet(vec2 p, float top) {
	float round_from = top - 0.55;
	float width = p.y < round_from ? 0.52 : 0.52 * sqrt(max(1.0 - pow((p.y - round_from) / 0.55, 2.0), 0.0));
	return max(max(abs(p.x) - width, -p.y), p.y - top);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 3.9, (1.0 - UV.y) * 2.3 - 0.13);
	float which = clamp(floor(p.x / 1.25 + 0.5), -1.0, 1.0);
	p.x -= which * 1.25;
	float top = which == 0.0 ? 2.04 : 1.77;
	float edge = lancet(p, top);
	vec2 c = p - vec2(0.0, 0.87);
	float r = length(c);
	float part = (atan(c.y, c.x) / TAU + 0.5) * 12.0;
	float n = mod(floor(part) + which + 1.0, 2.0);
	vec3 color = n < 0.5 ? violet * violet_glow : amber * amber_glow;
	color *= 0.75 + 0.35 * fract(sin(floor(part) * 12.9 + which * 7.0) * 43.7);
	color += vec3(1.0, 0.9, 0.7) * 0.5 * max(violet_glow, amber_glow) * exp(-r * 4.0);
	// No two pieces have the same tint, and dirt has gathered along the edges.
	float ring = step(0.3, r) + step(0.62, r);
	color *= 0.78 + 0.4 * fract(sin(floor(part) * 7.3 + ring * 31.7 + which * 3.1) * 91.7);
	color *= 0.9 + 0.1 * sin(p.x * 61.0 + 3.0 * sin(p.y * 23.0)) * sin(p.y * 47.0);
	color *= 0.45 + 0.55 * smoothstep(0.0, 0.14, -edge);
	float near = min(fract(part), 1.0 - fract(part)) * r * TAU / 12.0;
	float lead = 1.0 - smoothstep(0.012, 0.022, near);
	lead = max(lead, 1.0 - smoothstep(0.014, 0.024, abs(r - 0.3)));
	lead = max(lead, 1.0 - smoothstep(0.014, 0.024, abs(r - 0.62)));
	lead = max(lead, smoothstep(-0.045, -0.035, edge));
	if (which == 1.0 && r > 0.3 && r < 0.62 && floor(part) == 4.0) {
		lead = 1.0;
	}
	if (which == 0.0) {
		if (r < 0.5) {
			color = rose(c / 0.5, violet * violet_glow, amber * amber_glow, vec3(1.0, 0.95, 0.82) * max(violet_glow, amber_glow), LEAD);
			lead = 0.0;
		}
		float crack = 0.09 * (abs(fract(c.y * 1.7) - 0.5) * 4.0 - 1.0);
		color += vec3(0.9) * max(violet_glow, amber_glow) * (1.0 - smoothstep(0.004, 0.012, abs(c.x - crack)));
	}
	ALBEDO = mix(color, LEAD, clamp(lead, 0.0, 1.0));
}
