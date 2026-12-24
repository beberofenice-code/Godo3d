// The green tube of the security desk, sheet UI 06B: 160 x 120 dots, noise and scan lines.

const vec3 GLASS = vec3(0.0431, 0.098, 0.0706);
const vec3 PHOSPHOR = vec3(0.3216, 0.8196, 0.549);

float grain(vec2 at, float frame) {
	return fract(sin(dot(at + frame * vec2(3.0, 7.0), vec2(12.9898, 78.233))) * 43758.5453);
}

// `luma` is what the camera sees there, `live` is 1 for a clean picture and 0 for nothing but static.
vec3 phosphor(vec2 uv, float time, float luma, float live) {
	float frame = mod(floor(time * 15.0), 97.0);
	float snow = grain(floor(uv * vec2(160.0, 120.0)), frame);
	float band = 0.75 + 0.25 * smoothstep(0.0, 0.3, abs(fract(uv.y - time * 0.13) - 0.5));
	float empty = (0.08 + 0.62 * snow * snow) * band;
	float seen = luma + (snow - 0.5) * 0.1;
	float line = 0.74 + 0.26 * step(0.5, fract(uv.y * 120.0));
	return mix(GLASS, PHOSPHOR, clamp(mix(empty, seen, live), 0.0, 1.0)) * line;
}
