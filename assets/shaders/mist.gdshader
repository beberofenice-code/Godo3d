shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
// A card of thin mist. Only the lamps that hit it make it show, and it fades before you walk through it.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.16;

void fragment() {
	float drift = texture(noise, UV * vec2(0.7, 0.35) + vec2(TIME * 0.012, TIME * 0.004)).r;
	float soft = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x) * smoothstep(0.0, 0.6, UV.y) * smoothstep(1.0, 0.8, UV.y);
	ALBEDO = vec3(0.62, 0.7, 0.74);
	NORMAL = normalize(VIEW);
	ALPHA = strength * soft * smoothstep(0.35, 0.7, drift) * smoothstep(0.8, 2.4, length(VERTEX));
}
