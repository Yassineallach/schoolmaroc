void light() {
	float facing_ = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.02, 0.06, facing_) * smoothstep(0.42, 0.58, ATTENUATION);
	float bright = smoothstep(0.68, 0.71, facing_);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * (0.78 + 0.22 * bright);
}
