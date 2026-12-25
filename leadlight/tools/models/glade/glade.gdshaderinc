// Low afternoon sun that wraps around soft things, and a cool sky in the shade.
void light() {
	float facing = dot(NORMAL, LIGHT);
	float sun = smoothstep(-0.35, 0.95, facing) * smoothstep(0.0, 0.9, ATTENUATION);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.22 * smoothstep(0.0, 0.9, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (sun + edge);
}
