shader_type canvas_item;
// The painted wood of the bench, lit from the top left, and the pale board that carries the pane.
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform vec2 extent = vec2(1280.0, 720.0);
uniform vec2 light_at = vec2(640.0, 360.0);
uniform float glow = 0.0;
uniform sampler2D stain : filter_nearest, repeat_disable, hint_default_black;  // colours of the pane, black where it has no glass
uniform vec4 pane = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 dark = vec3(0.07, 0.05, 0.04);
uniform vec3 pale = vec3(0.32, 0.22, 0.15);
uniform sampler2D island : filter_linear, repeat_disable;  // a soft picture of what lies round the bench
uniform float open = 0.0;  // 1 when the board lies out on the island instead of on the bench
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 slab = vec4(0.0);  // the board, no size for none
uniform vec3 face = vec3(0.90, 0.75, 0.54);
uniform float words = 1.0;  // the side they stand at, -1 is the left
uniform vec2 shade = vec2(0.56, 0.40);  // how bright it gets at the other side, and behind them
uniform float seen = 0.0;  // 0 while there is only the sky
uniform vec3 top = vec3(0.3, 0.5, 0.8);
uniform vec3 low = vec3(0.7, 0.8, 0.9);

// A gap with glass on all four sides. Light in it would pass for one more piece of glass.
bool hole(vec2 at) {
	ivec2 n = textureSize(stain, 0);
	ivec2 c = ivec2(floor(at * vec2(n)));
	if (c != clamp(c, ivec2(0), n - 1)) {
		return false;
	}
	bvec4 shut = bvec4(false);
	for (int k = 0; k < max(n.x, n.y); k++) {
		if (k < n.x && texelFetch(stain, ivec2(k, c.y), 0).b > 0.0) {
			shut.x = shut.x || k < c.x;
			shut.y = shut.y || k > c.x;
		}
		if (k < n.y && texelFetch(stain, ivec2(c.x, k), 0).b > 0.0) {
			shut.z = shut.z || k < c.y;
			shut.w = shut.w || k > c.y;
		}
	}
	return all(shut);
}

// Distance to the edge of the board, below 0 on it. Its corners are cut off, and a plane has
// left every side a little uneven.
float to_edge(vec2 p) {
	vec2 half_size = slab.zw * 0.5;
	vec2 at = p - slab.xy - half_size;
	at += 1.5 * vec2(sin(p.y * 0.021 + 1.0) + 0.5 * sin(p.y * 0.067), sin(p.x * 0.017) + 0.5 * sin(p.x * 0.059 + 2.0));
	vec2 q = abs(at) - half_size;
	return max(max(q.x, q.y), (q.x + q.y + 54.0) * 0.7071);
}

// Colour that falls through the pane at one place, none beside it.
vec3 through_pane(vec2 at) {
	return at == clamp(at, 0.0, 1.0) ? texture(stain, at).rgb : vec3(0.0);
}

void fragment() {
	vec2 p = UV * extent;
	vec2 paint = texture(wood, p / vec2(1024.0, 512.0) + vec2(0.31, 0.12)).rg;
	vec3 col = mix(dark, pale, paint.r) * mix(vec3(0.92, 0.97, 1.08), vec3(1.08, 1.02, 0.91), paint.g);
	// Warm near the light, and violet where it does not reach.
	float d = length((p - extent * vec2(0.34, 0.10)) / extent.y);
	col *= mix(vec3(1.12, 1.07, 0.97), vec3(0.56, 0.52, 0.68), smoothstep(0.15, 1.5, d));
	if (open > 0.0) {
		col = mix(mix(top, low, UV.y), texture(island, UV).rgb, seen);
		// Dark enough for the pale words at one side.
		float read = smoothstep(-0.1, 0.1, (UV.x - 0.5) * words);
		float bright = max(dot(col, vec3(0.3, 0.59, 0.11)), 0.001);
		col *= mix(shade.x, shade.y, read) * (1.0 - exp(-2.4 * bright)) / bright;
	}
	if (slab.z > 0.0) {
		float d = to_edge(p);
		float cast = max(to_edge(p - vec2(5.0, 9.0)), to_edge(p - vec2(12.0, 20.0)) * 0.6);
		col *= mix(0.42, 1.0, smoothstep(-6.0, 26.0, cast));
		// Its thickness shows along the lower edge.
		vec3 side = face * vec3(0.52, 0.42, 0.38);
		col = mix(col, side, smoothstep(0.8, -0.8, to_edge(p - vec2(1.0, 7.0))));
		vec2 g = texture(grain, p / 700.0 + vec2(0.13, 0.4)).rg;
		vec3 wood_col = face * (0.80 + 0.36 * g.r) * mix(vec3(0.97, 0.99, 1.05), vec3(1.03, 1.0, 0.93), g.g);
		float far = length((p - slab.xy - slab.zw * vec2(0.2, 0.0)) / slab.w);
		wood_col *= mix(vec3(1.07, 1.05, 1.0), vec3(0.88, 0.80, 0.80), smoothstep(0.1, 1.25, far));
		// A worn edge: bright towards the light, in shade away from it.
		float facing = to_edge(p + vec2(2.0, 3.0)) - d;
		wood_col *= 1.0 - 0.055 * clamp(facing, -3.0, 3.0) * smoothstep(-11.0, -9.0, d);
		if (glow > 0.0) {
			wood_col *= 1.0 + glow * 0.08 * smoothstep(0.95, 0.3, distance(p, light_at) / extent.y);
			// The sun stands at the upper left, so the colours fall to the lower right.
			vec2 at = (p - pane.xy - extent.y * vec2(0.05, 0.07)) / pane.zw;
			if (at == clamp(at, -0.05, 1.05) && !hole((p - pane.xy) / pane.zw)) {
				vec2 soft = extent.y * 0.02 / pane.zw;
				vec4 s = vec4(through_pane(at), 1.0) * 0.2;
				for (int k = 0; k < 8; k++) {
					float turn = float(k) * 0.7854;
					s += vec4(through_pane(at + vec2(cos(turn), sin(turn)) * soft * (k % 2 == 0 ? 1.0 : 0.55)), 1.0) * 0.1;
				}
				float there = smoothstep(0.02, 0.5, max(s.r, max(s.g, s.b)));
				wood_col = mix(wood_col, wood_col * (0.35 + 1.1 * s.rgb), there * 0.45 * glow);
			}
		}
		wood_col = mix(wood_col, side * 0.75, smoothstep(-2.4, -1.2, d));
		col = mix(col, wood_col, smoothstep(0.8, -0.8, d));
	}
	COLOR = vec4(col, COLOR.a);
}
