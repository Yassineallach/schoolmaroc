shader_type canvas_item;
// A whole pane in one quad: glass, dashes, lead and the shadow under it.
// Light falls from the top left everywhere on the bench.
#include "res://assets/shaders/glass.gdshaderinc"
// cells: colour, and in alpha 0 for no glass, else (colour number + 2) / 16.
// state: r lit, g flash, b marked as broken, a shade of the piece.
// across, down: lines to the right of and below each cell. r how far the lead has grown,
//   g whitened as a mistake, b joined, a 1 where two cells meet.
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D state : filter_nearest, repeat_disable;
uniform sampler2D across : filter_nearest, repeat_disable;
uniform sampler2D down : filter_nearest, repeat_disable;
uniform vec2 grid = vec2(4.0);
uniform float pad = 0.3;
uniform float cell = 100.0;  // pixels
uniform float shade = 1.0;
uniform float sweep = -1.0;
uniform float solved = 0.0;
uniform float dashes = 8.0;  // to a cell
uniform float strong = 0.0;  // high contrast
uniform vec3 shake = vec3(-1.0, -1.0, 0.0);  // line that refused a touch, z 0 across or 1 down
uniform float shake_by = 0.0;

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
	float sway = shake_by * 0.08;
	float wide = LEAD * fat * (1.0 - 0.14 * solved);
	if (lv.r > 0.0) {
		float x = r.x - (shake.z == 0.0 && shake.xy == vec2(v.x - 1.0, floor(q.y)) ? sway : 0.0);
		float past = max(0.0, fract(q.y) - lv.r);
		vec2 w = vec2(x, past);
		strip(best, cover, gap, length(w), wide, w / max(length(w), 0.0001));
		white = max(white, lv.g * (1.0 - smoothstep(0.02, 0.03, abs(x))));
	}
	if (lh.r > 0.0) {
		float y = r.y - (shake.z == 1.0 && shake.xy == vec2(floor(q.x), v.y - 1.0) ? sway : 0.0);
		float past = max(0.0, fract(q.x) - lh.r);
		vec2 w = vec2(past, y);
		strip(best, cover, gap, length(w), wide, w / max(length(w), 0.0001));
		white = max(white, lh.g * (1.0 - smoothstep(0.02, 0.03, abs(y))));
	}

	// The frame follows the outline of the glass, just outside it.
	vec2 way = vec2(r.x < 0.0 ? -1.0 : 1.0, r.y < 0.0 ? -1.0 : 1.0);
	ivec2 side = ivec2(way);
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
	float up = line_v(iv - ivec2(1, 1)).r, low = line_v(iv - ivec2(1, 0)).r;
	float lft = line_h(iv - ivec2(1, 1)).r, rgt = line_h(iv - ivec2(0, 1)).r;
	float vert = step(0.99, up) + step(0.01, low), hori = step(0.99, lft) + step(0.01, rgt);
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

	vec4 g = inside(c) ? texelFetch(cells, c, 0) : vec4(0.0);
	vec4 s = inside(c) ? texelFetch(state, c, 0) : vec4(0.0);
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
		scratch = smoothstep(0.66, 0.84, scratch) * 0.09;
		vec3 off_col = number < 0 ? bright * 0.82 : mix(dull, bright, 0.72) * 0.62 + scratch;
		col = mix(off_col, bright, lit);
		// The light behind the pane is strongest above its middle.
		vec2 from = (p / grid - vec2(0.44, 0.36)) * vec2(1.0, 0.9);
		col *= 1.12 - 0.42 * dot(from, from);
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
			float on = l.b > 0.5 ? step(min(t, 1.0 - t), 0.075) : step(abs(fract(t * dashes) - 0.5), 0.27) * step(l.r, t);
			float px = 1.0 / cell;
			cut_in.x = max(cut_in.x, on * (1.0 - smoothstep(half_w, half_w + px, abs(d))));
			cut_in.y = max(cut_in.y, on * (1.0 - smoothstep(half_w, half_w + px, abs(d - half_w * 1.5))));
		}
		cut_in *= 1.0 - solved;
		col = mix(col, col * 0.45, cut_in.y * 0.7);
		col = mix(col, vec3(1.0, 0.98, 0.93), cut_in.x * mix(0.72, 1.0, strong));

		// Shadow of the lead on the glass.
		col *= mix(0.42, 1.0, smoothstep(-0.055, 0.085, gap));
		col += s.g * vec3(0.35, 0.32, 0.24);
		float hatch = step(0.62, fract((p.x + p.y) * 3.0));
		col = mix(col, mix(col * 0.35, vec3(0.94, 0.90, 0.82), hatch * 0.55), s.b);
		float band = 1.0 - smoothstep(0.0, 0.22, abs((p.x / grid.x + p.y / grid.y) * 0.5 - sweep));
		col += band * vec3(0.5, 0.45, 0.34);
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
		alpha = 0.62 * (1.0 - smoothstep(0.03, 0.24, near));
	}

	if (cover > 0.0) {
		vec3 normal = vec3(best.yz, sqrt(max(0.0, 1.0 - dot(best.yz, best.yz))));
		float lit = dot(normal, normalize(vec3(-0.46, -0.62, 0.64)));
		float spec = pow(max(0.0, dot(normal, normalize(vec3(-0.25, -0.34, 0.9)))), 26.0);
		float rough = textureLod(grain, p * 0.6, level + 2.0).r;
		vec3 body = mix(vec3(0.17, 0.195, 0.225), vec3(0.74, 0.50, 0.20), solved);
		vec3 shine = mix(vec3(0.52, 0.57, 0.62), vec3(1.0, 0.86, 0.56), solved);
		vec3 metal = body * (0.38 + 0.95 * max(0.0, lit)) * (0.86 + 0.28 * rough) + shine * spec * (0.55 + 0.45 * rough);
		float rim = length(best.yz);
		metal = mix(metal, vec3(0.03, 0.035, 0.045) + 0.06 * solved * vec3(1.0, 0.5, 0.1), smoothstep(0.80, 0.93, rim));
		metal = mix(metal, vec3(1.0), strong * (1.0 - smoothstep(0.30, 0.42, rim)));
		metal = mix(metal, vec3(1.0), white);
		col = mix(col, metal, cover);
		alpha = max(alpha, cover);
	}
	COLOR = vec4(col, alpha);
}
