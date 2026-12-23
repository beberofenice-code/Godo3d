shader_type spatial;
render_mode fog_disabled;
// The chapel's flat ceiling and side walls, with the shadows of a hall twice as high painted on.
// What is painted is seen from the middle of the aisle, level with the camera: there the ribs stand upright
// and close into arches. Off the aisle they bend. The pews' shadows lean toward whoever is looking.

uniform vec3 plaster : source_color = vec3(0.318, 0.29, 0.341);
uniform vec3 violet : source_color = vec3(0.56, 0.4, 0.69);
uniform vec3 amber : source_color = vec3(0.761, 0.518, 0.22);
uniform float violet_glow = 1.0;
uniform float amber_glow = 1.0;
/** Middle of the aisle, on the floor. */
uniform vec3 origin = vec3(-26.0, 8.0, 0.0);

const float HALF_WIDTH = 6.0;
const float CEILING = 3.6;
const float EYE = 1.6;
const float SPRING = 3.0;
const float APEX = 7.0;
const float LANCET = 5.7;
const vec3 WINDOW = vec3(0.0, 1.95, -2.0);
// The last two stand behind the window: the hall seems to go on there.
const float COLUMNS[6] = {-10.6, -8.6, -6.6, -4.6, -2.3, 0.4};
const float ROWS[6] = {-3.1, -5.6, -6.6, -7.6, -8.6, -10.0};

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origin;
}

// Height of the arch, x m from the aisle.
float arch(float x) {
	float c = 1.0 - (1.0 - x / HALF_WIDTH) * 0.4766;
	return SPRING + (APEX - SPRING) * sqrt(max(1.0 - c * c, 0.0)) / 0.8521;
}

float inside(float value, float from, float to, float soft) {
	return smoothstep(from - soft, from + soft, value) * (1.0 - smoothstep(to - soft, to + soft, value));
}

void fragment() {
	vec3 eye = vec3(0.0, EYE, clamp(CAMERA_POSITION_WORLD.z - origin.z, -13.0, -3.0));
	vec3 d = at - eye;
	bool overhead = at.y > CEILING - 0.05;
	float height = at.y;
	float z = at.z;
	if (overhead) {
		// Where the look would meet the side wall if it went on up.
		float t = HALF_WIDTH / max(abs(d.x), 0.001);
		height = eye.y + d.y * t;
		z = eye.z + d.z * t;
	}

	float dark = 0.0;
	float edge = 0.0;
	for (int i = 0; i < 6; i++) {
		float up = height / LANCET;
		if (up < 1.0) {
			float lean = (eye.z - ROWS[i]) * 0.22 * pow(max(up, 0.0), 1.7);
			float width = 0.32 * (1.0 - up * up * up);
			dark = max(dark, 0.6 * (1.0 - smoothstep(width - 0.02, width + 0.02, abs(z - ROWS[i] - lean))));
		}
	}
	for (int i = 0; i < 6; i++) {
		float rib = COLUMNS[i] - 0.3;
		if (overhead) {
			float t = (rib - eye.z) / (abs(d.z) < 0.001 ? 0.001 : d.z);
			vec3 q = eye + d * t;
			if (t >= 1.0 && abs(q.x) < HALF_WIDTH) {
				float inner = arch(abs(q.x)) - 0.6;
				float soft = 0.02 * t;
				dark = max(dark, 0.9 * inside(q.y, inner, inner + 0.6, soft));
				edge = max(edge, inside(q.y, inner - 0.05, inner + 0.03, soft));
			}
		} else {
			dark = max(dark, 0.9 * inside(at.z, rib - 0.16, rib + 0.2, 0.02));
		}
	}

	// Broken rays out of the window, one violet, one amber.
	vec2 away = d.xy;
	if (d.z > 0.001) {
		away = (eye + d * (WINDOW.z - eye.z) / d.z - WINDOW).xy;
	}
	float turn = atan(away.y, away.x);
	float far = distance(at, WINDOW);
	turn += 0.09 * step(4.5, far) - 0.06 * step(7.0, far);
	float ray = smoothstep(-0.12, 0.12, sin(turn * 11.0));
	vec3 glow = mix(violet * violet_glow, amber * amber_glow, ray) * exp(-far * 0.2);

	ALBEDO = plaster * (1.0 - 0.9 * dark);
	ROUGHNESS = 1.0;
	EMISSION = glow * (1.0 - dark) * 0.8 + violet * violet_glow * edge * 0.5 * exp(-far * 0.1);
}
