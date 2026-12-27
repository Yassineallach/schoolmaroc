shader_type spatial;
// The sea of cloud far below: heaps that stand up from open sky and bend away to the horizon.
render_mode unshaded, shadows_disabled, fog_disabled;
#include "heaven.gdshaderinc"
global uniform float bloom;  // 1 where bright things shine beyond white, for the glow to pick up
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D heaps : filter_linear_mipmap, repeat_enable;  // height, slope of the lumps, height of the lumps
uniform vec3 middle;  // the point the sea bends away from
uniform float drift = 1.0;
uniform float stars = 0.0;
uniform float clear = 0.0;  // how much of the cloud is gone
const float TALL = 17.0;
const float ROUND = 1300.0;
varying vec3 place;
varying vec3 broad;
varying float high;

float star(vec2 at) {
	vec2 cell = floor(at);
	vec3 h = fract(sin(vec3(dot(cell, vec2(12.99, 78.23)), dot(cell, vec2(39.35, 11.14)), dot(cell, vec2(73.16, 52.24)))) * 4375.85);
	float away = length(fract(at) - 0.2 - 0.6 * h.xy);
	return step(0.72, h.z) * smoothstep(0.05 + 0.12 * (h.z - 0.72), 0.0, away) * (0.4 + 0.6 * h.x);
}

// Two sizes of heaps that never meet in the same way again, so the picture does not seem to repeat.
float heap(vec2 p) {
	vec2 wind = vec2(TIME * 0.0012 * drift, 0.0);
	float a = textureLod(heaps, p / 150.0 + wind, 1.0).r;
	float b = textureLod(heaps, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 97.0 + wind * 1.3 + 0.37, 1.0).r;
	return (max(a, b * 0.86) - 0.26) * 1.32 * (1.0 - 0.5 * clear) - 0.16 * clear;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = length(VERTEX.xz);
	float grown = TALL * (1.0 + 0.35 * smoothstep(60.0, 260.0, far));
	float step_ = 2.5 + far * 0.02;
	high = heap(place.xz);
	float east = heap(place.xz + vec2(step_, 0.0));
	float south = heap(place.xz + vec2(0.0, step_));
	broad = normalize(vec3((high - east) * grown, step_, (high - south) * grown));
	VERTEX.y += grown * max(high, 0.0) - dot(place.xz - middle.xz, place.xz - middle.xz) / ROUND * 0.5;
	place.y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 way = normalize(place - CAMERA_POSITION_WORLD);
	float far = distance(place, CAMERA_POSITION_WORLD);
	vec2 wind = vec2(TIME * 0.0012 * drift, 0.0);
	// Steep sides take the lumps from the side, or they would run down like cloth.
	vec3 body = normalize(broad);
	float steep = smoothstep(0.82, 0.55, body.y);
	vec2 along = normalize(vec2(-body.z, body.x) + 0.0001);
	vec2 flat_ = place.xz / 46.0 + wind * 3.2;
	vec4 lump = texture(heaps, flat_);
	vec4 side = texture(heaps, vec2(place.x - place.z, place.y * 1.3) / 46.0);
	vec2 slope = mix((lump.gb - 0.5) * 3.4, along * (side.g - 0.5) * 3.4, steep);
	float puff = mix(lump.a, side.a, steep);
	vec4 small = texture(heaps, place.zx / 23.0 + wind * 8.0);
	slope += (small.bg - 0.5) * 0.4 * (1.0 - steep);
	vec3 n = normalize(body - vec3(slope.x, steep * (side.b - 0.5) * -2.5, slope.y));
	float sun = dot(n, sun_way);
	// Light creeps round the heaps, and the folds between the lumps stay in shade.
	float lit = clamp(0.54 + 1.0 * (sun - 0.66), 0.04, 1.0);
	lit *= 0.5 + 0.55 * smoothstep(0.05, 0.6, high);
	lit *= 0.5 + 0.56 * smoothstep(0.35, 0.95, puff);
	vec3 bank = fleece(lit);
	float edge = pow(1.0 - max(dot(n, -way), 0.0), 3.0);
	bank = mix(bank, mix(glow, cream, 0.5), 0.55 * edge * (0.35 + 0.65 * max(dot(way.xz, sun_way.xz), 0.0)));

	// Through the gaps one looks down into deeper, paler sky with far shreds of cloud.
	vec2 below = place.xz + way.xz / max(-way.y, 0.25) * 46.0;
	vec3 gap = mix(deep, mix(haze, deep, 0.45), smoothstep(0.75, 0.2, -way.y));
	float shred = texture(noise, below * vec2(0.006, 0.011) + wind).r;
	gap = mix(gap, mix(rose, haze, 0.5), 0.5 * smoothstep(0.42, 0.8, shred) * (1.0 - 0.6 * clear));
	gap += vec3(0.85, 0.88, 1.0) * stars * (1.0 + 1.2 * bloom) * (star(below * 0.55) + 0.8 * star(below * 1.1 + 7.0));

	float cover = smoothstep(0.02, 0.24, high + 0.34 * (puff - 0.62) + 0.12 * (small.a - 0.6));
	vec3 c = mix(gap, bank, cover);
	ALBEDO = mix(c, heaven(way), smoothstep(60.0, 290.0, far) * 0.9 + 0.1 * smoothstep(230.0, 290.0, far));
}
