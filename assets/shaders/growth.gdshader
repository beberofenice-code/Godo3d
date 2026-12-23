shader_type spatial;
render_mode depth_draw_opaque;
// The growth. UV.x is how far along it a point lies, from 0 at the drain to 1 at the farthest tip. UV2.x is how thick
// it is there, in m. Only what lies below `grown` is there: past it the tubes shrink to nothing.

uniform vec3 skin : source_color = vec3(0.3, 0.095, 0.11);
uniform vec3 vein : source_color = vec3(0.72, 0.1, 0.13);
uniform float grown = 0.3;
// 0 is asleep, 1 is awake: how strongly it beats.
uniform float awake = 0.0;

varying float beat;

void vertex() {
	float there = smoothstep(0.0, 0.05, grown - UV.x);
	beat = pow(0.5 + 0.5 * sin(TIME * mix(1.2, 5.0, awake) - UV.x * 26.0), 3.0);
	float swell = mix(0.12, 0.35, awake) * beat;
	VERTEX += NORMAL * UV2.x * (there * (1.0 + swell) - 1.0);
}

void fragment() {
	ALBEDO = mix(skin, skin * 0.55, smoothstep(0.35, 0.65, abs(UV.y - 0.5) * 2.0));
	ROUGHNESS = 0.35;
	SPECULAR = 0.6;
	EMISSION = vein * beat * mix(0.03, 0.4, awake);
}
