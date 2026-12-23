// The trace of a heart monitor, 13 squares wide and 8 high. A beat every `gap` squares, the first at `first`. A bright
// spot runs from left to right and writes the line anew.

const vec2 SQUARES = vec2(13.0, 8.0);

float bump(float from, float wide) {
	return exp(-from * from / (wide * wide));
}

float heart_wave(float x, float gap, float first, float flat_line) {
	float from = mod(x - first + gap * 0.5, gap) - gap * 0.5;
	float y = 0.0;
	for (float k = -1.0; k < 1.5; k += 1.0) {
		float d = from + k * gap;
		y += 0.35 * bump(d + 0.7, 0.18) - 0.5 * bump(d + 0.17, 0.07) + 4.2 * bump(d, 0.085) - 1.0 * bump(d - 0.18, 0.08) + 0.6 * bump(d - 0.95, 0.24);
	}
	return y * (1.0 - flat_line);
}

vec3 heart_trace(vec2 uv, float gap, float first, float sweep, float flat_line, float thick) {
	vec2 at = vec2(uv.x, 0.66 - uv.y) * SQUARES;
	// How far it is from the piece of the line beside it, which is nearly upright at a beat.
	float here = heart_wave(at.x, gap, first, flat_line);
	float left = heart_wave(at.x - 0.05, gap, first, flat_line);
	float right = heart_wave(at.x + 0.05, gap, first, flat_line);
	float off = max(max(min(here, min(left, right)) - at.y, at.y - max(here, max(left, right))), 0.0);
	float behind = mod(sweep - at.x, SQUARES.x) / SQUARES.x;
	float ink = (smoothstep(thick, thick * 0.4, off) + 0.25 * smoothstep(thick * 4.0, 0.0, off)) * mix(1.0, 0.45, behind) * step(behind, 0.95);
	vec2 line = abs(fract(vec2(at.x, uv.y * SQUARES.y) + 0.5) - 0.5);
	float grid = smoothstep(0.05, 0.015, min(line.x, line.y));
	return vec3(0.02, 0.07, 0.045) + vec3(0.06, 0.24, 0.15) * grid + vec3(0.42, 1.0, 0.64) * ink;
}
