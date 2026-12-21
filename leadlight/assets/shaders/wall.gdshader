shader_type canvas_item;
// The masonry a pane is set into, lit softly by the pane.
uniform vec2 extent = vec2(720.0, 1280.0);
uniform vec2 light_at = vec2(360.0, 600.0);
uniform float glow = 0.0;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * extent;
	vec2 block = vec2(190.0, 92.0);
	float row = floor(p.y / block.y);
	vec2 q = vec2(p.x + mod(row, 2.0) * 95.0 + hash(vec2(row, 3.0)) * 40.0, p.y);
	vec2 id = floor(q / block);
	vec2 f = fract(q / block) * block;
	float seam = min(min(f.x, block.x - f.x), min(f.y, block.y - f.y));
	float tone = 0.94 + 0.12 * hash(id) + 0.07 * (noise(p * 0.05) - 0.5) + 0.05 * (noise(p * 0.4) - 0.5);
	vec3 col = vec3(0.114, 0.137, 0.161) * tone * mix(0.72, 1.0, smoothstep(0.0, 3.5, seam));
	float d = distance(p, light_at) / 520.0;
	col += vec3(0.075, 0.066, 0.045) * (0.5 + glow) * exp(-d * d * 1.6);
	COLOR = vec4(col, 1.0);
}
