// The day over Bagakay is dark even while the sun shines. 1: as he comes, 0: as good as night.
global uniform float bagakay_day;

// The lamps of main street, once the generator runs: scripts/bagakay/town_power.gd. 13 m apart, one of them is broken.
global uniform float bagakay_lamps;

const vec3 LAMP = vec3(1.0, 0.76, 0.42);

const vec3 SKY = vec3(0.50, 0.53, 0.54);
const vec3 CANDLE = vec3(1.0, 0.60, 0.26);

vec3 daylight(float sky, float candles) {
	return SKY * sky * bagakay_day + CANDLE * candles;
}

// at, n: in the world. Only the street and the fronts of the houses, nothing inside.
vec3 lamplight(vec3 at, vec3 n) {
	if (bagakay_lamps <= 0.0 || at.z < -9.0 || at.z > 6.3) {
		return vec3(0.0);
	}
	float which = floor((at.x + 58.5) / 13.0);
	if (which < 0.0 || which > 8.0 || which == 3.0) {
		return vec3(0.0);
	}
	vec3 to = vec3(which * 13.0 - 52.0, 5.8, 3.3) - at;
	float far = length(to);
	float falls = 1.0 - smoothstep(5.0, 11.5, far);
	float meets = 0.30 + 0.70 * max(dot(n, to / far), 0.0);
	float street = smoothstep(-9.0, -6.0, at.z) * (1.0 - smoothstep(6.02, 6.12, at.z));
	return LAMP * (1.15 * falls * meets * street * bagakay_lamps);
}
