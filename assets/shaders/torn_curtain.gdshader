shader_type spatial;
render_mode cull_disabled;
// Hospital curtains on a rail, in folds. The cloth goes by the place in the world, so no two of them are torn alike.

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying float along;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	along = at.x + at.z;
	float sway = 0.012 * sin(TIME * 0.7 + along * 0.9) * UV.y;
	VERTEX.z += 0.034 * sin(along * 19.0) + 0.012 * sin(along * 7.3) + sway;
}

void fragment() {
	vec4 color = texture(cloth, vec2(along / 5.3, UV.y));
	vec3 out_of_it = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = out_of_it.z < 0.0 ? -out_of_it : out_of_it;
	ALBEDO = color.rgb;
	ROUGHNESS = 1.0;
	ALPHA = color.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
