shader_type canvas_item;
// Lifts or lowers the dark parts of everything on the screen, menus included, so the test tiles show the truth.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float brightness : hint_range(0.5, 1.5) = 1.0;

void fragment() {
	COLOR = vec4(pow(textureLod(screen, SCREEN_UV, 0.0).rgb, vec3(1.0 / brightness)), 1.0);
}
