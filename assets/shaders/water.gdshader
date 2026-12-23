shader_type spatial;
render_mode specular_disabled;
// Black water on the floor of the boiler room, 0.4 m below the catwalks. There are no real reflections on a phone. For
// each point this works out where a ray from the eye bounces to, and glows if that is a furnace door or the board.

uniform vec3 deep : source_color = vec3(0.028, 0.045, 0.05);
uniform vec3 ember_color : source_color = vec3(1.0, 0.42, 0.13);
uniform vec3 board_color : source_color = vec3(1.0, 0.16, 0.1);
uniform float ember = 0.2;
uniform float board = 0.0;
// Middle of each furnace door and of the board, in the world.
uniform vec3 fire_one = vec3(-19.0, -3.2, -5.7);
uniform vec3 fire_two = vec3(-13.9, -3.2, -5.7);
uniform vec3 bulbs = vec3(-22.5, -1.8, -15.9);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 waves(vec2 at) {
	vec2 slope = vec2(cos(at.x * 7.0 + TIME * 0.9 + 2.0 * sin(at.y * 3.1)), cos(at.y * 9.0 - TIME * 0.7 + 1.7 * sin(at.x * 2.3)));
	slope += 0.6 * vec2(cos(at.x * 17.0 - at.y * 6.0 - TIME * 1.6), cos(at.y * 21.0 + at.x * 5.0 + TIME * 1.3));
	return slope * 0.035;
}

// How much of a glow of this half size the ray from the water hits.
float seen(vec3 ray, vec3 glow, vec2 size) {
	float far = (glow.z - world.z) / ray.z;
	vec2 off = abs((world + ray * far).xy - glow.xy) / size;
	return far > 0.0 ? smoothstep(1.7, 0.5, off.x) * smoothstep(1.7, 0.5, off.y) : 0.0;
}

void fragment() {
	vec2 slope = waves(world.xz);
	vec3 up = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 ray = reflect(normalize(world - CAMERA_POSITION_WORLD), up);
	float fires = seen(ray, fire_one, vec2(0.5, 0.42)) + 0.7 * seen(ray, fire_two, vec2(0.5, 0.42));
	ALBEDO = deep;
	ROUGHNESS = 1.0;
	EMISSION = (ember_color * fires * ember + board_color * seen(ray, bulbs, vec2(0.7, 0.2)) * board) * 0.8;
}
