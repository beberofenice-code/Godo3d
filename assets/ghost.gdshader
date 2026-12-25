shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// A face or a shadow behind the glass of a door, see scripts/haunts.gd.

uniform sampler2D picture : source_color, repeat_disable, filter_linear;
// Of the whole picture, in m, and where its middle is, seen from the middle of the pane.
uniform vec2 size = vec2(0.5);
uniform vec2 shift = vec2(0.0);
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float bright : hint_range(0.0, 1.0) = 1.0;
// Half as wide as a porthole, in m. 0 for a pane with corners.
uniform float porthole = 0.0;

varying vec2 at;

void vertex() {
	at = VERTEX.xy;
}

void fragment() {
	vec2 from = (at - shift) / size;
	vec4 color = texture(picture, vec2(from.x + 0.5, 0.5 - from.y));
	float inside = step(abs(from.x), 0.5) * step(abs(from.y), 0.5);
	if (porthole > 0.0) {
		inside *= 1.0 - smoothstep(porthole * 0.92, porthole, length(at));
	}
	ALBEDO = color.rgb * bright;
	ALPHA = color.a * strength * inside;
}
