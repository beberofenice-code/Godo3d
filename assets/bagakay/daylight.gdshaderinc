// The day over Bagakay is dark even while the sun shines. 1: as he comes, 0: as good as night.
global uniform float bagakay_day;

const vec3 SKY = vec3(0.50, 0.53, 0.54);
const vec3 CANDLE = vec3(1.0, 0.60, 0.26);

vec3 daylight(float sky, float candles) {
	return SKY * sky * bagakay_day + CANDLE * candles;
}
