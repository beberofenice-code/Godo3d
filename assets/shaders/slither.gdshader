shader_type spatial;
// What was inside case 14, for the October 1988 clip. UV.x is how far along a cord lies, UV2.x how thick it is in m, and
// COLOR.r how much it sways. Only what lies between `tail` and `head` is there, so it can creep along its way and be gone.

uniform vec3 skin : source_color = vec3(0.022, 0.018, 0.024);
uniform vec3 vein : source_color = vec3(0.72, 0.1, 0.13);
uniform float head = 0.0;
uniform float tail = -0.2;
uniform float sways : hint_range(0.0, 1.0) = 1.0;

varying float beat;
varying float there;

void vertex() {
	there = smoothstep(0.0, 0.08, head - UV.x) * smoothstep(0.0, 0.07, UV.x - tail);
	beat = pow(0.5 + 0.5 * sin(TIME * 7.0 - UV.x * 34.0), 3.0);
	VERTEX += NORMAL * UV2.x * (there * (0.75 + 0.45 * beat) - 1.0);
	float to = COLOR.r * sways;
	VERTEX += vec3(sin(TIME * 2.9 + UV.x * 23.0 + VERTEX.z * 9.0), 0.4 * sin(TIME * 4.1 + UV.x * 31.0), cos(TIME * 2.3 + UV.x * 19.0 + VERTEX.x * 9.0)) * 0.07 * to;
}

void fragment() {
	if (there < 0.02) {
		discard;
	}
	ALBEDO = skin;
	ROUGHNESS = 0.16;
	SPECULAR = 0.8;
	EMISSION = vein * beat * 0.10;
}
