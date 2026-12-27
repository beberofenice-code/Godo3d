shader_type canvas_item;
render_mode unshaded;
// Over the October 1988 clip: black bars, so that every phone shows the picture as wide as in a movie, darker corners, and
// a soft shade behind the subtitle.

// Of the screen, each.
uniform float bar = 0.0;
uniform float corners : hint_range(0.0, 1.0) = 0.55;
uniform float text_shade : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 off = (UV - 0.5) * vec2(1.0, 0.9);
	float dark = corners * smoothstep(0.28, 0.72, length(off) * 1.15);
	dark = max(dark, text_shade * 0.6 * smoothstep(0.72, 0.95, UV.y));
	float edge = min(UV.y, 1.0 - UV.y);
	COLOR = vec4(0.0, 0.0, 0.0, max(dark, step(edge, bar)));
}
