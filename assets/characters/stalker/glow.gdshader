shader_type spatial;
render_mode cull_disabled;
// Its ribs and eyes. They glow and fade like a slow breath, faster when it hunts.

uniform float glow : hint_range(0.0, 1.0) = 0.16;
uniform float hunts : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 color = OUTPUT_IS_SRGB ? pow(COLOR.rgb, vec3(1.0 / 2.2)) : COLOR.rgb;
	float slow = 0.5 + 0.5 * sin(TIME * TAU / 1.8);
	float fast = 0.5 + 0.5 * sin(TIME * TAU / 0.7);
	ALBEDO = color * 0.75;
	ROUGHNESS = 0.4;
	// The eyes are the whitest part, and never go dark.
	float eyes = smoothstep(0.62, 0.75, COLOR.r) * step(COLOR.r, COLOR.b);
	EMISSION = color * (glow + eyes * 0.75) * mix(max(eyes * 0.8, 0.35 + 0.65 * slow), 0.8 + 1.2 * fast, hunts);
}
