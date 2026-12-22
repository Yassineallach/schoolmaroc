shader_type spatial;
// Leaves, grass and flowers in three flat tones. They move in the wind.
render_mode cull_disabled, specular_disabled;
#include "cel.gdshaderinc"
#include "wind.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 low : source_color = vec3(1.0);
uniform vec3 high : source_color = vec3(1.0);
uniform float plain = 0.0;  // 1 takes only the outline from the picture
varying float tone;

void vertex() {
	VERTEX = blow(VERTEX, MODEL_MATRIX);
	tone = VERTEX.y / tall * 0.55 + (MODEL_NORMAL_MATRIX * NORMAL).y * 0.4 + (INSTANCE_CUSTOM.r - 0.5) * 0.3;
}

void fragment() {
	vec4 t = texture(skin, UV, -0.7);
	if (t.a < 0.36) {
		discard;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 0.55, 0.0, 0.0)).xyz);
	float k = smoothstep(0.2, 0.23, tone) * 0.5 + smoothstep(0.58, 0.61, tone) * 0.5;
	ALBEDO = dim((plain > 0.5 ? vec3(1.0) : flat_tones(t.rgb, 5.0)) * mix(low, high, k));
	ROUGHNESS = 1.0;
}

#include "cel_light.gdshaderinc"
