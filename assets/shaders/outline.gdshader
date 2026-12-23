shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
// A bold edge round something you can use. The back faces, pushed out, show around the shape.

uniform vec3 color : source_color = vec3(1.0, 0.82, 0.25);
/// Width at 1 m, as a share of the picture's height.
uniform float width = 0.006;
uniform float reach = 7.0;

void vertex() {
	vec3 at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 out_view = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float far = length(at);
	at += out_view * width * clamp(far, 0.6, 4.0) * step(far, reach);
	POSITION = PROJECTION_MATRIX * vec4(at, 1.0);
}

void fragment() {
	if (length(VERTEX) > reach) {
		discard;
	}
	ALBEDO = color;
}
