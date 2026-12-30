shader_type spatial;
// The black trail from the health center to the nest: scripts/bagakay/nest.gd. UV.x: m along it, UV.y: across.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

void fragment() {
	float side = abs(UV.y - 0.5) * 2.0;
	float drags = 0.5 + 0.5 * sin(UV.y * 31.0 + sin(UV.x * 1.3) * 1.6);
	float gaps = 0.5 + 0.5 * sin(UV.x * 0.9 + sin(UV.x * 2.7) * 1.4);
	float much = (0.62 + 0.38 * drags) * mix(0.55, 1.0, gaps) * (1.0 - side * side);
	ALBEDO = vec3(0.022, 0.017, 0.028);
	ALPHA = clamp(much * 1.25, 0.0, 0.94);
}
