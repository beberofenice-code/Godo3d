shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The morning at the end, on a dome round the camera. The sun has just come over the hills.

uniform vec3 high : source_color = vec3(0.30, 0.42, 0.60);
uniform vec3 middle : source_color = vec3(0.86, 0.60, 0.50);
uniform vec3 low : source_color = vec3(1.0, 0.74, 0.42);
uniform vec3 sun : source_color = vec3(1.0, 0.93, 0.74);
uniform vec3 toward = vec3(0.0, 0.09, -1.0);

varying vec3 way;

void vertex() {
	way = VERTEX;
}

void fragment() {
	vec3 look = normalize(way);
	float near = max(dot(look, normalize(toward)), 0.0);
	float up = clamp(look.y, 0.0, 1.0);
	vec3 sky = mix(low, middle, smoothstep(0.0, 0.17, up));
	sky = mix(sky, high, smoothstep(0.10, 0.55, up));
	// Thin clouds, lit from below.
	float bands = sin(look.y * 58.0 + sin(look.x * 5.0) * 1.7) * sin(look.y * 23.0 + look.x * 4.0 + 1.0);
	sky += vec3(0.24, 0.12, 0.05) * smoothstep(0.35, 0.95, bands) * smoothstep(0.03, 0.12, up) * smoothstep(0.42, 0.15, up);
	// Away from the sun it is still blue.
	sky = mix(sky * vec3(0.62, 0.66, 0.82), sky, smoothstep(-0.2, 0.9, dot(look, normalize(toward))));
	sky += sun * (0.34 * pow(near, 60.0) + 0.16 * pow(near, 9.0));
	ALBEDO = mix(sky, sun * 1.6, smoothstep(0.9988, 0.9991, near));
}
