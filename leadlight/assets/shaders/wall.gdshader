shader_type canvas_item;
// The masonry a pane is set into: flat blocks with inked joints, lit in steps by the pane.
uniform vec2 extent = vec2(720.0, 1280.0);
uniform vec2 light_at = vec2(360.0, 600.0);
uniform float glow = 0.0;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }

void fragment() {
	vec2 p = UV * extent;
	vec2 block = vec2(190.0, 92.0);
	float row = floor(p.y / block.y);
	vec2 q = vec2(p.x + mod(row, 2.0) * 95.0 + hash(vec2(row, 3.0)) * 40.0, p.y);
	vec2 id = floor(q / block);
	vec2 f = fract(q / block) * block + 0.9 * vec2(sin(p.y * 0.09), sin(p.x * 0.07));
	float seam = min(min(f.x, block.x - f.x), min(f.y, block.y - f.y));
	vec3 col = vec3(0.124, 0.15, 0.19) * (0.88 + 0.12 * floor(hash(id) * 3.0));
	float d = distance(p, light_at) / 520.0;
	col += vec3(0.05, 0.045, 0.035) * (0.5 + glow) * (0.5 * smoothstep(1.005, 1.0, d) + 0.5 * smoothstep(0.705, 0.7, d));
	// The upper and left edges of a block catch the light.
	col *= 1.0 + 0.3 * smoothstep(6.0, 5.0, min(f.x, f.y));
	col = mix(vec3(0.05, 0.055, 0.085), col, smoothstep(1.6, 2.6, seam));
	COLOR = vec4(col, 1.0);
}
