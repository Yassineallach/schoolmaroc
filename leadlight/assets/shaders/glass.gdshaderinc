// Shared by the board, the great windows and the colour samples.
// The texture holds scratches, chips and waves, see tools/bench/draw.py.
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

// One piece of glass. p is in cells, seed from 0 to 1 belongs to the piece. Straight chips lie in
// it, waves run across it and fine hairs down it. Finished work, sharp 1, shows its chips
// most. strong below 1 fades all of that.
vec3 through(vec3 colour, vec2 p, float seed, float sharp, float strong) {
	float tilt = (seed - 0.5) * 0.5;
	vec2 g = (p + vec2(-p.y, p.x) * tilt) * 0.155 + seed * vec2(3.7, 7.1);
	vec2 near = textureLod(grain, g, level).gb - 0.5;
	// Larger chips lie under them, and turn the colour a little.
	float under = textureLod(grain, g.yx * 0.63 + 0.37, level).g - 0.5;
	float tone = near.x * mix(0.25, 0.36, sharp) + near.y * 0.62 + under * 0.2;
	tone *= strong;
	vec3 c = colour + (colour.gbr - colour.brg) * under * 0.16 * strong;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), clamp(-tone, 0.0, 0.5) * 0.5);
	c *= 1.0 + tone;
	return mix(c, vec3(1.0, 0.98, 0.92), clamp(tone, 0.0, 1.0) * 0.4) * (0.97 + 0.08 * seed);
}
