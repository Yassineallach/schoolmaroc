shader_type spatial;
// The top of an island: flat patches of grass, and worn paths with a dark edge.
render_mode specular_disabled;
#include "cel.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D worn_map : filter_linear, repeat_disable;  // distance to trodden and to paved ground, 0.5 at the edge
uniform sampler2D cobble : filter_linear_mipmap, repeat_enable;
uniform vec3 area;  // corner and width of that map
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 paving : source_color = vec3(0.74, 0.69, 0.62);
uniform vec3 dust : source_color = vec3(0.8, 0.64, 0.42);
varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 n = texture(noise, place * 0.05).rgb;
	float patch_ = n.r + (n.g - 0.5) * 0.35;
	vec3 c = mix(low, high, smoothstep(0.34, 0.36, patch_) * 0.55 + smoothstep(0.68, 0.7, patch_) * 0.45);
	if (painted_look > 0.5) {
		// Broad washes with loose strokes over them.
		float strokes = texture(noise, vec2(place.x * 0.09 + place.y * 0.05, place.y * 0.42 - place.x * 0.12)).b;
		c = mix(low * vec3(0.94, 0.95, 1.02), high * vec3(1.0, 0.94, 0.92), smoothstep(0.22, 0.82, patch_));
		c *= 0.93 + 0.14 * smoothstep(0.35, 0.65, strokes);
	}
	vec2 away = (texture(worn_map, (place - area.xy) / area.z).rg - 0.5) * 2.0;
	float near = away.r + (n.g - 0.5) * 0.7;
	c = mix(c, low * 0.72, smoothstep(0.1, 0.07, near));
	float worn = painted_look > 0.5 ? mix(0.86, 1.05, smoothstep(0.3, 0.75, n.b)) : (n.b > 0.55 ? 1.0 : 0.88);
	c = mix(c, dust * worn, smoothstep(0.02, -0.01, near));
	vec3 stone = texture(cobble, place * 0.34).rgb;
	float square = away.g + (stone.g - 0.5) * 0.35;
	c = mix(c, low * 0.72, smoothstep(0.1, 0.07, square));
	c = mix(c, paving * mix(0.42, mix(0.84, 1.08, stone.g), smoothstep(0.16, 0.24, stone.r)), smoothstep(0.02, 0.0, square));
	ALBEDO = dim(c);
	ROUGHNESS = 1.0;
}

#include "cel_light.gdshaderinc"
