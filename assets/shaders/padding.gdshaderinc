// Quilted vinyl, and the shadow the bulb's cage throws. In m, on a quad's own plane.

const vec2 DIAMOND = vec2(0.42, 0.5);
/** Where the bulb hangs. */
const vec2 BULB = vec2(-14.25, -5.15);
const float WIRES = 16.0;

// x, y: slope of the cushion. z: 1 in the seams. w: 1 on the buttons.
vec4 quilt(vec2 p, bool square) {
	vec2 cell = square ? p / 0.35 : vec2(p.x / DIAMOND.x + p.y / DIAMOND.y, p.x / DIAMOND.x - p.y / DIAMOND.y);
	vec2 f = fract(cell) * 2.0 - 1.0;
	vec2 bulge = f * abs(f);
	vec2 slope = square ? bulge : vec2(bulge.x + bulge.y, bulge.x - bulge.y) * 0.7;
	float seam = smoothstep(0.88, 0.98, max(abs(f.x), abs(f.y)));
	vec2 corner = (fract(cell + 0.5) - 0.5) * 0.4;
	return vec4(slope, seam, square ? 0.0 : 1.0 - smoothstep(0.022, 0.03, length(corner)));
}

// 1 in the shadow of a wire. The wires hang down, so it runs out over the floor and up the walls.
float cage(vec3 world) {
	vec2 out_from = world.xz - BULB;
	float wire = fract(atan(out_from.y, out_from.x) / TAU * WIRES + 0.25);
	return (1.0 - smoothstep(0.07, 0.11, abs(wire - 0.5))) * smoothstep(0.3, 0.7, length(out_from));
}
