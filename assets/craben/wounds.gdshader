shader_type canvas_item;
// Red edges: how badly he is hurt, 0 to 1, and the moment it happens.

uniform float hurt = 0.0;
uniform float flash = 0.0;

void fragment() {
	vec2 at = abs(UV - 0.5) * 2.0;
	float edge = pow(at.x, 5.0) + pow(at.y, 5.0) + 0.35 * at.x * at.y;
	float beat = 0.88 + 0.12 * sin(TIME * 5.0);
	float reach = mix(1.15, 0.30, hurt);
	float red = smoothstep(reach, reach + 0.95, edge) * step(0.001, hurt) * beat * mix(0.55, 0.9, hurt);
	COLOR = vec4(0.46, 0.02, 0.01, clamp(red + flash * (0.18 + 0.5 * edge), 0.0, 0.85));
}
