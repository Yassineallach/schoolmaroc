uniform float rim = 0.0;  // how much its outer edge catches the light in the painted look

void light() {
	float facing_ = dot(NORMAL, LIGHT);
	if (painted_look > 0.5) {
		float lit = smoothstep(-0.05, 0.2, facing_) * smoothstep(0.25, 0.75, ATTENUATION);
		float between = 4.0 * lit * (1.0 - lit);
		vec3 sun = LIGHT_COLOR / PI;
		DIFFUSE_LIGHT += sun * lit * mix(0.74, 1.0, smoothstep(0.25, 0.95, facing_));
		DIFFUSE_LIGHT += sun * vec3(0.22, 0.03, 0.0) * between;
		DIFFUSE_LIGHT += sun * vec3(0.045, 0.025, 0.09) * (1.0 - lit);
		float edge = smoothstep(0.55, 0.85, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
		DIFFUSE_LIGHT += sun * rim * edge * (0.25 + 0.75 * lit);
	} else {
		float lit = smoothstep(0.02, 0.06, facing_) * smoothstep(0.42, 0.58, ATTENUATION);
		float bright = smoothstep(0.68, 0.71, facing_);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * (0.78 + 0.22 * bright);
	}
}
