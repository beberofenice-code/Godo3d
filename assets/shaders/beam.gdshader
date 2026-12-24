shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
// The light shaft under the theatre lamp: a cone that fades downward and at its edge.

uniform vec3 color : source_color = vec3(0.93, 0.96, 0.98);
uniform float glow = 1.0;

void fragment() {
	float edge = pow(abs(dot(NORMAL, VIEW)), 1.6);
	ALBEDO = color * glow * edge * mix(0.2, 0.015, smoothstep(0.0, 0.9, UV.y));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// OpenGL adds light after the colors are made for the screen, which makes it look weaker.
	ALBEDO *= 2.4;
#endif
}
