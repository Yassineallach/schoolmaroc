shader_type spatial;
// The light over the next pane, in two flat bands that thin out upwards.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
global uniform float bloom;  // 1 where bright things shine beyond white, for the glow to pick up
uniform float lit = 1.0;

void fragment() {
	float core = smoothstep(0.72, 0.76, NORMAL.z);
	ALBEDO = mix(vec3(1.0, 0.72, 0.2), vec3(1.0, 0.93, 0.62), core) * (1.0 + 0.7 * bloom);
	ALPHA = COLOR.a * lit * (0.75 + 0.45 * core);
}
