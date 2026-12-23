shader_type canvas_item;
// 1988 video tape: moving grain and faint lines. Only draws over the picture, so it needs no copy of it.

uniform float amount : hint_range(0.0, 1.0) = 0.5;

float random(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	float frame = floor(mod(TIME, 60.0) * 15.0);
	float grain = random(floor(FRAGCOORD.xy / 2.0) + frame * vec2(17.0, 31.0)) - 0.5;
	float line = step(0.5, fract(FRAGCOORD.y / 4.0)) * 0.05;
	COLOR = grain > 0.0 ? vec4(0.8, 0.88, 1.0, grain * 0.14 * amount) : vec4(0.0, 0.0, 0.0, (line - grain * 0.35) * amount);
}
