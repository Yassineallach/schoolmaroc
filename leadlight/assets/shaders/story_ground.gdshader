shader_type spatial;
// Mossy turf with small flowers, and soft paths of warm earth.
render_mode specular_disabled;
#include "paint.gdshaderinc"
uniform sampler2D turf : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D worn_map : filter_linear, repeat_disable;
uniform vec3 area;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 dust : source_color = vec3(0.86, 0.62, 0.38);
uniform vec3 petals : source_color = vec3(1.0, 0.66, 0.2);
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 t = texture(turf, place.xz * 0.33).rgb;
	vec3 far = texture(turf, place.xz * 0.071 + 0.3).rgb;
	vec3 n = texture(noise, place.xz * 0.05).rgb;
	float tone = t.r * 0.85 + t.g * 0.35 + (far.g - 0.5) * 0.7;
	vec3 c = mix(low * vec3(0.62, 0.7, 0.7), low, smoothstep(0.1, 0.42, tone));
	c = mix(c, high, smoothstep(0.48, 1.15, tone));
	c = mix(c, petals, smoothstep(0.35, 0.6, t.b) * step(0.5, n.g));
	float near = (texture(worn_map, (place.xz - area.xy) / area.z).r - 0.5) * 2.0 + (n.g - 0.5) * 0.5 + (t.r - 0.5) * 0.5;
	vec3 earth = dust * (0.72 + 0.5 * t.r) * mix(vec3(0.86, 0.84, 0.9), vec3(1.08), n.b);
	c = mix(c, earth, 0.9 * smoothstep(-0.02, -0.3, near));
	ALBEDO = dim(c);
	ROUGHNESS = 1.0;
}

#include "story_light.gdshaderinc"
