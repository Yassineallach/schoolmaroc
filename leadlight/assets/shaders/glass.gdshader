shader_type canvas_item;
// A whole pane in one quad: glass, dashes, lead and the shadow under it.
// Light falls from the top left everywhere on the bench.
#include "res://assets/shaders/glass.gdshaderinc"
// cells: colour, and in alpha 0 for no glass, else (colour number + 2) / 16.
// state: r lit, g extra light (1 is half as bright again), b marked as broken, a shade of the piece.
// across, down: lines to the right of and below each cell. r how far the lead has grown,
//   g whitened as a mistake, b how far its cells have joined, a where two cells meet: 1 when the
//   lead grows from the upper or left end, 0.7 when from the other.
// before: what a cell held until its glass changed, as in cells.
// feel: r how far the new glass has run over the cell, g where it comes from (0 the middle, 1 left,
//   2 right, 3 above, 4 below), b where on the pane a gleam stands, below -50 for none.
// warm: heat of the lead at each corner, from 0 to 1.
// seams: seconds until the running solder reaches each corner.
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D state : filter_nearest, repeat_disable;
uniform sampler2D across : filter_nearest, repeat_disable;
uniform sampler2D down : filter_nearest, repeat_disable;
uniform sampler2D before : filter_nearest, repeat_disable;
uniform sampler2D feel : filter_nearest, repeat_disable;
uniform sampler2D warm : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D seams : filter_nearest, repeat_disable;
uniform vec2 grid = vec2(4.0);
uniform float pad = 0.3;
uniform float cell = 100.0;  // pixels
uniform float shade = 1.0;
uniform float solved = 0.0;
uniform float dashes = 8.0;  // to a cell
uniform float strong = 0.0;  // high contrast
uniform vec3 refused = vec3(-9.0, -9.0, 0.0);  // fixed line that was touched, z 0 across or 1 down
uniform float glint = 0.0;
uniform float clock = -1.0;  // seconds since the pane was solved, below 0 for no glow
uniform float swell = 0.0;  // light of all seams together
uniform float per_cell = 0.1;  // seconds the solder takes for the side of a cell
uniform float running = 1.0;  // 0 for the still version
uniform float mark_drawn = 1.0;
uniform float mark_ink = 1.0;
uniform vec2 mark_span = vec2(-10.0, 10.0);  // where the hatching begins and ends, along its lines

const float LEAD = 0.054;
const float FRAME = 0.088;
const float FRAME_OUT = 0.05;
const vec2 FALL = vec2(0.6, 0.8);

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}
bool inside(ivec2 c) { return c.x >= 0 && c.y >= 0 && c.x < int(grid.x) && c.y < int(grid.y); }
float glass_at(ivec2 c) { return inside(c) ? step(0.02, texelFetch(cells, c, 0).a) : 0.0; }
vec4 line_v(ivec2 c) { return inside(c) ? texelFetch(across, c, 0) : vec4(0.0); }
vec4 line_h(ivec2 c) { return inside(c) ? texelFetch(down, c, 0) : vec4(0.0); }
// Place on a line, counted from the end its lead grows from.
float from_root(vec4 l, float t) { return l.a > 0.85 ? t : 1.0 - t; }
// Whether the lead reaches the end of its line that lies at t, 0 or 1.
float reaches(vec4 l, float t) { return step(from_root(l, t) < 0.5 ? 0.01 : 0.99, l.r); }

// Lays a rounded strip over what is there. best: height, then the slope; gap: distance to
// the nearest strip, longer on the side where its shadow falls.
void strip(inout vec3 best, inout float cover, inout float gap, float d, float r, vec2 away) {
	gap = min(gap, d - r - 0.055 * dot(away, FALL));
	cover = max(cover, clamp((r - d) * cell + 0.5, 0.0, 1.0));
	float k = clamp(d / r, 0.0, 1.0);
	float h = r * sqrt(1.0 - k * k) + 0.0001;
	if (d < r + 1.0 / cell && h > best.x) best = vec3(h, away * k);
}

