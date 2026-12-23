shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A flat sheet of freezing mist over the floor of the morgue. It parts round the visitor nobody sees.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.45, 0.6, 0.6);
uniform float strength = 0.55;
uniform vec3 walker = vec3(0.0, -60.0, 0.0);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(noise, at.xz * 0.16 + vec2(TIME * 0.011, TIME * 0.006) + at.y * 0.7).r;
	float b = texture(noise, at.xz * 0.31 - vec2(TIME * 0.008, TIME * 0.013)).r;
	float edge = smoothstep(0.0, 0.2, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)) * 10.0);
	float d = distance(at.xz, walker.xz);
	float parted = smoothstep(0.35, 0.75, d);
	float bank = exp(-pow((d - 0.85) * 5.0, 2.0));
	ALBEDO = tint * (0.42 + 0.3 * bank);
	ALPHA = min(strength * edge * parted * (smoothstep(0.6, 1.25, a + b) + 0.6 * bank) * smoothstep(0.25, 1.4, length(VERTEX)), 0.8);
}
