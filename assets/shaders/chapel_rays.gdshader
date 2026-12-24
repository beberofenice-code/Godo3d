shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, shadows_disabled;
// Colored bars of light across the chapel floor, out of the window.

uniform vec3 violet : source_color = vec3(0.56, 0.4, 0.69);
uniform vec3 amber : source_color = vec3(0.761, 0.518, 0.22);
uniform float violet_glow = 1.0;
uniform float amber_glow = 1.0;
uniform vec2 window = vec2(-26.0, -2.3);

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - window;
}

void fragment() {
	float turn = atan(at.x, -at.y);
	float far = length(at);
	turn += 0.05 * step(5.0, far) - 0.04 * step(7.5, far);
	float side = sin(turn * 9.0 + 0.6);
	float width = 0.3 + 0.3 * sin(turn * 5.3 + 1.0);
	float beam = smoothstep(width, width + 0.3, abs(side));
	vec3 color = side > 0.0 ? amber * amber_glow : violet * violet_glow;
	ALBEDO = color * beam * 0.26 * exp(-far * 0.17) * smoothstep(1.55, 1.2, abs(turn));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// OpenGL adds light after the colors are made for the screen, which makes it look weaker.
	ALBEDO *= 2.4;
#endif
}
