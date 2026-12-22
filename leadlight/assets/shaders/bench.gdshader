shader_type canvas_item;
// The wooden bench in flat tones, lit from the top left and by the pane that lies on it.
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

void fragment() {
	vec2 p = UV * extent;
	float t = texture(wood, p / vec2(1024.0, 512.0) + vec2(0.31, 0.12)).r;
	vec3 col = mix(dark, pale, t);
	vec2 far = (p - extent * vec2(0.34, 0.10)) / extent.y;
	float d = length(far) + 0.02 * sin(atan(far.y, far.x) * 9.0);
	col *= 1.0 - 0.16 * smoothstep(0.78, 0.783, d) - 0.16 * smoothstep(1.2, 1.203, d);
	if (glow > 0.0) {
		float near = distance(p, light_at) / extent.y;
		col *= 1.0 + glow * (0.14 * smoothstep(0.803, 0.8, near) + 0.16 * smoothstep(0.603, 0.6, near));
		// The sun stands at the upper left, so the colours fall to the lower right.
		vec2 at = (p - pane.xy - extent.y * vec2(0.09, 0.12)) / pane.zw;
		if (at == clamp(at, 0.0, 1.0) && !hole((p - pane.xy) / pane.zw)) {
			vec3 s = texture(stain, at).rgb;
			col += (s * s * 0.42 + col * s * 0.4) * glow;
		}
	}
	COLOR = vec4(col, COLOR.a);
}
