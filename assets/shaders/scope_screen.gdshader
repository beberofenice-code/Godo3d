shader_type spatial;
render_mode unshaded;
// The little scope on the MRI console. x is the frequency in Hz, y the strength, 0 to 1.

uniform float on = 0.0;
uniform vec2 mine = vec2(15.0, 0.1);
uniform vec2 target = vec2(19.0, 0.8);

float wave(vec2 uv, vec2 w) {
	float x = 6.2832 * w.x * 0.15;
	float off = abs(0.5 - sin(x * uv.x) * w.y * 0.42 - uv.y);
	return smoothstep(0.035, 0.012, off / sqrt(1.0 + pow(x * w.y * 0.42 * cos(x * uv.x), 2.0) * 0.5));
}

void fragment() {
	float grid = max(step(0.96, fract(UV.x * 8.0)), step(0.95, fract(UV.y * 6.0)));
	vec3 lit = vec3(0.02, 0.07, 0.045) + vec3(0.03, 0.1, 0.06) * grid;
	lit += vec3(0.16, 0.55, 0.34) * wave(UV, target) * step(0.45, fract(UV.x * 16.0));
	lit += vec3(0.55, 1.0, 0.75) * wave(UV, mine);
	ALBEDO = mix(vec3(0.012, 0.016, 0.015), lit, on);
}
