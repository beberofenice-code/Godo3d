// The light of Craben's lamps, worked out beforehand by tools/craben/light.c. Saved as its root.
const float BRIGHTEST = 4.0;

vec3 lamplight(vec3 saved) {
	return saved * saved * BRIGHTEST;
}
