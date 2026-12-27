// The green of the ground, which also hangs over the rocks at its edge.
// "t" is the turf picture close by, "far" the same picture much enlarged.
vec3 turf_of(vec3 t, vec3 far, vec3 low, vec3 high) {
	float tone = t.r * 0.85 + t.g * 0.35 + (far.g - 0.5) * 0.7;
	vec3 c = mix(low * vec3(0.84, 0.88, 0.8), low, smoothstep(0.1, 0.42, tone));
	return mix(c, high, smoothstep(0.38, 1.05, tone));
}