void fragment() {
	vec2 p = UV * (grid + 2.0 * pad) - pad;
	ivec2 c = ivec2(floor(p));
	float mine = glass_at(c);

	// Lead is laid by hand, so it wanders a little and its width varies.
	vec2 q = p + 0.011 * vec2(sin(p.y * 4.3 + 1.7 * sin(p.x * 2.9)), sin(p.x * 4.9 + 1.9 * sin(p.y * 3.3)));
	float fat = 1.0 + 0.09 * sin(p.x * 7.1 + p.y * 5.3);
	vec2 v = floor(q + 0.5);
	vec2 r = q - v;
	ivec2 iv = ivec2(v);
	ivec2 iq = ivec2(floor(q));
	vec3 best = vec3(0.0);
	float cover = 0.0;
	float gap = 9.0;
	float white = 0.0;

	vec4 lv = line_v(ivec2(iv.x - 1, iq.y));
	vec4 lh = line_h(ivec2(iq.x, iv.y - 1));
	vec2 way = vec2(r.x < 0.0 ? -1.0 : 1.0, r.y < 0.0 ? -1.0 : 1.0);
	ivec2 side = ivec2(way);
	// The corner at hand and the one at the other end of the line, for whatever runs between them.
	ivec2 here = clamp(iv, ivec2(0), ivec2(grid));
	ivec2 next = here + (abs(r.y) > abs(r.x) ? ivec2(0, side.y) : ivec2(side.x, 0));
	bool on_grid = next == clamp(next, ivec2(0), ivec2(grid));
	float along = max(abs(r.x), abs(r.y));
	float hot = texelFetch(warm, here, 0).r;
	if (on_grid) hot = mix(hot, texelFetch(warm, next, 0).r, along);
	// Hot lead is a little thicker, and draws together as it cools.
	float wide = LEAD * fat * (1.0 - 0.14 * solved) * (1.0 + 0.34 * hot);
	if (lv.r > 0.0) {
		float x = r.x;
		float past = max(0.0, from_root(lv, fract(q.y)) - lv.r);
		vec2 w = vec2(x, past);
		strip(best, cover, gap, length(w), wide, w / max(length(w), 0.0001));
		white = max(white, lv.g * (1.0 - smoothstep(0.02, 0.03, abs(x))));
	}
	if (lh.r > 0.0) {
		float y = r.y;
		float past = max(0.0, from_root(lh, fract(q.x)) - lh.r);
		vec2 w = vec2(past, y);
		strip(best, cover, gap, length(w), wide, w / max(length(w), 0.0001));
		white = max(white, lh.g * (1.0 - smoothstep(0.02, 0.03, abs(y))));
	}

	// The frame follows the outline of the glass, just outside it.
	float own = glass_at(iq);
	float gx = glass_at(iq - ivec2(side.x, 0));
	float gy = glass_at(iq - ivec2(0, side.y));
	float gd = glass_at(iq - side);
	float to_rim = 9.0;
	vec2 rim_way = vec2(0.0);
	if (gx != own) { to_rim = abs(r.x); rim_way = vec2(way.x, 0.0); }
	if (gy != own && abs(r.y) < to_rim) { to_rim = abs(r.y); rim_way = vec2(0.0, way.y); }
	if (gd != own && gx == own && gy == own) { to_rim = length(r); rim_way = r / max(to_rim, 0.0001); }
	float outer = own > 0.5 ? -to_rim : to_rim;
	if (own > 0.5) rim_way = -rim_way;
	float off = outer - FRAME_OUT;
	strip(best, cover, gap, abs(off), FRAME * (0.5 + 0.5 * fat) * (1.0 - 0.22 * solved), rim_way * sign(off));

	// Solder covers every point where strips meet at an angle or end.
	float vert = reaches(line_v(iv - ivec2(1, 1)), 1.0) + reaches(line_v(iv - ivec2(1, 0)), 0.0);
	float hori = reaches(line_h(iv - ivec2(1, 1)), 1.0) + reaches(line_h(iv - ivec2(0, 1)), 0.0);
	float round_v = own + gx + gy + gd;
	bool bend = round_v == 1.0 || round_v == 3.0 || (round_v == 2.0 && gd == own);
	bool meet = vert + hori > 0.0 && !(vert == 2.0 && hori == 0.0) && !(hori == 2.0 && vert == 0.0);
	if (meet || (bend && round_v > 0.0)) {
		float h1 = hash(v + 3.0), h2 = hash(v + 17.0);
		vec2 w = r - 0.014 * (vec2(h1, h2) - 0.5);
		float size = (round_v < 4.0 ? 0.108 : 0.086) * (0.93 + 0.16 * h1);
		w *= vec2(0.95 + 0.1 * h2, 1.05 - 0.1 * h2);
		strip(best, cover, gap, length(w), size, w / max(length(w), 0.0001));
	}

	// White-hot solder runs along the seams, and all of them glow for a moment.
	float heat = 0.8 * hot * hot;
	if (clock >= 0.0) {
		float due = texelFetch(seams, here, 0).r + along * per_cell;
		if (along > 0.12 && on_grid) {
			due = min(due, texelFetch(seams, next, 0).r + (1.0 - along) * per_cell);
		}
		float since = clock - due;
		heat = max(max(heat, 0.6 * swell), running * smoothstep(0.0, 0.12, since) * exp(-max(since, 0.0) * 4.2));
	}

	vec4 g = inside(c) ? texelFetch(cells, c, 0) : vec4(0.0);
	vec4 s = inside(c) ? texelFetch(state, c, 0) : vec4(0.0);
	vec4 f = inside(c) ? texelFetch(feel, c, 0) : vec4(1.0, 0.0, -99.0, 0.0);
	float rim_of_glass = 0.0;
	if (f.r < 1.0) {
		// New glass runs in from one side, its middle ahead. Glass that is taken shrinks away.
		vec2 u = p - floor(p);
		int from = int(f.g + 0.5);
		bool gone = g.a * 16.0 < 1.5;
		float front;
		if (gone) front = 1.0 - max(abs(u.x - 0.5), abs(u.y - 0.5)) * 2.0;
		else if (from == 0) front = length(u - 0.5) * 1.42;
		else {
			float a = from < 3 ? u.x : u.y;
			float b = from < 3 ? u.y : u.x;
			if (from == 2 || from == 4) a = 1.0 - a;
			front = (a + 0.26 * pow(2.0 * b - 1.0, 2.0)) / 1.26;
		}
		if (front > f.r) g = texelFetch(before, c, 0);
		if (g.a * 16.0 > 1.5) rim_of_glass = 1.0 - smoothstep(0.05, 0.05 + 2.0 / cell, abs(front - f.r));
	}
	int number = int(g.a * 16.0 + 0.5) - 2;
	vec3 col = vec3(0.0);
	float alpha = mine;
	if (mine > 0.5) {
		vec3 base = mix(vec3(0.63, 0.71, 0.72), g.rgb, number < 0 ? 0.0 : shade);
		float lit = number < 0 ? 0.0 : s.r;
		vec3 bright = through(base, p, s.a, max(solved, 0.2 * lit), number < 0 ? 0.15 : 1.0);
		// Glass that does not fit yet is dull and scratched.
		vec3 dull = vec3(dot(bright, vec3(0.3, 0.55, 0.15)));
		float scratch = textureLod(grain, vec2(p.x + p.y, (p.x - p.y) * 0.12) * 0.42, level).r;
		scratch = smoothstep(0.7, 0.73, scratch) * 0.07;
		vec3 off_col = number < 0 ? bright * 0.82 : mix(dull, bright, 0.72) * 0.62 + scratch;
		col = mix(off_col, bright, lit);
		if (patterns && number >= 0 && shade > 0.5) {
			float m = pattern(p, number, cell);
			col = mix(col, dot(g.rgb, vec3(0.3, 0.55, 0.15)) > 0.42 ? col * 0.62 : col * 0.72 + 0.26, m * 0.75);
		}

		// Etched dashes on open lines, and small ticks where joined cells meet.
		float half_w = max(0.6 / cell, 0.009 + 0.006 * strong);
		vec2 e = p - floor(p + 0.5);
		vec4 dv = line_v(ivec2(int(floor(p.x + 0.5)) - 1, c.y));
		vec4 dh = line_h(ivec2(c.x, int(floor(p.y + 0.5)) - 1));
		vec2 cut_in = vec2(0.0);  // the etched line, and its own small shadow
		for (int k = 0; k < 2; k++) {
			vec4 l = k == 0 ? dv : dh;
			float d = k == 0 ? e.x : e.y;
			float along = k == 0 ? p.y : p.x;
			if (l.a < 0.5) continue;
			float t = fract(along);
			float tip = min(t, 1.0 - t);
			float on = step(abs(fract(t * dashes) - 0.5), 0.27) * step(l.r, from_root(l, t)) * step(tip, 0.5 * (1.0 - l.b));
			on = max(on, step(tip, 0.075) * step(0.01, l.b));
			float px = 1.0 / cell;
			cut_in.x = max(cut_in.x, on * (1.0 - smoothstep(half_w, half_w + px, abs(d))));
			cut_in.y = max(cut_in.y, on * (1.0 - smoothstep(half_w, half_w + px, abs(d - half_w * 1.5))));
		}
		cut_in *= 1.0 - solved;
		col = mix(col, col * 0.45, cut_in.y * 0.7);
		col = mix(col, vec3(1.0, 0.98, 0.93), cut_in.x * mix(0.72, 1.0, strong));

		// Shadow of the lead on the glass.
		col *= mix(0.62, 1.0, smoothstep(0.012, 0.012 + 1.4 / cell, gap));
		col *= 1.0 + 0.5 * s.g + 0.05 * solved;
		col = mix(col, vec3(1.0, 0.98, 0.92), 0.5 * rim_of_glass);
		if (f.b > -50.0) {
			// A gleam crosses the piece, slanted like the glints: a broad band and a thin one behind it.
			float at = p.x * 0.8 - p.y * 0.6 - f.b;
			float w = 1.0 / cell;
			float band = smoothstep(-0.2 - w, -0.2 + w, at) - smoothstep(0.16 - w, 0.16 + w, at)
					+ smoothstep(-0.36 - w, -0.36 + w, at) - smoothstep(-0.28 - w, -0.28 + w, at);
			col = mix(col, vec3(1.0, 0.98, 0.9), 0.46 * band);
		}
		if (s.b > 0.0) {
			// Each line of the hatching is one stroke of the pen, a little later than its neighbour.
			float turn = (p.x + p.y) * 3.0 + 0.10 * sin((p.x - p.y) * 2.3);
			float late = 0.35 * hash(vec2(floor(turn), 5.0));
			float place = (p.x - p.y - mark_span.x) / (mark_span.y - mark_span.x);
			float drawn = 1.0 - smoothstep(-0.02, 0.02, place - (mark_drawn * 1.4 - late));
			float line = abs(fract(turn) - 0.5) * 2.0;
			float hatch = 1.0 - smoothstep(0.30, 0.30 + 9.0 / cell, line);
			col = mix(col, mix(col * 0.42, vec3(0.94, 0.90, 0.82), hatch * 0.62 * drawn), s.b * mark_ink * min(1.0, mark_drawn * 3.0));
		}
		float halo = heat * exp(-max(gap, 0.0) * 8.0);
		col = mix(col, col * vec3(1.35, 0.95, 0.6), min(1.0, halo * 1.3)) + halo * vec3(0.85, 0.42, 0.11);
	} else {
		// The shadow on the bench is the outline of the pane, moved along the light.
		vec2 from = p - FALL * 0.1;
		ivec2 mid = ivec2(floor(from));
		float near = 9.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec2 n = mid + ivec2(x, y);
				if (glass_at(n) > 0.5) near = min(near, length(max(abs(from - vec2(n) - 0.5) - 0.5, 0.0)));
			}
		}
		alpha = 0.55 * (1.0 - smoothstep(0.07, 0.07 + 1.4 / cell, near));
		float halo = heat * exp(-max(gap, 0.0) * 9.0) * smoothstep(pad, pad * 0.4, near);
		col = vec3(1.0, 0.52, 0.16) * halo;
		alpha = max(alpha, halo * 0.8);
	}

	if (cover > 0.0) {
		vec3 normal = vec3(best.yz, sqrt(max(0.0, 1.0 - dot(best.yz, best.yz))));
		float lit = dot(normal, normalize(vec3(-0.46, -0.62, 0.64)));
		// Three flat tones and a line of ink. The slope changes fast, so its edges are softened by a pixel.
		float px = 0.9 / (cell * LEAD);
		vec3 low = mix(vec3(0.17, 0.20, 0.25), vec3(0.69, 0.40, 0.13), solved);
		vec3 mid = mix(vec3(0.29, 0.34, 0.40), vec3(0.94, 0.65, 0.23), solved);
		vec3 high = mix(vec3(0.55, 0.62, 0.69), vec3(1.0, 0.89, 0.56), solved);
		vec3 metal = mix(low, mid, smoothstep(0.46 - px * 0.5, 0.46 + px * 0.5, lit));
		metal = mix(metal, high, smoothstep(0.93 - px * 0.2, 0.93 + px * 0.2, lit));
		float rim = length(best.yz);
		metal = mix(metal, mix(vec3(0.05, 0.05, 0.085), vec3(0.2, 0.09, 0.05), solved), smoothstep(0.76 - px * 0.5, 0.76 + px * 0.5, rim));
		metal = mix(metal, vec3(1.0), strong * (1.0 - smoothstep(0.30, 0.42, rim)));
		metal = mix(metal, vec3(1.0), white * mark_ink * mark_drawn);
		vec2 off = refused.z == 0.0 ? vec2(p.x - refused.x - 1.0, p.y - refused.y - 0.5) : vec2(p.y - refused.y - 1.0, p.x - refused.x - 0.5);
		metal += glint * 0.55 * step(abs(off.x), 0.1) * (1.0 - smoothstep(0.35, 0.5, abs(off.y)));
		metal = mix(metal, mix(vec3(1.0, 0.60, 0.20), vec3(1.0, 0.95, 0.80), heat * (1.0 - 0.6 * rim)), min(1.0, heat * 1.25));
		col = mix(col, metal, cover);
		alpha = max(alpha, cover);
	}
	COLOR = vec4(col, alpha * COLOR.a);
}
