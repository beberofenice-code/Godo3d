shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, ambient_light_disabled;
// His own hands and what he holds. No lamp of the hospital has to reach them: they only know how bright his own lamp is.
// They are drawn close to the eye, so they never go into a wall.

uniform vec3 sleeve : source_color = vec3(0.302, 0.349, 0.278);
// The lamp on his chest, from 0 to 1, and what light there is without it.
uniform float lit = 1.0;
uniform vec3 around : source_color = vec3(0.30, 0.34, 0.37);

varying vec3 paint;

void vertex() {
	vec3 color = pow(COLOR.rgb, vec3(2.2));
	paint = mix(sleeve * color, color, step(0.5, COLOR.a));
	Z_CLIP_SCALE = 0.35;
}

void fragment() {
	vec3 normal = normalize(NORMAL);
	// From behind and to the right of him, and back from the walls ahead.
	float lamp = max(dot(normal, normalize(vec3(0.35, 0.55, 0.75))), 0.0);
	float rim = pow(1.0 - abs(normal.z), 3.0);
	vec3 light = around * (0.55 + 0.45 * normal.y) + vec3(0.93, 0.95, 0.93) * lit * (0.14 + 0.62 * lamp);
	// The dark takes the color out of the skin.
	vec3 dull = mix(vec3(dot(paint, vec3(0.3, 0.55, 0.15))), paint, 0.74);
	ALBEDO = dull * light + vec3(0.498, 0.576, 0.612) * rim * (0.05 + 0.13 * lit);
}
