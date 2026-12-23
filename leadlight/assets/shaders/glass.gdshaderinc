// Shared by the board, the great windows and the colour samples.
// The texture holds scratches, the tones of facets and a wash across each, see tools/bench/draw.py.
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

// Light through one piece, with the slanted glints that the windows on the islands have. p is in
// cells, seed from 0 to 1 belongs to the piece. Finished work, sharp 1, breaks up into facets,
// each with a wash of its own. faceted 0 leaves only the glints and a faint wash.
vec3 through(vec3 colour, vec2 p, float seed, float sharp, float faceted) {
	float turn = seed * 9.0 + 0.35;
	vec2 g = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p * 0.155 + seed * vec2(3.7, 7.1);
	vec3 paint = textureLod(grain, g, level).rgb;
	float facet = 0.5 * smoothstep(0.36, 0.4, paint.g) + 0.5 * smoothstep(0.61, 0.65, paint.g);
	float cut = faceted * smoothstep(0.15, 0.9, sharp);
	float tone = clamp(mix(0.5, 0.16 + 0.68 * facet, cut) + (paint.b - 0.5) * mix(0.3, 0.85, cut), 0.0, 1.0);
	vec3 deep = colour * colour * 0.45 + colour * vec3(0.4, 0.38, 0.47);
	vec3 pale = mix(colour * 1.12, vec3(1.0, 0.98, 0.9), 0.28);
	vec3 c = tone < 0.5 ? mix(deep, colour, tone * 2.0) : mix(colour, pale, tone * 2.0 - 1.0);
	c *= 0.95 + 0.12 * seed;
	float w = 0.0057 * exp2(level) + 0.008;
	float k = fract((p.x * 0.8 - p.y * 0.6) * 0.42 + seed * 3.0);
	float glint = smoothstep(0.16 - w, 0.16 + w, k) - smoothstep(0.38 - w, 0.38 + w, k)
			+ smoothstep(0.45 - w, 0.45 + w, k) - smoothstep(0.51 - w, 0.51 + w, k);
	return mix(c, vec3(1.0, 0.99, 0.95), glint * (0.13 + 0.1 * sharp) * (0.5 + paint.b));
}
