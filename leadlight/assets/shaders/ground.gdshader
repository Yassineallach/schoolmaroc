shader_type spatial;
// The top of an island: flat patches of grass, and worn paths with a dark edge.
render_mode specular_disabled;
#include "cel.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D worn_map : filter_linear, repeat_disable;  // distance to trodden ground, 0.5 at its edge
uniform vec3 area;  // corner and width of that map
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 dust : source_color = vec3(0.8, 0.64, 0.42);
varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 n = texture(noise, place * 0.05).rgb;
	float patch_ = n.r + (n.g - 0.5) * 0.35;
	vec3 c = mix(low, high, smoothstep(0.34, 0.36, patch_) * 0.55 + smoothstep(0.68, 0.7, patch_) * 0.45);
	float near = (texture(worn_map, (place - area.xy) / area.z).r - 0.5) * 2.0 + (n.g - 0.5) * 0.7;
	c = mix(c, low * 0.72, smoothstep(0.1, 0.07, near));
	c = mix(c, dust * (n.b > 0.55 ? 1.0 : 0.88), smoothstep(0.02, -0.01, near));
	ALBEDO = dim(c);
	ROUGHNESS = 1.0;
}

#include "cel_light.gdshaderinc"
