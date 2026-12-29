shader_type spatial;
render_mode unshaded, shadows_disabled;
// The sea in the clip before Craben: flat, with the low sun on it, and foam where it meets the sand at z = 0.

uniform vec3 deep : source_color = vec3(0.16, 0.30, 0.36);
uniform vec3 bright : source_color = vec3(1.0, 0.74, 0.44);
uniform float clock = 0.0;
uniform float sun_x = -14.0;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float far = -at.z;
	float comes = 0.7 * sin(clock * 0.8) + 0.35 * sin(at.x * 0.6 + clock * 0.5) + 0.2 * sin(at.x * 1.7);
	float ripple = sin(at.z * 2.1 + clock * 1.6 + 0.8 * sin(at.x * 0.7)) * sin(at.x * 0.9 + at.z * 0.5 + clock * 0.7);
	float swell = sin(at.z * 0.9 + clock * 1.1 + 0.6 * sin(at.x * 0.25));
	vec3 water = mix(deep, bright * vec3(0.46, 0.50, 0.58), smoothstep(3.0, 160.0, far));
	water += 0.05 * ripple * smoothstep(60.0, 4.0, far);
	float path = exp(-pow((at.x - sun_x * far * 0.02) / (1.6 + far * 0.10), 2.0));
	water += bright * path * (0.25 + 0.75 * smoothstep(0.1, 0.9, ripple)) * smoothstep(0.0, 14.0, far);
	float crest = smoothstep(0.90, 1.0, swell) * smoothstep(26.0, 6.0, far) * smoothstep(1.0, 4.0, far);
	float edge = smoothstep(0.55, 0.0, abs(far + 0.9 - comes));
	ALBEDO = mix(water, vec3(1.0, 0.93, 0.84), max(0.55 * crest, 0.85 * edge));
	ALPHA = smoothstep(-0.95, 1.2, far + comes * -1.0 + 0.6);
}
