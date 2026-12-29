shader_type spatial;
render_mode cull_disabled;
// What grows out of the infected of Bagakay: black, wet, and never still. bright: 1 is alive, more is hurt or in his lamp,
// 0 is dead.

uniform float bright = 1.0;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 color = OUTPUT_IS_SRGB
			? mix(1.055 * pow(COLOR.rgb, vec3(1.0 / 2.4)) - 0.055, COLOR.rgb * 12.92, lessThan(COLOR.rgb, vec3(0.0031308)))
			: COLOR.rgb;
	ALBEDO = color;
	ROUGHNESS = 0.22;
	SPECULAR = 0.7;
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
	float crawls = smoothstep(0.55, 1.0, sin(at.y * 46.0 + sin(at.x * 38.0) * 1.6 - TIME * 3.4) * 0.5 + 0.5);
	EMISSION = vec3(0.17, 0.13, 0.24) * (edge * 0.9 + crawls * 0.22) * bright;
}
