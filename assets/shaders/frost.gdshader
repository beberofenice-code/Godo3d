shader_type canvas_item;
// Frost that creeps in from the edges of the picture while he lies in the cold drawer.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float amount = 0.0;

void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	float edge = max(q.x, q.y) * 0.7 + length(q) * 0.3;
	float ice = texture(noise, UV * vec2(4.0, 2.0)).r * 0.5 + texture(noise, UV * vec2(11.0, 5.0)).r * 0.5;
	float grown = smoothstep(0.0, 0.35, edge + (ice - 0.5) * 0.9 - mix(1.45, 0.75, amount));
	COLOR = vec4(mix(vec3(0.55, 0.7, 0.74), vec3(0.92, 0.97, 1.0), ice), grown * 0.8);
}
