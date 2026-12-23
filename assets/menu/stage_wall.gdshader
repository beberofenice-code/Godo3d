shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
// Dim wall tiles behind the pedestal. They fade into the page on every side.

uniform vec4 line : source_color;

void fragment() {
	vec2 tile = abs(fract(UV * vec2(14.0, 11.0)) - 0.5);
	vec2 width = fwidth(UV * vec2(14.0, 11.0));
	float joint = max(smoothstep(0.5 - width.x * 1.5, 0.5, tile.x), smoothstep(0.5 - width.y * 1.5, 0.5, tile.y));
	float fade = smoothstep(0.5, 0.12, abs(UV.x - 0.5));
	ALBEDO = line.rgb;
	ALPHA = joint * fade * 0.8;
}
