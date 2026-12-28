shader_type spatial;
// Furniture, doors and lamps of Craben Hospital. CUSTOM0: width and height of the face, which picture, glow (below 0: it
// shines). UV2: where on the face, in m. COLOR: lamplight, or the color of its own light.

#include "lamplight.gdshaderinc"

uniform sampler2DArray things : source_color, filter_linear_mipmap, repeat_enable;
uniform float glow = 1.0;

varying flat vec4 face;

void vertex() {
	face = CUSTOM0;
}

void fragment() {
	vec3 look = texture(things, vec3(UV, face.z)).rgb;
	if (face.w > 0.0) {
		ALBEDO = look * 0.2;
		ROUGHNESS = 0.8;
		EMISSION = look * COLOR.rgb * face.w * glow * craben_power;
	} else {
		// Worn and pale along the edges, dirty just inside of them.
		vec2 off = min(UV2, face.xy - UV2);
		float edge = min(off.x, off.y);
		look *= mix(1.22, mix(0.80, 1.0, smoothstep(0.004, 0.07, edge)), smoothstep(0.0015, 0.005, edge));
		ALBEDO = look;
		ROUGHNESS = face.w < 0.0 ? 0.35 : 0.95;
		SPECULAR = face.w < 0.0 ? 0.6 : 0.1;
		EMISSION = look * lamplight(COLOR.rgb);
	}
}
