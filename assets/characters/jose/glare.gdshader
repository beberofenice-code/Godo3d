shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Glow round a lamp. With a high aim it is strongest when the lamp points at you, with 0 it is the same from all sides.
// Also used by Pedro's radio.

uniform vec3 glare_color : source_color = vec3(0.863, 0.933, 1.0);
uniform float strength : hint_range(0.0, 2.0) = 0.9;
uniform float aim : hint_range(0.0, 10.0) = 6.0;

varying float facing;

void vertex() {
	vec3 lamp = MODEL_MATRIX[3].xyz;
	facing = clamp(dot(normalize(CAMERA_POSITION_WORLD - lamp), normalize(-MODEL_MATRIX[2].xyz)), 0.0, 1.0);
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = glare_color * strength * pow(max(0.0, 1.0 - d), 3.0) * pow(max(facing, 0.001), aim);
}
