shader_type spatial;
// Like static_paint, with a texture. The tool has worked out where it lies, so it is read once and not three times.

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	ALBEDO = texture(picture, UV).rgb * COLOR.rgb;
	ROUGHNESS = UV2.x;
	METALLIC = UV2.y;
}
