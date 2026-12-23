shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// What the lantern throws through the rose on to the back wall of the chapel.
#include "rose.gdshaderinc"

uniform float violet_glow = 1.0;
uniform float amber_glow = 1.0;

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	float r = length(p);
	float dark = rose_shadow(p);
	vec3 light = vec3(0.8, 0.58, 0.34) * (0.55 + 0.25 * max(violet_glow, amber_glow)) * (1.0 - 0.4 * r);
	ALBEDO = mix(light, vec3(0.012, 0.008, 0.016), dark);
	ALPHA = (1.0 - smoothstep(0.93, 1.0, r)) * mix(0.62, 0.92, dark);
}
