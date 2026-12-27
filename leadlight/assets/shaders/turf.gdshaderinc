// The green of the ground, which also hangs over the rocks at its edge.
// "t" is the turf picture close by, "far" the same picture much enlarged.
vec3 turf_of(vec3 t, vec3 far, vec3 low, vec3 high) {
	float tone = 0.12 + t.r * 0.7 + t.g * 0.35 + (far.g - 0.5) * 0.6;
	vec3 c = mix(low * vec3(0.88, 0.9, 0.82), low, smoothstep(0.1, 0.42, tone));
	return mix(c, high, smoothstep(0.38, 1.05, tone));
}
