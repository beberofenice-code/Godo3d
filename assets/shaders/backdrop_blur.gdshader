shader_type canvas_item;
// Blurs and darkens what is behind a menu.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float softness = 3.0;
uniform vec4 tint : source_color = vec4(0.035, 0.047, 0.063, 0.55);

void fragment() {
	vec2 reach = SCREEN_PIXEL_SIZE * exp2(softness);
	vec3 sum = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			sum += textureLod(screen, SCREEN_UV + vec2(float(x), float(y)) * reach, softness).rgb;
		}
	}
	COLOR = vec4(mix(sum / 9.0, tint.rgb, tint.a), COLOR.a);
}
