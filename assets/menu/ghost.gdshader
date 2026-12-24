shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Somebody who is not here yet: a dark shape with a thin cold edge.

uniform vec3 inside : source_color = vec3(0.07, 0.092, 0.118);
uniform vec3 edge : source_color = vec3(0.23, 0.3, 0.36);

void fragment() {
	ALBEDO = mix(inside, edge, pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5));
}
