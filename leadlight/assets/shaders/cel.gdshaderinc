// Light in two flat steps with a crisp edge, and a cooler day before the window is mended.
uniform float day = 1.0;

vec3 dim(vec3 c) {
	return c * mix(vec3(0.5, 0.58, 0.74), vec3(1.0), day);
}

float grey(vec3 c) {
	return dot(c, vec3(0.3, 0.59, 0.11));
}

// Paints a picture in a few flat tones.
vec3 flat_tones(vec3 c, float steps) {
	float g = sqrt(grey(c));
	float k = g * steps;
	float edge = floor(k) + smoothstep(0.42, 0.58, fract(k));
	float to = edge / steps;
	return c * (to * to) / max(g * g, 0.001);
}
