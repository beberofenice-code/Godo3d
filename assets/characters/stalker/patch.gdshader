shader_type spatial;
// The stalker flat on a wall, sheet 04. Flat it is 5 cm thick and matte: the lamp finds no shine on it, only a wall that is
// too dark. When it swells it shines, and its ribs and its eyes light up. The mesh is from tools/build_tar_patch.gd.

uniform float swell : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sheen : source_color = vec3(0.227, 0.294, 0.361);
// In metres.
uniform float flat_thick = 0.05;
uniform float full_thick = 0.36;

varying vec2 at;

float line(float away, float half_width) {
	return smoothstep(half_width, half_width * 0.35, abs(away));
}

void vertex() {
	at = UV * 2.0 - 1.0;
	float heaves = (sin(TIME * 17.0 + at.x * 5.0) + sin(TIME * 23.0 + at.y * 7.0)) * 0.02 * swell;
	float thick = mix(flat_thick, full_thick, swell) + heaves * COLOR.r;
	VERTEX.xy *= 1.0 + 0.14 * swell;
	// Its lower end and the drips lie over the rail on the wall.
	VERTEX.z += COLOR.r * thick + mix(0.034, 0.004, smoothstep(-0.8, -0.5, at.y));
	NORMAL = normalize(vec3(UV2 * thick, 1.0));
}

void fragment() {
	ALBEDO = mix(vec3(0.004), vec3(0.02, 0.024, 0.031), swell);
	ROUGHNESS = mix(1.0, 0.2, swell);
	SPECULAR = 0.75 * swell;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 glow = sheen * edge * 0.4;
	// Four ribs, bent like a cage.
	float down = -at.y - 0.02 - at.x * at.x * 0.22;
	float rib = floor(down / 0.17);
	float inside = step(0.0, rib) * step(rib, 3.0) * smoothstep(0.52 - rib * 0.05, 0.4 - rib * 0.05, abs(at.x));
	glow += vec3(0.75, 0.82, 0.88) * line(fract(down / 0.17) * 0.17 - 0.085, 0.032) * inside * 0.8;
	// One dull eye behind the bandage, and three slits.
	vec2 eye = (at - vec2(-0.27, 0.36)) / vec2(0.15, 0.055);
	glow += vec3(0.7, 0.72, 0.66) * smoothstep(1.0, 0.5, length(eye)) * 0.5;
	float slit = 0.0;
	for (int i = 0; i < 3; i++) {
		vec2 from = at - vec2(0.3 + float(i) * 0.03, 0.46 - float(i) * 0.1);
		slit = max(slit, line(from.y + from.x * 0.45, 0.026) * smoothstep(0.17, 0.1, abs(from.x)));
	}
	glow += vec3(0.93, 0.96, 0.98) * slit * 1.3;
	EMISSION = glow * smoothstep(0.15, 0.9, swell);
}
