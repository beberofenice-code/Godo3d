shader_type spatial;
render_mode cull_disabled;
// A sheet with something alive under it. COLOR.r is how far it gives way. UV is the place on the sheet in m.

uniform vec3 cloth : source_color = vec3(0.86, 0.87, 0.84);
uniform float restless : hint_range(0.0, 1.0) = 0.0;
// Seconds. The clip sets it.
uniform float clock = 0.0;
// The surgeon's window in the cloth, and how much of it is black by now.
uniform float window : hint_range(0.0, 1.0) = 0.0;
uniform vec3 skin : source_color = vec3(0.50, 0.53, 0.50);
uniform float stained : hint_range(0.0, 1.0) = 0.0;

const vec2 WINDOW_AT = vec2(0.0, 0.89);

void vertex() {
	// Two lumps that push up and wander.
	vec2 one = vec2(0.09 * sin(clock * 2.1), 0.95 + 0.16 * sin(clock * 1.3 + 0.8));
	vec2 two = vec2(0.10 * sin(clock * 2.9 + 2.0), 0.90 + 0.20 * sin(clock * 1.9 + 3.0));
	float up = 0.15 * exp(-dot(UV - one, UV - one) / 0.0085) * (0.55 + 0.45 * sin(clock * 6.3));
	up += 0.12 * exp(-dot(UV - two, UV - two) / 0.0060) * (0.5 + 0.5 * sin(clock * 8.7 + 1.0));
	VERTEX.y += max(up, 0.0) * restless * COLOR.r;
}

void fragment() {
	// Faces like everybody else's, although the sheet moves.
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL *= sign(dot(NORMAL, VIEW));
	vec2 off = UV - WINDOW_AT;
	float open = window * step(abs(off.x), 0.095) * step(abs(off.y), 0.11);
	float way = atan(off.y, off.x);
	float edge = 0.19 * stained + 0.022 * sin(way * 5.0 + 1.0) + 0.012 * sin(way * 11.0) - 0.034;
	float black = smoothstep(0.0, 0.008, edge - length(off * vec2(1.0, 0.8))) * step(0.01, stained);
	ALBEDO = mix(mix(cloth, skin, open), vec3(0.010, 0.008, 0.012), black);
	ROUGHNESS = mix(0.95, 0.2, black);
	SPECULAR = mix(0.1, 0.7, black);
}
