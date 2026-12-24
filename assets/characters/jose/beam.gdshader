shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The headlamp's cone in the air. It ignores the fog, so it is seen long before he is.

uniform vec3 beam_color : source_color = vec3(0.863, 0.933, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.16;

void fragment() {
	// UV.y runs from the lamp to the far end on the side of a cylinder mesh.
	float along = clamp(UV.y * 2.0, 0.0, 1.0);
	float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 1.5);
	ALBEDO = beam_color * strength * pow(1.0 - along, 2.0) * edge;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// OpenGL adds light after the colors are made for the screen, which makes it look weaker.
	ALBEDO *= 2.4;
#endif
}
