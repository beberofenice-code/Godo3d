shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// A bolt along a flat strip: UV.x from one end to the other, UV.y across. age: from 0, just struck, to 1, gone.

uniform float age = 0.0;
uniform float seed = 0.0;
uniform float bends = 5.0;
uniform float core = 0.045;
uniform float strength = 1.0;
uniform float clip_scale = 1.0;

float hash(float x) { return fract(sin(x * 127.1 + seed * 31.7) * 43758.5); }

float jag(float x) {
	float i = floor(x);
	return mix(hash(i), hash(i + 1.0), x - i) - 0.5;
}

// 1 at 0, and 0 from there on.
float off(float to, float x) { return 1.0 - smoothstep(0.0, to, x); }

void vertex() {
	Z_CLIP_SCALE = clip_scale;
}

void fragment() {
	float ends = smoothstep(0.0, 0.12, UV.x) * (1.0 - smoothstep(0.88, 1.0, UV.x));
	float bolt = 0.0;
	for (float i = 0.0; i < 3.0; i++) {
		float way = 0.5 + (jag(UV.x * bends + i * 17.0) * 0.62 + jag(UV.x * bends * 3.1 + i * 9.0) * 0.26) * ends * (0.35 + 0.65 * i);
		float far = abs(UV.y - way);
		bolt += (off(core, far) * 1.6 + off(core * 5.0, far) * 0.30) / (1.0 + i * 1.4);
	}
	ALBEDO = mix(vec3(0.16, 0.70, 1.0), vec3(0.92, 1.0, 1.0), clamp(bolt - 0.5, 0.0, 1.0)) * bolt * (1.0 - age) * strength * smoothstep(0.0, 0.06, UV.y) * (1.0 - smoothstep(0.94, 1.0, UV.y));
}
