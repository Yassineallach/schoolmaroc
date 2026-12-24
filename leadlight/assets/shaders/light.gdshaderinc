// Plain sunlight: soft over round things, with clear shadows.
uniform float rim = 0.0;  // how much its outer edge catches the light

void light() {
	float facing_ = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.12, 0.85, facing_) * smoothstep(0.1, 0.9, ATTENUATION);
	vec3 much = lit * vec3(1.12, 1.02, 0.86) + vec3(0.05, 0.05, 0.11) * (1.0 - lit);
	much += rim * smoothstep(0.55, 0.85, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0)) * (0.25 + 0.75 * lit);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * much;
}
