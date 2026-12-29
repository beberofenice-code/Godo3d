shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, ambient_light_disabled, cull_disabled;
// The Stormglass, in his hands and in its case. What a face is stands in UV.x, see tools/bagakay/build_stormglass.gd.
// power: 0 is empty and dark, 1 is loaded. charge: the big shot, from 0 to 1. flash: just fired.

uniform float power = 1.0;
uniform float charge = 0.0;
uniform float flash = 0.0;
uniform float lit = 1.0;
uniform vec3 around : source_color = vec3(0.36, 0.42, 0.46);
// In his hands it never goes into a wall.
uniform float clip_scale = 1.0;

varying vec3 paint;
varying flat float kind;
varying float along;

// 1 at 0, and 0 from there on.
float off(float to, float x) { return 1.0 - smoothstep(0.0, to, x); }

void vertex() {
	paint = pow(COLOR.rgb, vec3(2.2));
	kind = UV.x;
	along = UV.y;
	Z_CLIP_SCALE = clip_scale;
}

float hash(float x) { return fract(sin(x * 91.7) * 4371.3); }

void fragment() {
	vec3 normal = normalize(NORMAL);
	float lamp = max(dot(normal, normalize(vec3(0.35, 0.55, 0.75))), 0.0);
	float rim = pow(1.0 - abs(normal.z), 3.0);
	float edge = pow(max(dot(normal, normalize(vec3(-0.5, 0.75, 0.35))), 0.0), 12.0);
	vec3 light = around * (0.60 + 0.40 * normal.y) + vec3(0.93, 0.95, 0.93) * lit * (0.10 + 0.58 * lamp);
	vec3 storm = vec3(0.20, 0.82, 1.0);
	float all = power * (0.8 + 0.5 * charge) + flash * 0.6;
	vec3 color = paint * light + vec3(0.55, 0.72, 0.80) * (rim * 0.10 + edge * 0.16) + storm * paint * all * (0.10 + 0.25 * flash);
	if (kind > 0.5) {
		float beat = 0.92 + 0.08 * sin(TIME * 5.0);
		if (kind > 1.5 && kind < 2.5) {
			// Lightning that wanders up and down inside the chamber.
			float tick = floor(TIME * 18.0);
			float band = 0.0;
			for (float i = 0.0; i < 3.0; i++) {
				float at = 0.045 + 0.125 * hash(tick + i * 7.0);
				band += off(0.022, abs(along - at));
			}
			beat = 0.72 + 0.5 * band;
		} else if (kind > 2.5 && kind < 3.5) {
			// Toward the muzzle, faster with the big shot.
			beat = 0.60 + 0.5 * smoothstep(0.4, 1.0, sin(along * 60.0 - TIME * (9.0 + 30.0 * charge)));
		}
		vec3 hot = mix(storm, vec3(0.86, 0.99, 1.0), clamp(0.30 + 0.6 * charge + flash + 0.25 * (beat - 0.9), 0.0, 1.0));
		color = mix(vec3(0.020, 0.075, 0.095), hot * 1.15 * beat, clamp(all, 0.0, 1.0));
	}
	ALBEDO = color;
}
