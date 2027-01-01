// Displacement for phones, which cannot split triangles: the view ray walks into the surface until it meets the height picture.
global uniform float relief;  // steps of that walk, 0 for flat surfaces
global uniform vec3 sun_way;  // towards the sun

// Height from 0 in the deepest joint to 1 at the surface.
float raised(sampler2D s, vec2 uv, vec2 dx, vec2 dy, vec3 lo, vec3 hi, vec3 much) {
	return dot(smoothstep(lo, hi, textureGrad(s, uv, dx, dy).rgb), much);
}

// Where the ray that enters at uv meets the surface. "way" is how far it would get at full depth.
vec3 sink(sampler2D s, vec2 uv, vec2 way, vec2 dx, vec2 dy, vec3 lo, vec3 hi, vec3 much) {
	int n = int(clamp(relief, 2.0, 16.0));
	float part = 1.0 / float(n);
	float down = 0.0;
	for (int k = 0; k <= n; k++) {
		down = float(k) * part;
		if (down + raised(s, uv + way * down, dx, dy, lo, hi, much) >= 1.0) {
			break;
		}
	}
	// Halving the last step hides the layers.
	for (int k = 0; k < 3 && down > 0.0; k++) {
		part *= 0.5;
		down += down + raised(s, uv + way * down, dx, dy, lo, hi, much) >= 1.0 ? -part : part;
	}
	down = clamp(down, 0.0, 1.0);
	return vec3(uv + way * down, 1.0 - down);
}

// How much sun reaches a spot at a height. "way" is how far the light travels along the surface per full depth.
float open_to(sampler2D s, vec2 uv, float high, vec2 way, vec2 dx, vec2 dy, vec3 lo, vec3 hi, vec3 much) {
	float over = 0.0;
	for (int k = 1; k <= 3; k++) {
		float up = float(k) / 3.5 * (1.0 - high);
		over = max(over, raised(s, uv + way * up, dx, dy, lo, hi, much) - high - up);
	}
	return 1.0 - smoothstep(0.02, 0.3, over);
}

// Slope of the height along the two axes of the picture.
vec2 steep(sampler2D s, vec2 uv, float high, float e, vec2 dx, vec2 dy, vec3 lo, vec3 hi, vec3 much) {
	return vec2(raised(s, uv + vec2(e, 0.0), dx, dy, lo, hi, much), raised(s, uv + vec2(0.0, e), dx, dy, lo, hi, much)) - high;
}
