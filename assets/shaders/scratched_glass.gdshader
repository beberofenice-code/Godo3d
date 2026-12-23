shader_type spatial;
render_mode cull_disabled;
// Wired glass with sets of scratches. The picture has how deep they are in red, and which set they belong to in green.

uniform sampler2D marks : filter_linear;
uniform sampler2D sets : filter_nearest;
uniform int shown = 5;
uniform vec2 size = vec2(3.2, 1.6);
uniform vec3 glass : source_color = vec3(0.663, 0.859, 0.91);

void fragment() {
	vec2 at = UV * size;
	vec2 mesh = abs(fract(vec2(at.x + at.y, at.x - at.y) / 0.11) - 0.5) * 0.11;
	float width = max(0.0022, 0.7 * fwidth(at.x));
	float wire = (1.0 - smoothstep(0.0, width, min(mesh.x, mesh.y))) * 0.0022 / width;
	float set = floor(texture(sets, UV).g * 255.0 / 16.0 + 0.5);
	float mark = set < float(shown) ? texture(marks, UV).r : 0.0;
	ALBEDO = mix(mix(glass, vec3(0.2, 0.23, 0.24), wire), vec3(0.93, 0.96, 0.97), mark);
	EMISSION = vec3(0.05, 0.06, 0.065) * mark;
	ROUGHNESS = mix(0.2, 0.8, mark);
	ALPHA = max(max(0.1, wire * 0.5), mark * 0.92);
}
