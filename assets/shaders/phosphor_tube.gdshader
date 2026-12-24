shader_type spatial;
render_mode unshaded;
// The same tube on the desk in the lobby. It never goes out: from across the room it is a green light that flickers.

#include "res://assets/shaders/phosphor.gdshaderinc"

void fragment() {
	float frame = mod(floor(TIME * 12.0), 97.0);
	float snow = grain(floor(UV * vec2(36.0, 27.0)), frame);
	float band = 0.7 + 0.3 * smoothstep(0.0, 0.3, abs(fract(UV.y - TIME * 0.2) - 0.5));
	float edge = 1.0 - 0.6 * pow(max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0, 4.0);
	ALBEDO = mix(GLASS, PHOSPHOR, 0.22 + 0.6 * snow) * PHOSPHOR * band * edge * (0.92 + 0.08 * sin(TIME * 23.0)) * 1.5;
}
