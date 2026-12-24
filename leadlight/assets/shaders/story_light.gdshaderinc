// Plain sunlight for the storybook islands: soft over round things, with clear shadows.
void light() {
	float facing_ = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.12, 0.85, facing_) * smoothstep(0.1, 0.9, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (lit * vec3(1.12, 1.02, 0.86) + vec3(0.05, 0.05, 0.11) * (1.0 - lit));
}
