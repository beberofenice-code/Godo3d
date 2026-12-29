shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// A ring that runs outward: flat on the ground, and one that always looks at him. age: 0 to 1.

uniform float age = 0.0;
uniform float faces = 0.0;
uniform float glow = 0.0;

// 1 at 0, and 0 from there on.
float off(float to, float x) { return 1.0 - smoothstep(0.0, to, x); }

void vertex() {
	if (faces > 0.5) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

void fragment() {
	float far = length(UV - 0.5) * 2.0;
	float at = 0.94 * (1.0 - pow(1.0 - age, 3.0));
	float ring = off(0.035, abs(far - at)) + off(0.16, abs(far - at)) * 0.30;
	float middle = off(0.55, far) * glow * pow(1.0 - age, 2.0);
	ALBEDO = mix(vec3(0.18, 0.75, 1.0), vec3(0.9, 1.0, 1.0), clamp(ring - 0.6 + middle, 0.0, 1.0)) * (ring * (1.0 - age) + middle) * 1.3;
}
