shader_type canvas_item;
// What moves over the bench: the shadow of a branch in the wind, or the light of a candle.
uniform sampler2D twigs : filter_linear, repeat_disable;
uniform vec2 extent = vec2(1280.0, 720.0);
uniform float clock = 0.0;  // seconds, stands still with Reduce motion
uniform vec4 candle = vec4(0.0);  // where it stands, how far its light reaches, 0 for a branch
uniform vec2 wood = vec2(-1e5, 1e5);  // where the bench starts and ends
uniform float over = 0.0;  // 1 when the branch hangs in from the right

void fragment() {
	vec2 p = UV * extent;
	if (candle.z > 0.0) {
		vec2 off = p - candle.xy;
		float beat = 0.5 * sin(clock * 5.3) + 0.3 * sin(clock * 8.9 + 1.0) + 0.2 * sin(clock * 13.7);
		float d = length(off) / candle.z * (1.0 + 0.022 * beat) + 0.012 * sin(atan(off.y, off.x) * 7.0 + clock * 0.6);
		float light = 0.24 * pow(1.0 - smoothstep(0.0, 1.05, d), 1.5) * (1.0 + 0.05 * beat);
		COLOR = vec4(1.0, 0.66, 0.28, light * COLOR.a);
	} else {
		vec2 u = p / extent.y;
		u.x = mix(u.x, extent.x / extent.y - u.x, over);
		// The whole branch swings from its foot, its far end lags, and the leaves flutter.
		float a = 0.022 * sin(clock * 0.62) + 0.013 * sin(clock * 1.07 + u.x * 1.6);
		u += vec2(-u.y, u.x) * a;
		u += 0.0035 * sin(clock * vec2(2.3, 1.9) + u.yx * vec2(23.0, 19.0));
		vec2 at = u / vec2(1.38, 1.035);
		float fall = at.x < 1.0 && at.y < 1.0 ? texture(twigs, at).r : 0.0;
		COLOR = vec4(0.12, 0.05, 0.09, mix(0.12, 0.15, step(wood.x, p.x) * step(p.x, wood.y)) * smoothstep(0.05, 0.9, fall) * COLOR.a);
	}
}
