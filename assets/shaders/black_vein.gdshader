shader_type spatial;
// Black veins on somebody's skin, for the October 1988 clip. They bend with the body, so what they need is in their color:
// red is how far along a vein lies, from 0 where it began to 1 at the farthest tip, and green how thick it is, 1 for 2 cm.

uniform vec3 skin : source_color = vec3(0.045, 0.018, 0.026);
uniform vec3 vein : source_color = vec3(0.72, 0.1, 0.13);
uniform float grown = 0.0;
// 1 is one heavy beat.
uniform float beat : hint_range(0.0, 1.0) = 0.0;

varying float there;

void vertex() {
	there = smoothstep(0.0, 0.05, grown - COLOR.r);
	VERTEX += NORMAL * COLOR.g * 0.02 * (there * (1.0 + 0.7 * beat) - 1.0);
}

void fragment() {
	if (there < 0.02) {
		discard;
	}
	ALBEDO = skin;
	ROUGHNESS = 0.3;
	SPECULAR = 0.6;
	EMISSION = vein * beat * 0.35;
}
