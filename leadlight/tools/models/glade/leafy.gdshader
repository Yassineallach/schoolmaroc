shader_type spatial;
// Leaves, blades and petals. UV.y is how far the wind takes a corner.
render_mode cull_disabled, specular_disabled;

void vertex() {
	vec2 w = vec2(sin(TIME * 1.3 + VERTEX.x * 0.7 + VERTEX.z * 0.5), cos(TIME * 1.1 + VERTEX.x * 0.4 - VERTEX.z * 0.8));
	VERTEX.xz += w * UV.y * 0.22;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 0.5, 0.0, 0.0)).xyz);
	ALBEDO = pow(mix(vec3(dot(COLOR.rgb, vec3(0.3, 0.59, 0.11))), COLOR.rgb, 0.84), vec3(1.9)) * mix(vec3(0.5, 0.56, 0.54), vec3(1.04), UV.x);
	ROUGHNESS = 1.0;
}

#include "glade.gdshaderinc"
