shader_type spatial;
// Mossy turf, carpets of small leaves with flowers, soft paths of earth, and cobbled squares.
render_mode specular_disabled;
#include "paint.gdshaderinc"
#include "relief.gdshaderinc"
#include "turf.gdshaderinc"
uniform sampler2D turf : filter_linear_mipmap, repeat_enable;
uniform sampler2D carpet : filter_linear_mipmap, repeat_enable;
uniform float lush = 1.0;  // how much of the turf lies under small leaves
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
// Distance to trodden and to paved ground, 0.5 at the edge, then how open the sky is above, and the light of lamps.
uniform sampler2D worn_map : filter_linear, repeat_disable;
uniform float lamps = 0.0;
uniform vec3 area;  // corner and width of that map
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform sampler2D cobble : filter_linear_mipmap, repeat_enable;
uniform vec3 paving : source_color = vec3(0.6, 0.6, 0.62);
uniform vec3 dust : source_color = vec3(0.86, 0.62, 0.38);
uniform vec3 petals : source_color = vec3(1.0, 0.66, 0.2);
uniform float snow = 0.0;  // 1 where snow covers the turf
varying vec3 place;

const float DEEP = 0.17;  // metres between a slab and its joint

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 spot = place;
	float sunny = 1.0;
	vec2 tilt = vec2(0.0);
	vec4 map = texture(worn_map, (place.xz - area.xy) / area.z);
	vec3 seen = CAMERA_POSITION_WORLD - place;
	float level = smoothstep(0.9, 1.0, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y) * smoothstep(58.0, 40.0, length(seen));
	vec2 dx = dFdx(place.xz);
	vec2 dy = dFdy(place.xz);
	if (relief > 0.5 && level > 0.0) {
		vec2 way = -seen.xz / max(seen.y, 0.3 * length(seen)) * DEEP * level;
		vec2 light = sun_way.xz / max(sun_way.y, 0.3) * DEEP;
		vec3 hit;
		if (map.g < 0.5) {
			const vec3 LO = vec3(0.1, 0.0, -1.0);
			const vec3 HI = vec3(0.6, 1.0, 0.0);
			const vec3 MUCH = vec3(0.74, 0.26, 0.0);
			hit = sink(cobble, place.xz * 0.34, way * 0.34, dx * 0.34, dy * 0.34, LO, HI, MUCH);
			sunny = open_to(cobble, hit.xy, hit.z, light * 0.34, dx * 0.34, dy * 0.34, LO, HI, MUCH);
			tilt = steep(cobble, hit.xy, hit.z, 0.0055, dx * 0.34, dy * 0.34, LO, HI, MUCH) * 3.4;
			spot.xz = hit.xy / 0.34;
		} else {
			const vec3 LO = vec3(0.1, 0.1, 0.0);
			const vec3 HI = vec3(0.75, 0.9, 1.0);
			const vec3 MUCH = vec3(0.6, 0.4, 0.0);
			hit = sink(turf, place.xz * 0.33, way * 0.33, dx * 0.33, dy * 0.33, LO, HI, MUCH);
			tilt = steep(turf, hit.xy, hit.z, 0.008, dx * 0.33, dy * 0.33, LO, HI, MUCH) * 2.2;
			spot.xz = hit.xy / 0.33;
		}
	}
	vec3 t = texture(turf, spot.xz * 0.33).rgb;
	vec3 far = texture(turf, spot.xz * 0.071 + 0.3).rgb;
	vec3 n = texture(noise, spot.xz * 0.05).rgb;
	t = mix(t, vec3(0.42 + 0.3 * t.g, t.g, 0.0), snow);
	vec3 c = turf_of(t, far, low, high);
	vec2 away = (map.rg - 0.5) * 2.0;
	float near = away.r + (n.g - 0.5) * 0.5 + (t.r - 0.5) * 0.5;
	vec3 earth = dust * (0.72 + 0.5 * t.r) * mix(vec3(0.86, 0.84, 0.9), vec3(1.08), n.b);
	c = mix(c, earth, 0.9 * smoothstep(-0.02, -0.3, near));
	// The carpet grows in patches, and creeps over the edges of the paths.
	vec2 leafy = spot.xz * 0.6;
	vec3 mat_ = texture(carpet, leafy).rgb;
	float patch_ = texture(noise, spot.xz * 0.034 + 0.6).g - 0.5 + 0.5 * (n.g - 0.5) + 0.3 * smoothstep(1.0, 0.2, away.r) * smoothstep(-0.55, 0.1, away.r) - 0.08 - 0.75 * smoothstep(0.0, -0.75, away.r);
	float grown = (patch_ * 2.2 + (mat_.g - 0.55) * 0.7) * lush - 3.0 * (1.0 - lush);
	float over = smoothstep(0.0, 0.06, grown);
	c *= 1.0 - 0.3 * smoothstep(-0.3, 0.0, grown) * (1.0 - over);
	vec3 green = mix(mix(low, high, 0.12), mix(low, high, 0.74), smoothstep(0.05, 0.5, mat_.r));
	green = mix(green, high * vec3(1.08, 1.06, 0.92), smoothstep(0.45, 0.92, mat_.r + 0.3 * (far.g - 0.5)));
	green = mix(green, petals * (0.6 + 0.6 * mat_.b), smoothstep(0.2, 0.42, mat_.b) * smoothstep(0.0, 0.15, patch_ * 2.2 + (n.b - 0.35) * 0.8));
	c = mix(c, green, over);
	// Moss creeps in between the stones, most of all at the edge of a square.
	vec3 stone = texture(cobble, spot.xz * 0.34).rgb;
	float square = away.g + (t.r - 0.5) * 0.5;
	vec3 laid = paving * mix(vec3(0.94, 0.97, 1.06), vec3(1.06, 1.01, 0.94), n.b) * (0.7 + 0.55 * stone.g);
	vec3 gap = mix(mix(low * 0.6, dust * 0.5, 0.4), paving * 0.42, min(lamps, 0.7));
	laid = mix(gap, laid, smoothstep(0.14, 0.28, stone.r - 0.1 * smoothstep(-0.7, 0.0, square)));
	c = mix(c, laid, smoothstep(0.05, -0.1, square));
	c *= mix(vec3(0.36, 0.42, 0.5), vec3(1.0), map.b);
	// The light plays over low humps that are only painted on.
	vec2 e = vec2(0.012, 0.0);
	vec2 at = spot.xz * 0.045 + 0.2;
	float hump = texture(noise, at, 1.0).r;
	vec2 slope = vec2(texture(noise, at + e.xy, 1.0).r - hump, texture(noise, at + e.yx, 1.0).r - hump) * (1.0 - smoothstep(0.1, -0.1, square));
	slope = slope * 2.4 + tilt * level;
	vec3 bent = (VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1.0, -slope.y)), 0.0)).xyz;
	NORMAL = normalize(mix(NORMAL, bent, smoothstep(0.9, 1.0, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y)));
	c *= mix(vec3(0.42, 0.46, 0.6), vec3(1.0), mix(1.0, sunny, level));
	ALBEDO = dim(c);
	EMISSION = veiled(c * vec3(1.0, 0.55, 0.27) * map.a * lamps);
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
