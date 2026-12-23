// A television picture: gray blocks that change 12 times a second, and a tape that comes through as `clear` goes to 1.
// The film has four pictures side by side.

float tv_noise(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 tv_picture(vec2 uv, float time, sampler2D film, float picture, float clear) {
	float frame = mod(floor(time * 12.0), 97.0);
	float gray = 0.25 + 0.75 * tv_noise(floor(uv * vec2(44.0, 32.0)) + frame * vec2(3.0, 7.0));
	gray *= 0.72 + 0.28 * smoothstep(0.0, 0.25, abs(fract(uv.y + time * 0.18) - 0.5));
	float line = floor(uv.y * 60.0);
	float torn = (1.0 - clear) * 0.16 * (tv_noise(vec2(line, frame)) - 0.5);
	vec2 at = vec2(clamp(uv.x + torn, 0.004, 0.996), fract(uv.y + (1.0 - clear) * 0.35 * fract(time * 0.6)));
	float seen = textureLod(film, vec2((at.x + picture) / 4.0, at.y), 0.0).r * (0.9 + 0.1 * sin(uv.y * 380.0));
	return vec3(0.82, 0.9, 0.98) * mix(gray, seen * 1.15 + 0.05 * gray, clear * clear);
}
