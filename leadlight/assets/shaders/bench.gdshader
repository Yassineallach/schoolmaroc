shader_type canvas_item;
// The wooden bench, lit from the top left and by the pane that lies on it.
uniform sampler2D wood : filter_linear_mipmap, repeat_enable;
uniform vec2 extent = vec2(1280.0, 720.0);
uniform vec2 light_at = vec2(640.0, 360.0);
uniform float glow = 0.0;
uniform vec3 dark = vec3(0.07, 0.05, 0.04);
uniform vec3 pale = vec3(0.32, 0.22, 0.15);

void fragment() {
	vec2 p = UV * extent;
	float t = texture(wood, p / vec2(1024.0, 512.0) + vec2(0.31, 0.12)).r;
	vec3 col = mix(dark, pale, t);
	vec2 far = (p - extent * vec2(0.30, 0.10)) / extent.y;
	col *= mix(0.62, 1.2, exp(-dot(far, far) * 0.62));
	float d = distance(p, light_at) / (extent.y * 0.72);
	col *= 1.0 + (0.10 + 0.45 * glow) * exp(-d * d * 1.5);
	col += vec3(0.05, 0.036, 0.018) * glow * exp(-d * d * 1.5);
	COLOR = vec4(col, 1.0);
}
