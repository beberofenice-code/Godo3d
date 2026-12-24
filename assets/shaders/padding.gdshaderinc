// Old quilted vinyl, and the shadow the bulb's cage throws. In m, on a quad's own plane.

/** R, G: the slope of the cushions. B: how open to the light, dark in the seams. */
uniform sampler2D cushions : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt : filter_linear_mipmap, repeat_enable;

/** Where the bulb hangs. */
const vec2 BULB = vec2(-14.25, -5.15);
const float WIRES = 8.0;
const float FLOOR = 8.0;

vec3 quilt_normal(vec3 cushion) {
	return normalize(vec3((cushion.xy * 2.0 - 1.0) * 1.15, 1.0));
}

// Stained by years of damp and hands, and scuffed black near the floor.
vec3 worn(vec3 vinyl, float open, vec2 place, float height) {
	float damp = texture(dirt, place * 0.31).r;
	float grime = texture(dirt, place * vec2(1.3, 0.55) + 0.37).r;
	vec3 color = mix(vinyl * vec3(0.5, 0.42, 0.33), vinyl, smoothstep(0.3, 0.56, damp));
	color *= mix(0.62, 1.12, smoothstep(0.3, 0.62, grime));
	color *= mix(0.45, 1.0, smoothstep(0.0, 0.75, height + (grime - 0.45) * 1.4));
	return color * open;
}

// 1 in the shadow of a wire. The wires hang down, so it runs out over the floor and up the walls.
float cage(vec3 world) {
	vec2 out_from = world.xz - BULB;
	float wire = abs(fract(atan(out_from.y, out_from.x) / TAU * WIRES + 0.5) - 0.5);
	return (1.0 - smoothstep(0.025, 0.075, wire)) * smoothstep(0.3, 0.8, length(out_from));
}
