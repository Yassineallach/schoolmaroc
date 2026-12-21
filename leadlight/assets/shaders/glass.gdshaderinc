// Shared by the board, the great windows and the colour samples.
// The texture holds streaks, facet tones, facet ridges and bubbles, see tools/bench/draw.py.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform bool patterns = false;
// Set from outside: a sampler picks its own level badly where one pixel is glass and the next is lead.
uniform float level = 0.0;

// One mark per colour, for telling glass apart without its colour. p is in cells.
float pattern(vec2 p, int i, float cell_px) {
	vec2 q = p * 4.0;
	vec2 f = fract(q) - 0.5;
	float d;
	if (i == 0) d = abs(f.y) - 0.13;
	else if (i == 1) d = abs(f.x) - 0.13;
	else if (i == 2) d = length(f) - 0.24;
	else if (i == 3) d = (abs(fract(q.x + q.y) - 0.5) - 0.17) * 0.7;
	else if (i == 4) d = min(abs(f.x), abs(f.y)) - 0.07;
	else if (i == 5) d = abs(length(fract(q * 0.5) - 0.5) - 0.3) - 0.07;
	else if (i == 6) d = (abs(fract(q.y + abs(fract(q.x * 0.5) - 0.5) * 2.0) - 0.5) - 0.17) * 0.7;
	else d = max(min(abs(f.x), abs(f.y)) - 0.09, max(abs(f.x), abs(f.y)) - 0.3);
	float w = 3.0 / cell_px;
	return 1.0 - smoothstep(-w, w, d);
}

// Light through one piece. p is in cells, seed from 0 to 1 belongs to the piece, and sharp
// raises the facets of finished work. faceted 0 leaves only the streaks.
vec3 through(vec3 colour, vec2 p, float seed, float sharp, float faceted) {
	float turn = seed * 9.0 + 0.35;
	vec2 g = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p * 0.155 + seed * vec2(3.7, 7.1);
	vec4 t = textureLod(grain, g, level);
	float tone = clamp(0.5 + (t.r - 0.5) * 0.72 + (t.g - 0.5) * (0.42 + 0.45 * sharp) * faceted + (seed - 0.5) * 0.3, 0.0, 1.0);
	vec3 deep = colour * colour * 0.55 + colour * 0.27;
	vec3 pale = mix(colour * 1.22, vec3(1.0, 0.97, 0.9), 0.2 + 0.1 * sharp);
	vec3 c = mix(deep, pale, tone);
	c += t.b * (0.03 + 0.10 * sharp) * faceted * (0.35 + colour);
	c += (t.a - 0.4) * 0.22;
	return c;
}
