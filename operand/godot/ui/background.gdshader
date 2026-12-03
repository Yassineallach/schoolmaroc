// Animated table background: a slow, pixelated swirl of three colours.
// Original shader; colours are driven from ui/main.gd by game state.
shader_type canvas_item;

uniform vec4 colour_1 : source_color = vec4(0.18, 0.45, 0.75, 1.0);
uniform vec4 colour_2 : source_color = vec4(0.12, 0.20, 0.28, 1.0);
uniform vec4 colour_3 : source_color = vec4(0.95, 0.35, 0.30, 1.0);
uniform float speed = 1.0;
uniform float pixels = 320.0;

void fragment() {
	vec2 res = vec2(pixels * 16.0 / 9.0, pixels);
	vec2 uv = floor(UV * res) / res;
	vec2 p = (uv - 0.5) * vec2(16.0 / 9.0, 1.0);
	float t = TIME * speed;
	float r = length(p);
	float a = atan(p.y, p.x) + t * 0.06 - r * (2.2 + 0.4 * sin(t * 0.11));
	vec2 q = vec2(cos(a), sin(a)) * r * 5.0;
	for (int i = 0; i < 5; i++) {
		q += vec2(sin(q.y * 0.85 + t * 0.21 + float(i)), cos(q.x * 0.75 - t * 0.17)) * 0.55;
	}
	float bands = 0.5 + 0.5 * sin(q.x * 1.1 + q.y * 0.9);
	float blobs = 0.5 + 0.5 * cos(length(q) * 0.8 - t * 0.2);
	vec3 col = mix(colour_2.rgb, colour_1.rgb, smoothstep(0.25, 0.85, bands));
	col = mix(col, colour_3.rgb, smoothstep(0.62, 0.98, blobs) * 0.55);
	col *= 1.0 - 0.35 * smoothstep(0.45, 1.05, r);
	COLOR = vec4(col, 1.0);
}
