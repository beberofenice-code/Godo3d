shader_type spatial;
render_mode unshaded, shadows_disabled;
// One of them, struck by the Stormglass: from where it was hit the body turns into cracked glass. spread: 0 to 1.

uniform float spread = 0.0;
uniform float from_y = 1.1;
uniform float bright = 1.0;

varying vec3 at;

// 1 at 0, and 0 from there on.
float off(float to, float x) { return 1.0 - smoothstep(0.0, to, x); }

void vertex() {
	at = VERTEX;
}

vec3 hash3(vec3 p) {
	return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5);
}

void fragment() {
	vec3 p = at * 9.0;
	vec3 cell = floor(p);
	float near = 9.0;
	float next = 9.0;
	float tone = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 c = cell + vec3(float(x), float(y), float(z));
		vec3 h = hash3(c);
		float far = distance(p, c + h);
		if (far < near) { next = near; near = far; tone = h.x; } else if (far < next) { next = far; }
	}
	float crack = off(0.11, next - near);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float reach = spread * 1.5 - abs(at.y - from_y);
	if (reach < 0.0 && spread < 1.0) {
		ALBEDO = vec3(0.10, 0.11, 0.12);
	} else {
		ALBEDO = (vec3(0.05, 0.30, 0.40) * (0.5 + tone) + vec3(0.10, 0.45, 0.58) * rim + vec3(0.50, 0.95, 1.0) * crack) * bright
				+ vec3(0.8, 1.0, 1.0) * off(0.16, reach) * step(spread, 0.99);
	}
}
