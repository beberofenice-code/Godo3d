shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Where an arm of the giant will come down: a ring that closes on its middle. part: 0 it has begun, 1 it lands.

uniform float part = 0.0;

void fragment() {
	float far = length(UV - vec2(0.5)) * 2.0;
	float edge = smoothstep(0.80, 0.86, far) * (1.0 - smoothstep(0.92, 0.98, far));
	float closes = 1.0 - smoothstep(0.0, 0.07, abs(far - mix(0.88, 0.05, part)));
	float inside = (1.0 - smoothstep(0.86, 0.92, far)) * (0.18 + 0.30 * part);
	ALBEDO = mix(vec3(0.95, 0.16, 0.08), vec3(1.0, 0.85, 0.35), closes);
	ALPHA = clamp(edge * 0.95 + closes * 0.85 * step(far, 0.9) + inside, 0.0, 1.0);
}
