// Light with a soft, warm edge, and violet in the shadows.
uniform float rim = 0.0;  // how much its outer edge catches the light

void light() {
	float facing_ = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.05, 0.2, facing_) * smoothstep(0.25, 0.75, ATTENUATION);
	float between = 4.0 * lit * (1.0 - lit);
	float edge = smoothstep(0.55, 0.85, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	vec3 much = vec3(lit * mix(0.74, 1.0, smoothstep(0.25, 0.95, facing_)));
	much += vec3(0.22, 0.03, 0.0) * between;
	much += vec3(0.045, 0.025, 0.09) * (1.0 - lit);
	much += rim * edge * (0.25 + 0.75 * lit);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * much;
}
