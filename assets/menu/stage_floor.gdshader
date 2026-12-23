shader_type spatial;
// The pedestal: wet terrazzo with a drain grate in the middle, drawn from the position so it needs no texture.

varying vec3 at;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = at.xz;
	vec3 stone = vec3(0.075, 0.095, 0.105);
	for (int layer = 0; layer < 2; layer++) {
		vec2 grid = p * (layer == 0 ? 46.0 : 85.0) + float(layer) * 17.0;
		vec2 cell = floor(grid);
		float pick = hash(cell + 100.0);
		vec2 off = fract(grid) - 0.5 - (vec2(hash(cell + 7.0), hash(cell + 19.0)) - 0.5) * 0.5;
		float chip = step(abs(off.x) + abs(off.y) * 1.3, 0.12 + 0.22 * pick) * step(0.45, pick);
		vec3 tint = pick > 0.85 ? vec3(0.34, 0.33, 0.28) : pick > 0.65 ? vec3(0.2, 0.24, 0.25) : vec3(0.15, 0.1, 0.075);
		stone = mix(stone, tint, chip);
	}
	float puddle = smoothstep(0.52, 0.62, noise(p * 3.1 + 4.0));
	stone *= mix(1.0, 0.5, puddle);
	float rough = mix(0.42, 0.06, puddle);

	vec2 half_size = vec2(0.43, 0.27);
	vec2 inside = half_size - abs(p);
	float edge = min(inside.x, inside.y);
	float bar = max(step(0.62, abs(fract(p.x * 26.0) - 0.5) * 2.0), step(0.86, abs(fract(p.y * 5.6) - 0.5) * 2.0));
	bar = max(bar, step(edge, 0.018));
	if (edge > 0.0 && at.y > 0.0) {
		stone = mix(vec3(0.004), vec3(0.17, 0.2, 0.21), bar);
		rough = mix(0.9, 0.35, bar);
	}
	stone *= 0.75;
	// These are linear colors. The Compatibility renderer wants sRGB here, Mobile does not.
	ALBEDO = OUTPUT_IS_SRGB ? pow(stone, vec3(1.0 / 2.2)) : stone;
	ROUGHNESS = rough;
	SPECULAR = 0.6;
}
