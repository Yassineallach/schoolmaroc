shader_type spatial;
// Northern lights: a veil that waves, with rays running along it. UV.x goes along the veil.
render_mode unshaded, blend_add, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
uniform float wind = 1.0;
uniform float lit = 1.0;  // 0 under a sky without stars, which it would only bleach

void vertex() {
	float now = TIME * wind;
	VERTEX += vec3(0.4, 0.0, 1.0) * (sin(UV.x * 8.0 + now * 0.4) + 0.5 * sin(UV.x * 19.0 - now * 0.65)) * 0.7;
	VERTEX.y += sin(UV.x * 6.0 + now * 0.3) * 0.35;
}

void fragment() {
	float now = TIME * wind;
	float rays = 0.72 + 0.2 * sin(UV.x * 34.0 - now * 0.8) + 0.16 * sin(UV.x * 71.0 + now * 1.1);
	ALBEDO = COLOR.rgb;
	// It thins out near the camera, or the player would look at the island through it.
	ALPHA = clamp(COLOR.a * rays, 0.0, 1.0) * lit * smoothstep(7.0, 20.0, length(VERTEX));
}
