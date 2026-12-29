shader_type sky;
// The sun shines over Bagakay, and it does not help.

global uniform float bagakay_day;
const vec3 HORIZON = vec3(0.205, 0.215, 0.215);
const vec3 TOP = vec3(0.070, 0.078, 0.088);

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec2 at = EYEDIR.xz / (up + 0.18) * 1.6 + TIME * 0.006;
	float cloud = noise(at) * 0.55 + noise(at * 2.3 + 4.0) * 0.30 + noise(at * 5.1) * 0.15;
	vec3 look = mix(HORIZON, TOP, smoothstep(0.0, 0.75, up));
	look *= 0.62 + 0.85 * smoothstep(0.32, 0.75, cloud);
	look = mix(HORIZON, look, smoothstep(0.02, 0.20, up));
	// Pale, behind the clouds, with a ring round it.
	float sun = dot(EYEDIR, normalize(vec3(0.45, 0.40, -0.60)));
	look += vec3(0.75, 0.72, 0.62) * smoothstep(0.9990, 0.9995, sun) * (0.55 + 0.45 * cloud) + vec3(0.16, 0.15, 0.13) * pow(max(sun, 0.0), 60.0);
	COLOR = look * bagakay_day;
}
