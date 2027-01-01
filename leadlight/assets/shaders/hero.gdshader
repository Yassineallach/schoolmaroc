shader_type spatial;
// The figure of the player. Its paper is painted with its own light and shade, so the sun only adds a little.
render_mode specular_disabled;
#include "paint.gdshaderinc"
#include "lamp.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap;

void fragment() {
	vec3 c = texture(skin, UV).rgb;
	ALBEDO = dim(c);
	EMISSION = veiled(c * lamplight((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) * 0.7);
	ROUGHNESS = 1.0;
}

void light() {
	float lit = (0.6 + 0.4 * smoothstep(-0.6, 0.8, dot(NORMAL, LIGHT))) * smoothstep(0.05, 0.95, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(vec3(0.13, 0.135, 0.165), vec3(0.22, 0.215, 0.265), lit);
}
