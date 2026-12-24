shader_type spatial;
// Rock with pale veins and worn edges, and moss where it faces up.
// Vertex colour: red is the shade between the parts, green how much of an edge a corner is.
render_mode specular_disabled;
#include "paint.gdshaderinc"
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
	vec2 own = mix(COLOR.rg, vec2(0.72, 0.0), plain);
	vec3 a = abs(up_);
	vec2 at = a.y > max(a.x, a.z) ? place.xz : (a.x > a.z ? place.zy : place.xy);
	vec3 t = texture(skin, at * size + floor(up_.xz * 2.0) * 0.37).rgb;
	vec3 c = mix(dark_rock, light_rock, smoothstep(0.12, 0.85, t.r + 0.1 * up_.y));
	c *= mix(vec3(0.9, 0.95, 1.1), vec3(1.1, 1.03, 0.9), t.b);
	c *= mix(0.34, 1.0, own.r);
	c = mix(c, light_rock * 1.1, 0.5 * smoothstep(0.8, 1.0, own.g) * smoothstep(0.3, 0.6, t.g));
	float grown = up_.y * 0.8 + (t.g - 0.5) * 1.1;
	vec3 fur = texture(turf, place.xz * 0.45).rgb;
	c = mix(c, grass * mix(0.6 + 0.9 * fur.r, 1.0 + 0.2 * fur.g, snow), moss * smoothstep(0.62, 0.72, grown + 0.16 * snow));
	ALBEDO = dim(c);
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
