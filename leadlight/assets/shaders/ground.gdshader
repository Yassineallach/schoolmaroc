shader_type spatial;
// Mossy turf with small flowers, soft paths of earth, and cobbled squares.
render_mode specular_disabled;
#include "paint.gdshaderinc"
uniform sampler2D turf : filter_linear_mipmap, repeat_enable;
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

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 t = texture(turf, place.xz * 0.33).rgb;
	vec3 far = texture(turf, place.xz * 0.071 + 0.3).rgb;
	vec3 n = texture(noise, place.xz * 0.05).rgb;
	t = mix(t, vec3(0.42 + 0.3 * t.g, t.g, 0.0), snow);
	float tone = t.r * 0.85 + t.g * 0.35 + (far.g - 0.5) * 0.7;
	vec3 c = mix(low * vec3(0.62, 0.7, 0.7), low, smoothstep(0.1, 0.42, tone));
	c = mix(c, high, smoothstep(0.48, 1.15, tone));
	c = mix(c, petals, smoothstep(0.35, 0.6, t.b) * step(0.5, n.g));
	vec4 map = texture(worn_map, (place.xz - area.xy) / area.z);
	vec2 away = (map.rg - 0.5) * 2.0;
	float near = away.r + (n.g - 0.5) * 0.5 + (t.r - 0.5) * 0.5;
	vec3 earth = dust * (0.72 + 0.5 * t.r) * mix(vec3(0.86, 0.84, 0.9), vec3(1.08), n.b);
	c = mix(c, earth, 0.9 * smoothstep(-0.02, -0.3, near));
	// Moss creeps in between the stones, most of all at the edge of a square.
	vec3 stone = texture(cobble, place.xz * 0.34).rgb;
	float square = away.g + (t.r - 0.5) * 0.5;
	vec3 laid = paving * mix(vec3(0.94, 0.97, 1.06), vec3(1.06, 1.01, 0.94), n.b) * (0.7 + 0.55 * stone.g);
	vec3 gap = mix(mix(low * 0.6, dust * 0.5, 0.4), paving * 0.42, min(lamps, 0.7));
	laid = mix(gap, laid, smoothstep(0.14, 0.28, stone.r - 0.1 * smoothstep(-0.7, 0.0, square)));
	c = mix(c, laid, smoothstep(0.05, -0.1, square));
	c *= mix(vec3(0.36, 0.42, 0.5), vec3(1.0), map.b);
	// The light plays over low humps that are only painted on.
	vec2 e = vec2(0.012, 0.0);
	vec2 at = place.xz * 0.045 + 0.2;
	float hump = texture(noise, at, 1.0).r;
	vec2 slope = vec2(texture(noise, at + e.xy, 1.0).r - hump, texture(noise, at + e.yx, 1.0).r - hump) * (1.0 - smoothstep(0.1, -0.1, square));
	vec3 bent = (VIEW_MATRIX * vec4(normalize(vec3(-slope.x * 2.4, 1.0, -slope.y * 2.4)), 0.0)).xyz;
	NORMAL = normalize(mix(NORMAL, bent, smoothstep(0.9, 1.0, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y)));
	ALBEDO = dim(c);
	EMISSION = c * vec3(1.0, 0.55, 0.27) * map.a * lamps;
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
