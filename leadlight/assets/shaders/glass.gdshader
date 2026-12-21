shader_type canvas_item;
// Stained glass for a whole board in one quad.
// cells: rgb colour, alpha 1 where there is glass.
// state: r lit, g flash, b marked as broken.
// leads: which sides of a cell carry lead (right, down, left, up).
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D state : filter_nearest, repeat_disable;
uniform sampler2D leads : filter_nearest, repeat_disable;
uniform vec2 grid = vec2(4.0);
uniform float shade = 1.0;
uniform float sweep = -1.0;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * grid;
	vec2 c = (floor(p) + 0.5) / grid;
	vec4 g = texture(cells, c);
	vec4 s = texture(state, c);
	vec4 l = texture(leads, c);
	vec2 f = fract(p);
	float streak = noise(vec2(p.x * 1.1 + noise(p * 0.7) * 1.8, p.y * 3.4));
	float seed = noise(p * 6.0);
	vec3 col = mix(vec3(0.42, 0.47, 0.49), g.rgb, shade);
	float dull = dot(col, vec3(0.3, 0.55, 0.15));
	// Lit glass is bright and clean. Dull glass is grey, with fine scratches.
	vec3 lit = col * (0.84 + 0.34 * streak) + vec3(0.10, 0.085, 0.05) * (1.0 - UV.y);
	float scratch = smoothstep(0.72, 0.9, noise(vec2((p.x + p.y) * 14.0, (p.x - p.y) * 1.6)));
	vec3 off = mix(vec3(dull), col, 0.62) * (0.56 + 0.16 * streak) + scratch * 0.07;
	col = mix(off, lit, s.r);
	col += (seed - 0.5) * 0.045;
	// Glass thickens into shadow beside the lead.
	vec4 d = vec4(1.0 - f.x, 1.0 - f.y, f.x, f.y);
	vec4 e = mix(vec4(1.0), smoothstep(0.0, 0.26, d), l);
	col *= mix(0.62, 1.0, e.x * e.y * e.z * e.w);
	col += s.g * vec3(0.35, 0.32, 0.24);
	float hatch = step(0.62, fract((p.x + p.y) * 3.0));
	col = mix(col, mix(col * 0.35, vec3(0.94, 0.90, 0.82), hatch * 0.55), s.b);
	float band = 1.0 - smoothstep(0.0, 0.22, abs((UV.x + UV.y) * 0.5 - sweep));
	col += band * vec3(0.5, 0.45, 0.34);
	COLOR = vec4(col, g.a);
}
