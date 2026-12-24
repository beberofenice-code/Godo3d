shader_type canvas_item;
// The tube close up, on the console: it is round, its corners are dark, and the picture can roll.

#include "res://assets/shaders/phosphor.gdshaderinc"

uniform float live : hint_range(0.0, 1.0) = 0.0;
uniform float bright = 1.0;
// How far the picture has rolled up, 0 to 1.
uniform float rolled = 0.0;

void fragment() {
	vec2 out_from = UV * 2.0 - 1.0;
	out_from *= 1.0 + 0.045 * (out_from.yx * out_from.yx);
	vec2 at = out_from * 0.5 + 0.5;
	vec2 on_tape = vec2(at.x, fract(at.y + rolled));
	// Static tears the lines apart.
	on_tape.x += (1.0 - live) * 0.12 * (grain(vec2(floor(at.y * 60.0), 1.0), mod(floor(TIME * 15.0), 97.0)) - 0.5);
	float luma = dot(textureLod(TEXTURE, on_tape, 0.0).rgb, vec3(0.3, 0.6, 0.1));
	luma = (1.7 * smoothstep(0.02, 0.62, pow(luma, 0.72)) + 0.03) * bright * 0.72;
	// The gap between two pictures.
	luma *= smoothstep(0.0, 0.03, abs(on_tape.y - 0.5) * -1.0 + 0.5 + step(rolled, 0.001));
	vec3 light = phosphor(at, TIME, luma, live);
	light *= 1.0 - 0.5 * pow(max(abs(out_from.x), abs(out_from.y)), 5.0);
	vec2 corner = max(abs(out_from) - vec2(0.9, 0.87), 0.0) / vec2(0.1, 0.13);
	COLOR = vec4(light, 1.0 - smoothstep(0.92, 1.0, length(corner)));
}
