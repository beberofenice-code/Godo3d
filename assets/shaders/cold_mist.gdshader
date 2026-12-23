shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Cold air from the open freezer: a round, flat patch at ankle height that fades out at its edge.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.663, 0.776, 0.851);
instance uniform float strength = 0.5;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(noise, at.xz * 0.17 + vec2(TIME * 0.013, TIME * 0.008) + at.y * 2.0).r;
	float b = texture(noise, at.xz * 0.35 - vec2(TIME * 0.009, TIME * 0.014)).r;
	float round_edge = smoothstep(1.0, 0.1, length(UV - 0.5) * 2.0);
	ALBEDO = tint * 0.5;
	ALPHA = strength * round_edge * smoothstep(0.45, 1.05, a + b) * smoothstep(0.25, 1.4, length(VERTEX));
}
