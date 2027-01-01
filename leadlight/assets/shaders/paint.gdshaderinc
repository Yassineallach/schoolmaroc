// The paint of the islands, and a cooler day before the window is mended.
global uniform float bloom;  // 1 where bright things shine beyond white, for the glow to pick up
uniform float day = 1.0;
uniform float veil = 0.0;  // 1 on a closed island, which stands in the haze like a shadow
uniform vec3 haze : source_color = vec3(0.94, 0.84, 0.8);

vec3 dim(vec3 c) {
	return c * mix(vec3(0.8, 0.85, 0.94), vec3(1.0), day) * (1.0 - 0.86 * veil);
}

vec3 veiled(vec3 c) {
	// Bloom brightens the haze. Without it the paint has to.
	return mix(c, haze * mix(1.0, 0.72, bloom), veil);
}

float grey(vec3 c) {
	return dot(c, vec3(0.3, 0.59, 0.11));
}

// Light beyond white for bloom to spread. The strongest part of a colour grows most, so that amber does not turn yellow.
vec3 flare(vec3 c) {
	float top = max(max(c.r, c.g), max(c.b, 0.001));
	return c * c * c / (top * top);
}

// Paints a picture in a few flat tones.
vec3 flat_tones(vec3 c, float steps) {
	float g = sqrt(grey(c));
	float k = g * steps;
	float edge = floor(k) + smoothstep(0.42, 0.58, fract(k));
	float to = edge / steps;
	return c * (to * to) / max(g * g, 0.001);
}

// The skin of a thing: a few tones with some of the brushwork left in, and a little more colour.
vec3 paint(vec3 c, float steps) {
	c = mix(flat_tones(c, steps), c, 0.55);
	return max(mix(vec3(grey(c)), c, 1.06), vec3(0.0));
}

// A smooth normal, packed in two numbers.
vec3 unfold(vec2 e) {
	vec2 f = e * 2.0 - 1.0;
	vec3 n = vec3(f, 1.0 - abs(f.x) - abs(f.y));
	float t = max(-n.z, 0.0);
	n.xy += vec2(n.x >= 0.0 ? -t : t, n.y >= 0.0 ? -t : t);
	return normalize(n);
}
