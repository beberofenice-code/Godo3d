shader_type canvas_item;
// Fades a live 3D picture into the page on every side.

uniform vec2 width = vec2(0.2, 0.05);

void fragment() {
	vec2 edge = min(UV, 1.0 - UV);
	COLOR.a *= smoothstep(0.0, width.x, edge.x) * smoothstep(0.0, width.y, edge.y);
}
