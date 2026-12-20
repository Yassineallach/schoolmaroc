// Whole-screen finish: faint scanlines, darker edges and a slight colour fringe. No warping,
// so taps always land where they look. `amount` 0..1 (0 = off). Original shader for OPERAND.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.3;
uniform float bloom : hint_range(0.0, 1.0) = 0.0;   // glow around bright parts (Settings → Graphics)

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float fringe = 0.0012 * amount * length(c) * 2.0;
	vec3 col;
	col.r = texture(screen, uv + c * fringe * 8.0).r;
	col.g = texture(screen, uv).g;
	col.b = texture(screen, uv - c * fringe * 8.0).b;
	if (bloom > 0.0) {
		vec3 glow = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			vec3 s = texture(screen, uv + vec2(cos(a), sin(a)) * SCREEN_PIXEL_SIZE * 6.0).rgb;
			glow += max(s - 0.6, 0.0);
		}
		col += glow * 0.25 * bloom;
	}
	float lines = step(2.0, mod(FRAGCOORD.y, 3.0));   // one dark row in three
	col *= 1.0 - 0.18 * amount * lines;
	float vig = smoothstep(0.85, 0.35, length(c * vec2(1.0, 1.25)));
	col *= mix(1.0, 0.55 + 0.45 * vig, amount);
	COLOR = vec4(col, 1.0);
}
