shader_type spatial;
// Rock with pale veins and worn edges, and moss where it faces up.
// Vertex colour: red is the shade between the parts, green how much of an edge a corner is.
render_mode specular_disabled;
#include "paint.gdshaderinc"
#include "lamp.gdshaderinc"
uniform sampler2D skin : filter_linear_mipmap, repeat_enable;
uniform sampler2D turf : filter_linear_mipmap, repeat_enable;
uniform vec3 light_rock : source_color;
uniform vec3 dark_rock : source_color;
uniform vec3 grass : source_color;
uniform float size = 0.3;
uniform float moss = 0.0;
uniform float snow = 0.0;  // 1 puts snow in the place of moss
uniform float plain = 0.0;  // 1 for rock without vertex colours
varying vec3 place;
varying vec3 up_;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up_ = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 own = mix(COLOR.rg, vec2(0.3, 0.0), plain);
	vec3 a = abs(up_);
	vec2 at = a.y > max(a.x, a.z) ? place.xz : (a.x > a.z ? place.zy : place.xy);
	vec3 t = texture(skin, at * size).rgb;
	vec3 far = texture(skin, at.yx * size * 0.23 + 0.4).rgb;
	// Soft blotches, thin pale veins, and a cooler foot.
	float tone = 0.16 + 0.42 * far.g + 0.36 * t.g + 0.5 * (t.r - 0.45);
	vec3 c = mix(dark_rock, light_rock, smoothstep(0.12, 1.02, tone));
	c *= mix(vec3(0.95, 0.98, 1.05), vec3(1.05, 1.02, 0.94), t.b);
	c = mix(c, light_rock * 0.98, 0.4 * smoothstep(0.5, 1.0, up_.y));
	c *= mix(vec3(0.24, 0.27, 0.33), vec3(1.0), own.r);
	c = mix(c, light_rock * 1.08, 0.62 * own.g * smoothstep(0.28, 0.62, t.g + 0.3 * up_.y) * (0.3 + 0.7 * own.r));
	float grown = up_.y * 0.8 + (far.g - 0.5) * 0.9 + (t.g - 0.5) * 0.5;
	vec3 fur = texture(turf, place.xz * 0.45).rgb;
	c = mix(c, grass * mix(0.55 + 0.9 * fur.r, 1.0 + 0.2 * fur.g, snow), moss * smoothstep(0.6, 0.72, grown + 0.16 * snow));
	ALBEDO = dim(c);
	EMISSION = c * lamplight(place);
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
