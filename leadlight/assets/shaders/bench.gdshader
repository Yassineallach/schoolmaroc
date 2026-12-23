shader_type canvas_item;
// The painted wood of the bench, lit from the top left and by the pane that lies on it.
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform vec2 extent = vec2(1280.0, 720.0);
uniform vec2 light_at = vec2(640.0, 360.0);
uniform float glow = 0.0;
uniform sampler2D stain : filter_nearest, repeat_disable, hint_default_black;  // colours of the pane, black where it has no glass
uniform vec4 pane = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 dark = vec3(0.07, 0.05, 0.04);
uniform vec3 pale = vec3(0.32, 0.22, 0.15);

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
	if (glow > 0.0) {
		float near = distance(p, light_at) / extent.y;
		col *= 1.0 + glow * 0.38 * smoothstep(0.95, 0.3, near);
		// The sun stands at the upper left, so the colours fall to the lower right.
		vec2 at = (p - pane.xy - extent.y * vec2(0.09, 0.12)) / pane.zw;
		if (at == clamp(at, -0.05, 1.05) && !hole((p - pane.xy) / pane.zw)) {
			vec2 soft = extent.y * 0.011 / pane.zw;
			vec3 s = through_pane(at) * 0.2;
			for (int k = 0; k < 8; k++) {
				float turn = float(k) * 0.7854;
				s += through_pane(at + vec2(cos(turn), sin(turn)) * soft * (k % 2 == 0 ? 1.0 : 0.55)) * 0.1;
			}
			col += (s * s * 0.42 + col * s * 0.4) * glow;
		}
	}
	COLOR = vec4(col, COLOR.a);
}
